---
name: parallax
description: >-
  Build parallax experiences matched to intent: layered AI-image scroll
  scenes (default), endless-riding loops, scrollytelling data stories,
  moral/narrative proximity-collapse stories, WebGL relief mapping, or
  native mobile parallax views.
  Examples:
  - user: "make a parallax microsite for our launch" -> layered-scene workflow
  - user: "endless motorcycle ride parallax" -> endless-riding flavour
  - user: "scroll-driven chart story" -> scrollytelling flavour
  - user: "story where consequences come closer" -> moral-parallax flavour
  Never use for plain single-image generation or standard Drupal SDC theming
  (project component rules own those); scene generation needs a Gemini API key.
---

# Parallax (tiny)

Distilled from <https://github.com/google-gemini/demolab/tree/main/skills/nano-banana-parallax>
(459-line SKILL.md + prompt recipes + `layer_pipeline.mjs`/`qa_capture.mjs`
scripts — scripts and recipes stay upstream; this file keeps the workflow),
extended with flavours from jwynia `moral-parallax`, mengto `endless-riding-parallax`,
Syncfusion MAUI parallax, scottstts Three.js occlusion mapping, OpenAI scrollytelling.

## Pick the flavour first

Choose by intent; stages below are the default (layered AI scenes):

| User wants | Flavour | Essence |
|---|---|---|
| Cinematic scroll microsite from generated images | Layered scenes (default) | 3 planes/scene, crop-window morph, QA hooks (stages 1–5) |
| Endless ride/runner, landscape streaming past | Endless riding | Cumulative distance drives all layers; recycled instances |
| Data story where scroll changes a chart/map | Scrollytelling | Story contract first; scenes as data; lightest stack |
| Fiction/story about hidden consequences coming closer | Moral parallax | Collapse a comfortable distance (see flavours) |
| Tactile surface relief in WebGL (walls, terrain detail) | Relief mapping | Height-field ray march + silhouette coverage + self-shadow |
| Native .NET MAUI app parallax | MAUI (reference only) | `SfParallaxView` Content/Source/Speed — not for web; translate only the speed-ratio idea |

## 1. Plan the whole frame before generating anything

Plan **5–6 scenes** from the brief (full-bleed opening cover, ≥3 middle
story scenes, closing finale) and draft a Shot, Sightline & Continuity Plan
first:

- **Cover**: no top chrome at `p = 0` (hidden controls also unfocusable:
  `visibility:hidden`/`inert`). On scroll, reveal only corner anchors:
  wordmark top-left, 1–2 CTA buttons top-right. Giant cover title
  (`clamp(3.5rem, min(11vw, 18dvh), 11rem)`) sandwiched in Z-order inside
  the layer stack, partially overlapped by a foreground layer; drifts/fades
  out mid-depth as scroll begins.
- **3 depth planes per scene**: `z-scene` (background hero + sightline/open
  region), `z-mid` (grounded closer element bled off an edge, counter-balance
  zone), `z-near` (near-lens framing on 1–2 borders). Vary framing per chapter
  (asymmetry, centered over open space, bottom-third, overhead, macro, wide).
  Design all zones of a frame together — foreground, focal feature and type
  must reinforce, not crowd.

## 2. Identity, typography, copy

- Distill any moodboard into a 1-sentence **Style Anchor** (medium, texture,
  palette, light direction). Pass reference images only for your own
  generated plates or user-owned assets meant to appear on screen.
- Subject-authentic type system (geometric sans, condensed poster, slab
  serif, transitional serif, humanist sans… chosen for the subject, not
  templated). Let imagery guide alignment.
- Copy: warm and direct, concrete details over sensory filler. Each beat:
  natural 4–8 word headline + 1–2 relaxed sentences saying why it matters —
  never narrating what the photo already shows.
- Contrast first via ink + calm negative space (45–55% uncluttered frame),
  `text-shadow: none` default; feathered radial-gradient fallback only when
  verification shows marginal contrast; text-shadow as last resort.

## 3. Generate 4K assets layer-by-layer

- Generate sequentially (max 2 concurrent; fall back on rate-limit/timeout).
  Check every layer before moving on; keep aspect/edges consistent per scene.
- Credentials from environment only (`@google/genai` SDK upstream);
  never hardcode or commit API keys.
- Upstream pipeline + prompt recipes (in the source repo, not this skill):
  its `layer_pipeline.mjs` script and `prompt-recipes.md` reference - reuse
  the approach, fetch from upstream when actually generating.

## 4. Engineer the stage

- `position: fixed; inset: 0` stage over a scroll-height spacer (sticky
  clips on tall tracks). All layers in one shared 16:9 cover container with
  **6–10% overscan** so cutouts stay aligned and parallax never exposes
  empty edges.
- Height-aware sizing: `clamp(…, min(3.2vw, 5.2dvh), …)` so copy compresses
  on short laptop screens instead of colliding with foreground props.
- Edge-clamp: clamp only *inward* travel of edge-anchored cutouts (cut
  borders stay offscreen); allow free outward tucking past the anchored
  edge. Combine with `z-scene` pan headroom (`scale(1.12–1.22)`).
- Loading: no `decoding="async"` on layer images (blank flashes); warm
  `img.decode()` offscreen layers after boot. Activate each scene strictly
  inside its wipe window (zero pre-activation padding). Cull only at 100%
  occlusion/outside viewport; ≤6 active 4K textures at any `p`. Gate the
  loader on `img.complete && img.naturalWidth > 0`, not decode promises.
- Motion is a pure reversible function of scroll progress `p`: distinct
  speeds per plane, subtle fine-pointer parallax (off for `pointer: coarse`
  and `prefers-reduced-motion`), every button/link wired to a real scroll
  jump or `<dialog>`.

