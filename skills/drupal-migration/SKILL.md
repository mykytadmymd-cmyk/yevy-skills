---
name: drupal-migration
description: >-
  Handles Drupal content migrations with the Migrate API: ETL model
  (source/process/destination), migration YAML and dependencies, process
  pipelines, stubs/map tables/highwater marks, custom source and process
  plugins (attributes), events and debugging (messages, map tables,
  migrate:debug), incremental migrations, migration tests, and D7-to-D11
  upgrade workflow (D12 removes the D6/D7 sources — migrate to 11 first).
  Examples:
  - user: "migrate content from D7 to D11" -> migrate_upgrade workflow + D12 caveat
  - user: "create a migration from CSV" -> csv source + YAML config
  - user: "import data from external API" -> custom source plugin + YAML config
  - user: "migration stuck on Importing" -> reset-status + messages debugging
  Never run migrations on production without --limit testing first.
---

## Environment

All commands via `ssh web drush`. Migration definitions are plugins:
YAML files in a module's `migrations/` directory (plugin migrations) or
config entities named `migrate_plus.migration.<id>` in config sync
(site-level/config-imported migrations, e.g. generated D7 upgrades).
Both use the same source/process/destination keys below.

## Mental model: ETL, rows, stubs, maps

Migrations are Extract-Transform-Load: a **source** plugin yields rows,
**process** plugins transform/skip them, a **destination** plugin saves
("loads" into storage — not Drupal's "load from storage"). Key mechanics:

- **Map tables** (`migrate_map_<id>`): source id → destination id + row
  hash. Powers lookups in later migrations (`migration_lookup`) and change
  tracking. **Message tables** (`migrate_message_<id>`): per-row errors;
  join on `source_ids_hash`. Read via `drush migrate:messages` (alias
  `mmsg`) instead of raw SQL where possible.
- **Stubs**: a not-yet-migrated parent (e.g. taxonomy term, user) is
  auto-created as a stub so children can reference it, then overwritten
  when the real row migrates.
- **Dependencies**: `migration_dependencies.required/optional` order
  migrations (users before nodes that reference them). Deriver classes can
  generate one migration per bundle dynamically.
- **Incremental runs**: source `high_water_property` (timestamp-ish field,
  mutually exclusive with `track_changes: true`, which hashes full rows)
  makes re-imports process only changed rows. Pick one deliberately.
- **Events**: `MigrateEvents::PRE_IMPORT/POST_IMPORT/PRE_ROW_SAVE/
  POST_ROW_SAVE` — subscribe for logging/counters instead of hacking
  source plugins (see **drupal-hooks-events** for subscriber mechanics).

## Required modules

```bash
ssh web composer require drupal/migrate_plus drupal/migrate_tools
ssh web drush en migrate migrate_plus migrate_tools -y

# Only for a CSV source (the `csv` source plugin below is not in core):
ssh web composer require drupal/migrate_source_csv
ssh web drush en migrate_source_csv -y

# Only for a Drupal 7 source (provides `drush migrate:upgrade`).
# D12 warning: migrate_drupal/migrate_drupal_ui are deprecated and removed
# in Drupal 12 — a D6/D7 site must migrate to Drupal 11 first, then upgrade.
ssh web composer require drupal/migrate_upgrade
ssh web drush en migrate_drupal migrate_upgrade -y
```

## Migration YAML structure

```yaml
id: my_migration
label: 'Migrate content from source'
migration_group: my_group
source:
  plugin: csv
  path: private://import/data.csv
  ids: [id]
  header_offset: 0
process:
  type:
    plugin: default_value
    default_value: article
  title: title
  body/value: body
  body/format:
    plugin: default_value
    default_value: basic_html
  field_date:
    plugin: format_date
    source: date
    from_format: 'm/d/Y'
    to_format: 'Y-m-d'
destination:
  plugin: 'entity:node'
migration_dependencies:
  required: []
  optional: []
```

Field plugins (custom field migration, e.g. users with custom fields) use a
migration plugin class extending `FieldMigration` instead of plain YAML
destination mapping — see core's user migration for the pattern.

## Process pipelines

Each destination field is a **pipeline**: a chain of process plugins where
each step's output feeds the next. Rules that prevent common breakage:

- Only the **first** step normally declares `source:` — adding `source` to
  a later step *replaces* the piped value (sometimes intended, e.g.
  `skip_row_if_not_set` guards; usually a bug).
- Build intermediate arrays with **pseudo-fields** (destinations that are
  never saved, e.g. `psf/link1`) then combine them in the real field.
- `skip_on_empty` / `skip_row_if_not_set` skip rows/steps conditionally —
  prefer them over `callback` hacks that return empty values.
- Debug a pipeline with the `callback` plugin + `var_dump` (Migrate Devel)
  instead of guessing intermediate values.

Adapted example — legacy 0/1 flag columns → multi-value list field:

```yaml
source:
  plugin: csv
  path: private://import/flags.csv
  ids: [id]
  constants:
    flags: [new, sale, featured]
process:
  psf/flag_keys:
    plugin: callback
    callable: array_keys
    unpack_source: true
    source: constants/flags
  psf/flag_values:
    plugin: callback
    callable: array_values
    unpack_source: true
    source: [flag_new, flag_sale, flag_featured]
  field_flags:
    plugin: iterator_process
    # combine psf/flag_keys + psf/flag_values, drop empty values
    # (see official Process Pipelines page for the full combining recipe)
```

Core process plugins include: `get`, `default_value`, `static_map`,
`format_date`, `callback`, `migration_lookup`, `skip_on_empty`,
`skip_row_if_not_set`, `concat`, `explode`/`flatten`, `sub_process`,
`null_coalesce`, `machine_name`, `make_unique_entity_field`, `log`,
`extract`. Migrate Plus adds more (`entity_lookup`, `entity_generate`,
`iterator_process`, …). Verify ids in
`core/modules/migrate/src/Plugin/migrate/process/` (core) or the installed
Migrate Plus process directory before use — on a site without Migrate Plus,
`entity_lookup`/`entity_generate` do not exist.

Three lookup plugins, three different promises — pick deliberately:

- `migration_lookup` (requires `migration:`) — the referenced entity was
  **migrated by that named migration**; resolves through its ID map.
- `entity_lookup` (Migrate Plus) — the referenced entity **already exists**
  in the destination (e.g. a taxonomy term seeded from a controlled list);
  returns its ID by matching `bundle_key`/`value_key`, creates nothing.
- `entity_generate` (Migrate Plus) — like `entity_lookup`, but **creates**
  the entity when missing (combined with `sub_process` for multi-value
  fields).

```yaml
process:
  field_category:          # existing term, matched by name
    plugin: entity_lookup
    source: category_name
    entity_type: taxonomy_term
    bundle: categories
    bundle_key: vid
    value_key: name
  field_tags:              # create the tag when it does not exist yet
    plugin: entity_generate
    source: tags
    entity_type: taxonomy_term
    bundle: tags
    bundle_key: vid
    value_key: name
```

## JSON/API source (`url` + `http` + `json`)

For HTTP JSON feeds (Migrate Plus data fetcher/parser plugins):

```yaml
source:
  plugin: url
  data_fetcher_plugin: http
  data_parser_plugin: json
  urls: ['https://api.example.com/users']
  item_selector: data        # array containing the rows
  ids:
    id: { type: integer }
  fields:
    - { name: id, selector: id }
    - { name: email, selector: email }
    - { name: full_name, selector: attributes/name }
```

Test with `--limit` first (see Verification); a changed API shape surfaces
as every row failing in `migrate:messages`, not as a clean error.

## Custom process plugin (attribute form)

```php
<?php

declare(strict_types=1);

namespace Drupal\event_manager\Plugin\migrate\process;

use Drupal\migrate\Attribute\MigrateProcess;
use Drupal\migrate\MigrateExecutableInterface;
use Drupal\migrate\ProcessPluginBase;
use Drupal\migrate\Row;

/**
 * Normalizes imported text: decodes entities, collapses whitespace, trims.
 */
#[MigrateProcess(
  id: 'event_manager_clean_text',
)]
final class CleanText extends ProcessPluginBase {

  /**
   * {@inheritdoc}
   */
  public function transform($value, MigrateExecutableInterface $migrate_executable, Row $row, $destination_property) {
    $text = html_entity_decode((string) $value, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
    $text = preg_replace('@\s+@', ' ', $text) ?? $text;
    return trim($text);
  }

}
```

## Custom source plugin template

Attribute form (`#[MigrateSource]`, Drupal 11; the annotation form is
legacy). Source plugins live in `src/Plugin/migrate/source/`:

```php
<?php

declare(strict_types=1);

namespace Drupal\event_manager\Plugin\migrate\source;

use Drupal\Core\Database\Query\SelectInterface;
use Drupal\migrate\Attribute\MigrateSource;
use Drupal\migrate\Plugin\migrate\source\SqlBase;
use Drupal\migrate\Row;

/**
 * Queries legacy seat records from the source database.
 */
#[MigrateSource(
  id: 'event_manager_seats',
)]
final class SeatSource extends SqlBase {

  public function query(): SelectInterface {
    return $this->select('legacy_seats', 's')
      ->fields('s', ['id', 'code', 'label', 'created'])
      ->orderBy('s.id');
  }

  public function fields(): array {
    return [
      'id' => $this->t('Unique ID'),
      'code' => $this->t('Seat code'),
      'label' => $this->t('Seat label'),
      'created' => $this->t('Created timestamp'),
    ];
  }

  public function getIds(): array {
    return ['id' => ['type' => 'integer']];
  }

  public function prepareRow(Row $row): bool {
    if (!parent::prepareRow($row)) {
      return FALSE;
    }
    // Return FALSE to skip the row entirely (counted as skipped, not error).
    return $row->getSourceProperty('code') !== NULL;
  }

}
```

## Common migration commands

| Task | Command |
|------|---------|
| List migrations | `ssh web drush migrate:status` |
| Run migration | `ssh web drush migrate:import my_migration` |
| Stop a running import | `ssh web drush migrate:stop my_migration` |
| Run with limit | `ssh web drush migrate:import my_migration --limit=10` |
| Rollback (undo imported rows) | `ssh web drush migrate:rollback my_migration` |
| Reset stuck "Importing" status | `ssh web drush migrate:reset-status my_migration` |
| Row errors | `ssh web drush migrate:messages my_migration` (`mmsg`) |
| Run all in group | `ssh web drush migrate:import --group=my_group` |
| Update existing rows | `ssh web drush migrate:import my_migration --update` |

## D7 to D11 workflow

### Step 1: Generate migration config

Needs `migrate_drupal` and `migrate_upgrade` enabled (see "Required
modules") and the D7 database declared as the `d7` key in `settings.php`.
(Destination must be Drupal 11 — the D6/D7 sources are removed in
Drupal 12; migrate to 11 first, then upgrade, per drupal.org guidance.)

```bash
ssh web drush migrate:upgrade --legacy-db-key=d7 --configure-only
```

### Step 2: Review and customize
```bash
ssh web drush cex -y
# Review migrate_plus.migration.* files in config/sync/
```

### Step 3: Test with limits
```bash
ssh web drush migrate:import upgrade_d7_node_article --limit=5
```

### Step 4: Verify and run full
```bash
ssh web drush migrate:import --all
```

## Debugging

- **Stuck "Importing"**: `drush migrate:reset-status <id>` (failed runs
  leave this state; re-import refuses while busy). Rebuild caches after
  YAML changes before re-running.
- **Row errors**: `drush migrate:messages <id>`; raw tables
  `migrate_map_<id>` / `migrate_message_<id>` join on `source_ids_hash`
  (`source_row_status`, `rollback_action` constants in
  `MigrateIdMapInterface`).
- **Pipeline values**: `migrate_devel` + `drush migrate:import <id>
  --migrate-debug` (post-save print) / `--migrate-debug-pre` (pre-process
  print), or the `callback` + `var_dump` trick. Breakpoints:
  `Migration.php`, `MigrateExecutable.php`, `SourcePluginBase::next()`;
  Drush disables Xdebug by default — pass `--xdebug`.
- **Migration invisible in `migrate:status`**: in PsySH, load it via the
  migration plugin manager and read `getSourcePlugin()->checkRequirements()`
  messages; verify the `migrate_plus.migration.` prefix / `migrations/`
  placement and that source plugin providers are enabled.

## Tests

- **Source plugins**: kernel tests with database fixtures
  (`tests/src/Kernel/Plugin/migrate/source/`; study core's D7 vocabulary/
  term tests). Fixture generation from a real source DB: see the official
  "Generating database fixtures" page.
- **Process plugins**: unit tests for pure transforms (core's
  `NullCoalesceTest` is the pattern), kernel tests when services are used.
- **Migrations**: kernel tests that load a fixture, run the migration
  (and its required dependencies), assert destination entities/values.
- See **drupal-testing** for test-type selection and run commands.

## Related Skills

- **drupal-testing** — Create PHPUnit tests for migration source plugins and process logic
- **drupal-debugging** — Debug migration errors, inspect entities, check watchdog logs
- **drupal-apis** — Map of all core APIs to their covering skills

## Verification (after EVERY import)

```bash
# 1. Check status: Imported count must be > 0 and Status must be "Idle"
ssh web drush migrate:status --format=table

# 2. Verify migrated content count matches expectations
ssh web "drush sqlq \"SELECT COUNT(*) FROM node WHERE type = 'article'\""

# 3. Check for migration errors
ssh web drush migrate:messages my_migration
ssh web drush ws --count=10 --severity=Error
```

## If a migration fails

| Symptom | Fix |
|---------|-----|
| Status stuck at "Importing" | `ssh web drush migrate:reset-status my_migration`, then re-import |
| Wrong/partial data imported | `ssh web drush migrate:rollback my_migration`, fix the migration config, re-import with `--limit=5` first |
| Source DB connection error | Verify the `d7` database key exists in settings.php and the source DB is reachable |
| Row-level errors | Read them with `ssh web drush migrate:messages my_migration` and fix the process pipeline for those fields |
| Migration missing from status | Prefix/placement wrong (`migrate_plus.migration.` / `migrations/` dir) or source plugin provider disabled — check via PsySH `checkRequirements()` |
