---
name: motion-design
description: Design and build web motion with intent: decide whether something should animate, pick durations/easing/springs, choreograph grouped elements, build drag and swipe gestures, and use native View Transitions. Use when adding or shaping animation, transitions, micro-interactions, press/hover feedback, drawers, toasts, page transitions, scroll reveals, or when motion feels "too slow", "jumpy", "floaty" or "cheap". For auditing, improving or removing existing motion use motion-audit.
---

# Motion Design

Motion is a design material, not decoration. An animation earns its place by explaining
state, showing a relationship, or confirming an action. Anything else is animation debt.

Naming effects precisely (pop in vs fade, stagger vs cascade, rubber-banding, FLIP):
`references/animation-vocabulary.md`.

Apply this skill inside the project's stack: CSS transitions/keyframes, Web Animations API,
vanilla JS in Drupal behaviors, and `prefers-reduced-motion` guards. Translate any
framework-specific example (React/Motion/SwiftUI) into that stack.

## 1. Decide whether it should animate at all

Ask first: **how often will a user see this?**

| Frequency | Decision |
| --- | --- |
| 100+ times/day (command palette, keyboard shortcut, toggle) | No animation. Ever. |
| Tens of times/day (hover, list navigation) | Remove or drastically reduce |
| Occasional (modals, drawers, toasts) | Standard animation |
| Rare / first-run (onboarding, celebration) | Can add delight |

Never animate keyboard-initiated actions: they are repeated constantly and animation
makes them feel slow and disconnected.

Then name the purpose. Valid ones: spatial consistency (an element enters and exits the
same way), state indication, explanation, feedback (press response), preventing a jarring
change. If the purpose is "it looks cool" on something seen often, don't animate.

## 2. Timing

| Element | Duration |
| --- | --- |
| Button press feedback | 100–160 ms |
| Tooltips, small popovers | 125–200 ms |
| Dropdowns, selects | 150–250 ms |
| Modals, drawers | 200–500 ms |
| Page / view transition | 300–500 ms |
| Deliberately authored focal entrance | 500–800 ms |

- UI motion stays under ~300 ms; modals, sheets, toasts and page transitions are the
  documented exceptions.
- **Enter slower than exit.** Entrances 30–50% longer than exits: users care about what
  appears, and want what they dismissed gone.
- **Scale duration with distance.** A 400px move may need 1.6× the duration of a 100px one.
- Faster reads as more responsive: a 180 ms dropdown feels better than a 400 ms one, and a
  fast spinner makes loading feel faster at identical load time.

## 3. Easing

| Situation | Easing |
| --- | --- |
| Entering / exiting / responding to the user | ease-out (fast start, gentle landing) |
| Moving or morphing on screen | ease-in-out |
| Hover / color change | ease |
| Constant motion (marquee, progress, spinner) | linear |
| Drag release | spring seeded with release velocity |

Never use ease-in for UI: it delays the first frame, exactly when the user is watching,
and feels sluggish. Built-in CSS curves are weak; use stronger custom ones:

```css
--ease-out: cubic-bezier(0.23, 1, 0.32, 1);
--ease-in-out: cubic-bezier(0.77, 0, 0.175, 1);
--ease-drawer: cubic-bezier(0.32, 0.72, 0, 1); /* iOS-like sheet, 500ms */
```

**Springs** feel more natural for drag, momentum, "alive" elements and anything
interruptible: they keep velocity when retargeted, while keyframes restart from zero.
Keep bounce subtle (0.1–0.3) or zero; bounce on a button press reads as fake because no
force was applied. Smaller elements need more bounce to read the same.

## 4. Motion personality

Pick one archetype per project and apply it consistently:

| Archetype | Duration | Character |
| --- | --- | --- |
| Playful | 150–300 ms | bouncy, overshoot 10–20% |
| Premium | 350–600 ms | elegant, long arcs, no overshoot |
| Corporate | 200–400 ms | clean, minimal overshoot |
| Energetic | 100–250 ms | sharp, overshoot 15–30% |

Define three brand constants: one signature easing used for ~80% of motion, a three-step
duration palette (quick / standard / slow), and one entrance pattern.

## 5. What to animate

Animate `transform` and `opacity` by default; everything else needs a reason (see
motion-audit for the performance tiers).

| Instead of | Animate |
| --- | --- |
| width / height / padding to grow | `scale()` |
| top / left / margin to move | `translate()` (percentages are relative to the element) |
| display / visibility swap | `opacity`, then `visibility: hidden` when done |
| box-shadow | `filter: drop-shadow()` (measure: not composited everywhere) |

Property by message: position for entrance/exit and direction, scale for emphasis,
opacity + scale for state change, rotation for progress, color for state.

Never animate from `scale(0)`: nothing in the real world appears from nothing. Start at
`scale(0.95)` + `opacity: 0`.

## 6. Choreography (groups)

1. **Cast**: assign each moving element a role: **Lead** (the one thing the user should
   watch), **Support** (subtitle, CTAs, following content), **Decoration** (pills, accents:
   fade only, or nothing), **Static** (containers whose content animates). If two elements
   want to be the lead, the hierarchy is the problem, not the motion.
2. **Relate each pair**: *Together* (same object or same moment), *Overlap* (stagger,
   when order carries no meaning), *Sequence* (second starts as first ends, only when
   overlap would look broken), *Carry* (animate the parent when the child can't be
   controlled).
