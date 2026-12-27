---
name: legal-pages
description: >-
  Create or update legal pages (privacy policy, cookie policy, terms) for a
  website: intake of site facts, processing-map-based drafting in plain
  factual ("boring and correct") language under EU GDPR/ePrivacy, Dutch/
  English templates and clause bank, translation rules, CMS application and
  rendered-page verification. Use when asked to "create me a legal page for
  site X", draft/update a privacy or cookie policy, or fix a legal page.
  Examples:
  - user: "Create me a legal page for site X" -> intake, map, draft, verify
  - user: "Update our privacy policy" -> gap analysis vs map, revised text
  - user: "Add a cookie policy page" -> inventory-based cookie template
  Never present output as legal advice or certified compliance; publication
  needs counsel/DPO review (see gdpr-privacy for the law).
---

# Legal pages (boring & correct, EU law)

**Not legal advice.** This skill drafts accurate, plain legal texts from
verified site facts. Publication decisions need counsel/DPO review.

## The style law (non-negotiable)

Legal content is **boring and correct** by EU law:

- Plain factual sentences. One claim per sentence. No stylized, warm,
  marketing or literary phrasing ("we value your privacy", "in plain
  language we explain", "your journey", emojis, superlatives).
- Defined terms used consistently (controller, processor, user,
  personal data). Headings plain and numbered. Dates explicit
  ("Laatst bijgewerkt: <date>"), never relative ("recently").
- Numbers only when verified (retention periods, response times). When a
  fact is unknown, write the *criterion* ("zolang de wet vereist") and
  log a hold-for-verification item — never invent years, processor names,
  a DPO, transfer mechanisms, or legal bases.
- Translations: translate human text only. Never translate tokens, URLs,
  machine names, enum values, or schema/enum terms. Source language per
  site default; every published language needs a complete version.

## Default deliverable set

"Create the legal pages" (or naming one page) means the full set the site actually needs, verified against its modules:

- **Privacy policy** — always.
- **Cookie policy** — always when cookies/trackers exist (virtually always); categories must match the CMP configuration exactly.
- **Terms of sale** — when the site sells (shop/checkout present); skip for brochure/contact-only sites, and say so in the report.

Verify against the running site, not assumptions: enabled modules (`drush pm:list`), CMP services/purposes config, and a fresh-profile browser inventory (cookies + third-party origins before/after consent). If banner texts, links or categories mismatch the pages, fix the banner configuration in the same pass (active config, then export — see config-management rules) and re-verify in a fresh profile.

## Intake: facts required before drafting

Gather (ask the operator only for what the site/CMS cannot show):

1. **Controller**: legal name, establishment address, enterprise/VAT number
   if published, DPO if one is actually appointed (never invent one).
2. **Contact route** (operator decision): contact form (default), email
   address if explicitly approved, or both. Record the decision; the text
   must match it exactly (no stray addresses, no mailto templates).
3. **Languages** published, and which is the default.
4. **Flows present on the site** (discover, don't assume): contact forms,
   accounts/registration, shop/checkout/payments, comments, newsletter,
   analytics/advertising embeds, social embeds, logs. For each:
   data + source, purpose, basis rationale, recipients/processors,
   retention or criterion, transfers. Build the map per **gdpr-privacy**.
5. **Processors actually used**: hosting, payment provider, mail,
   analytics, CMP — names + processing country where known.
6. **Specials**: children as audience, automated decisions/profiling,
   transfers outside EEA, countries targeted (competent supervisory
   authority for complaints).

Discovery in Drupal: fetch the live pages (homepage, footer links, forms,
checkout), list enabled modules (`drush pm:list`), find privacy/cookie/
contact nodes and aliases, read existing texts before rewriting.

## Workflow

1. **Map** every flow (gdpr-privacy processing map; mark each fact
   verified / operator-reported / unresolved).
2. **Draft** from the templates below, in the site's default language,
   headings as H2 (the theme supplies the single H1 from the page title).
3. **Translate** human text per language version; keep tokens/URLs fixed.
4. **Apply** to the CMS (Drupal: set the paragraph/body field preserving
   its format; never hand-edit rendered HTML files). Keep a copy of the
   exact text in the project scratch area (`.ai/` in this workspace).
5. **Verify rendered** (see checklist) and report holds explicitly.

## Privacy policy template (fill from the map; delete N/A sections)

Adjust section titles to the site language; keep this order:

1. **Controller identity + contact.** Legal name, address, contact route
   (form link; email only if approved).
2. **Data per flow** — bullets by flow (contact form incl. platform-stored
   submission date/time; account/orders; payments: what the controller
   receives vs what the payment provider processes; comments;
   technical/log data; cookies → referral to the cookie policy, no chapter).
3. **Purposes and legal bases** — one bullet per purpose with its basis and
   one-line rationale:
   - contract/pre-contractual (orders, accounts, customer service);
   - legal obligation (invoicing, bookkeeping, tax);
   - legitimate interests (security, fraud prevention — state the interest
     and why it outweighs, briefly);
   - consent (non-essential cookies, marketing — withdrawable).
   Never list bases that don't apply (e.g. public task for a shop).
4. **Recipients/processors.** Categories or names + role; "we never sell
   personal data"; processor agreements exist. Name payment/hosting
   providers actually used.
5. **Transfers outside the EEA.** State reality: EEA-only, or safeguards
   (standard contractual clauses) where a processor is outside the EEA.
   Never claim a mechanism you haven't verified.
6. **Retention.** Per category: period or criterion tied to a duty
   ("wettelijke boekhoudkundige bewaarplicht", "tot intrekking van
   toestemming", "zolang nodig voor behandeling"). Exact years only if
   confirmed by operator/accountant.
7. **Your rights.** Access, rectification, erasure, portability,
   restriction, objection (legitimate interests: with reason; direct
   marketing: always, free, unconditional), withdraw consent. Exercise
   route (form/email per intake decision); free; response within one
   month; identity confirmation may be requested.
8. **Complaints.** First contact us via the stated route; always the right
   to complain to the supervisory authority of establishment/targeting.
   Belgium example: *Gegevensbeschermingsautoriteit (GBA),
   Drukpersstraat 35, 1000 Brussel, www.gegevensbeschermingsautoriteit.be*.
**Cookies:** no dedicated chapter — refer to the cookie policy from the
   data list (section 2) with a plain link ("see our cookie policy").
9. **Changes.** What may change, where notice appears, last-update date
    (top of page; make the text about the date match where it stands).

## Cookie policy template (short)

Per CMP category actually configured (verify against tracker inventory,
gdpr-privacy skill): name, purpose, provider/first-third party, duration.
Plus: how consent is given/withdrawn (reopen preferences), and that
essential cookies serve only the requested service. Nothing loads before
consent except strictly necessary storage — verify, don't assert.

## Terms pages (structure only — counsel territory)

For terms of sale/use, provide only the skeleton (parties, scope, accounts,
orders/payments, delivery, liability, applicable law) with bracketed
fact prompts. Prices, taxes, delivery, returns/withdrawal periods and
liability caps are legal/accounting facts: mark **hold for verification**
and require counsel review before publishing specifics.

## Clause bank (short, safe formulations — adapt nouns, keep boring)

- Controller: "<Legal name>, <address>, is the controller for the
  processing described in this policy."
- Contact form route: "Contact us via <link>contact form</link>." /
  Email (only if approved): "The controller's email address is <address>."
- No sale: "We never sell personal data."
- Processors: "We only share data with processors needed to provide our
  services, under written agreements, and only as far as necessary."
- Transfers: "Processing takes place within the EEA. If a processor
  processes data outside the EEA, this happens only with appropriate
  safeguards and limited to what is necessary." (verify before use)
- Retention criteria: "kept for as long as needed for the purpose and,
  where a legal duty applies, for the statutory retention period;
  afterwards deleted or anonymised."
- Rights exercise: "Requests are free of charge; we respond within one
  month and may ask for information to confirm your identity."
- Marketing objection: "You may object to direct marketing processing at
  any time, free of charge and without giving reasons."
- Changes: "The date at the top of this page is the date of the last
  update."

## Verification checklist (rendered page, every language)

- [ ] Single H1 (theme title); body uses H2/H3 only; heading outline sane
- [ ] No placeholder brackets `[…]`, no generator attributions/footers
- [ ] Contact route matches the intake decision (no stray emails/mailtos)
- [ ] Every flow in the processing map appears; every claim in the text is in the map
- [ ] Links resolve (contact form, cookie policy); date present and consistent
- [ ] No invented facts: retention years, processors, DPO, transfers, bases all traced or held

## Report shape

Scope + sources checked · processing-map summary · inconsistencies fixed
(numbered) · holds for verification (exact missing fact + safe check) ·
files/nodes changed · verification evidence. State plainly: drafting
review, not legal advice; production publication is a separate action.
