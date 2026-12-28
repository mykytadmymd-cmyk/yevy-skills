---
name: motion-audit
description: Audit existing web motion and UI stability: review animations against a craft bar, remove motion that should not exist, find missed opportunities, prove interruptibility, diagnose dropped frames, and hunt layout shift (CLS) with real measurements. Use when asked to review, improve, remove or speed up animations, when content jumps or flickers, when "the button moved when I clicked", or before shipping a motion-heavy surface. For designing new motion use motion-design.
---

## Project adaptation (read first)

Use in this Drupal theme's stack: PCSS/CSS (`*.pcss.css` source) and JS behaviors (`*.src.js`/Drupal behaviors), SDC components, and rendered pages. Audit source files and the real rendered behavior; don't "fix" by editing built CSS/JS. Project rules win: AGENTS.md (BEM/SDC ownership, build workflow), motion-design values, accessibility/semantic-html constraints, no JS-animation hacks when CSS suffices.

# Motion Audit

A hunting skill: find motion that hurts, motion that is missing, and layout that moves
when the user did not move it. Every finding names a cause and a fix; "seems smoother"
is not a result. Use `motion-design` for the values and vocabulary.

## The review stance

Default to flagging. Approval is earned, one animation at a time. Review against these
standards, in this order:

1. **Frequency**: 100+/day surfaces (keyboard actions, command palettes) must not animate.
2. **Purpose**: each animation explains state, relationship, feedback or spatial
   consistency. Decoration on a frequent surface is a finding.
3. **Easing**: ease-out for entering/exiting/responding; ease-in-out for on-screen
   movement; never ease-in for UI.
4. **Duration**: within the budget (press 100–160ms, popover 125–200, dropdown
   150–250, modal/drawer 200–500). Exit faster than enter.
5. **Origin**: popovers scale from their trigger; modals stay centered.
6. **Starting state**: never `scale(0)`; start at 0.95 + opacity.
7. **Press feedback**: pressable elements respond on `:active` (scale 0.97).
8. **Interruptibility**: no keyframes on interactive motion; no `isAnimating` guards
   that swallow clicks; state changes on click, not on animation end.
9. **Properties**: transform/opacity only (or a measured exception); no `transition: all`.
10. **Reduced motion** and **hover-capable pointers**: both paths handled.

Report as one table, one row per issue:

| Before | After | Why |
| --- | --- | --- |
| `transition: all 300ms` | `transition: transform 200ms var(--ease-out)` | `all` animates layout properties nobody intended |
| `transform: scale(0)` | `transform: scale(0.95); opacity: 0` | Nothing appears from nothing |
| No `:active` state | `transform: scale(0.97)` on press | The UI must acknowledge the press |

## Remove or reduce

The gate, in order:

1. **Keyboard-initiated** actions: remove.
2. **High-frequency** surfaces (hover, list navigation, toggles used constantly):
   remove or reduce to near-instant.
3. **Functional data** (numbers, tables, counters that the user reads): no motion that
   delays readability; `tabular-nums` instead of animated width.
4. **Decoration with no purpose**: remove.
5. Elsewhere: reduce (shorter, fewer properties, no movement) before removing what
   aids comprehension.

When removing, clean up what the animation dragged in: unused keyframes, transition
properties, JS timers/classes, `will-change`, and libraries no longer used. Keep motion
that communicates state when the user is deciding (hold-to-confirm) and cut it when the
system is responding.

## Find missing motion

Only where all four hold: seen rarely enough, has a purpose, fits the speed budget, and
motion helps rather than hinders. Hunt: state changes with no feedback, elements that
appear/disappear abruptly, list reorder/insert/remove, drawers and popovers with no
spatial relationship, loading and success/error states, drag interactions. Reject
candidates honestly: most "it could animate" ideas fail the frequency or purpose gate.

## Interruptibility audit

Slow animations down (DevTools Animations panel) and interrupt at ~30% and ~70%:
close while opening, open while closing, toggle five times in a second, Escape halfway,
click the page behind a closing overlay, grab a moving drawer.

