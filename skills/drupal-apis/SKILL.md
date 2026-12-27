---
name: drupal-apis
description: >-
  Map of all Drupal core APIs to the skill or rule that covers each one, with
  official documentation links. Use when deciding which API fits a task
  ("which API should I use for X"), when an API is not covered by a dedicated
  skill, or when verifying an API exists before using it. Start here, then
  load the pointed skill or fetch the linked doc page for depth.
  Examples:
  - user: "Which API handles X?" -> this map
  - user: "How do tokens work in Drupal?" -> drupal-hooks-events (Token section)
  Never use for actually implementing with a specific API — load that API's
  skill from the table first.
---

# Drupal APIs map

Official index: https://www.drupal.org/docs/develop/drupal-apis (reference
generated from code: https://api.drupal.org/api/drupal/11.x) — verify any
API (class, method, constraint) in local core source or at api.drupal.org
before using it; never guess an API. The lookup workflow is below.

| API | Primary skill / rule | Official docs |
|---|---|---|
| Access policy (flexible access, new) | Pointer only — fetch docs on demand | /docs/develop/drupal-apis/access-policy-api |
| AJAX | drupal-code-patterns (AJAX Forms), drupal-javascript | /docs/develop/drupal-apis/ajax-api |
| Authentication providers | security (project); provider = plugin + auth provider tag | /docs/develop/drupal-apis/authentication-api |
| Batch | drupal-code-patterns (Batch API) | /docs/develop/drupal-apis/batch-api |
| Block | drupal-plugin-types, drupal-code-patterns (Block Plugin) | /docs/develop/drupal-apis/block-api |
| Cache (tags/contexts/max-age) | drupal-render-pipeline, performance-audit | /docs/develop/drupal-apis/cache-api |
| CKEditor 5 / Text Editor | Pointer only; project rule: do not style CKEditor | /docs/develop/drupal-apis/ckeditor-5-api |
| CLI (`dr` core CLI) | drush-commands (Drush); core commands via `#[AsCommand]` | /docs/develop/drupal-apis/command-line-interface-cli-api |
| Configuration + entities | config-management skill, module-scaffold; multilingual overrides: drupal-multilingual | /docs/develop/drupal-apis/configuration-api |
| Composer (project dependencies) | drupal-composer | /docs/develop/using-composer |
| Core modules & themes (reference) | drupal-core-modules | /docs/develop/core-modules-and-themes |
| Database | drupal-database-api | /docs/develop/drupal-apis/database-api |
| Entity | drupal-entity-api | /docs/develop/drupal-apis/entity-api |
| Field (types/widgets/formatters) | drupal-plugin-types | /docs/develop/drupal-apis/entity-api/fieldtypes-fieldwidgets-and-fieldformatters |
| Filter (text filters) | Pointer: filter plugin + `addAttachments()` on result | /docs/develop/drupal-apis/filter-api |
| Form | drupal-code-patterns (Form), drupal-accessibility (#states) | /docs/develop/drupal-apis/form-api |
| HTMX | Pointer: core HTMX support; check existing project usage first | /docs/develop/drupal-apis/htmx |
| Icon | Project AGENTS.md icon rule (`{{ icon(...) }}` packs) | /docs/develop/drupal-apis/icon-api |
| JavaScript | drupal-javascript (project) | /docs/develop/drupal-apis/javascript-api |
| Layout | Pointer: register layouts in `*.layouts.yml`, render via plugin | /docs/develop/drupal-apis/layout-api |
| Logging (watchdog/logger channels) | drupal-debugging; logger factory injection | /docs/develop/drupal-apis/logging-api |
| Menu (links/tasks/actions/contextual) | module-scaffold (Routing), drupal-code-patterns | /docs/develop/drupal-apis/menu-api |
| Middleware | Pointer: Symfony middleware stack; rare in custom modules | /docs/develop/drupal-apis/middleware-api |
| Migrate | drupal-migration | /docs/drupal-apis/migrate-api |
| Plugin | drupal-plugin-types, drupal-code-patterns | /docs/develop/drupal-apis/plugin-api |
| REST / Serialization | Pointer: core REST resources + serializer service; prefer custom controllers for JSON endpoints (drupal-render-pipeline) | /docs/develop/drupal-apis/restful-web-services-api |
| Decoupled Drupal (consumption) | drupal-decoupled | /docs/develop/decoupled-drupal |
| Render | drupal-render-pipeline | /docs/develop/drupal-apis/render-api |
| Responses | drupal-render-pipeline (CacheableJsonResponse) | /docs/drupal-apis/responses |
| Routing | module-scaffold (Routing template), drupal-code-patterns | /docs/develop/drupal-apis/routing-system |
| Runtime assertions | Pointer: `assert()` is dev-only; never rely on it for validation/access | /docs/develop/drupal-apis/runtime-assertions |
| Services & DI | services-conventions rule, module-scaffold | /docs/develop/drupal-apis/services-and-dependency-injection |
| State | Pointer: internal non-config state (cache-backed, not exported); use config for settings | /docs/develop/drupal-apis/state-api |
| Token | drupal-hooks-events (Token API section) | /docs/develop/drupal-apis/token-api |
| Translation (code text) | translations rule (always loaded): `t()`/`formatPlural`, English sources; stored config/content translations: drupal-multilingual | /docs/develop/drupal-apis/translation-api-code-text |
| Typed Data | drupal-plugin-types (field property definitions); deep use is rare | /docs/develop/drupal-apis/typed-data-api |
| Theming (SDC/Twig/libraries) | drupal-theming | /docs/develop/theming-drupal |
| Update (`hook_update_N`, post-update) | Pointer: procedural in `.install`/`.post_update.php`, must be idempotent and rerunnable | /docs/drupal-apis/update-api |
| Queue / Cron | drupal-code-patterns (core Queue API; advancedqueue `JobType` is a separate API), drupal-hooks-events (Queue workers), drush-commands (cron) | (queue docs via code-patterns) |
| Search API (contrib) | drupal-search-api (project) | https://www.drupal.org/project/search_api |

## Looking an API up (evidence, not memory)

1. **Local core source first.** `grep -rn "<symbol>" $DDEV_DOCROOT/core/lib
   $DDEV_DOCROOT/core/modules | head -20`, then read the interface, manager or
   plugin base around the `file:line`. The installed core version is the only
   version whose behavior is guaranteed here.
2. **api.drupal.org for the contract.** Open `api.drupal.org/api/drupal/11.x`,
   switch the branch selector to the installed major (11.x, or 12.x once this
   project moves) and look the symbol up. Read the signature, `@deprecated`
   (and its replacement), `@see`/`@ingroup` links and the class hierarchy.
   A hit on an older branch (8.9, 9.5) is not evidence for 11.x.
3. **classic.drupal.org for the concept.** The API reference is generated
   from docblocks; the docs guide explains the intended workflow. Read both:
   the guide's example can be old even when the function still exists.
4. **Real usage.** Grep core tests (`*/tests/`) for the intended pattern,
   then contrib when you need more examples (requires a drupal.org GitLab
   token in the environment; skip and say so when absent):

   ```bash
   curl -sS --header "PRIVATE-TOKEN: $DRUPALORG_GITLAB_TOKEN" \
     "https://git.drupalcode.org/api/v4/groups/2/search?scope=blobs&search=<term>%20-path:web/*%20-path:core/*%20-path:docroot&per_page=100&page=1"
   ```

   Usage in contrib shows a pattern exists, never that it is correct.
5. **Prove it runs.** Existence: `ssh web 'drush php:eval "var_dump(method_exists(\"Drupal::service\", \"get\"));"'`
   or `\Drupal::hasService($id)`. Behavior: a kernel test or a throwaway
   `drush php:script -` probe.
6. **Cite the source.** For any non-obvious API, name the file:line or the
   api.drupal.org URL in the summary so the next reader can re-check.

## How to use this map

1. Find the API row; load the pointed skill before writing code.
2. "Pointer only" rows have no dedicated skill: fetch the official doc page
   (and follow its depth links), verify classes/methods in local core source
   (`www/core`), then implement to project standards (strict types, DI,
   cache metadata, translations).
3. If a pointer-only API becomes recurring project work, promote it: create
   a dedicated skill from the fetched depth material, adapted examples only.
