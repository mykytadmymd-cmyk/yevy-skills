---
description: Checkout login pane multi-submit forms — one form, per-submit #limit_validation_errors decide captcha/legal validation; exactly one FriendlyCaptcha element, relocated by JS
paths:
  - "**/themes/custom/**/*.theme"
  - "**/themes/custom/**/*.src.js"
  - "**/themes/custom/**/*.twig"
  - "**/modules/custom/**/*.module"
  - "**/modules/custom/**/*.php"
---

# Checkout login pane: multi-submit captcha/legal forms

Implementation anchors: the `wartburg.theme` login block in
`wartburg_form_alter` (guarded by form ids `commerce_checkout_flow*`,
`#step_id === 'login'` and `isset()` on the login fieldsets) and
`checkout-page.src.js` (`activateLoginPanel`/`attach`). The Commerce login
step (`Login.php` is contrib) is cited here for behaviour only, not paths.

## 1. One form, three panels

The step is ONE form (`commerce_checkout_flow_multistep_default`,
`#step_id 'login'`); `$form['login']` holds the `returning_customer` /
`register` / `guest` fieldsets. Twig renders the elements wholesale —
never enumerate children.

| Submit | `#limit_validation_errors` | Captcha | Legal |
|---|---|---|---|
| Login | `[['login', 'returning_customer']]` | validated | n/a (in `register`, excluded) |
| Register | none (unlimited) | validated once | `#required` validates |
| Guest continue | `[]` | not validated | not validated |

Why the login submit validates the captcha: the limit section is a prefix
of the element parents `[login, returning_customer, captcha]` —
`Captcha::limitValidationErrorsCoverCaptcha`. Guest `[]` means neither
captcha nor legal runs: captcha-free guest checkout by design. Rule of
thumb: before adding captcha/legal/antibot to any multi-submit form, map
each submit's `#limit_validation_errors` against the element's parents.

## 2. Exactly one captcha element

Two `#type: captcha` elements break the form:

- Every widget injects a hidden input named `frc-captcha-solution` (same
  name in each panel); the server reads that single request parameter.
- Captcha's process stores a singular `captcha_info` in form state, and
  the local verifier burns each puzzle on first use (replay): a second
  element's solution is already spent or overwrites the first.

Never `CaptchaPoint`/`enable_globally` for such forms: automatic placement
lands top-level before actions (outside the panels), and a login-style
limited submit then skips validation entirely — a bypass, not a fallback.

## 3. DOM facts + relocation

- The captcha is `FIELDSET.captcha.captcha-type-challenge--friendlycaptcha`
  inside `.fieldset-wrapper`. Hide `.captcha__title` + `.description`
  scoped `.checkout-login .captcha` (the legend class is `captcha__title`
  here, not `.fieldset-legend`).
- Submits are direct children of `.fieldset-wrapper` (no `.js-form-item`
  submit wrapper). The legal checkbox wrapper is `DIV.checkbox`:
  `closest('.checkbox, .js-form-item, .form-item')` lands there, while
  `closest('.js-form-item')` alone would resolve to the whole fieldset.
- The owning SDC behaviour (`checkout-page.src.js` `activateLoginPanel`)
  relocates the single `.captcha` node on EVERY activation, before height
  measurement: before the legal wrapper if present, else before the
  submit. Guard the target is inside the incoming `[data-login-panel]`;
  never relocate into the guest column (it sits outside the panels).
- A DOM move preserves the widget instance state and the
  `frc-captcha-solution` value (verified live).
- No-JS fallback: both panels are visible, the widget sits in
  `returning_customer` and still submits with the one form.

## 4. Error-panel traps

- A captcha error server-renders inside `returning_customer` even on a
  failed register submit.
- A captcha-only failure may render NO inline panel error at all, only
  the top banner (this theme: `.message_type--error`).

Prefer panels with errors outside `.captcha`, and restore the attempted
panel via attempt tracking (mechanics in the drupal-javascript skill,
"Form submit & keyboard guards").

## 5. Persistence and stacks

- `captcha.settings` `persistence=1` = skip once per form instance (per
  solved `captcha_sid`; widget AND validator omitted on rebuild after a
  solve — upstream-asserted). Token replay is separately blocked: the
  puzzle is burned and the session token is `SOLVED`/NULL after a solve.
- `SHOW_ALWAYS` is the stricter site-wide override (it affects the
  contact form too).
- The contact webform stacks captcha + honeypot + antibot; checkout login
  previously had none (the antibot form list does not include
  `commerce_checkout_*` or `user_login_form`; honeypot
  `protect_all_forms=false`).

Legal pattern: `.claude/rules/legal-consent-forms.md`. Attempt tracking
and Enter mechanics: `.claude/skills/drupal-javascript/SKILL.md`.
