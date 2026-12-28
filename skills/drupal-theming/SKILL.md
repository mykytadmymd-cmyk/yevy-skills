---
name: drupal-theming
description: >-
  Drupal 11/12 theming: theme .info.yml (regions, libraries, base theme),
  Single-Directory Components (component.yml schema/props/slots,
  libraryOverrides, replaces), Twig template naming and suggestions,
  preprocess patterns and attributes, template debugging. Use when creating
  or overriding templates/components, defining regions, attaching theme
  assets, or debugging which template renders what. For module asset
  libraries see module-scaffold; for JS behaviors see drupal-javascript.
  Examples:
  - user: "Create a reusable card component" -> SDC structure + component.yml
  - user: "Which template renders this node teaser?" -> naming suggestions + twig debug
  - user: "Add a header region to the theme" -> info.yml regions
  Never use for module structure/scaffolding (see module-scaffold).
---

# Drupal theming (11/12)

Target: **Drupal 11 now, Drupal 12 next.** Write new theming to current
APIs: SDC-first components, attributes (not annotations) in PHP, Twig
templates (`.html.twig`, components use `.twig`). Pre-11 patterns
(PHPTemplate, `theme()`/`drupal_render()` calls in preprocess, plugin
annotations, jQuery defaults) are legacy — migrate away, don't copy them.

## Theme .info.yml essentials

```yaml
name: 'My Theme'
type: theme
description: 'Site theme.'
core_version_requirement: ^11 || ^12
base theme: false
libraries:
  - mytheme/global
regions:
  header: Header
  content: Content
  footer: Footer
```

- Required: `name`, `type: theme`, `core_version_requirement`; `base theme`
  required in practice (use `false` for a standalone theme — change requires
  reinstall to re-register). `content` region is mandatory.
- `libraries:` attaches assets on every page (use sparingly — perf cost);
  prefer attaching libraries where markup renders (see module-scaffold
  "Asset libraries").
- `libraries-override:` (set asset `false` to drop, replace paths) and
  `libraries-extend:` (add assets whenever a library attaches) are the
  supported override mechanisms — `stylesheets-remove` is deprecated, don't use it.
- `logo:` path (default `logo.svg` at theme root), `screenshot:`,
  `features:` (logo/favicon toggles), `regions_hidden:`.
- YAML: spaces only, 2-space indent, space after colons.
- Sub-themes inherit templates/libraries; regions can be hidden with
  `regions_hidden`. Prefer no base theme + own SDCs/templates; use a base
  theme (e.g. stable9) only when deliberately inheriting core markup to
  freeze it against core updates.

## Single-Directory Components (SDC)

Reusable markup lives in `components/` (subdirectories allowed, e.g.
`components/misc/card/`). A component **must** contain:

```
components/<category>/<name>/
  <name>.component.yml   # definition: name, group, props schema, slots, libraryOverrides
  <name>.twig            # .twig, not .html.twig
  <name>.css             # optional; auto-loaded with the component library
  <name>.js              # optional; auto-loaded likewise
```

- SDC auto-generates a library (`core/components.{theme}--{name}`) from
  same-named css/js — shallow merge, so declaring a key (e.g. `css:`/`js:`)
  means you own that key completely (it replaces the auto-attached
  `<machine>.css`/`<machine>.js`). Project rule: use the Drupal library
  system, never `@import` CSS in other CSS files. Vendor CSS: define a
  named library in the theme-root `.libraries.yml` (node_modules path,
  relative to theme root) and add it to `libraryOverrides.dependencies`
  (e.g. `mytheme/swiper`); attach to the component only, never globally.
  Vendor JS: import in `*.src.js` and register in `bundledComponentScripts`
  in `build.mjs` so it bundles into the auto-attached `<machine>.js`.
  `libraryOverrides` carries `dependencies` only — do not list `js:`/`css:`
  files.
- **Props schema**: JSON Schema under `props:` (types: string, number,
  integer, boolean, null, object, array). Mandatory for module components,
  recommended for themes; `enforce_prop_schemas: true` in the theme
  info.yml makes it required. No-props components still declare
  `props: {type: object, additionalProperties: false, properties: {}}`.
  Validation needs `justinrainbow/json-schema` (via `drupal/core-dev`) and
  `zend.assertions=1` locally.
- **Slots** are named markup blocks (`{% block body %}` in Twig); props are
  typed data. Pass data between components as include `with {…} only`.
