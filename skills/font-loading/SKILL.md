---
name: font-loading
description: >-
  Self-hosted webfont loading in Drupal themes: @fontsource-variable packages
  via npm, woff2-only subsets, `fonts:` preload entries in libraries.yml,
  `font-display` strategy (swap/fallback/optional), and metric-matched
  local fallback faces (size-adjust/ascent/descent/line-gap overrides) to
  cut swap layout shift. Use when adding or changing fonts, fixing FOIT/
  FOUT/CLS from font swap, auditing font load times, or deciding what to
  preload. For general library attributes (defer/fetchpriority/minified)
  see drupal-theming; for module asset libraries see module-scaffold.
  Examples:
  - user: "add Oswald/Work Sans webfonts to the theme" -> fontsource setup + preload + fallback faces
  - user: "text shifts when the font loads (CLS)" -> measure metrics, add size-adjust fallback
  - user: "fonts load too late / invisible text" -> preload latin woff2 + font-display decision
  Never use for library defer/fetchpriority audits (see drupal-theming) or
  for choosing typefaces/design (see frontend-design).
---

# Font loading (self-hosted, Drupal theme)

## Environment
All build/drush commands run via `ssh web`. Theme asset builds:
`ssh web "cd $DDEV_DOCROOT/themes/custom/wartburg && npm run build"`.

## The setup that works (this site, replicate it)

1. **Self-host variable fonts via npm, woff2 only.**
   `ddev npm i @fontsource-variable/<family>` in the theme dir. One variable
   file per subset; browsers download only the `unicode-range` subset the
   page actually uses — keep the vendor `@font-face` blocks (do not subset
   further by hand, do not serve woff/ttf fallbacks).
2. **Register the global fonts CSS in the theme-root `.libraries.yml`**
   (global node CSS goes through named libraries, never `@import` in CSS).
   SDC vendor CSS uses the same library system: define a named
   `.libraries.yml` library and depend on it from the component (per
   drupal-theming). Put fonts in `global-styling` `css.base` before
   `variables.css`.
3. **Preload only the latin normal woff2** actually rendered above the fold,
   via the library `fonts:` section (core's attachment processor emits
   `<link rel="preload" as="font" crossorigin>`):
   ```yaml
   global-styling:
     css:
       base:
         node_modules/@fontsource-variable/oswald/index.css: {}
         dist/css/base/fonts.css: { minified: false }
         dist/css/base/variables.css: { minified: false }
     fonts:
       node_modules/@fontsource-variable/oswald/files/oswald-latin-wght-normal.woff2:
         preload: true
   ```
   Never preload italics or non-latin subsets speculatively — preload
   contention delays other critical resources (web.dev).
4. **`font-display: swap` is the default decision** (Fontsource ships it):
   text shows immediately in fallback, swaps when the font lands. Use
   `optional` only for decorative/non-critical fonts (may never appear on
   first view); `block` only when the exact typeface is required to use the
   page. Changing display means copying vendor `@font-face` — maintenance
   cost on every fontsource update; don't do it for marginal gains.
5. **Metric-matched fallback faces** in `src/css/base/fonts.css` (registered
   first in `global-styling`), and insert them in the stacks in
   `variables.css` before the generic family:
   ```css
   @font-face {
     font-family: 'Oswald Fallback';
     src: local('Arial'), local('Helvetica Neue'), local('Helvetica');
     font-display: swap;
     font-weight: 200 700;
     size-adjust: 113.08%;
     ascent-override: 105.5%;
     descent-override: 25.56%;
     line-gap-override: 0%;
   }
   ```
   `--font-title: 'Oswald Variable', 'Oswald Fallback', Arial, sans-serif;`

## Measuring fallback metrics (never guess)

Read OS/2 + hhea from each latin woff2 with fontTools (`TTFont`:
`unitsPerEm`, `sTypoAscender`, `sTypoDescender`, `sTypoLineGap`,
`sCapHeight`; hhea values are the fallback when typo metrics are 0).
Arial constants: upem 2048, ascender 1854, descender -434, lineGap 67,
capHeight 1467, xHeight 1062.

```
size-adjust        = (primaryCap/primaryUPM) / (arialCap/arialUPM)
ascent-override    = (primaryAscent/primaryUPM) / size-adjust-ratio
descent-override   = (|primaryDescent|/primaryUPM) / size-adjust-ratio
line-gap-override  = (primaryLineGap/primaryUPM) / size-adjust-ratio
```

Worked values (recompute when the fontsource packages change):
Oswald (UPM 1000, asc 1193, desc -289, cap 810):
size-adjust 113.08%, ascent 105.50%, descent 25.56%, line-gap 0%.
Work Sans (UPM 1000, asc 930, desc -243, cap 660):
size-adjust 92.14%, ascent 100.93%, descent 26.37%, line-gap 0%.

If fontTools cannot be obtained: browser-canvas width ratio for
`size-adjust` only (measure the same string at 100px in primary vs Arial),
skip ascent/descent overrides, and say so — never invent constants.

## Discovery: preload beats inline

Fonts in external CSS are late-discovered (after CSS download+parse).
`<link rel="preload" as="font">` (the `fonts:` section) starts the download
immediately. Inlining `@font-face` declarations in `<head>` helps only
marginally (render-blocking CSS still gates the download) and duplicates
vendor CSS; inlining font *files* as base64 is never acceptable (payload +
scanner delay). Skip `preconnect` — fonts are self-hosted, same origin.

## Pitfalls

- Subsetting is already done by Fontsource `unicode-range`; the browser
  downloads only used subsets. Extra manual subsetting gains little.
- `font-weight` on the fallback face: declare the primary's variable range
  (e.g. `200 700`) so bold text uses the matched fallback, not a synthetic
  mismatch.
- Local-only fallback faces report `error`/`unloaded` in `document.fonts`
  on machines without Arial/Helvetica (e.g. Linux containers) — harmless:
  the stack then continues to the generic family.
- Aggregation (prod) merges CSS files; per-file `attributes` like
  `fetchpriority` may not survive aggregation. Verify rendered tags, don't
  assume. `fonts:` preloads are emitted independently of aggregation.
- Cache headers for woff2 are the web server's job (long-lived fingerprint
  via `?tpzkan` query is core's versioning); don't add cacheControl hacks.

## Verification

- `ssh web drush cr` after library/stack changes; theme build after CSS edits.
- `curl -s <url> | grep -o 'rel="preload"[^>]*\.woff2'` shows both latin preloads.
- Browser: `document.fonts` shows primary faces `loaded`; computed
  `font-family` on headings/body includes the fallback face name.
- Console clean; screenshot during throttled load shows fallback text
  (never invisible) with no visible jump on swap.
- CLS on localhost is indicative only (fonts arrive too fast) — state
  that instead of claiming a measured CLS win.

## References

DebugBear (font-display/FOIT/FCP): debugbear.com/blog/ensure-text-remains-visible-during-webfont-load
Chrome (font-display timelines): developer.chrome.com/blog/font-display
web.dev (preload, self-host, subset, display values): web.dev/learn/performance/optimize-web-fonts
CSS-Tricks (font-loading strategies incl. metric overrides): css-tricks.com/the-best-font-loading-strategies-and-how-to-execute-them
MDN (@font-face reference): developer.mozilla.org/en-US/docs/Web/CSS/Reference/At-rules/@font-face
