# Update-hook recovery (`updb` fails)

Patterns for when `ssh web drush updb -y` fails mid-run. Hook names in the
examples are historical; the failure shapes are generic. All commands via `ssh web`. **Back up before
any surgery**: snapshot/DB dump first (drupal-update Step 2), and copy any
`key_value` row you touch into a `key_value_backup` table before deleting or
changing it.

## Before a major upgrade (inventory)

- Record schema versions:
  `ssh web "drush sqlq \"SELECT name, value FROM key_value WHERE collection = 'system.schema'\""`
- Reset stuck migrations (`ssh web drush migrate:reset-status <id>`) — a
  migration stuck in "Importing" poisons the upgrade run.
- Export migration group + migration config to a backup directory outside
  the sync dir, so lost groups can be restored after the upgrade (below).

## Pattern 1: stale serialized entity definitions

Symptom: `Cannot use __PHP_Incomplete_Class as array` in
`DefaultTableMapping`, often surfacing inside an unrelated update hook.
Cause: a `key_value` row in `entity.definitions.installed`
(`<entity_type>.field_storage_definitions`) holds a serialized snapshot
whose class no longer exists after the upgrade. The hook that trips over
it is rarely the cause.

Recovery — back up the row, delete it, re-run updates; Drupal rebuilds the
definition from live class code. Repeat per affected entity type (the
pattern is not Commerce-specific):

```bash
ssh web "drush sqlq \"CREATE TABLE IF NOT EXISTS key_value_backup LIKE key_value\""
ssh web "drush sqlq \"INSERT INTO key_value_backup SELECT * FROM key_value WHERE collection = 'entity.definitions.installed' AND name = '<entity_type>.field_storage_definitions'\""
ssh web "drush sqlq \"DELETE FROM key_value WHERE collection = 'entity.definitions.installed' AND name = '<entity_type>.field_storage_definitions'\""
ssh web drush updb -y
```

Verify the definition was rebuilt (non-NULL), then `updatedb-status` shows
no pending hooks for the module.

## Pattern 2: column already exists (partial hook run)

Symptom: `SQLSTATE[42S21]: Column already exists` (1060). Cause: a previous
run created the column but did not record the schema version complete, so
the re-run tries to add it again.

If the column is verified present (`SHOW COLUMNS ... LIKE '<column>'` via
`drush sqlq`), advance the schema version past the hook — **via the
service**, which serializes correctly, after backing up the row:

```bash
ssh web 'drush php:eval "\Drupal::keyValue(\"system.schema\")->set(\"<module>\", <next_version>);"'
```

Raw-SQL fallback only if Drush is unavailable: schema versions are stored
as serialized integers (`i:<version>;`). Hand-writing
`s:<length>:"<version>";` with a miscounted length silently corrupts
`system.schema`. Verify with `drush updatedb-status` and by reading the
version back.

## Pattern 3: hook fatals on unexpected data shape

Symptom: PHP errors inside the hook itself (undefined array key, method
call on null) — not a missing table/column. Advancing `system.schema` past
the hook (Pattern 2) unblocks the run but **skips the data migration the
hook was supposed to do**. Last resort only, with mandatory follow-up:

1. Back up the `system.schema` row; advance past the hook; finish `updb`.
2. Read the hook source (`<module>.install` in the codebase). Decide
   whether this site uses the data shape it migrates.
3. Not in use? Document the skip in writing (task notes). In use? Repair
   the inputs on a restored pre-skip backup, reset `system.schema` to the
   pre-skip value, and re-run the hook properly.
4. Re-verify the touched feature end-to-end (e.g. a payment transaction in
   test mode) before production.

**Never ship a skip to production unsupervised.**

## Pattern 4: slow `ALTER TABLE` times out

Symptom: `2006 MySQL server has gone away` (or numeric out-of-range) during
an `ALTER` on a huge table — the classic case is `dblog_update_10100`
widening `watchdog.wid` to BIGINT. Fastest safe path: uninstall `dblog`
before `updb`, re-enable after (`watchdog` is operational logging only):

```bash
ssh web drush pm:uninstall dblog -y
ssh web drush updb -y
ssh web drush en dblog -y
ssh web drush cr
```

To keep recent rows instead, prune first (keep the last ~100k by `wid` into
a backup table, truncate, restore), then re-run `updb`. General rule: shrink
the log-like table before asking MySQL to alter it under a timeout.

## Pattern 5: orphaned `system.schema` entries

Symptom: `Module '<name>' not found` or `updb` tries to run hooks for a
module gone from the codebase. Cause: a module was removed via Composer
without being uninstalled, leaving its `system.schema` row (and its
`core.extension` entry) behind.

```bash
ssh web "drush sqlq \"SELECT name FROM key_value WHERE collection = 'system.schema' ORDER BY name\""
ssh web drush pm:list --status=enabled --field=machine_name   # compare the two lists
ssh web "drush sqlq \"DELETE FROM key_value WHERE collection = 'system.schema' AND name = '<removed_module>'\""
```

Then remove the `core.extension` entry through active config (stdin script
avoids quoting traps; see the config-management rule):

```bash
ssh web drush php:script - <<'PHP'
$config = \Drupal::configFactory()->getEditable('core.extension');
$modules = $config->get('module');
unset($modules['<removed_module>']);
$config->set('module', $modules)->save();
PHP
ssh web drush cr
```

Verify: `ssh web drush updatedb-status` runs without missing-module errors.

## After updates pass: migration integrity check

Major upgrades can drop or reshape migration config and map tables:

- `ssh web drush migrate:status` — groups and their migrations still listed?
  `ssh web drush migrate:status --group=<group>` per group.
- Map tables present?
  `ssh web "drush sqlq \"SHOW TABLES LIKE 'migrate_map_%'\""` (and
  `migrate_message_%`). A missing map table makes the migration behave as
  never-run — the next import then duplicates content. Restore the table
  from backup or rollback-and-reimport; never just re-import over it.
- Group config lost? Restore from the pre-upgrade backup directory with a
  **partial** import, previewed first: `ssh web drush config:status` (what
  would change), then `ssh web drush cim --partial --source=<backup-dir>`
  for only the `migrate_plus.migration_group.*` files — never a blind full
  import.