- **Composition**: `{% include %}` when the child takes only props;
  `{% embed %}` when you fill its slots (the embed body overrides the child's
  blocks). Never copy a child's markup instead of composing it.
- **Attributes on the root**: always print the `attributes` object on the
  component's root element (`<article{{ attributes.addClass('card') }}>`).
  Without it, parent-added classes, ids and accessibility attributes are
  dropped silently.
- **Props carry data, not markup**: never pass raw HTML through a prop (it
  bypasses escaping and cache metadata) - use a slot.
- **No business logic in the template**: slots render what they are given.
  Entity loading, access checks and computed values belong in preprocess or
  the render-array builder.
- **Preprocess does not run for SDC**: there is no preprocess variable layer
  for components; everything arrives through props, slots and
  `libraryOverrides`. Design the schema around that.
- **Overrides**: only themes can replace another extension's component via
  `replaces: 'other_theme:my-component'`, and both sides need matching
  schemas. Modules cannot override.
- Consume with `{% include 'mytheme:my-component' with {} only %}` —
  including only when a feature is enabled attaches its library with the
  include; never depend on another component's library unconditionally
  (see project `AGENTS.md` SDC/ownership rules).
- **Component CSS variables**: in `*.pcss.css`, variables go at the very
  top of the file in a `:root { … }` block with component-prefixed names
  (e.g. `--region-header-*`); never define variables inside selector
  blocks. Site-wide design tokens belong in
  `src/css/base/variables.css`; the token layers, OKLCH palettes and
  DESIGN.md workflow are in the `frontend-design` skill's design-tokens
  reference.

Adapted example (schema + override):

```yaml
# components/misc/card/card.component.yml
$schema: https://git.drupalcode.org/project/drupal/-/raw/HEAD/core/assets/schemas/v1/metadata.schema.json
name: Card
group: Misc
status: stable
props:
  type: object
  required: [title]
  properties:
    title:
      type: string
      title: Title
    variant:
      type: string
      enum: [default, compact]
      default: default
slots:
  media:
    title: Media
  body:
    title: Body
libraryOverrides:
  dependencies:
    - core/drupal
    - core/once
```

## Template naming & suggestions

Drupal picks the most specific existing suggestion; underscores become
hyphens; numeric path segments don't propagate. Rebuild cache after adding
templates. Enable Twig debugging locally to see the suggestion list and the
file actually used.

| Hook | Base | Customization (most → least specific) |
|---|---|---|
| html | `html.html.twig` | `html--<internal-path>`, `html--node--<id>` |
| page | `page.html.twig` | `page--front`, `page--<path segments…>`, `page--node--edit` |
| region | `region.html.twig` | `region--<region>` |
| block | `block.html.twig` | `block--<module>--<delta>`, `block--<module>` |
| node | `node.html.twig` | `node--<id>--<view-mode>`, `node--<type>--<view-mode>`, `node--<view-mode>` |
| field | `field.html.twig` | `field--<entity>--<field>--<bundle>`, `field--<field>`, `field--<field-type>` |
| views | `views-view.html.twig` + style/row templates | `views-view--<view>--<display>`, `views-view--<view>`; fields: `views-view-field--<view>--<display>--<field>` |
| media | `media.html.twig` | `media--<type>--<view-mode>`, `media--<view-mode>` |

Add custom suggestions with `hook_theme_suggestions_HOOK_alter()` /
`{theme}_theme_suggestions_alter()` in `.theme`. Component templates are
NOT template suggestions — SDCs are included by namespace, not overridden
by filename (except via `replaces`, above).

Three traps this project hit:

- **Not every entity type implements `hook_theme_suggestions_<entity>()`.**
  Core has it for node; user has none, so `user--full.html.twig` is never
  suggested however standard the filename looks. Check core first, then add
  `{theme}_theme_suggestions_user_alter()` appending `user__<view_mode>`
  from `$variables['elements']['#view_mode']`.
- **`page--404` is not guaranteed.** Core appends `page__404` only when the
  `exception` request attribute is present; on prefixed-language 404
  subrequests (`/en/...`, `/de/...`) and parameter-conversion URLs
  (`/node/99999`) it can be absent. Append `page__404`/`page__403` in
  `_theme_suggestions_page_alter()` from `routeMatch()->getRouteName()`
  (`system.404`/`system.403`), and test every language prefix plus direct
  `/system/404` and `/node/99999` with the correct HTTP status.
