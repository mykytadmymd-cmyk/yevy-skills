---
name: gdpr-privacy
description: >-
  Implement and audit GDPR/EU privacy for websites and stores: lawful bases,
  consent and cookies, privacy notices, data-subject rights, breach response,
  records (RoPA), DPIA and processor contracts.
  Examples:
  - user: "draft/review our privacy notice" -> Art. 13/14 notice from a real processing map
  - user: "audit our cookie banner" -> tracker inventory + fresh-state consent test
  - user: "customer asks for all their data" -> DSAR workflow with deadline tracking
  - user: "we had a data breach" -> Art. 33/34 qualification + 72h clock
  Never present output as legal advice or certified compliance; technical
  security controls live in the security skill, and code-level evidence audits
  live in the gdpr-audit skill.
---

# GDPR & EU Privacy (tiny)

Distilled from 36 sources incl. ecabanerof eu-privacy-notice/eu-cookie-policy,
mukul975 privacy-data-protection + Anthropic-Cybersecurity GDPR skills,
github `gdpr-compliant`, lawve breach sentinel, legalquants notice
generator, mastepanoski GDPR audit, sushegaad GRC. **Not legal advice** —
publication decisions need counsel/DPO review.

## Start with the processing map

Build the map before writing or auditing anything; find against it second.
Per flow record: `data + source | purpose | lawful basis + rationale |
recipients/roles | transfers + mechanism | retention or criteria |
evidence`, marked verified / operator-reported / unresolved. Separate flows
that use different legal bases. Source from real evidence: forms, accounts,
checkout, newsletters, logs, analytics, embeds, vendor contracts, settings.
Redacted evidence only — keep credentials and customer records out of drafts.
Territorial scope first (Art. 3): establishment, targeting, or monitoring in
the EU decides applicability; check EU GDPR, UK GDPR, Swiss FADP separately.

Principles (Art. 5): lawfulness/fairness/transparency, purpose limitation,
data minimization, accuracy, storage limitation, integrity/confidentiality,
accountability (be able to *demonstrate* all of it).

## Lawful bases & consent

Six bases (Art. 6): consent, contract, legal obligation, vital interests,
public task, legitimate interests (document the balancing test). Valid
consent (Art. 4(11)): freely given, specific, informed, unambiguous —
active opt-in, no pre-ticked boxes (Planet49, C-673/17); withdrawal as easy
as giving; keep an audit trail of who/when/what/version. Cookie/tracker
consent additionally needs the *device-access* rule satisfied per market
(ePrivacy Art. 5(3) / national versions) — a CMP setting or "cookieless"
claim never by itself establishes an exemption.