| What you see | Cause | Fix |
| --- | --- | --- |
| Jumps to fully open, then closes | `@keyframes` restart from frame one | CSS transition between two states (`@starting-style` or a mounted attribute for entry) |
| Restarts from zero each click | Changing `key`, or reapplied `initial` values | Keep it mounted, change state |
| Clicks do nothing until done | `isAnimating` guard or disabled trigger | Delete the guard |
| New content waits for the old to leave | `mode="wait"` style sequencing | Overlap (`popLayout` / `sync`) |
| Page blocked after close | Overlay still catches clicks while fading | `pointer-events: none` at close start |
| Stale timeout fires later | Old timer/`animationend` not cancelled | Cancel on every change, check current state |
| Drawer stops dead when grabbed | Fixed duration starting from zero velocity | Spring from current position + velocity |

## Dropped frames

Frame budget: 16.7ms at 60fps, **8ms at 120Hz** (most phones). Design for the smaller.

1. List every animation with its driver and properties; expand `transition: all`.
2. Diagnose in this order: non-composited properties (`width`/`height`/`top`/`margin`,
   `box-shadow`, `border-radius`) → jank coincides with page busy (navigation,
   fetching, hydration: move to CSS/WAAPI so it runs on the compositor) → a re-render
   per frame (state updates in rAF/pointermove/drag handlers) → gets worse as content
   grows (inherited CSS variable animated on a parent, or too many nodes) → animated
   `blur()` > 20px → `will-change` missing at an observed 1px shift.
3. Prefer `transform`/`opacity`; swap `width`→`scale`, `top/left`→`translate`,
   `box-shadow`→`filter: drop-shadow()` (measure), `display`→`opacity`+`visibility`.
4. Report per finding: element and `file:line`, cause, before, after, and whether it
   was verified from code or needs a device recording. `will-change` is the last step,
   never the first, and only on the animating element.

## Layout shift (CLS)

A shift is movement the user did not ask for. Movement right when they asked (opening
an accordion, adding an item) is the interface responding, not a defect.

**Measure on a slow, cold, two-width setup**: throttled network, cache disabled, 390px
and 1440px. A fast warm machine proves nothing. Use the Layout Instability API:

```js
new PerformanceObserver((list) => {
  for (const e of list.getEntries()) {
    window.__shifts.push({ t: e.startTime, value: e.value, afterInput: e.hadRecentInput,
      sources: e.sources.map(s => ({ node: s.node, from: s.previousRect, to: s.currentRect })) });
  }
}).observe({ type: 'layout-shift', buffered: true });
```

The API misses transforms, cross-origin iframes, and off-screen content, so also watch
the page (video or slow-motion) and test after interaction, not only on load:
submit a form with errors, click buttons whose label changes (Save → Saving…),
let counters/timers/prices update, hover links and tabs, open dialogs (scrollbar
disappearing), scroll an infinite list, wait for toasts/banners.

**Fix the cause, never the symptom** (no hiding, fading or delaying content):

| Cause | Fix |
| --- | --- |
| Web font swap with different metrics | Metric-matched fallback `@font-face` (`size-adjust`, ascent/descent overrides) |
| Image/video/embed without dimensions | Width/height attributes, `aspect-ratio`, reserved box |
| Async data arriving late | Reserve the final space; skeleton matching content size exactly |
| Number changing width | `tabular-nums` |
| Button resizing on label change | Fixed min-width or stable label |
| Banner/badge appearing above content | Space reserved while it loads |
| Scrollbar appearing/disappearing | `scrollbar-gutter: stable` |
| Viewport units on mobile | `dvh` units |
| Third-party embed | Reserved slot; document what cannot be fixed |

Group shifts by cause (twelve rows on six pages is often one component), fix at the
shared component, and re-run the same measurement afterwards. Report severity:
**mis-tap** (interactive element moves), **jump** (visible content moves), **jitter**
(small/repeated movement).

## Stress the UI with worst-case data

Before approving a component, feed it: very long names, one-letter names, unbreakable
emails/URLs, missing fields, huge counts, zero items, very long labels, non-Latin text,
emoji, RTL. Watch what truncates, wraps, overlaps or overflows. Decide per case:
truncate (with a title), wrap, clamp, or scroll. Verify geometry in the browser
(bounding boxes, `scrollWidth == clientWidth`), not only presence in the DOM: DOM
assertions pass while the layout clips.

## Report

```
Verdict: <ship | fix | redesign>  (<scope checked>)
Findings (worst first):
1. [element] file:line | cause | before → after | verified from code / needs recording
Removed: <what and why>
Kept: <what and why it earns its place>
NOT VERIFIED: <what needs a real device, slow connection, or further recording>
```

