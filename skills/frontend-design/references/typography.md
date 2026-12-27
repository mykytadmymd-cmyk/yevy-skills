# Typography

Loading mechanics (self-hosted woff2, preload, fallback metrics) live in the
`font-loading` skill. This file is about choosing and setting type.

## 1. Roles, not decoration

Decide what each type does before picking a face:

| Role | Job | Typical treatment |
|---|---|---|
| Display | First impression (hero, section title) | Largest, tightest tracking, shortest measure |
| Text | Read paragraphs | 16-20px, 1.5-1.7 line-height, 45-75ch |
| UI | Buttons, labels, nav, data | Slightly smaller, medium weight, no italics |
| Caption/meta | Dates, prices, helper text | Small, muted, tabular numbers for figures |

Three sizes with clear jobs beat seven sizes that all look similar.

## 2. Selecting a typeface

- Start from the subject: a parts store reads differently from a law office.
  Derive the direction from the brief, not from your default taste.
- Constraints decide first: license, language coverage, available weights or
  variable axes, file size, legibility at 14px.
- Evaluate at real sizes in the browser, with real content and real language,
  not at 72px in a specimen.
- Prefer one well-chosen family over a pairing. A superfamily (text + display
  cuts) gives range without mismatch.

## 3. Pairing (when one family is not enough)

- Pair for contrast in structure: a display face with personality + a neutral
  text face; serif display + sans text or the reverse.
- Two sans-serifs that look almost alike read as a mistake, not a pairing.
- Match x-height roughly or the text will look unbalanced at the same size.
- Use a third family only if it has a distinct job (mono for code, a script for
  a single accent). More than two families is usually a lack of decision.
- Verify every pairing in context: same paragraph size, same line-height.

## 4. Scale and rhythm

- Modular scale with a ratio (1.125-1.25 is safe for UI).
- Fluid sizes: `font-size: clamp(1rem, 0.9rem + 0.5vw, 1.25rem)` instead of a
  jump at each breakpoint.
- Line-height falls as size rises: 1.05-1.2 display, 1.5-1.7 body.
- Line length (`max-width` in `ch` or `rem`): 45-75 characters for body;
  shorter for centered text and cards.
- Vertical rhythm: consistent space before/after headings, and tighter space
  inside a group than between groups (proximity beats dividers).
- Use `rem` for sizes so user font-size preferences apply.

## 5. Details that read as craft

- `text-wrap: balance` on headings, `text-wrap: pretty` on short paragraphs;
  fall back gracefully (it is progressive enhancement).
- Hyphenation only with the correct `lang` (`hyphens: auto`).
- Display sizes want slight negative tracking; ALL-CAPS needs positive
  tracking.
- Numbers: `font-variant-numeric: tabular-nums` for tables, prices, counters;
  proportional for prose.
- Small caps via the font's real feature (`font-variant-caps`), not uppercase
  at a smaller size.
- OpenType features by role: `font-variant-ligatures`, `font-feature-settings`
  only for a specific need (stylistic sets, contextual alternates).
- Variable fonts: expose axes through standard properties (`font-weight`,
  `font-stretch`, `font-style`) and `font-optical-sizing: auto` for `opsz`; use
  `font-variation-settings` only for axes without a standard property.
- Hang punctuation for pull quotes; avoid widows/orphans in short copy.
- Links inside text need a non-color cue (underline) and no layout shift on
  hover (change thickness/offset, not weight).

## 6. Responsive and component type

- Scale down from the viewport for page-level type, but keep component type
  fixed (a button's label should not grow with the screen).
- Container queries for cards in different contexts (`cqw` units) when the
  project supports them.
- Test at 320px, 390px, 768px, 1280px, and at 200% zoom (accessibility).

## 7. Accessibility and i18n

- Body text >= 16px; inputs >= 16px on iOS or focus zooms the page.
- Contrast: 4.5:1 text, 3:1 large text and UI components - check every state.
- Survive 200% text zoom and the text-spacing overrides without clipping.
- Do not set long text in all caps or with very light weights.
- Per-language families: a latin-only face renders tofu for CJK/Arabic; set
  `lang` and a per-language stack. RTL needs logical properties
  (`margin-inline`, `text-align: start`) and mirrored icons.
- Line height and letter spacing often need per-script tuning.

## 8. Audit checklist

- [ ] Sizes/weights actually used are a short set; every one has a role.
- [ ] Measure 45-75ch for body; headings shorter.
- [ ] Contrast checked on every state (normal, hover, focus, disabled, error).
- [ ] Prices/figures tabular; units and currency consistent.
- [ ] No clipped descenders at small line-heights; no overflow at 320px.
- [ ] Fallback font metrics matched (font-loading skill) so swap does not shift.
- [ ] 200% zoom and text-spacing pass.
- [ ] Translations do not break layout (long German compounds, RTL).

## 9. In this project

- Type tokens live in the theme's `src/css/base/variables.css`
  (`--font-title`, `--font-body`, sizes) - see `references/design-tokens.md`.
- Component type variables go in the component's `:root` block, prefixed.
- Do not style CKEditor content; text formats own editor styles (project rule).
- Verify in the browser at the real sizes; a screenshot at one width proves
  nothing about the ramp.
