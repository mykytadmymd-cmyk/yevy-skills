---
name: gdpr-audit
description: >-
  Technical GDPR audit of code, config, schemas, modules, and plans. Builds a
  processing map, then reports evidence-based findings with GDPR article
  citations, severity, confidence, and fixes. Use for repo/feature privacy
  reviews, pre-DPIA scoping, or vendor/SDK integration checks.
  Examples:
  - user: "run a GDPR audit on this module" -> processing map + findings report
  - user: "review this form/checkout flow for GDPR" -> flow-level evidence gaps
  - user: "check this schema for personal data risks" -> minimization/retention findings
  Never use to declare "GDPR compliant/non-compliant" or give legal advice; use
  gdpr-privacy for obligations/process and legal-pages for drafting notices.
---

# GDPR Audit (technical)

Evidence-based audit of provided materials. Output is a **technical GDPR audit**,
not legal advice and not a compliance determination.

## Scope first

State before findings:
- Materials reviewed (paths/files/commit/plan) and date.
- Excluded (vendor/node_modules/generated assets/tests, unless in scope).
- Assumptions (controller/processor role if unclear).
- Missing context (DPA, RoPA, retention policy, notice text, consent records).

## Workflow

1. **Build a processing map (before findings).** For each flow:
   `activity | data categories | subjects | purpose | lawful basis (claimed/inferred/unclear) | recipients/processors | transfer/region | retention (claimed/inferred/unclear) | evidence`.
   Sources: routes/forms/controllers, entities/schemas/fields, config, webform/commerce flows,
   logs, mail, analytics/SDK embeds, cron/queues, external HTTP calls, IaC/env.

2. **Detect issues against the map.** Check what applies:
   - minimization/purpose limitation (collect only needed fields; no extra tracking);
   - lawful basis/consent (consent recorded, withdrawable; no pre-checked; legal checkbox on data-collection forms);
   - transparency (notice/point-of-collection text matches actual data use);
   - retention/deletion (storage, backups, logs, queues have limits/purge path);
   - data-subject rights path (export/rectify/erase/restrict/objection feasible);
   - security of personal data (access control, encryption in transit/at rest as applicable, secrets/logging);
   - processors/transfers (SDKs/SaaS, regions, DPA/SCC evidence gap);
   - special categories/children/profiling/automated decisions -> escalate and flag DPIA need.

3. **Emit findings (one per gap).** Do not invent policy gaps without evidence of
   processing + a missing expected control.

## Finding schema

```
- [CRITICAL|HIGH|MEDIUM|LOW] F-<n> <title> — <confirmed_issue|likely_issue|evidence_gap|advisory> (confidence: high|med|low)
  Articles: <Art. ...>  Data/subjects: <...>  Activity: <...>
  Evidence: `<file:line or config key>` — <snippet/observation>
  Risk to rights: <concrete impact on person>
  Fix: <smallest effective change>
  Verify: <what would confirm closure>
```

Severity = rights risk + confidence (Critical = clear high-risk violation). An
`evidence_gap` needs positive evidence of processing AND a missing control.

## Report

```md
# GDPR Audit Report
## Scope
## Processing map
## Findings (Critical -> Low)
## Evidence gaps / needs verification
## DPIA / next actions
## Disclaimer
This is a technical GDPR audit of the provided materials. It is not legal advice
and does not constitute a compliance determination. Consult a qualified DPO/lawyer
for legal decisions.
```

Use `gdpr-privacy` for the obligation model and `legal-pages` for notice/cookie text.