---
name: module-scaffold
description: >-
  Scaffolds a new Drupal 11/12 custom module with proper PSR-4 structure,
  services.yml, routing.yml, info.yml, permissions.yml, config schema, and
  (when needed) Node worker scripts with a no-committed-node_modules policy.
  Use when creating a new custom module or when user says "create module",
  "new module", "scaffold module".
  Examples:
  - user: "Create a module called event_manager" -> scaffold complete module
  - user: "I need a module to handle webhooks" -> scaffold module
  - user: "Scaffold a new custom module" -> scaffold complete module structure
  Never use this for theme scaffolding, contrib module patching, or subthemes.
---

## Environment

All commands run via `ssh web`. All modules go in
`$DDEV_DOCROOT/modules/custom/`. **Never hardcode `web/`** — use `$DDEV_DOCROOT`
(detect with `grep "^docroot:" .ddev/config.yaml`).

## Gather requirements first

Before generating, confirm: machine name, one-sentence purpose, which
components apply (services, routes/controllers, forms, plugins, entities,
event subscribers, hooks, Drush commands, tests, Node worker scripts), and
the site's minimum Drupal version (default `^11 || ^12`; change only when
the APIs used allow it - raise the floor to the release that introduced an
API, e.g. `^11.5 || ^12` for 11.5-only APIs).

Machine name rules: starts with a letter; lowercase letters, digits and
underscores only; max 50 characters; unique across every module, theme and
profile on the site; never a reserved word (`src`, `lib`, `vendor`,
`assets`, `css`, `js`, `files`, `images`, `misc`, `templates`, `includes`,
`fixtures`, `Drupal`). Uppercase breaks hook recognition. In our projects
the folder name always equals the machine name.

Generate only what the requirements need — no empty placeholder files:
`.module` only when implementing hooks (prefer OOP `src/Hook/` classes with
`#[Hook]` attributes on Drupal 11.2+; `.module` remains the fallback for
older targets). On a `^12` target generate no `.module` file at all: Drupal
12 deprecates procedural hooks in favor of OOP hook classes (project policy:
Drupal 13 stops loading `.module`). Never add `hooks_converted:` to
info.yml - it is not a key. routing/services/permissions/libraries files only when the
feature exists. info.yml: `dependencies` use `project:module` format
(`drupal:node`, `my_project:my_module`); add `configure: <route_name>` when
a settings form exists.

Plan before generating: security (input validation, escaping, access checks,
CSRF on forms), caching (contexts/tags/max-age on every render array), test
coverage (which of Unit/Kernel/Functional — see **drupal-testing**), and API
verification (confirm every API exists in the target version — check core
source or api.drupal.org; never guess an API). Plugin definitions in
Drupal 11.1+ use PHP attributes (`#[Block(...)]` etc.) with
`new TranslatableMarkup('...')` labels, not annotations.

## CLI-first generation (verified on this site)

Prefer Drush generators for boilerplate, then review the output against
the templates and rules in this skill — generated files are a starting
point, never commit their `@todo` placeholders unreviewed.

- **Fields**: create them with `drush field:create` (non-interactive flags
  verified in `ssh web drush field:create --help`) instead of hand-writing
  field config YAML:

  ```bash
  ssh web drush field:create node article \
    --field-name=field_subtitle --field-label="Subtitle" \
    --field-type=string --field-widget=string_textfield \
    --is-required=0 --cardinality=1
  ```

  Reference fields add `--target-type=taxonomy_term` (and
  `--target-bundle` when needed). This writes **active** config: review
  `ssh web drush config:status` / the export diff, then export — never
  commit hand-written field config you have not generated or verified.
