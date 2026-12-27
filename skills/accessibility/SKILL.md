---
name: accessibility
description: >-
  Audit accessibility with axe-core in the browser and fix WCAG violations.
  Use when asked for an a11y scan/audit, a WCAG compliance check, or to review
  a page or component for accessibility problems.
  Examples:
  - user: "run an accessibility scan on the homepage" -> axe runtime audit + report
  - user: "check the product page for WCAG issues" -> axe scan + manual checks
  - user: "are the review cards accessible?" -> targeted component audit
  Includes the Drupal Form API/#states implementation contract.
  Never use for render/cache mechanics (drupal-render-pipeline) or writing
  new markup (semantic-html skill).
---

# Accessibility Audit

Target: WCAG 2.2 AA (2.2 adds focus-not-obscured 2.4.11–13, target size
2.5.8, redundant entry 3.3.7, accessible auth 3.3.8, and removes 4.1.1
Parsing). The criterion-by-criterion AA checklist is
`references/wcag-22-aa.md`; W3C markup validation is
`references/markup-validation.md`. Distilled from
<https://github.com/airowe/claude-a11y-skill/blob/main/skill.md>, adapted to
Drupal + Playwright. Order: axe runtime scan first (ground truth), then
manual checks axe cannot do, then static template review.

## Runtime scan (default)

1. Pick pages: front, catalog/listing, product/detail, cart, checkout —
   plus any page the user names. Auth via `ssh web drush uli` when needed;
   navigate on `$DDEV_HTTP_URL` (HTTP, not HTTPS).
2. Per page: navigate, wait for load, reveal menus/dialogs/content that
   keyboard users would reach, then inject axe-core and run:

   ```js
   await axe.run(document, {
     runOnly: ['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa', 'best-practice'],
   });
   ```

   (If the axe build lacks `wcag22aa`, note it and use the 2.1 tags.)
   Get axe-core into the **workspace** first (the Playwright server runs in another
   container and cannot see your `/tmp`): download/copy `axe.min.js` to
   `.ai/axe.min.js`, then inject that absolute path with `addScriptTag({ path })`.
   A CDN injection only works when the page's browser has network access and the
   file is not already required locally; check `window.axe` is set before running.
3. Collect per violation: rule id, impact, description, affected nodes
   (HTML snippet + selector), help URL.
4. Fix (when asked), then re-scan the same pages to confirm.

Result on this site (2026-12-20, axe 4.14.1): front, catalog, product, contact
and cart report zero violations. Two things axe cannot see: the Swiper
gallery clones slides, so a second `h1` appears in the DOM after JS (keep
the page h1 outside the slider), and the cookie consent dialog owns the
first tab stops on a first visit.

## Manual checks axe misses