**Site requirement — privacy checkbox on data-collection forms (required by law):**
every form that collects personal data (contact, checkout, registration,
newsletter, account forms) MUST include a required consent checkbox
machine-named `legal`, placed directly above the submit button, with no
visible label — the consent text lives in the element description and
links to the privacy policy ("Ik heb het privacybeleid en de disclaimer
gelezen en ga ermee akkoord.", privacy page linked). Unchecked submit
MUST fail validation. This is the project's implementation of the
specific/informed/unambiguous consent above for form data; never ship a
data-collection form without it. Reference pattern:
`.claude/rules/legal-consent-forms.md`. Checkout login step exception:
pure-auth returning/guest submits collect no new data and carry no
checkbox; the account-creating register panel does
(`.claude/rules/login-pane-captcha-forms.md`).

## Privacy notice (Art. 13/14)

Controller identity (+ representative/DPO/joint controller where applicable),
per-processing purposes and legal grounds, recipients, international
transfers with safeguards, retention periods or criteria, rights (Art. 21
objection presented explicitly and separately), complaint route to a
supervisory authority, which data is required vs voluntary, automated
decisions (Art. 22) where relevant. Short notice at the point of collection
linking to the full notice; required local-language version missing =
publication blocker. Verify current official sources per market and record
provision + date checked; flag unknowns as **hold for verification** instead
of inventing bases, retention periods or transfer mechanisms.

## Drafting legal pages (boring & correct)

When asked to create/update a legal page (privacy, cookie, terms), use the **legal-pages** skill for intake, templates and workflow. Non-negotiables here:

- Boring wins: plain factual sentences, no stylized/marketing/warm phrasing ("we value your privacy", "in plain language we explain" flourishes), no invented facts.
- Never invent: retention years, processor names, DPO, transfer mechanisms, legal bases per purpose, company details. Mark unknowns hold-for-verification with the exact missing fact.
- Contact routing per operator decision (default: contact form; email only if explicitly approved/supplied).
- Draft from the processing map (above), in the site's language(s); translations keep tokens/URLs/machine values untranslated.

## Cookies & tracking audit

Inventory every terminal operation (cookies, local storage, pixels,
embeds, SDKs): `identifier | provider/domain | first/third party | purpose |
duration | trigger + consent state | exemption + reason | evidence`.
Distinguish embedded resources from plain hyperlinks, enabled tags from
dormant config; assess hosted checkout/account surfaces per domain.
Test on staging in a fresh state: nothing non-exempt fires before consent;
rejection is visible, choices granular, withdrawal as easy as acceptance.
Record market-specific behaviour separately; runtime unavailable → write
the test plan, don't declare compliance.

## Data-subject rights & DSAR (Art. 12–22)

Access (Art. 15), rectification, erasure, restriction, portability
(structured, commonly used, machine-readable), objection (absolute for
direct marketing), automated-decision safeguards. DSAR workflow: intake →
proportionate identity verification → search *all* systems incl. processors
and logs → compile → deliver within **one month** (extendable +2 for
complexity, tell the requester). Fees only for manifestly unfounded or
excessive requests. Track deadlines per request from day one.

## Security, design defaults (Art. 25/32)

Privacy by design and by default: most privacy-protective settings without
user action. Technical/organizational measures appropriate to risk:
encryption/pseudonymisation, confidentiality/integrity/availability,
restore capability, regular testing — implement via the security skill;
this skill states the obligation.

## Breach response (Art. 33/34)

Qualify first: personal-data breach + risk to rights/freedoms?
Controller notifies the supervisory authority **≤ 72h after becoming aware**
unless unlikely to risk individuals; processors notify the controller
without undue delay (their contract clock is shorter — know it). High risk
→ communicate to affected subjects without undue delay. Document **all**
breaches (facts, effects, remediation) even when not notifiable. Intake
facts before theories: what happened, when detected, data/categories,
approximate volume, containment. Emergency path beats completeness.

## Records, DPIA, processors, children

- **RoPA (Art. 30)**: living records of processing per controller/processor
  role (purposes, categories, recipients, transfers, retention, security
  measures); the <250-employee exemption is narrow — don't rely on it.
- **DPIA (Art. 35)**: required when processing is likely high-risk
  (systematic extensive evaluation, large-scale special categories,
  systematic public monitoring). Assess necessity/proportionality, risks,
  and mitigations; consult the authority (Art. 36) if residual risk stays high.
- **Processors (Art. 28)**: contract governs subject-mass, duration,
  confidentiality, sub-processor approval, assistance with rights/DPIAs,
  delete-or-return at end, audit rights. Inventory yours (hosting, payment,
  analytics, email) — a public provider claim ≠ verified entity/role/config.
- **Children (Art. 8)**: information-society services offered directly to a
  child need consent from the holder of parental responsibility below the
  member-state age (16 default, lowered to 13–16). Age assurance must be
  proportionate, not maximal data collection.
- **Transfers**: EEA adequacy, or safeguards (SCCs) + transfer assessment;
  record mechanism per flow in the map.

## EU-adjacent awareness

DSA: notice-and-action/illegal-content duties apply to hosting services and
marketplace trader traceability — relevant only if the site is a platform.
EU AI Act: risk-based duties for AI systems (transparency for chatbots/
generated content, high-risk obligations) — flag AI features for review,
don't improvise compliance. Both are awareness lines, not checklists here.

## Drupal/Commerce implementation

- Inventory every form/flow actually present (contact, checkout, accounts,
  newsletter, comments, analytics, embeds such as maps/video) and map each
  to basis, recipients (hosting/payment/analytics processors), retention.
- Consent-manager categories (e.g. Klaro) must match the tracker inventory 1:1; verify with a
  fresh-profile staging test that nothing non-exempt loads before consent.
- Commerce order/customer data: retention per tax/commercial record duties
  (legal-obligation basis) vs marketing consent (separate, separable).
- Footer/cookie-banner links go to the privacy + cookie pages; the notice
  text must match the map — update both together when processing changes.
- Logs/analytics: minimize identifiers, define retention, exclude
  credentials/tokens from logs entirely.

## Report shape

Scope + standard (articles/regimes checked, dates) · processing map ·
findings per article with evidence · `hold for verification` items with the
exact missing fact and safe check · implementation checklist. Approval or
publication is a separate action from drafting.