- **Code generation, non-interactively** (generators prompt by default):
  - Sequential `--answer` flags, consumed in prompt order — the form
    documented in `ssh web drush generate --help`:
    `ssh web drush generate controller --answer=<module> --answer=<Class> …`
  - Or pipe the answers on stdin (verified live):
    `printf '<module>\n<Class>\n<route>\n\n\n' | ssh web 'drush generate controller --dry-run'`
    `--dry-run` lists the files it *would* create and writes nothing
    (verified: no files appeared).
  - Discovering prompts: `-vvv --dry-run` still prompts and aborts without
    a tty/stdin (observed via `ssh web`), so feed it stdin as above.
  - **Never `--answers` (JSON)**: that option does not exist in this
    site's Drush (`The "--answers" option does not exist`, verified live),
    despite upstream docs claiming it. Sequential `--answer` is the
    supported non-interactive form here.
- Re-run the templates below over generated output: info.yml
  `core_version_requirement`, services, config schema and tests still
  follow this skill, not the generator's defaults.

## Module structure

Replace every `{module_name}` placeholder with the module machine name (lowercase, underscores, e.g. `event_manager`) and `{Module Name}` with the human-readable name. The name (and its path) must not contain `tests`: `drush pm:list` skips every extension whose path contains that substring, so the module installs but never appears there.

```
$DDEV_DOCROOT/modules/custom/{module_name}/
├── {module_name}.info.yml
├── {module_name}.module
├── {module_name}.services.yml
├── {module_name}.routing.yml
├── {module_name}.permissions.yml
├── {module_name}.links.menu.yml        # If admin UI needed
├── config/
│   ├── install/                        # Default config
│   └── schema/
│       └── {module_name}.schema.yml    # REQUIRED for all config
├── src/
│   ├── Controller/                     # Route controllers
│   ├── Form/                           # Config and custom forms
│   ├── Hook/                           # #[Hook] classes (Drupal 11.2+, preferred)
│   ├── Service/                        # Business logic services
│   └── Plugin/                         # Block, Field, etc.
└── tests/
    └── src/
        ├── Unit/                       # Pure logic tests
        ├── Kernel/                     # Service integration tests
        └── Functional/                 # Full browser tests
```

## info.yml template

```yaml
name: '{Module Name}'
type: module
description: '{Brief description}'
package: Custom
core_version_requirement: ^11 || ^12
dependencies:
  - drupal:views
  - webform:webform (>=6.1.0)  # Drupal's own constraint syntax, not Composer's
# test_dependencies:          # only needed to run this module's tests
#   - drupal:image
# configure: {module_name}.settings        # route name of the settings form
# php: 8.3                                 # minimum PHP version to enable
# hidden: true                             # example/helper modules only
# lifecycle: experimental                  # contributes warning in UI; pair deprecated/obsolete with lifecycle_link
```

Required keys: `name`, `type`, `core_version_requirement` (Composer-style semver; `composer.json` wins over info.yml when both declare core). `package` uses sentence case. Never add `version:`/`project:` — the packager writes them. Debugging a missing module: filename must be `{machine_name}.info.yml` in the module root, a space after every colon, `type: module` present; a greyed-out checkbox means incompatible `core_version_requirement` or a missing dependency (expand the module row to see which).

## services.yml template

```yaml
services:
  {module_name}.{service_name}:
    class: Drupal\{module_name}\Service\{ServiceName}
    arguments:
      - '@entity_type.manager'
      - '@logger.factory'
      - '@cache.default'
```

## Controller template

```php
<?php

declare(strict_types=1);

namespace Drupal\{module_name}\Controller;

use Drupal\Core\Controller\ControllerBase;
use Symfony\Component\DependencyInjection\ContainerInterface;

final class {ControllerName} extends ControllerBase {

  public static function create(ContainerInterface $container): static {
    return new static(
      // Inject services here
    );
  }

  public function __construct(
    // Type-hinted constructor parameters
  ) {}

}
```

## Routing template

Route machine names follow `{module_name}.{sub_name}`; paths start with `/`.
Declare access in `requirements` (`_permission`, `_entity_access`,
`_csrf_token` for state-changing routes — see **security-rules**). YAML
titles are plain English source strings (Drupal translates them; no `t()`).

```yaml
{module_name}.my_page:
  path: '/my-page'
  defaults:
    _controller: '\Drupal\{module_name}\Controller\{ControllerName}::myPage'
    _title: 'My page'
  requirements:
    _permission: 'access content'
```

