---
name: semantic-html
description: >-
  Write semantic HTML with landmarks, native elements and correct heading
  structure. Use when creating or reviewing Twig templates, components or page
  markup, and when choosing between native elements and ARIA.
  Examples:
  - user: "build the product teaser card markup" -> article + heading + link semantics
  - user: "is this div soup accessible?" -> review against landmark/native-over-ARIA rules
  - user: "which element for the filter bar?" -> search/fieldset grouping decision
  Never use for Drupal Form API/#states/render-cache accessibility idioms
  (drupal-accessibility skill owns those).
---

# Semantic HTML

Write markup that conveys meaning to all users. Native elements first;
ARIA only fills gaps. Distilled from
<https://github.com/schalkneethling/webdev-agent-skills/blob/main/semantic-html/SKILL.md>.

## Principles

- Landmarks first: plan page structure (`header`/`nav`/`main`/`aside`/`footer`)
  before components; a good outline prevents div soup later.
- First rule of ARIA: if a native element provides the semantics/behaviour,
  use it — never patch a generic element with ARIA. High div+ARIA counts on
  simple components signal a wrong foundation.
- Never override native semantics with `role` unless behaviour truly matches
  the new role (no `role="switch"` on a plain checkbox).
- Redundant ARIA is noise: no `role="list"` on `<ul>`, no
  `role="presentation"` on `<img alt="">`, no `aria-label` duplicating
  visible text.
- Visual ≠ semantic hierarchy: heading level from document structure,
  appearance from CSS classes.
- Real content is messy (long words, varying image ratios, translations,
  dynamic lengths): never assume design-comp sizes.

## Document structure

- Skip link as first focusable element → `<main id="main-content" tabindex="-1">`
  (`tabindex="-1"` makes the target focusable without entering tab order).
  Add more skip links for search/sidebar nav when they precede main content
  in tab order.
- Exactly one `<main>` per page; the single `<h1>` lives **inside** `<main>`.
- Landmarks: `header` (page/section), `nav` (labelled; don't put
  "navigation" in the label), `main` (one, contains `<h1>`), `aside`
  (tangential, removable without harming the main story), `footer`,
  `search` (the search form, not results), `article` (self-contained:
  cards, comments, posts — test: makes sense extracted alone),
  `section` (thematic grouping; needs an accessible name via heading or
  `aria-labelledby`, otherwise it is a `<div>`).
- Pull quotes from the same article: `<aside>` + `<p>`, not `<blockquote>`
  (that signals an external quote). `<address>` is for the nearest
  article/body author's contact info, not generic postal addresses.

## Headings and lists

- One `<h1>` per page, never skip levels; the outline must read sensibly.
- Reusable components expose a configurable heading level with a sensible
  default (e.g. `heading_level`, default `h3`); inherits down the chain.
  Text that only *looks* like a heading is a styled `<p>`.
- Lists when count/order matters (nav, results, galleries, steps):
  `ul` unordered, `ol` sequential/ranked (`start`/`reversed` are native),
  `dl` term–description pairs, `menu` toolbar commands.
- CSS-generated separators (`::before`/`::after`) are already excluded from
  the accessibility tree; HTML separators need `aria-hidden="true"`.

## Interactive elements

- Buttons do, links navigate. A link is valid for an action only when the
  URL works without JS (progressive enhancement); otherwise `<button>`.
- Every `<button>` declares its `type`: `type="button"` for JS actions and
  toggles (inside a form the default is `type="submit"`, which submits or
  refreshes the page), `type="submit"` only for real form submission.
- Repeated actions ("Add to cart" ×N): unique accessible name per item —
  `aria-label` with context, visually-hidden text, or
  `aria-describedby` → heading id. Visible label stays short.
- Disabled: native `disabled` on buttons. `aria-disabled` on links does
  **not** prevent activation — remove `href` or use a `<button>`.
- Dropdowns/menus: Popover API (`popovertarget`/`popover`) — the browser
  manages expanded state, keyboard and light-dismiss. ARIA menu patterns
  only for true application menubars. Disclosure (FAQ, expandable nav):
  `<details>`/`<summary>`.
- Never clickable divs/spans. Custom widgets must be fully keyboard
  operable; prefer native elements.

## Forms

- Always a real `<label for="id">` (visually-hidden is fine). Placeholder
  is never a label; `aria-label` only when a label element is impossible.
- Group related controls with `<fieldset>`/`<legend>` (announced before
  each field), not `<section>`/`<h2>`. Wrap the whole search/filter UI in
  one `<search>` or labelled `<form>` — all controls inside.
- Required: `required` attribute **plus** a visible marker whose meaning a
  legend/note explains; marker gets `aria-hidden="true"`.
- Hints and errors via `aria-describedby` (comma-separated ids allowed).
  Errors: `aria-invalid="true"` + describedby text that states the problem
  and the fix; dynamic errors in an `aria-live` region.

## Tables

- Only for two-dimensional data (typed columns, header associations).
  Key-value pairs → `<dl>`; one-dimensional lists → `<ul>`; layout → never.
- Always: `<caption>`, `<thead>`/`<tbody>`/`<tfoot>`, `<th scope>`.
- Responsive, in order: hide non-essential columns → horizontal scroll →
  duplicated card layout (last resort, keep semantics in both versions).

## Drupal notes

- Field/render output is already semantic: don't wrap it in extra
  divs/headings or demote native semantics; style via classes.
- Region components **are** landmarks (header/nav/footer/aside): label
  multiple `<nav>`s distinctly.
- SDC templates: heading level as a variable with default, never hardcode
  `h1`/`h2` in reusable components.
- Decorative SVGs: `aria-hidden="true"`; icon-only controls get an
  accessible name (see accessibility skill).
