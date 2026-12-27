# Scroll-driven animation patterns

The mechanics behind every scroll animation (library or not). Implement with
native APIs first; reach for a library only when the interaction truly needs
one and it is already a project dependency.

## 1. The progress model

Every scroll effect is one idea: map scroll position to a normalized progress
`p` in `[0, 1]` between a start and an end, then map `p` to any property.

```
p = clamp((scrollY - startY) / (endY - startY), 0, 1)
opacity = mix(0, 1, p)
translateY = mix(60, 0, easeOut(p))
```

Define `start` and `end` in one place per scene and reuse them for every
property; two elements with different ranges drift apart.

Native CSS (modern browsers):

```css
@keyframes reveal { from { opacity: 0; translate: 0 60px; } to { opacity: 1; translate: 0 0; } }
.reveal {
  animation: reveal linear both;
  animation-timeline: view();          /* progress as it enters the viewport */
  animation-range: entry 10% cover 40%;
}
@media (prefers-reduced-motion: reduce) { .reveal { animation: none; } }
```

`scroll(root block)` drives from page scroll; `view()` from the element's
position. Unsupported browsers show the static (final) state - never make
meaning depend on the animation.

## 2. Scrub vs toggle

| Mode | Behavior | Use for |
|---|---|---|
| Scrub | Property follows scroll continuously (reversible) | Parallax layers, progress lines, pinned stories |
| Toggle | Plays once when entering / reversing when leaving | Reveals, entrances |
| Pin + scrub | Element stays while internal progress advances | Scrollytelling, step-by-step explanations |

Decide per scene; a scrub on an entrance feels sluggish, a toggle on a parallax
layer jumps.

## 3. Pinning

Pin with `position: sticky`, not JS position math:

```html
<section class="scene" style="height: 300vh">
  <div class="stage" style="position: sticky; top: 0; height: 100vh">...</div>
</section>
```

The section's extra height is the scroll distance the pin consumes.
Pitfalls: `overflow: hidden` on any ancestor breaks sticky, a transformed
ancestor changes the containing block, and mobile browser chrome changes the
viewport height (`100dvh`, not `100vh`).

## 4. The animation loop (fallback)

```js
let ticking = false;
const onScroll = () => {
  if (ticking) return;
  ticking = true;
  requestAnimationFrame(() => {
    const p = progress();          // read scroll once
    stage.style.transform = `translate3d(0, ${(1 - p) * 40}px, 0)`; // write once
    ticking = false;
  });
};
window.addEventListener("scroll", onScroll, { passive: true });
```

Rules: one read, one write per frame; never read layout (`offsetTop`,
`getBoundingClientRect`) after writing a style in the same frame; run only while
the scene intersects (IntersectionObserver), and disconnect when done.

## 5. Refresh and teardown

Ranges go stale when anything moves the layout: resize, orientation, font
load, image load, accordion open, AJAX content, language switch.

- Recompute ranges on resize (debounced) and after fonts/images
  (`document.fonts.ready`, image `load`).
- Store every listener/observer/timer and remove them in the behavior's
  teardown (or when the element leaves the DOM).
- Drupal behaviors run again after AJAX: guard with `once()` and make init
  idempotent.

A stale range is the most common "it worked until I resized" bug.

## 6. Accessibility and mobile

- `prefers-reduced-motion: reduce`: drop movement and scrub, keep opacity or
  state changes; if the sequence explains something, jump between frames.
- Do not pin on small screens unless the content fits; test 390x844 and a
  short height (390x500).
- Keep text readable at every progress value: never rely on a faded state.
- Keyboard users must reach the content without scrubbing: the pinned content
  is in the DOM and focusable in order.

## 7. Masked word reveal (worked example)

```css
.word-mask { display: inline-block; overflow: hidden; vertical-align: top; }
.word { display: inline-block; transform: translateY(110%); }
@media (prefers-reduced-motion: reduce) { .word { transform: none; } }
```

Split the heading into word spans (server-side preferred; JS split with an
accessibility-safe fallback), wrap each in a mask, animate `translateY(110%)`
to `0` with a 25-45 ms stagger, 0.7-0.9 s duration, ease-out, once, triggered
when the heading reaches ~82% of the viewport. The un-animated state is
visible text, not `visibility: hidden` that a failed script leaves blank.

## 8. Debugging

- Draw the start/end boundaries (outline the scene) before tuning values.
- Log `p` while scrolling slowly; check monotonicity and the exact 0/1 points.
- Test with the browser's reduced-motion emulation and a throttled CPU.
- Record it and watch frame by frame; full speed hides the mistakes.

## 9. Drupal wiring

- JS in the theme/module as a library; init in a behavior with `once()`.
- Tuning values from `drupalSettings` (set in PHP), not hardcoded twice.
- No init on admin pages or when the markup is absent.
- Respect reduced motion in JS (`matchMedia`) and CSS.
- Verify on the real page with Playwright, not only in Storybook.