Routes can also be declared with `#[Route]` attributes on controller
methods (`Drupal\Core\Routing\Attribute\Route`, verified in Drupal 11.5
core): use YAML when the module's routes are YAML, attributes for a new
self-contained controller - never both for the same route.

Menu wiring beside routes: `{module_name}.links.menu.yml` (menu items),
`{module_name}.links.task.yml` (local tabs — also the default tab a config
form needs for config translation), `{module_name}.links.action.yml`
(local action buttons), contextual links via `hook_menu_links_alter`/
providers. See the Menu API docs (map: **drupal-apis**).

## Config schema template

```yaml
{module_name}.settings:
  type: config_object
  label: '{Module Name} settings'
  mapping:
    enabled:
      type: boolean
      label: 'Enabled'
```

## Default configuration

Ship config in `config/install/<config_type>.<id>.yml` (e.g.
`node.type.{module_name}_mytype.yml`, `{module_name}.settings.yml`): prefix
ids with the module name; add `dependencies:` plus `enforced:` so uninstall
cleans it up; never include `uuid:` (see Non-negotiable rules). Config added
after install takes effect only on reinstall or via an update hook.
Translatable settings: schema types decide translatability (`text` yes,
`path` no — see core's `core.data_types.schema.yml`); add
`{module_name}.config_translation.yml` (route key + `names:` list) and a
`{module_name}.links.task.yml` default tab when the settings form should be
translatable.

## Asset libraries (*.libraries.yml)

Define `<module_name>.libraries.yml` at the module root. Attach to render
arrays (`#attached.library[]` — numeric keys only, never string keys), block
and form build arrays, preprocess (`$variables['#attached']`), Twig
(`attach_library()`), or `hook_page_attachments()` for page-wide assets —
attach based on what renders, not on the current route. CSS categories by
weight: `base` -200, `layout` -100, `component` 0, `state` 100, `theme`
200. JS loads in the footer unless `header: true`. Declare `dependencies:`
(e.g. `core/drupalSettings` before passing settings as
`drupalSettings.{module}.{library}` with lowerCamelCase keys). Since 10.1.2
an explicit `version:` joins the aggregation hash — bump it when a file
changes, or omit it to hash file contents. External/CDN assets use
`type: external` and are discouraged (extra failure/security surface);
`preprocess: false` opts a file out of aggregation. Dynamic definitions via
`hook_library_info_build()` (PHP logic, cached like YAML) +
`hook_library_info_alter()` when YAML can't express a library. See
**drupal-javascript** for behaviors.

## Identify the owning module of a file

Walk up from any file to the first `*.info.yml` — that file's stem is the
machine name and the file belongs to that module/theme. Report: machine
name, `description`, `type`, `core_version_requirement`, `dependencies`,
`version` (`VERSION` means a core dev checkout), and
`http://dgo.to/<machine_name>`. Useful before editing unfamiliar code.

## Node scripts in modules (package.json / node_modules)

Some modules run Node scripts (queue workers, image processing). Rules:

- Commit `package.json` + `package-lock.json` at the **module root**, with Node scripts beside them at the root — no `scripts/` subdirectory convention for modules; **never commit `node_modules/`** at any level. The root `.gitignore` rule must sit *after* whitelist exceptions (e.g. `!/www/modules/custom/**`) or they override it. Deploy installs with `npm ci` on the build runner.
- Classify deps: **build-time** (bundled assets) -> install + build in deploy, ship outputs only. **Runtime** (worker scripts) -> still never committed, and not shipped to servers that cannot run them.
- **Production servers may have no Node.js.** Runtime Node code must detect it (`command -v node`), log, and skip — never fatal. Processing happens where Node exists (local/DDEV, deploy build).
- The module **owns its runtime assets** (models, binaries): fetched or copied into the module at deploy time. Never resolve paths into another package's `node_modules` (e.g. a theme's) from module code — that breaks when the other package is excluded from deploys.
- Document setup in the module `README.md`: Node version, `npm ci` command, where assets come from.

## Documentation minimum