- Twig: autoescape stays on (escaping rules: security skill); use the
  attributes object (`attributes.addClass(...)`), not hand-built class
  strings, and render full fields (`content|without(...)`) instead of
  drilling into render arrays.
- Dynamic updates (AJAX, filters, cart): announce via `Drupal.announce()`,
  modals via core dialog patterns — implementation/audit detail in the
  drupal-javascript and accessibility skills, not hand-rolled regions.

## Logo & icon bands

- Semantics: a logo/badge band is a list (`<ul>`/`<li>`); decorative SVGs
  get `aria-hidden="true"` plus a visually-hidden name, or `role="img"` +
  `aria-label` for raster/CSS-background marks.
- Size by height, never by width: fixed height, `width: auto`, so mixed
  aspect ratios align on one row. Keep logos at least **40px tall**
  (`2.5rem`) — below that they read as decoration and fail recognition.
  Never stretch: SVG keeps its viewBox, raster logos use
  `object-fit: contain` (+ 2x `srcset`).
- Layout: grid/flex with gap tokens and `min-width: 0`. Reduce the
  **column count per breakpoint** instead of shrinking cells below the
  40px logo minimum — step all the way down (e.g. a payment band
  5 → 3 → 2 → 1 columns; listing/catalog grids 3 → 2 → 1 tracks at theme
  breakpoints), wrapping to extra rows at the same logo height.
- Surface: mixed-color marks need one consistent contrasting background;
  monochrome sets should be recolored uniformly.

## Nu Html Checker (W3 validator) triage

Run the checker against the rendered page, then group messages by root
cause before touching templates — one template fix usually clears many
messages. Count errors and warnings separately from infos first: a
large total can be infos only (e.g. 120 trailing-slash infos, 0 errors).
Recurring Drupal patterns and their fixes:

- **Redundant-role warnings** (`banner`/`main`/`contentinfo`/`navigation`
  on the native element): delete the attribute. Page templates copied
  from stable9 carry them; menu blocks get `role="navigation"` from
  core's `block--system-menu-block.html.twig` — override that one
  template (copy minus the role) rather than preprocess, since the role
  is hardcoded markup there, not in the attributes object.
- **`div` inside `h2`**: a rendered field (`<div class="field …">`, plus
  its item wrappers) wrapped in a heading. Don't unwrap the field
  globally and don't drill into render arrays — expose the plain string
  from preprocess (`$entity->get('field_title')->value`) and print it
  inside the heading; render the rest with `content|without(...)`.
- **Duplicate id + `div` inside `span` on legal checkboxes**: passing
  `description.attributes` (which owns the `…--description` id) to a
  wrapper span while `description.content` already renders a `<div>`
  with that same id. Unwrap the rendered description in preprocess
  (strip the single outer `<div>`, keep inner markup/links), keep the
  id on the span that `aria-describedby` targets.
- **`autocomplete` on hidden inputs**: core adds `autocomplete="off"`
  to `form_build_id`. Remove it in `preprocess_input` when
  `#type === 'hidden'` (`$variables['attributes']->removeAttribute(...)`).
- **Inline SVG errors**: Inkscape/Illustrator exports carry
  `<metadata>` RDF (`rdf:`/`cc:`/`dc:` elements) and
  `inkscape:`/`sodipodi:` attributes — strip those plus the
  `xmlns:inkscape/sodipodi` declarations; geometry/fills/viewBox stay
  byte-identical (assert path `d` values before/after). Watch internal
  ids: `id="Layer_1"` roots and `id="clip"` clipPaths collide as soon
  as two icons render on one page. Remove unused root ids; remove a
  clipPath only when its rect geometry exactly matches the rect that
  references it (then the clip is a no-op).
- **Trailing-slash infos** (`<meta … />`, `<source … />`, `<img … />`):
  split by severity and origin before touching anything — count
  `li.error` / `li.warning` / `li.info` in the saved report first. The
  slash is valid HTML5 and ignored; its only hazard is an *unquoted*
  attribute value, which Drupal's attributes object never emits. Fix
  only occurrences in owned templates (custom theme/custom modules:
  drop the slash — `<img{{ attributes }}>`, favicon `<link …>`s,
  checkbox/radio input overrides). Leave core/contrib occurrences
  (`responsive-image.html.twig` `<source>`, head `<meta>`/`<link>` from
  core/Metatag, core text inputs): overriding upstream templates to
  silence infos trades permanent maintenance divergence for zero
  validity gain. Never strip self-closing slashes inside inline
  SVG/MathML (`<path … />`) — in foreign content the slash is meaningful.

After fixes, re-check the rendered dev page (grep the HTML for each
error class) and clear cache after icon-pack changes; the production
checker re-run needs a deploy. Measure rendered instances, not
template occurrences — one template can render many times per page:
fetch the dev page HTML before/after and count self-closing tags per
element (`grep -oE '<img\b[^>]*\/>'`), confirming total element counts
are unchanged. Compare like-for-like on one surface; absolute counts
differ between dev and prod (different enabled modules).

## Review checklist

Pass: skip link first · landmarks correct, one `<main>` with `<h1>` inside ·
no skipped heading levels · native buttons/links · unique names on repeated
actions · labelled/grouped forms with describedby hints/errors · captioned
tables with scoped headers · ARIA sparse and correct.

Fail: no skip link before nav · div soup + ARIA patches · redundant roles ·
`aria-label` duplicating visible text · menu pattern for a simple dropdown ·
placeholder-as-label · heading by visual size · click handlers on generic
elements · `aria-disabled` links still activatable · filter controls outside
`<search>`/`<form>` · settings sections as `<section>`+`<h2>` instead of
fieldset/legend · table-for-layout.
