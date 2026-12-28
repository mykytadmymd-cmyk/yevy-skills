---
name: browser-verification
description: >-
  Verify pages and interactions in a real browser without being fooled by a
  shared Playwright MCP browser: tab contention, consent banners, anonymous
  state, honeypot timing, incomplete DOM selectors, typing under AJAX, axe-core
  injection. Use before trusting any browser probe, screenshot or "the page works".
  Examples:
  - user: "test the contact form in the browser" -> isolated tab, consent/timing guards, real evidence
  - user: "screenshot says wrong page" -> tab-contention/URL-guard diagnosis
  - user: "run axe in browser" -> inject axe from workspace, not /tmp
  Never use for writing Playwright test files (drupal-playwright-test) or for
  interpreting screenshot design (screenshot-analysis).
---

# Browser Verification

Browser checks are evidence only when the probe provably ran on the right page in
the right state. This skill is the guard set for Playwright MCP (or any shared
browser) on this project. It complements the `playwright-testing` skill; the
project's `verify-<site>` skill, when present, owns the exact recipes.

## 1. Tab contention (shared MCP browser)

Multiple agent sessions share one browser; the server's "current page" follows the
last active context, not your last selection. Symptoms: URLs change between your
calls, refs expire mid-flow, screenshots show another session's page.

- Create your own `isolatedContext` tab and name it per task.
- `tabs select` **immediately before each action batch**, never once at the start.
- Guard every `evaluate` with a URL check:
  `if (!location.href.includes('/expected-path')) return {wrongPage: location.href};`
- Read the screenshot back and confirm page identity before trusting it.
- Best fix: run the whole multi-step scenario atomically in one
  `run_code_unsafe` script that creates its own context/page and returns JSON
  evidence. That is immune to tab switching.
- Close only your own tabs, highest index first; never close unknown contexts.
- Treat unexplained navigation as contention, not site behavior.

## 2. Anonymous state is not the default state

The shared profile is logged in and may hold a cart item, so `/cart` never shows the
empty-cart page there. For anonymous checks (empty cart, guest checkout, consent
banner) open an isolated context first.

Consent banners (Klaro) overlay a fresh profile and intercept clicks:
`#klaro button.cn-decline` (or the accept button) before interacting. If a click
times out with "subtree intercepts pointer events", look for the banner first.

## 3. Timing gates, antibot, and captcha

- Forms protected by Honeypot reject submits faster than `honeypot.settings:time_limit`
  (5 s here), and Perimeter bans the IP on rejection. A sudden site-wide 403
  "has been banned" after an add-to-cart is this, not an outage: check
  `drush watchdog:show` for Perimeter/honeypot before debugging the page.
- Wait >6 s after load before submitting protected forms in automated runs.
- Prefer real mouse movement and waits over instant programmatic submits.
- Antibot/captcha-protected forms cannot be auto-submitted headless (antibot redirect to `/antibot`, FriendlyCaptcha `.HEADLESS_ERROR`): verify required/validation via rendered attributes and form-build probes instead of browser submits. Real mouse movement + waits help antibot time checks, not captcha solving. Headless is fine for render/unsolved/relocation checks; a solved-captcha submit path needs a real browser.

## 4. Query for every control shape

`querySelectorAll('button')` misses real controls. Drupal and contrib forms use:

```js
document.querySelectorAll('button, a, input[type=submit], input[type=button], [role=button]')
```

and for inputs read `value`, not `innerText`. Never declare "the control is missing"
from a button-only query; confirm with a real click.

## 5. Typing under AJAX

Timed key injection (`pressSequentially` with a delay) can scramble input
(`KOPPEL` → `OELPPK`) when keystrokes race heavy AJAX renders. Use per-character
`keyboard.press` + snapshot when the result matters, or set the value and dispatch
the events the widget listens for.

## 6. Theme CSS only exists where the theme renders

Admin routes (`/user/*`, `/admin/*`) render in the admin theme (Gin/Claro): computed
styles there say nothing about the front theme. Before trusting a computed style,
assert the theme's stylesheet href is present in the head. Verify frontend CSS on a
front-theme page (for example `/contact`).

## 7. axe-core injection

The Playwright server runs in another container and cannot see your `/tmp`. Copy
`axe.min.js` into the workspace first (for example `.ai/axe.min.js`) and inject that
absolute path. `page.addScriptTag({ path: '/tmp/axe.min.js' })` fails with ENOENT even
when the file exists for you.

## 8. What to capture as evidence

- The exact URL and HTTP status of the page the probe ran on.
- The DOM assertion *and* the visual/geometry check for anything layout-related
  (bounding boxes, `scrollWidth == clientWidth`) — DOM assertions miss min-content
  overflow.
- Console errors.
- Screenshots at the viewports that matter (desktop + 390px mobile). For scroll/overlay issues also check a short viewport (e.g. 390x500) and assert which element actually scrolls (`overflow` + `scrollHeight > clientHeight`) and that nothing is clipped.
- If the correct mobile behavior is a product decision (what scrolls/stays visible/collapses), ask the user instead of guessing.
- For forms: the submitted values and the resulting state, not just "clicked".

## Checklist

- [ ] Own isolated context, tab selected right before acting.
- [ ] URL guarded in every evaluate; screenshot identity confirmed.
- [ ] Consent banner handled; anonymous state intentional.
- [ ] Timing gates respected (honeypot > 6 s).
- [ ] Full selector set used; input values read.
- [ ] Theme stylesheet presence asserted before judging theme CSS.
- [ ] axe file inside the workspace.
- [ ] Evidence includes URL, status, DOM + geometry, console, screenshot.

