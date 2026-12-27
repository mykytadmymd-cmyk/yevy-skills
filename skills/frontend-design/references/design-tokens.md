# Design tokens

A token system is the vocabulary the whole UI speaks. Every component
references tokens; no component hardcodes a hex, a px gap or a shadow.

## The three layers

| Layer | What it holds | Example |
|---|---|---|
| Primitive | Raw values, no meaning | `--blue-600`, `--space-4`, `--radius-2` |
| Semantic | Meaning mapped to a primitive | `--color-surface`, `--color-text-muted`, `--color-accent`, `--color-danger`, `--space-section` |
| Component | A component's decision, referencing semantic | `--button-bg`, `--card-padding`, `--header-height` |

Rules: components use component tokens, component tokens use semantic
tokens, semantic tokens use primitives. Skipping a layer is how a rebrand
becomes a rewrite.

## Naming

```
--color-{role}-{variant}      --color-surface, --color-text-muted, --color-accent-hover
--space-{scale|role}         --space-4, --space-section
--font-{role}-{property}      --font-body-size, --font-display-family
--radius-{scale}             --radius-sm
--shadow-{elevation}         --shadow-card
--duration-{speed}           --duration-fast
--ease-{shape}               --ease-out
```

Role names describe intent, not appearance (`--color-danger`, not
`--color-red`): the same token survives a palette change.

## Color with OKLCH

OKLCH is `oklch(L C H)` - perceptual lightness, chroma, hue:

- Build a ramp with a fixed lightness step and a hue you keep; clamp chroma per
  hue (some hues leave the sRGB gamut earlier) and verify each value renders.
- Dark and light themes are two sets of semantic values, not an inversion:
  keep the hue, raise lightness for surfaces in dark mode, lower the chroma of
  large surfaces, and re-check every text pair.
- OKLCH lightness is NOT WCAG contrast: contrast is computed from relative
  luminance. Always check the actual ratio for text pairs (4.5:1 normal,
  3:1 large/UI) in both themes.
- Provide a fallback for very old browsers only if the project supports them
  (`@supports`), otherwise OKLCH is fine in modern browsers.

## Type ramp

- Few sizes with clear jobs: display, h1-h3, body, small, caption. A ratio
  around 1.125-1.25 keeps steps visible.
- Fluid sizing with `clamp(min, preferred, max)` instead of breakpoint jumps.
- Line-height falls as size rises: ~1.1-1.2 for display, ~1.5-1.6 for body.
- One family, or two with clearly distinct roles (display vs text).
- Measure: 60-75 characters for body text, wider only for serif at larger
  sizes.

## Spacing and layout

- One base unit (4 or 8 px) and a short scale (`1,2,3,4,6,8,12,16,24`).
- Semantic aliases for recurring decisions: `--space-section`,
  `--space-inline`, `--gutter`.
- Container widths and breakpoints as tokens so components agree.

## Motion tokens

`--duration-fast` (~150 ms), `--duration-base` (~250 ms), `--duration-slow`
(~400 ms); `--ease-out` for entrances and responses, `--ease-in-out` for
movement. Respect `prefers-reduced-motion` at the component level.

## Dark mode

- Define semantic tokens per theme (`:root` + `[data-theme="dark"]` or
  `@media (prefers-color-scheme)`), never override primitives.
- Surfaces: dark mode uses several near-black levels, not one; text is
  off-white, not pure white.
- Images, shadows and borders need dark variants; a black shadow is invisible.
- Test every page in both themes and re-check contrast.

## The DESIGN.md document

Keep the system's decisions next to the tokens (project root or theme `src/`),
updated whenever a token changes:

```markdown
# Design system
Principles: 2-4 sentences (what this interface is and is not).
Color: palette table (token | value | on-surface contrast pair).
Type: families, ramp, usage.
Space: base unit, scale, layout widths.
Motion: durations, easings, reduced-motion policy.
Components: inventory with their tokens.
Do / Don't: the 5 rules that keep pages consistent.
```

## In this Drupal project

- Site-wide tokens live in the theme's `src/css/base/variables.css`; component
  variables go at the top of the component file in a `:root` block with the
  component prefix (AGENTS.md rule).
- Build tokens in `*.pcss.css` source files, then `npm run build`.
- Verify live: computed values in the browser (`getComputedStyle`), both
  themes, and the contrast ratios - not by reading the CSS.