## 5. Verify

- Deterministic hooks: `?p=<0..1>` to jump scroll progress,
  `?screenshot=1` (no smoothing, loader hidden immediately, 2 rAF ticks,
  `body.id = "screenshot-ready"`), `?reducedMotion=1`.
- Capture every chapter across viewports (Playwright) + automated
  pixel-contrast QA; visually inspect side-by-side per chapter; prune
  unreferenced assets before delivery. Save screenshots to the project's
  generated-files area (e.g. `.ai/screenshots/`), verify in the real browser.

## Flavours (when the brief is not layered scenes)

### Endless riding

Continuous forward motion (motorcycle, runner): one cumulative travel number
(`distance = elapsed × speed`, or integrate velocity) drives road, wheel
contact, props and odometer together.
Recycle a finite set of road/verge instances ahead of the camera, returning
each only after it clears the visible zone; feed the GPU the remainder per
repeating period, keep integer cycles in CPU for stable seeding. Parent
distant features (castle, plains, far mountains) to ONE landscape transform
(shadows, probes and culling use the same displacement) — screen speed falls
with depth (≈10× farther = ≈10× slower). Finite vistas: small closed
camera-relative loop (`x = 1.2(1−cos a)`, `z = 12·sin a`, `a = 2π(t mod 140)/140`)
so position and velocity match across the join. Verify side + chase views and
wheel-to-ground contact at the loop seam (139.99s → 140.01s must pass smoothly).

### Scrollytelling / data visualization

Use when scrolling is the explanation, not decoration: first decide whether
scrollytelling beats a static chart, small multiples or a stepper (prefer
stepper for discrete states needing direct access/replay). Write the story
contract before code: one-sentence takeaway, why scroll is necessary,
first/key/final frame claims. Model scenes as data (text, visual state,
trigger/progress range, reduced-motion + static fallback per scene); every
scene needs an evidence-bearing change (chart transition, map reveal,
annotation shift), never drama only. Lightest stack: native scroll + `position: sticky`, IntersectionObserver/
Scrollama steps, CSS scroll-driven animations; GSAP only for complex
choreography and only if it is already a dependency. The shared mechanics
(progress mapping, pinning, refresh, reduced motion, masked reveals):
`references/scroll-driven-patterns.md`; D3/WebGL only when required. Never scrolljack:
feedback immediate, reversible, interruptible; keyboard/touch/scrollbar
intact; account for mobile chrome and momentum. Test fast/reverse scroll,
resize, reduced motion, keyboard — and that the claim survives a static
screenshot.

### Moral parallax (narrative)

For fiction/story work where the *point* is proximity: the same action looks
different from near its consequences. Pick one comfortable distance to
collapse — temporal ("future people will fix it"), spatial ("elsewhere"),
social ("they're not us"), causal ("I didn't cause that"), informational
("I didn't know") — and one engine: **exchange** (benefit here, cost paid at
distance), **accumulation** (harmless acts, collective harm), **cascade**
(contained act spirals through hidden networks), **inheritance** (ancestors'
distance-blind choices become the present). Arc: comfortable distance →
first parallax shift → distance collapse → navigate without distance.
Design: distance type → comfort mechanism → parallax event → map the
collapse → navigation challenge without distance's protection.

### WebGL relief (parallax occlusion mapping)

For surface relief depth in Three.js (WebGPU/TSL), not scroll parallax:
treat relief as one coupled system: tangent frame → view-ray march + hit
refinement → silhouette coverage (flat/curved, horizon trimming) →
height-derived normals from the *same* marched sample → light-ray
self-shadow march → relief-aware shadow positions. Controls: relief scale,
march layers, bounds/feather, curvature, shadow steps/bias/strength.
Failures to avoid: separate marches per map (color/normal/roughness must
share), flat clipping on curved hosts, inflated shells that lift the relief
floor, assuming alpha-tested coverage carves shadow maps, unclamped grazing
rays. If no ray-marched silhouette is needed, plain procedural materials
suffice; if the silhouette must be real geometry, build mesh topology instead.

### MAUI native parallax (reference only)

Syncfusion `SfParallaxView`: background `Content` bound to scrollable
`Source`, `Speed` 0.0 (static) → 1.0 (locked). Web-relevant only as the
speed-ratio concept; never port MAUI APIs into web code.

## Avoid

- Flat 1-layer or monotonous 2-layer chapters; fake gradient-veil parallax;
  cutouts floating unanchored on plain washes (ground every scene on a
  complete 4K plate, bleed cutouts off 1–2 edges).
- Same-edge "yo-yo" wipes (drop in and back out the same edge); unmotivated
  arches/U-frames; opacity crossfades of sharp rooms; fake fog cutouts —
  bake atmosphere into the plate, swap scenes behind solid doors/spines.
- Eyebrow/kicker lines, UI numbering (`01`, `Stage 1`), scroll cues,
  em/en dashes (U+2014/2013 — use periods/commas/colons/hyphens), pure
  `#000000`/`#ffffff` tokens, heavy top navbars/pill bars, underline
  clutter, AI mood clichés ("quiet", "whisper", "unhurried"), template
  chrome (version stamps, status dots, rotated text, fake photo credits).

## Drupal note

Deliver as a self-contained page/stage; inside the Drupal theme, keep
stage CSS/JS in the component library per project rules and honour
`prefers-reduced-motion` — the fixed stage must not break standard
navigation, landmarks or the skip link (see semantic-html skill). Load
scenes via Drupal behaviors + `once()` in the component library; lazy/AJAX
scene loads announce via `Drupal.announce()` and stay permission-checked
like any endpoint (see security skill).