- Structure: verify (don't redesign here) one `<h1>` inside `<main>`, no
  skipped heading levels, labelled landmarks — rules in semantic-html skill.
- Tab order logical; visible focus indicator on every interactive element;
  no keyboard traps except properly managed modal dialogs.
- Interactive elements are real `<button>`/`<a>`; custom widgets work with
  keyboard alone (Enter/Space/arrows as appropriate).
- Repeated actions have unique accessible names; icon-only controls are
  labelled (`aria-label` or visually-hidden text).
- Images: meaningful `alt`; decorative `alt=""`; never `alt="image"`,
  filenames, or missing alt.
- Forms: `<label>` elements, `<fieldset>` grouping, `aria-describedby`
  hints/errors, required state beyond placeholder-only cues.
- Motion respects `prefers-reduced-motion`; layout survives 200% zoom and
  text-spacing overrides; touch targets ≥ 24×24px (SC 2.5.8 AA; aim
  44px touch / 40px desktop where density permits).
- Focus quality: style `:focus-visible`, not bare `:focus` (keyboard gets
  the ring, pointer users don't); any custom indicator needs 3:1 contrast
  against adjacent colors (SC 1.4.11), and a focused element must never
  sit fully hidden behind sticky header/footer chrome (SC 2.4.11) — pad
  the scroller (`scroll-padding-top`) by the sticky bar's height.
- Async UI states (loading/empty/error, optimistic updates) get accessible
  names and status announcements, not just visual spinners/text changes.
- HTML validity is a separate axis from axe: run the Nu Html Checker (W3
  validator) on rendered pages and triage per
  `references/markup-validation.md` [and the semantic-html skill] —
  infos (e.g. trailing slashes on void elements) are not violations; fix
  owned-template errors/warnings, don't override core/contrib templates
  to chase infos.

## Codified keyboard test

A manual keyboard pass is not repeatable. When a browser test runner exists
(Playwright), codify it; with the Playwright MCP, run the same assertions
interactively and capture the evidence.

Assertions, in this order:

1. The first Tab stop is the skip link (or a visible equivalent) and it targets
   `<main>`.
2. Tab order follows the visual order; for every stop, the focused element has
   a visible indicator (`:focus-visible` matches and an outline, box-shadow or
   equivalent is computed).
3. No trap: continue tabbing past each widget and the focus leaves it. An
   open modal is the only legitimate trap.
4. Disclosure widgets (menu, accordion, dialog trigger): Enter/Space opens,
   `aria-expanded` flips, Escape closes, focus returns to the trigger.
5. An open dialog moves focus inside, Tab cycles within it, and closing
   restores focus to the opener.
6. Elements hidden or disabled (`[hidden]`, `display:none`, `disabled`,
   `inert`) are never focused.
7. Submit an invalid form: focus moves to the error summary or the first
   invalid field, and the error is announced (live region/`role="alert"`).

```js
// indices: record the focused element after each Tab.
const seen = [];
for (let i = 0; i < 20; i++) {
  await page.keyboard.press('Tab');
  seen.push(await page.evaluate(() => {
    const el = document.activeElement;
    const cs = getComputedStyle(el);
    return {
      tag: el.tagName, id: el.id, text: (el.textContent || '').trim().slice(0, 40),
      focusVisible: el.matches(':focus-visible'),
      outline: cs.outlineStyle !== 'none' && cs.outlineWidth !== '0px',
    };
  }));
}
```

Record the sequence plus a screenshot per state in `.ai/`, and triage: a stop
with `focusVisible: false`, an unexpected element in the order, or a missing
skip link is a finding with the criterion it violates.

## Fix priority & criteria

Fix in impact order: accessible names → keyboard access → focus
management → semantics → forms & errors → announcements → contrast →
media. Cite the criterion number **and** name for every finding
(e.g. "SC 2.4.7 Focus Visible") — never just the principle. An axe pass
count is evidence, not conformance: never claim WCAG AA from automated
scans alone; conformance needs the manual checks above on the real pages.

## Drupal specifics

- Announcements: use `Drupal.announce()` for AJAX/state changes the user
  must hear about — never hand-rolled `aria-live` regions (core owns one
  shared polite region).
- Dialogs/modals: use core dialog patterns (built-in focus trap + return);
  don't hand-roll focus handling.
- Let Form API generate its ARIA associations; use core hiding utilities
  (`visually-hidden`) instead of custom display tricks. Deeper Drupal
  idioms live in the `drupal-accessibility` skill.
- Test layers, cheapest first: axe in the browser (Playwright) → axe-core
  assertions inside PHPUnit/WebDriverTestBase where the project has them →
  keyboard-only pass. Automated first, manual second, always on the real
  DDEV site (`ssh web drush uli` for authenticated pages).

## Drupal implementation rules (what the audit re-checks)

Sources: Drupal AI best-practices `drupal-a11y-fapi` / `drupal-a11y-dom`
(Mike Gifford, Drupal core accessibility maintainer).

- **Let Form API generate ARIA.** Every element gets `#title` and, where
  useful, `#description`; never replace `#title` with `aria-label` and never
  hand-write `aria-describedby`/`aria-required`. Redundant visible label:
  `#title_display => 'invisible'`. Group radios/checkboxes in `fieldset` or
  `details` (a lone `radios` element has no group label).
- **`#access` vs `#states`.** `#access => FALSE` for permission-based hiding
  (removed from output, input ignored). `#states` only for user-driven
  disclosure: it hides in the browser but the value is still rendered,
  submitted and processed. Never mix both on one element.
- **No interactive HTML in `#markup`/`#prefix`/`#suffix`.** Use `#type =>
  'link'`, `#type => 'table'` (+ `#caption`, `scope`), `#theme => 'item_list'`,
  etc., so escaping, translation and cache metadata survive.
- **Images:** `#alt` is required on image render elements; decorative is
  `#alt => ''`, never missing or a filename.
- **Hiding content properly:** `.visually-hidden` (AT only),
  `.visually-hidden.focusable` (skip links), `.hidden`/`[hidden]` (everyone),
  `aria-hidden="true"` (sighted only, never on focusable elements),
  `.js-show`/`.js-hide` with `@media (scripting)`. Never redefine these in
  theme CSS.
- **SVG icons:** adjacent to visible text -> `aria-hidden="true"
  focusable="false"`; icon-only buttons need an `aria-label` or
  `.visually-hidden` text, never `aria-hidden` on the only name.
- **Template ARIA states:** `aria-current` on the active nav item;
  `aria-expanded` on the toggling button (and only if JS actually toggles
  it); `role` never restating native semantics (`role="button"` on a
  `<button>`).
- **AJAX/JS:** use `Drupal.announce()` for state changes users must hear,
  core dialog patterns for modals, `FocusFirstCommand` after AJAX; don't
  hand-roll focus traps or live regions.
- **Target size (SC 2.5.8):** every interactive target is at least
  24x24 CSS px of hit area (padding counts); 44px for touch where density
  allows.

## Static template review (no runtime available)

Grep Twig/templates for: click handlers or `tabindex` on div/span without
keyboard support; `<img>` without `alt`; inputs without `<label>`;
icon-only buttons without an accessible name; heading levels chosen for
visual size; `aria-label` duplicating visible text; `role` overriding
native semantics; placeholder used as label. Patterns per semantic-html
skill.

## Common fixes

| Rule | Fix |
|---|---|
| `region` | Wrap content in landmarks (`<main>`, `<nav>`, `<header>`, `<footer>`) |
| `heading-order` | Correct levels, or styled `<p>` for decorative text |
| `color-contrast` | ≥ 4.5:1 normal text, ≥ 3:1 large text/UI components |
| `image-alt` | Descriptive `alt`; `alt=""` for decorative images |
| `button-name` / `link-name` | Text content, `aria-label`, or `aria-labelledby` |
| `label` | `<label for="id">` or wrapping label |
| `aria-*` (required/valid attrs) | Correct attribute, role, or value |
| `target-size` | ≥ 24×24px targets (spacing exceptions apply) |
| `focus-not-visible` | Restore visible focus; never remove outline without replacement |

## Report format

```
## Accessibility Audit Results
Pages scanned: n · Standard: WCAG 2.2 AA · Tool: axe-core <version> via Playwright
| Page | Violations | Passes | Worst impact |
### Violations by rule
#### [rule-id] — [impact]
Description · Pages · Count · Example element · Fix · WCAG reference
### Summary
Totals by impact + prioritized next steps
```

Report first; fix only when asked. State which pages, tool version, and
rulesets were actually run — never report a scan that did not happen.

## Injection and evidence notes

- Injecting axe-core with `page.addScriptTag({ path })`: the Playwright server
  cannot see the agent container's `/tmp` - copy `axe.min.js` inside the
  workspace first.
- The Slim Select listbox is appended to `<body>`, so axe flags `region`
  (best practice) on pages with an enhanced select. Moving it into a landmark
  breaks its positioning; accept and document the trade-off instead.
