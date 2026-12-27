---
name: drupal-search-api
description: >-
  Configure and debug Drupal Search API indexes: field types, boosting,
  processors, facets data types and reindexing. Use for search indexes,
  ranking problems, stale/missing results, or facet field setup.
  Examples:
  - user: "search results are stale after editing products" -> tracker/cron/reindex check
  - user: "featured products should rank first" -> boost processor / field boost
  - user: "facets can't filter on this field" -> field type mismatch (string/integer/boolean)
  Never use for general module code (drupal-code-patterns) or faceting UI
  beyond field-type requirements.
---

# Drupal Search API (tiny)

Distilled from
<https://github.com/grasmash/drupal-claude-skills/tree/main/skills/drupal-search-api>.
Commands run via `ssh web` in this environment.

## Field types are load-bearing

Declare index field types deliberately — processors, facets and boosters
assume them:

- **Boolean flags** (featured, promoted): `type: boolean`, never integer —
  boolean boost processors expect real booleans.
- **Counters** (bookmark/favorite counts): `type: integer`
  (`flag_search_api` keeps them indexed/updated).
- **Facet fields**: `string`, `integer` or `boolean` only — text fields
  are not facetable values.
- **Searchable text**: `text` fields; keep fulltext fields out of facets.

Wrong type = silent misbehaviour (boosts not firing, facets empty), not an
error. Check the index's `field_settings` before debugging ranking.

## Backend choice

Database backend for small catalogs; Solr/Elasticsearch when corpus or
query load outgrows it. Decide once per index — switching backend means
reindex and field-type revalidation.

## Boosting

- Per-field `boost` in index config for simpleweighting.
- Custom processors for boolean/engagement boosting: implement a
  `preprocess_index` processor, read the item's current boost first and
  multiply (`$item->setBoost($item->getBoost() * 2.0)`) so boosts compose
  instead of overwriting each other. Typical factors: featured ×2,
  engagement counts with small linear factors (e.g. 0.01–0.1/bookmark).
- One boost strategy per signal; boolean-flag boosts built on integer
  fields misfire — see field types above. Number-field boosts live under
  `processor_settings.number_field_boost.boosts.<field>` with a
  `boost_factor` and an `aggregation` (`max`/`sum`): `boost += value ×
  factor`, so 138 bookmarks at 0.01 is +1.38.

## Changing index config safely

`drush config:set` on nested index config can fail or produce side
effects. Prefer editing active config directly, then export:

```bash
ssh web drush php:eval "\Drupal::configFactory()->getEditable('search_api.index.my_index')->set('field_settings.field_featured.type', 'boolean')->save();"
ssh web drush cex -y   # review the diff before committing
```

On multilingual sites, edit raw config data (not entity saves from CLI
scripts) so language overrides are not baked into base config.

After exporting or importing index config between environments, re-check
the field types: a Solr backend's field types drift from the Drupal index
definition and silently change boost and facet behaviour. Clear and
reindex after any mapping change.

## Reindexing and staleness

- Items track via the index's tracker; indexing runs on cron. Stale or
  missing results usually mean: tracker not enabled, cron not running, or
  the entity never entered the index (datasource/field mapping wrong).
- Manual catch-up: `ssh web drush search-api:index <index_id>`
  (clear + reindex when field/type mappings changed:
  `ssh web drush search-api:clear` then index).
- Verify: run the actual search page/query and check result ordering;
  for ranking bugs inspect the rendered score/debug output rather than
  guessing at boost values.

## Facets prerequisites

Facet field must be indexed with a facetable type, the index must be
fully built, and the facet source must point at that field. Empty facet
values almost always trace back to field type or missing index data —
fix the index first, style the facet block second.

Pretty paths and BEF link selection (both verified here):

- **`facets_pretty_paths` needs a view page route.** It rewrites routes
  through `RouteSubscriber` for views in `Views::getApplicableViews('uses_route')`.
  A catalogue that is a views BLOCK on a node page has no page display and
  the facet source's `getPath()` is NULL, so `/parts/category/brakes` 404s
  while `/parts?category=4` works. Check for a page display before planning
  pretty paths; a block-only view stays query-string only.
- **BEF links read `#value`, not `#options` keys.** Re-keying exposed filter
  `#options` from term IDs to slugs breaks the active state and drops hidden
  inputs. Keep IDs internally: rewrite only URL-facing data (`data-url`,
  `data-bef-value`, hidden inputs) in `hook_preprocess_bef_links()`, and map
  slugs back to IDs in `hook_views_pre_build()` via
  `getExposedInput()`/`setExposedInput()`.

## Path-based facet state on a node-embedded view

`facets_pretty_paths` only rewrites routes for views PAGE displays
(`RouteSubscriber` over `Views::getApplicableViews('uses_route')`); a catalog that
is a BLOCK on a node page has `getPath() = NULL` and must stay query-string only.
To give such a view path-based state without pretty paths:

- An inbound path processor (priority below the language processor's 300, e.g.
  250) matches `/(category|categorie|kategorie)/<slug>`, maps the slug, sets the
  filter on `$request->query` and returns the node path. Set
  `$request->attributes->set('_disable_route_normalizer', TRUE)` or the redirect
  module 301s the request back to the node's canonical path.
- Rewrite the AJAX URL: views sets the query-string URL through
  `Drupal.AjaxCommands.prototype.setBrowserUrl`; override that command and map
  term IDs to slugs from `drupalSettings`.
- Exposed filters submit their hidden input with EVERY AJAX filter: strip the
  `All`/empty value (or disable the input in the behavior) or `?category=All`
  reappears after sorting or a condition click.
- With `exposed_block: true` the exposed form is a separate block, so embedded
  view instances (e.g. inside a term page) render no filters at all.
- A views page display whose path is set to `''` claims the `<front>` route
  (`/{arg_0}`): delete the display instead of emptying the path.

## Taxonomy facet field checklist

When a facet is backed by a taxonomy term reference on a Search API index:

- Index the field as the reference property (`field_condition`, type integer,
  `property_path: field_condition`), not `field_condition:target_id`; remove it
  from text processors.
- Facet processors: `list_item`, `translate_entity` with
  `skip_access_check: true`, `term_weight_widget_order` (ASC) and, for
  hierarchical vocabularies, the hierarchy processor. Query operator `=`,
  `hide_non_narrowing_result_processor` when empty values should disappear.
- Reindex after any field type change and verify a rendered facet value plus
  its term id in the URL.