- **Theme negotiation alone does not keep the admin login shell out of the
  front theme.** gin_login acts in four independent places (page suggestions,
  page attachments, AJAX library dependencies via `library_info_alter`, and
  form alters); counter all four, gated on route + admin-theme permission.

### Views templates & table attributes

Suggestion ladders (most specific first): wrapper
`views-view--<view>--<display>` → `views-view--<display-type>` →
`views-view--<view>` → `views-view.html.twig`; style templates insert the
style name (`views-view-table--<view>--<display>` → `views-view-table--<view>`
→ `views-view-table.html.twig`, likewise `views-view-unformatted--…`);
fields: `views-view-field--<view>--<display>--<field>` →
`views-view-field--<field>` → `views-view-field.html.twig`.

Attribute classes: the wrapper template receives core classes from
preprocess (`view`, `view-<css_name>`, `view-id-<id>`,
`view-display-id-<display>`, plus user `css_class`) on its `attributes`
object — keep them and add your own with `attributes.addClass(...)`.
Table templates carry `cols-<n>`, `responsive-enabled`, `sticky-header`
(plus `js-view-dom-id-<id>`); add semantic base classes in the template
(`views-table`, header/body/row classes) and per-view targeting via a
`hook_preprocess_views_view_table()` that adds
`views-table--<view-id>` / `views-table--<view-id>-<display-id>` classes —
prefer that over duplicating the whole table template per view. Create a
per-view suggestion *file* only when the markup truly differs.

## Preprocess & Twig patterns

- **Return render arrays, never rendered strings**: in preprocess set
  `$variables['table'] = ['#theme' => 'table', …]` instead of
  `theme('table', …)`; never call `drupal_render()`/`theme()` to build
  strings (kills cacheability and customization). Pass raw data + let Twig
  print it; put `t`/`url` calls in Twig where the value may go unused.
- **Cache metadata rides along**: render arrays carry `#cache`
  (tags/contexts/max-age) — see **drupal-render-pipeline**. Preprocess that
  pre-renders loses bubbling; preprocess that only rearranges keeps it.
- **Attributes objects**: build classes/attrs in preprocess as
  `Attribute` objects (`$variables['attributes']->addClass(...)`,
  `setAttribute(...)`); in Twig use `attributes.addClass([...])`, never
  string-built class attributes. Caveat learned in this project: theme
  preprocess may run *before* core's initial template preprocess sets
  `attributes`/`uri` (image themes) — write to both the template variable
  (object or array form) and the render element (`#attributes`,
  `img_element`) as the hook requires; verify per hook.
- **Cast render-array values before string operations.** `#suffix`,
  `#markup`, `#prefix` can be `MarkupInterface` objects (Commerce builds
  `#suffix` from `Link::createFromRoute()->toString()`), so `is_string()` is
  FALSE in real renders even when a synthetic test with a plain string
  passes. Use `str_contains((string) $value, '…')` and test with a real
  Markup object.
- **Twig discipline** (see **twig-audit** for the full audit): render whole
  fields (`{{ content.field_image }}`), exclude printed parts with
  `|without(...)`; no business logic, no render-array drilling
  (`content.field[0]['#markup']` breaks cache), no `|raw` on user content;
  `|t` on literals only (never on variables); user text via `#plain_text`
  or Twig autoescaping (on by default — keep it on). A field render array
  can be non-empty and still render nothing, so guard wrappers by the
  rendered output (`{% set rendered = content.field_x|render %}{% if
  rendered|trim is not empty %}`) or by the entity field list
  (`entity.field_x is not empty`) — never by `content.field_x is not empty`.
- **Internal links use entity ID/route only, never an alias or hand-written
  path** (templates, config, content alike). Twig:
  `{{ path('entity.node.canonical', { 'node': node.id }) }}`. PHP:
  `$entity->toUrl()` or `Url::fromRoute('entity.node.canonical', ['node' => $nid])`.
  Config/content (webform confirmation URLs, menu/link fields): `/node/NID`.
  Aliases are per-language and per-environment: `/onderdelen` or a translated
  confirmation alias 404s when that language has no alias; route+ID always
  resolves (falls back to `/node/N`). Applies to every content entity
  (products: `entity.commerce_product.canonical`). If the ID is unknown, look
  it up — never guess and never keep the alias.
- **Hooks live in `.theme`** for rendering logic (`hook_preprocess_*`,
  `hook_theme`, suggestions); group them, lowest precedence first, and put
  `theme_suggestions` handling last (project convention).