Every module gets a `README.md` (purpose, requirements, setup — including any Node setup above) and `hook_help()` text. Full MkDocs/GitLab Pages docs (`docs/` + `mkdocs.yml` via `gitlab_templates`, published under the project data name) only when the module is contrib-bound for drupal.org.

Contrib-bound documentation structure: all pages under `docs/` (entry `docs/index.md`, plus `installation.md`, `configuration.md`, `usage/<feature>.md`, and `developers/` only when there is an API/plugin system); `mkdocs.yml` at the repo root with the Material theme and `site_url: https://project.pages.drupalcode.org/<data_name>` (data name = machine name); `.gitlab-ci.yml` includes the drupal.org `gitlab_templates` pages job (ensure `SKIP_PAGES` is not `'1'`; ask before disabling its test suite); README links to the published docs. Writing style: active voice, terse, factual, no em/en dashes, no marketing language, no emojis; use mermaid fences for flows/architecture when clearer than prose.

## Updating an existing module

Use the **drupal-update** skill for execution. Essentials it enforces: inspect first (`composer outdated`, `composer audit`, `composer update --dry-run` — distinguish available from installable; never change constraints without approval); record `drush config:status` and existing config-sync git diffs *before* updating so update-caused changes are not confused with pre-existing drift; patch/minor upgrades proceed after dry-run approval, **major** versions need explicit approval plus a changelog/breaking-change scan and a search of custom code for removed/changed APIs; failed patches → check upstream issue/changelog, re-fuzz, or drop with approval. Finish with `updb`, cache rebuild, and config export review.

## Related Skills

- **drupal-code-patterns** — Code templates for forms, blocks, routing, hooks, caching, Batch/Queue APIs
- **drupal-unit-test** — Unit test generation and mock patterns for the new module
- **quality-checks** — Code quality validation (Audit module primary, raw tools fallback)
- **drupal-update** — Updating existing modules/themes (composer outdated/audit/dry-run first; ask before major-version or constraint changes)
- **drupal-hooks-events** — Hook system (procedural vs OOP `#[Hook]`, ordering/weights) and Symfony event subscribers/dispatch
- **drupal-plugin-types** — Field types/widgets/formatters, Views display styles, block config forms
- **drupal-entity-api** — Custom content/config entity types, storage CRUD/queries, entity access
- **drupal-database-api** — Custom tables: dynamic queries, upserts, transactions
- **drupal-apis** — Map of every core API to its covering skill/doc page (start here when unsure which API fits)
- **drupal-composer** — Composer 2 dependency management (require/update/patches/scaffold, local + production), incl. when a module needs its own composer.json

## Non-negotiable rules

- `declare(strict_types=1)` on every PHP file
- Constructor dependency injection (never `\Drupal::service()`)
- Type hints on ALL parameters and returns
- Config schema for ALL configuration
- Never include `uuid:` in generated config files (Drupal generates it on import; run `drush cex` after `cim` to capture it)
- No committed `node_modules/` or other deploy-buildable output (sources + lockfiles only)
- 2-space indentation
- Cache metadata on render arrays
- `accessCheck(TRUE)` on all entity queries, plus `$entity->access('view')` after loading non-node entity types (the flag alone filters nothing there; see **security-rules**)

## Verification

After scaffolding, enable the module and CONFIRM it is enabled:

```bash
ssh web drush en {module_name} -y

# Verify (non-empty output = enabled):
ssh web drush pm:list --filter={module_name} --status=enabled --format=list
```

If `drush en` fails:
- "Unable to install ... missing dependency" → add the dependency to `dependencies:` in the .info.yml (format: `project:module`) or install it, then retry
- YAML parse error → re-read the .yml file you generated; fix indentation (2 spaces, no tabs)
- Module not found → check the directory name equals `{module_name}` exactly, then `ssh web drush cr` and retry

Then run quality checks — see the **quality-checks** skill for the full workflow (Audit module primary, raw tools fallback; the raw fallback works without the Audit module — do not block on installing it). All checks must pass with zero errors before presenting the module to the user. Run unit tests first (fast, no database), then kernel/functional suites.
