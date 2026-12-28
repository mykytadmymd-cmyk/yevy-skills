---
name: web-design-guidelines
description: >-
  Review UI code for Web Interface Guidelines compliance. Use when asked to
  review UI, audit UX/accessibility/design, or check a page against best practices.
  Examples:
  - user: "review my UI" -> file/pattern review with guideline findings
  - user: "audit design/UX of this page" -> concrete issues + fixes
  - user: "check this against best practices" -> guideline-based pass
  Never use as a license to ignore project Drupal/accessibility rules; project
  AGENTS.md and accessibility/semantic-html skills win on conflicts.
metadata:
  author: vercel
  version: "1.1.0"
  argument-hint: <file-or-pattern>
---

## Project adaptation (read first)

Use this for UI audits/reviews in this Drupal 11 theme (Twig/SDC/PCSS/JS behaviors), not as a license to restyle by taste. Project rules win on conflicts: AGENTS.md (SDC ownership, BEM/build workflow, icons-over-backgrounds, static-media workflow), semantic-html + accessibility skills (landmarks, focus, contrast, reduced motion), drupal-javascript + drupal-theming (behaviors, SDC/Twig/PCSS).

Stack mapping (translate the generic reference rules):
- React/TSX component -> SDC (`*.twig` + `*.component.yml` + `*.pcss.css`/`*.src.js`); check the owning SDC, not a page override.
- `className`/Tailwind utility examples -> BEM classes, theme tokens/CSS vars, PCSS; do not introduce Tailwind/React patterns.
- `onClick`/`htmlFor`/`useState`/router examples -> native HTML semantics, real `<label for>`/wrapping labels, Drupal behaviors (`once()`), server/Drupal forms, normal links.
- Image/font rules apply to theme media, `libraries.yml`, and Drupal image styles; prefer real `<img>`/Icon API over decorative CSS backgrounds.
- Motion/focus rules apply to PCSS and JS behaviors; verify `prefers-reduced-motion` in both.

# Web Interface Guidelines

Review UI code (and rendered page evidence when available) for compliance and design quality.

## How It Works

1. Read the bundled guidelines at [references/command.md](references/command.md).
2. Read the specified files (or ask for files/pattern). For SDCs read `component.yml`, Twig, PCSS, JS, and usage.
3. Check against the bundled rules + the project audit checklist below.
4. Output findings in terse `file:line` format. Report evidence; do not redesign while auditing.

## Project audit checklist (high value)

### Accessibility / semantics (must pass)
- Semantic structure: landmarks/headings/lists/buttons/links/labels (defer detail to semantic-html/accessibility skills).
- Keyboard/focus: visible `:focus-visible`, no keyboard trap, no focus lost/obscured by sticky/header/overlay.
- Forms: real labels, clear errors/help, autocomplete/type/inputmode where relevant, no paste-blocking.
- Media/icons: informative images have useful `alt`; decorative icons/images hidden from AT.
- Dynamic UI (menus, dialogs, tabs, sliders, carts): state announced/operable without pointer-only interaction.

### Visual hierarchy / polish
- One clear primary action per surface; secondary actions quieter, not competing.
- Spacing and type scale are consistent; no accidental one-off sizes/margins.
- Contrast is sufficient (text/UI states); color is not the only meaning.
- Alignment is intentional; avoid mixed radii/shadows/border styles on same surface.
- Empty/loading/error states are designed, not broken defaults.

### Layout / responsiveness
- No horizontal overflow at 320/375px, common mobile widths, and desktop.
- Flex/grid children can shrink (`min-width: 0`); long text truncates/wraps deliberately.
- Touch targets are comfortable (>=24px, prefer 44px for primary mobile controls).
- Sticky/fixed UI respects safe areas and does not cover content/focus.

### Motion / performance
- Animate only `transform`/`opacity` (or justify); no `transition: all`.
- Respect `prefers-reduced-motion`; no essential info conveyed only by motion.
- Images have dimensions/aspect ratio; lazy-load below-fold media; avoid layout thrash in JS.

### Ecommerce / trust (when relevant)
- Price, availability, key specs, and primary CTA are immediately visible.
- Form/checkout steps show progress, validation, and recovery paths clearly.
- Error messages say what happened and how to fix it; no dead-end states.

## Guidelines Source

The rules are bundled with this skill in the [references/command.md](references/command.md) file. Read that file before each review. Do not fetch rules from the network.

The snapshot is pinned to a specific upstream commit:


SHA-256: `d246b026f4f29b5823a9cc857f9edf3d2507002e055e32040cadeaf3b38e0234`

The file contains all the rules and output format instructions.
Where it says `$ARGUMENTS`, use the files or pattern the user asked to review.

## Updating the Guidelines

To update the snapshot to a newer upstream version:

1. Get the latest commit SHA: `gh api repos/vercel-labs/web-interface-guidelines/commits/main --jq .sha`
2. Download it: `curl -fsSL https://raw.githubusercontent.com/vercel-labs/web-interface-guidelines/<SHA>/command.md -o references/command.md`
3. Review the changes, then update the Source URL and SHA-256 above (`shasum -a 256 references/command.md`)
4. Regenerate `skills/web-design-guidelines.zip` so it matches the updated folder

## Usage

When a user provides a file or pattern argument:
1. Read [references/command.md](references/command.md).
2. Read the specified files.
3. Apply bundled rules + project audit checklist.
4. Output findings using the format specified in the guidelines.

If no files specified, ask the user which files/surface to review.
