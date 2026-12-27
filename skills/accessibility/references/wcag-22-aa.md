# WCAG 2.2 Level A + AA checklist

All success criteria required for "WCAG 2.2 AA", grouped by principle.
Level A and AA only; AAA is out of scope. New in 2.2 is marked `(2.2)`;
4.1.1 Parsing was removed in 2.2. Cite the number and name in every finding
("SC 1.4.3 Contrast (Minimum)"), never just the principle.

Run axe first for the machine-detectable subset, then this list manually on
the real pages. An axe pass is not conformance.

## 1 Perceivable

| SC | Check in practice |
|---|---|
| 1.1.1 Non-text Content (A) | Images have `alt`; decorative `alt=""`; icon buttons have names; SVG role/aria correct |
| 1.2.1 Audio-only/Video-only (A) | Transcript for audio; text alternative for silent video |
| 1.2.2 Captions (A) | Captions on prerecorded video with audio |
| 1.2.3 Audio Description or Media Alternative (A) | Described track or text alternative |
| 1.2.4 Captions Live (AA) | Live captions when live media exists |
| 1.2.5 Audio Description (AA) | Audio description for prerecorded video |
| 1.3.1 Info and Relationships (A) | Landmarks, lists, tables with headers, form labels, fieldset/legend, heading structure |
| 1.3.2 Meaningful Sequence (A) | DOM order matches visual order; CSS reordering does not break reading |
| 1.3.3 Sensory Characteristics (A) | No "click the round button on the right" alone |
| 1.3.4 Orientation (AA) | Works portrait and landscape; no orientation lock |
| 1.3.5 Identify Input Purpose (AA) | Checkout/contact fields have `autocomplete` tokens where applicable |
| 1.4.1 Use of Color (A) | Errors/links/required states also have text or shape, not only color |
| 1.4.2 Audio Control (A) | Auto-playing audio > 3 s can be paused/stopped |
| 1.4.3 Contrast Minimum (AA) | Text >= 4.5:1; large >= 3:1; both themes and overlay states |
| 1.4.4 Resize Text (AA) | 200% text zoom without loss |
| 1.4.5 Images of Text (AA) | Real text unless the image is essential (logo) |
| 1.4.10 Reflow (AA) | 320 px width, no two-dimensional scroll (except data tables/maps) |
| 1.4.11 Non-text Contrast (AA) | Focus rings, form borders, icons, chart elements >= 3:1 |
| 1.4.12 Text Spacing (AA) | Spacing overrides (line 1.5, letter .12em, word .16em, paragraph 2em) do not clip |
| 1.4.13 Content on Hover/Focus (AA) | Tooltips dismissible, hoverable, persistent |

## 2 Operable

| SC | Check in practice |
|---|---|
| 2.1.1 Keyboard (A) | Every function reachable and operable by keyboard |
| 2.1.2 No Keyboard Trap (A) | Tab can leave every element; dialogs restore focus |
| 2.1.4 Character Key Shortcuts (A) | Single-key shortcuts can be turned off or remapped |
| 2.2.1 Timing Adjustable (A) | Session/timeouts warn and can extend |
| 2.2.2 Pause, Stop, Hide (A) | Carousels/motion can pause; no autoplay forever |
| 2.3.1 Three Flashes (A) | Nothing flashes more than three times per second |
| 2.4.1 Bypass Blocks (A) | Skip link to main content, landmarks |
| 2.4.2 Page Titled (A) | Unique, descriptive `<title>` |
| 2.4.3 Focus Order (A) | Tab order follows meaning; AJAX focus moved deliberately |
| 2.4.4 Link Purpose (A) | Link text alone or with context explains the destination |
| 2.4.5 Multiple Ways (AA) | Menu, search, sitemap: at least two |
| 2.4.6 Headings and Labels (AA) | Descriptive headings and labels |
| 2.4.7 Focus Visible (AA) | Visible indicator on every focused element |
| 2.4.11 Focus Not Obscured Minimum (2.2) (AA) | Focused element not fully hidden by sticky header/footer; `scroll-padding` |
| 2.5.1 Pointer Gestures (A) | Multi-point/path gestures have a single-pointer alternative |
| 2.5.2 Pointer Cancellation (A) | Action fires on up-event, can be cancelled |
| 2.5.3 Label in Name (A) | Visible label is part of the accessible name |
| 2.5.4 Motion Actuation (A) | Device-motion functions also available as UI controls |
| 2.5.7 Dragging Movements (2.2) (AA) | Slider/drag operations have a tap/click alternative |
| 2.5.8 Target Size Minimum (2.2) (AA) | >= 24x24 CSS px or sufficient spacing |

## 3 Understandable

| SC | Check in practice |
|---|---|
| 3.1.1 Language of Page (A) | `<html lang>` correct per page |
| 3.1.2 Language of Parts (AA) | Foreign-language passages marked with `lang` |
| 3.2.1 On Focus (A) | Focus does not change context unexpectedly |
| 3.2.2 On Input (A) | Input does not submit/redirect unexpectedly |
| 3.2.3 Consistent Navigation (AA) | Repeated navigation in the same order |
| 3.2.4 Consistent Identification (AA) | Same function, same name |
| 3.2.6 Consistent Help (2.2) (A) | Contact/help in the same relative place |
| 3.3.1 Error Identification (A) | Errors named in text, associated with the field |
| 3.3.2 Labels or Instructions (A) | Every input labelled; required format explained |
| 3.3.3 Error Suggestion (AA) | How to fix when known |
| 3.3.4 Error Prevention (AA) | Legal/financial/data deletion: review, confirm or reversible |
| 3.3.7 Redundant Entry (2.2) (A) | Do not re-ask what was already entered (autofill or carry over) |
| 3.3.8 Accessible Authentication Minimum (2.2) (AA) | No CAPTCHA/puzzle-only login: paste allowed, alternative offered |

## 4 Robust

| SC | Check in practice |
|---|---|
| 4.1.2 Name, Role, Value (A) | Custom widgets expose correct role/state; `aria-expanded` only when JS toggles it |
| 4.1.3 Status Messages (AA) | AJAX updates announced (`Drupal.announce`), not only visual |

## Drupal-specific failure spots

- Form API: never hand-write `aria-describedby`/`aria-required`; `#title`,
  `#description`, fieldset grouping. `#access` for permissions, `#states` for
  user-driven disclosure.
- AJAX: `Drupal.announce()` for messages, `FocusFirstCommand` after
  replacement, core dialogs instead of hand-rolled focus traps.
- Media: image fields render `alt`; decorative images `alt=""`.
- Views: exposed filters labelled; pager has accessible names; empty text.
- Theme: do not redefine `visually-hidden`, `hidden`, `js-show`/`js-hide`.
- CKEditor content: headings chosen by structure, tables with headers,
  no fake lists.