3. **Stagger budgets**: product UI 30–80 ms between items, total under ~300 ms; marketing
   or first-run moments can run 100–150 ms on longer entrances. Vary the treatment, not
   only the delay: the lead travels furthest, support less, decoration fades in place.
   Order follows importance, not DOM order. Cap it: for long lists stagger the first
   handful, let the rest arrive with the last.
4. **Direction follows meaning**: forward navigation moves content left (new enters from
   right), back reverses it. An element exits toward where it entered.
5. **Exits are simultaneous and simpler**: don't reverse-stagger an exit; the user has
   already decided.
6. **Sync secondary motion to the moment that matters**: accents land with the lead's
   impact, not with a delay that happens to look right.

## 7. Interruption

Every animation must be interruptible. Test: close while opening, open while closing,
toggle five times in a second, press Escape halfway, grab a drawer mid-flight.

- Always animate from the element's current position, never from where the last
  animation would have ended.
- Prefer CSS transitions or springs over `@keyframes` for anything interactive: keyframes
  restart from frame one.
- Never block clicks or disable the trigger while animating.
- State changes on the click; the animation only shows the state.
- On close, set `pointer-events: none` immediately so the fading overlay stops eating clicks.

## 8. Gestures (drag, swipe, sheets)

Two phases, never mixed:

- **Track** (pointer down): position maps 1:1 to the finger. No easing, no spring, no
  transition. Write `transform` directly (never a CSS variable on a parent: it recalculates
  every descendant). No state update per pointermove.
- **Release** (pointer up): physics finishes it. A spring seeded with the gesture's
  velocity, or a CSS transition. Never a keyframe on anything a gesture can touch.

Details: dismiss on distance **or** velocity (a fast flick counts);
rubber-band past boundaries (elasticity ≈ 0.2) instead of a hard stop; snap back fast
when the threshold is not met; derive linked values (overlay opacity) from the same source
of truth as the drag; `touch-action` on the drag axis; `data-*-swipe-ignore` on
interactive children; hit targets ≥ 44×44 px; test on a real phone. A small floating
drawer wants ~200 ms, not the 500 ms full-width iOS sheet curve.

Under `prefers-reduced-motion`, tracking stays (the user is producing the motion); reduce
momentum, bounce and decorative motion.

## 9. View Transitions (native)

For same-document changes, and cross-document in supporting browsers:

```css
@view-transition { navigation: auto; }

.card { view-transition-name: card-42; }         /* shared element */
::view-transition-old(card-42),
::view-transition-new(card-42) { animation-duration: 250ms; }
::view-transition-group(root) { animation-duration: 300ms; }

@media (prefers-reduced-motion: reduce) {
  ::view-transition-group(*),
  ::view-transition-old(*),
  ::view-transition-new(*) { animation: none !important; }
}
```

Use it for shared elements (thumb → detail), directional navigation and list identity.
Names must be unique per snapshot (one mounted element per name). Unsupported browsers
skip it gracefully, so never make meaning depend on it.

## 10. Mobile feel (web app on a phone)

- Gate hover motion behind `@media (hover: hover) and (pointer: fine)`: touch fires
  phantom hovers on tap.
- Remove the tap flash (`-webkit-tap-highlight-color: transparent`) and give real press
  feedback instead (`:active { transform: scale(0.97); }`).
- Inputs below 16px make iOS zoom on focus: keep form controls at ≥16px.
- Use `min-height: 100dvh`, not `100vh` / `100svh` guesses, and respect safe-area insets
  (`env(safe-area-inset-*)`) for fixed bars.
- `overscroll-behavior` to stop pull-to-refresh hijacking a drag; `touch-action` to stop
  the browser fighting a gesture.
- `user-select: none` + `-webkit-touch-callout` on buttons that are held, so long-press
  doesn't select the label.

## 11. Accessibility

Reduced motion means **fewer and gentler**, not zero: keep opacity/color changes that
carry meaning, drop movement and position animation.

```css
@media (prefers-reduced-motion: reduce) {
  .element { animation: fade 200ms ease; }  /* no transform-based motion */
}
```

In JS, read `matchMedia('(prefers-reduced-motion: reduce)').matches` and collapse
choreography (drop delays and movement, let the group appear together) instead of merely
shortening it. If a sequence *is* the explanation, jump between frames.

## 12. Polish moves

- Press feedback on everything pressable: `transform: scale(0.97)` on `:active` (0.95–0.98).
- Popovers scale from their trigger (`transform-origin`), modals stay centered.
- Skip delay + animation on a tooltip once a neighboring one is open.
- Use `@starting-style` for enter transitions without JS; fall back to a mounted
  attribute where unsupported.
- Use `clip-path` for reveals, hold-to-confirm and before/after sliders; duplicate the
  layer for perfect cross-color tab transitions.
- Blur (≤2–5px) can bridge an imperfect crossfade; keep animated blur under 20px.
- Asymmetric hold: slow while the user is deciding (2s linear hold-to-delete), fast when
  the system responds (200 ms ease-out on release).
- Review the next day and in slow motion: frame-by-frame reveals what full speed hides.

## 13. Checklist before shipping

- [ ] Every animation has a stated purpose, and frequent surfaces have none.
- [ ] Duration and easing match the tables above; no `ease-in` for UI.
- [ ] Only transform/opacity animate (or a measured exception).
- [ ] Interruptible: opened and closed mid-flight, toggled rapidly, Escape works.
- [ ] Enter/exit direction is consistent and spatial.
- [ ] Reduced-motion path exists and keeps meaning.
- [ ] Hover effects gated to hover-capable pointers.
- [ ] Verified in the browser (screenshot/video), not only in code.