## Regions & blocks placement

Regions are declared in info.yml (machine name keys, `content` required);
blocks need no code to place once regions exist. Templates render regions
via `page` template variables (`{{ page.header }}`).

## Breakpoints

Define breakpoints in `{theme}.breakpoints.yml` (or reuse module-supplied
ones) so PHP, responsive-image styles and CSS media queries share values —
see **drupal-search-api** neighbors aren't relevant; check existing
project breakpoint definitions before adding new ones.

## Library load-time attributes

Per-asset properties in `*.libraries.yml` (see drupal.org "Adding assets
via librariesyml" — CSS/JS properties tables). Apply deliberately, then
verify the *rendered* tags, because production aggregation can merge or
drop per-file attributes:

- **JS `attributes: { defer: true }`** — for footer behavior scripts
  (Tagify/Slim Select replacements, component JS). Deferred scripts run
  in order before `DOMContentLoaded`, so `Drupal.behaviors` registration
  is safe; classics that must run synchronously (no-FOUC guards) stay
  undeferred. `async` only for truly independent external scripts.
- **CSS `attributes: { fetchpriority: high }`** — only on critical
  above-the-fold stylesheets (base/variables). Verify the attribute
  survives aggregation in rendered HTML; if dropped, it's harmless.
- **`fonts:` section with `preload: true`** — the supported way to
  preload font files (core emits `<link rel="preload" as="font">`);
  there is no CSS-asset `preload` property. Preload only the latin
  normal subsets actually rendered above the fold — see **font-loading**.
- **`minified: true`** — only when the file really is minified (vendor
  `.min.css`/`.min.js`); prefer the `.min` variant over the plain one.
  Wrongly flagging an unminified file just skips aggregation minification.
  (For SDC vendor CSS declared in a theme-root `.libraries.yml` library,
  keep `minified: true` on the node_modules `.min.css` file.)
- **`preprocess: false`** — bypasses aggregation (more requests, exact
  file served); reserve for assets that must not be aggregated (email
  CSS) or already-minified vendor files where long-cache + HTTP/2 wins.
- **`weight`** — ordering only; prefer library `dependencies`.
- **SDC assets**: SDC auto-attaches `<machine>.js`/`<machine>.css` next
  to the component; keep `libraryOverrides` to `dependencies` only (no
  `js:`/`css:` file lists). Vendor JS bundles into `<machine>.js` via
  `*.src.js` import + `bundledComponentScripts` in `build.mjs`. Vendor
  CSS lives in a named theme-root `.libraries.yml` library (node_modules
  path) added to `libraryOverrides.dependencies` — never `@import` in CSS,
  never global.
- **Conditional attach**: load an asset only when its condition holds —
  for non-SDC template paths, gate in preprocess:
  `$variables['#attached']['library'][] = 'mytheme/<library>';` behind the
  bundle/route check, with the library declared `dependencies`-first in
  `*.libraries.yml`. Where an SDC exists, prefer including it (its library
  attaches with the include) over preprocess attaches; never put
  page-specific assets in a global library.

## Global/base CSS, links & cascade

- Prefer a scoped grouped rule in `src/css/base/` over changing bare `a {}`. A bare-anchor change leaks `font-weight`/`color` to every bare link (body/content, footer menu, views sort, label links) and `text-align: center` to block-level anchors (e.g. filter links); class-styled links (`.button`, nav, pager, logo) survive by specificity.
- Prefer **one reusable class** in `src/css/base/` (e.g. `.link--alt`) over restating the same declarations in every component or keying global CSS off component-structure selectors. Add the class at the emitter — Twig markup, a form alter's `#attributes`, or a preprocess (for contrib-generated elements) — so ownership is explicit; then delete the duplicated declarations from the owning components (see the cascade check below).
- Reserve an SDC (single-directory component) for markup, variants, behaviour or assets that travel together. For a single element's style variant (one anchor/input, a few declarations), a shared class is the efficient reusable unit; creating an SDC for it adds Twig/`component.yml`/library/build overhead with nothing else to own. Promote a class to an SDC only when it gains its own markup variants, JS behaviour, or assets.
- Before adding a shared rule, check the owning component's declarations for the same properties: at equal specificity the component rule wins on load order. Fix the conflicting component line to agree — do not blindly raise specificity. Components keep their own hover/focus rules.
- Check before restating: the underline trio (`text-decoration-line`/`-color`/`text-underline-offset`) often already lives on bare `a`; a new scoped rule still states its properties so it is self-contained.
- `text-align: center` on an inline `<a>` is a no-op: center the block/flex container (wrapper or parent list), or make the link block.
- **Native CSS nesting does not build BEM modifiers from `&--name`.** That concatenation is a Sass feature; native nesting passes `&--edit` through literally and esbuild emits an invalid selector that never matches. Write variant rules as explicit top-level selectors (`.user-account--edit .user-account__card { … }`), and verify the computed style, not just the source.
- **Generic component class names collide with third-party widgets.** A slider SDC shipping `.slider { max-width: 100%; display: flex; overflow: hidden }` collapsed Klaro's consent-switch track (also `.slider`) to 0px. Before styling any third-party widget, grep the theme's built CSS for its class names; scope overrides under the widget root and re-assert the geometry the widget expects.
- **Custom `appearance: none` controls must reset the base input styles.** A generic `input { padding: …; width: 100% }` rule plus `box-sizing: border-box` made a 25px checkbox render 36px wide. Set `padding: 0` and explicit width/height in the component, and verify the rendered box in the browser.
- Grid containers stretch `width: auto` children: compact submit buttons need `justify-self: start`, not a narrower width.

## Libraries & SDC traps

- **`libraries-override` applies base theme first, then the active theme, and silently skips keys that do not exist at that point.** In a subtheme, key the override on the *base theme's resolved path* (`/core/themes/stable9/css/core/components/ajax-progress.module.css`), not the original core path. No error is raised when it misses: verify the rendered stylesheet href and computed styles in the browser, never `drush cr` success alone. A replacement file must also carry the rules you removed (container/bar positioning), not only your overrides.
- **Stripping a library's assets through `hook_library_info_alter()` must keep the definition complete.** Unsetting the only `css` key throws `IncompleteLibraryDefinitionException` and breaks the page. Replace it with a dependencies-only stub: `$libraries['login_pane'] = ['dependencies' => []];`.
- **An SDC include needs a render context.** Rendering a component template through a bare `twig->render()` in drush fails with "Render context is empty". Wrap probes in `$renderer->executeInRenderContext(new RenderContext(), fn)` or render via `#theme` + `renderInIsolation()`. When pinning a before/after refactor, capture the baseline with the same method you will use after.
- **Icon packs own their class and size in the SVG file.** Before styling `.icon--<name>`, grep the pack SVG for `class="icon--<name>"` and for `width`/`height` attributes: a missing class or a viewBox-scaled `800px` size is a defect in the SVG, not something the CSS can reliably fix.

## Verification

- Twig debug on locally (`$settings['twig_debug']`): confirm the active
  template/component and suggestion list in page-source comments.
- `drush cr` after adding templates/components/preprocess changes.
- Screenshot/visual check each touched template at desktop + mobile
  widths (see **visual-test**); console must be clean. On mobile also check
  a short viewport (e.g. 390x500) when scrolling is involved: assert which
  element actually scrolls (`overflow` plus `scrollHeight > clientHeight`)
  and that nothing is clipped. When the intended mobile behavior is a
  product decision (what scrolls, what stays visible), ask the user.
- For a styling change, verify computed style per property in the browser against the tokens: probe an element with `var(--token)` and compare `getComputedStyle()` values (weight, color, decoration line/color/offset) to the tokens, not just a screenshot.
- Add a negative control: an element that must NOT change (e.g. header nav link weight/color) still computes its previous values. For centered text links, check geometry: link center vs container content-box center (delta ~0).
- **Admin routes render the admin theme.** `/user/*` and `/admin/*` load Gin/Claro, not the front theme: assert the theme's stylesheet href is present in the head before trusting any computed style from those pages, and verify front CSS on a front-theme page.
- **Clean-room build gate before untracking built files:** delete built CSS/JS + `dist`, run `npm run build`, and compare the regenerated count with `git ls-files` over built paths. A tracked built file with no source (hand-written once) will not regenerate; create its source from the built content first.
- **"Unused" media is guilty until proven dead:** grep the theme, `modules/custom`, `config/sync` and DB references (`file_managed`, node bodies) before deleting an asset. Config-referenced images (metatag `og_image`, admin-theme settings) are invisible to a theme-only grep.
- **Attribute build writes carefully:** check `ps aux | grep build.mjs` before treating extra output as a build bug (a user's `--watch` shares the filesystem), and tell the user to restart their watch after `build.mjs` changes.
- **IIFE bundles have no `import.meta.url`.** esbuild's browser IIFE output replaces it with an invalid base, so code that eagerly builds `new URL('../models/x.onnx', import.meta.url)` throws at evaluation. Either avoid `import.meta` in bundled entries or add a `define` for it in `build.mjs`, and grep every bundled entry for `import.meta` when adding a new one.
- **Image preprocess ordering is per hook, not global.** On D11.3 `responsive_image` initial preprocess runs before the theme preprocess (so `img_element` exists) while `image`/`image_style` run after it (attributes still a plain array, no element key). Implement `preprocess_image`, `preprocess_responsive_image` and `preprocess_image_style`, accept every shape (Attribute object, plain array, `img_element['#attributes']`, nested `image['#attributes']`), normalize derivative URIs back to the original file, and verify each theme path with `renderInIsolation()` containing a marker attribute.
- **Transparency is not legibility.** A logo that reads on light surfaces can vanish on a dark one even with perfect alpha; check luminance against the actual background and serve a light variant when needed. A fixed-height `img` in a flex row is squeezed by `min-width: 0`: give it `flex: none` and size it down instead of letting flex distort the ratio.

## Slim Select and shared term templates

- Slim Select computes absolute coordinates for a panel appended to `<body>`.
  Pointing `contentLocation` at the form breaks the position; `contentPosition:
  'fixed'` fixes offsets caused by a positioned `<body>` (this theme sets
  `body { position: relative }`) and still follows scroll (the library
  repositions on scroll).
- `taxonomy-term.html.twig` renders both term pages and view rows: branch on
  `view_mode` (`full` vs `default`), never on the template file alone.
- The `responsive_image` formatter cannot render another field's items from a
  view alter (`EntityReferenceFormatterBase::getEntitiesToView()` skips items
  without `_loaded`). Build the `responsive_image` theme element directly
  (`#uri`, `#responsive_image_style_id`, `#width`, `#height`, `#attributes`) and
  merge the file and style cache tags.
- Components that accept `heading_level` must actually render it
  (`<{{ heading_level|default('h2') }}>`); otherwise pages silently lose their h1.
- **"Unused" media is guilty until proven dead:** grep the theme, `modules/custom`, `config/sync` and DB references (`file_managed`, node bodies) before deleting an asset. Config-referenced images (metatag og_image, admin-theme settings) are invisible to a theme-only grep.

## Project UI conventions (Wartburg)

- **Sources/build:** edit `*.pcss.css` and `*.src.js` only; run `npm run build` in the theme dir. Component CSS variables go at the very top of `*.pcss.css` in a `:root { ... }` block with component-prefixed names (e.g. `--region-header-*`); site-wide tokens live in `src/css/base/variables.css`.
- **Static media:** logos/banners/carrier/payment (non-field) assets in theme `src/media/`. Reference from Twig as `'/themes/custom/<theme>/src/media/<file>'` (or `directory ~ '/src/media/<file>'` in page templates); from component CSS as `../../../src/media/<file>`. Never scatter PNG/JPG in component dirs.
- **Icons/images:** prefer `{{ icon(...) }}` / real `<img srcset>` over CSS background images (backgrounds lose semantics/alt/responsiveness); reserve backgrounds for decorative textures/gradients only.
- **CSS:** BEM class selectors, scoped to component/variant (`.slider--gallery .slider__viewport ...`) so variants don't leak. Nest <=3 levels; nest `@media` inside the selector. Dynamic values in CSS vars. Reuse/create the reusable slider component.
- **Slider/flicker guard:** flex parents `min-width: 0`; slider `width/max-width: 100%` + `overflow: hidden/clip`; hide extra slides pre-init (`.slider__viewport:not(.swiper-initialized) .swiper-slide + .swiper-slide { display: none; }`); use Swiper `observer`, `observeParents`, `resizeObserver`; call `swiper.update()` after layout settles when needed.
- **Details:** `border-radius: var(--border-radius)` for small elements; `font-variant-numeric: tabular-nums` and right-align numeric columns; clamp teasers with `-webkit-line-clamp: var(--teaser-lines)`. Respect `prefers-reduced-motion` (transitions/animations only inside `@media (prefers-reduced-motion: no-preference)`); subtle eased motion (150–400ms, dropdowns 150–250ms, stagger 20–60ms).
- **Native selects:** enhance with Slim Select (`slim-selects.js`); search only when >25 options; catalogue `sort_by` inside filters excluded (header clone owns it).
