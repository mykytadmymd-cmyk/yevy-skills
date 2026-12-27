# Animation vocabulary

Reverse lookup: a vague description -> the precise term, so a request like
"make it pop" becomes a reviewable instruction. Values and timing live in
SKILL.md; this file only names things.

## Entrances and exits

| Term | What it is |
|---|---|
| Fade | Opacity change only |
| Slide in / out | Translate from an edge (left, right, top, bottom) |
| Scale in | Grow from 0.95-1 (never from 0) |
| Pop in | Scale + fade with a small overshoot, from the trigger's origin |
| Drawer / slide-over | Panel entering from an edge, with overlay |
| Sheet | Bottom-anchored drawer, often drag-dismissible |
| Modal / dialog | Centered overlay with focus trap |
| Toast / snackbar | Transient status message, auto-dismiss or action |
| Reveal | Content uncovered by clip-path, mask or moving cover |
| Wipe | Directional reveal between two layers |
| Crossfade | Old fades out while new fades in, same spot |
| Morph | One shape transforms into another |
| Shared element transition | An element persists between views (thumb -> detail) |
| FLIP | First-Last-Invert-Play: measure, apply inverse transform, animate to none |

## Grouping and sequence

| Term | What it is |
|---|---|
| Stagger | Items start one after another with a small delay |
| Cascade | Staggered sequence that reads as a wave |
| Orchestration | Assigning roles/timing across a group (lead, support, decoration) |
| Overlap | Next item starts before the previous ends |
| Sequence | Next starts exactly when the previous ends |
| Lead / support | The element the eye should follow / the ones behind it |

## Timing and easing

| Term | What it is |
|---|---|
| Duration | How long one animation runs |
| Delay | Wait before it starts |
| Dwell | Time a state stays before changing |
| Ease / ease-in / ease-out / ease-in-out | Acceleration profiles; ease-out for UI responses |
| Cubic-bezier | Custom curve; the standard way to define easing |
| Linear | Constant speed (spinners, marquees, progress) |
| Spring | Physics-based motion: stiffness, damping, mass; retargets keeping velocity |
| Overshoot / Bounce | Passing the target then settling; keep subtle in UI |
| Stepped easing | `steps()` for discrete, mechanical motion |

## Physics and gestures

| Term | What it is |
|---|---|
| Velocity | Speed at release, seeds the spring of a swipe |
| Momentum / inertia | Continued motion after release |
| Friction | How quickly momentum decays |
| Rubber-banding | Elastic resistance past a boundary (the iOS overscroll feel) |
| Snap | Quick settle to the nearest valid position when a threshold is not met |
| Track / release | The two gesture phases: 1:1 follow, then physics |

## Feedback and emphasis

| Term | What it is |
|---|---|
| Press state | Scale-down (0.95-0.98) or color shift on `:active` |
| Hover state | Pointer-only feedback, gated on hover-capable devices |
| Ripple | Expanding circle from the pointer (material idiom) |
| Shake / jiggle | Horizontal wobble signaling an error |
| Pulse | Repeating scale/opacity to signal presence |
| Squash and stretch | Deformation that reads as weight |
| Attention nudge | One-shot emphasis for something missed |

## State and loading

| Term | What it is |
|---|---|
| Skeleton / shimmer | Placeholder shape with a moving highlight |
| Spinner | Indeterminate rotation |
| Progress bar | Determinate fill |
| Indeterminate bar | Unknown duration, sliding fill |
| Optimistic update | UI shows the result before the server confirms |
| Enter animation | The transition into a state (`@starting-style` on the web) |

## Scroll

| Term | What it is |
|---|---|
| Scroll-driven animation | Progress tied to scroll position (CSS `animation-timeline`) |
| Scroll reveal | Element animates when it enters the viewport |
| Parallax | Layers moving at different speeds |
| Sticky reveal | Content pinned while internal progress advances |
| Scroll snap | Settling to defined stops |

## Anti-patterns

| Term | Meaning |
|---|---|
| Animation debt | Motion with no purpose, kept because nobody removed it |
| Jank | Dropped frames from animating non-composited properties or main-thread work |
| Layout thrash | Reading layout then writing styles in a loop |
| Phantom hover | Touch firing a hover style that stays stuck |
| Restart-from-zero | A keyframe restarting when a transition should have continued |
| Decorative motion | Animation that explains nothing and confirms nothing |

## Describing a request precisely

"Make it feel better" -> name the family, the direction and the trigger:
"the popover should pop in from the trigger (scale 0.95 -> 1, 150 ms, ease-out),
not fade in from the center". That sentence can be implemented and reviewed;
"make it smooth" cannot.
