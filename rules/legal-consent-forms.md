---
description: Legal consent — every form collecting personal data needs a required privacy/legal checkbox above the submit button
paths:
  - "**/config/sync/webform.webform.*.yml"
  - "**/modules/custom/**/*.php"
  - "**/modules/custom/**/*.module"
  - "**/themes/custom/**/*.theme"
  - "**/themes/custom/**/*.twig"
---

# Legal Consent on Forms (required by law)

This is a legal requirement, not a styling choice: never ship a form that
collects personal data (contact forms, checkout/registration forms,
newsletter signups, account forms) without an explicit consent checkbox
for the privacy policy. Pure-auth carve-out: authentication-only submits
that collect no new personal data (checkout login returning-customer
panel, guest continue) do not get the checkbox; an account-creating
register panel on the same step DOES.

## The pattern (proven on the contact webform)

- Element machine name: `legal`, type `checkbox`, `#required: true`.
- No visible label (`'#title': ''` in webform elements; a `Consent`
  `#title` in Form API elements, where the checkbox SDC shows the
  description as its text); the consent text lives in `#description`
  instead, linking both legal pages (node-ID hrefs, never aliases):
  - Webform (default language NL):
    `Ik heb de <a href="/node/5">disclaimer</a> en het <a href="/node/6">privacybeleid</a> gelezen en ga ermee akkoord.`
  - Form API (English source string via `t()` with placeholders):
    `I have read the <a href=":disclaimer_url">disclaimer</a> and the <a href=":privacy_url">privacy policy</a> and agree with them.`
- The description links the sales terms page (node 5) as "disclaimer"
  and the privacy page (node 6) as "privacy policy" — always by
  node/entity ID, never by alias/hardcoded path. In webforms use
  node-ID hrefs (`/node/5`, `/node/6`) so the link resolves in every
  language/environment (no per-language alias paths). In Form API use
  `Url::fromRoute('entity.node.canonical', ['node' => 5])` and
  `['node' => 6]` so the alias resolves per current language.
- Placement: directly above the submit button (last element before the
  actions/flexbox container), so the user encounters it before sending.
- Keep the wording factual ("I have read … and agree") — no marketing
  language in legal texts (see legal-pages skill).

Webform element shape:

```yaml
legal:
  '#type': checkbox
  '#title': ''
  '#required': true
  '#description': 'Ik heb de <a href="/algemene-verkoopsvoorwaarden">disclaimer</a> en het <a href="/privacybeleid">privacybeleid</a> gelezen en ga ermee akkoord.'
```

Form API equivalent: a `#type => checkbox` element with
`#required => TRUE`, `#title => t('Consent')`, `#weight => 90`, and the
consent sentence (with both links, via the `:disclaimer_url` and
`:privacy_url` placeholders) in `#description`, placed immediately
before the actions (`#weight => 100` on the actions element, or on the
pane's submit container in checkout panes).

### Multi-submit panes (checkout login)

- Legal lives only in the register panel:
  `$form['login']['register']['legal']`, weight 90 (register submit
  weight 100), with `#wartburg_legal_consent => TRUE` so the checkbox SDC
  renders the description as text.
- Coverage mirrors each submit's `#limit_validation_errors`: login limits
  exclude it, guest `[]` excludes it, register unlimited includes it, so
  `#required` validates. Both layers required: the rendered `required`
  attribute (native browser block) AND server `#required` (still fails
  when native validation is bypassed via form `noValidate`/curl). See
  `.claude/rules/login-pane-captcha-forms.md`.

## Verification

- Rendered page: unchecked submit is rejected with a validation error on
  the checkbox; checked submit passes validation.
- The description renders as HTML (both the disclaimer and privacy
  links are real anchors).
- The checkbox sits above the submit button in the rendered order.
- The checkbox input renders with the `required` attribute; an unchecked
  submit is rejected server-side even with native validation bypassed.
