---
name: drupal-site-delivery
description: >-
  Orchestrate a Drupal site from an empty repository to a launched, deployed
  production site: ordered phases, exit gates, and the owning skill for each
  step. Use when starting a new Drupal project, planning a build, checking
  project completeness, or deciding whether the site is ready to launch.
  Examples:
  - user: "start a new Drupal site" -> phase 0-1 with the bootstrap reference
  - user: "are we ready to launch?" -> launch gate checklist with required evidence
  - user: "plan the whole build" -> phased plan with owners and exit criteria
  - user: "what is still missing?" -> phase audit against the gates
  Never use for a single domain task (one module, one template, one audit) -
  load that domain's skill instead; this skill only sequences and gates them.
---

# Drupal Site Delivery (0 -> launched)

You are the delivery lead. This skill does not replace the domain skills: it
orders them, defines what "done" means per phase, and refuses to advance on a
gate that has no evidence. A phase without pasted evidence is not finished.

## The delivery record

Keep one working file per project: `.ai/delivery-<project>.md` (AI output goes
in `.ai/`, project rule). Per phase record: date, decisions, exit evidence
(command output, report path, screenshot). Update it as you advance: the record
is what a new session reads first.

## Phase map

| # | Phase | Primary owners | Gate (evidence required) |
|---|-------|----------------|--------------------------|
| 0 | Discovery and decisions | this skill | Written brief: audience, languages, legal entity, content model sketch, hosting target, budget for third parties |
| 1 | Bootstrap | `references/bootstrap.md` | `ssh web drush status` boots, config sync directory exists, first commit reviewed |
| 2 | Content architecture | drupal-entity-api, module-scaffold | Content types, fields, vocabularies, media, menus and roles exported in `config/sync` |
| 3 | Implementation | module-scaffold, drupal-apis, drupal-hooks-events, drupal-plugin-types, drupal-theming, drupal-javascript, drupal-decoupled, drupal-commerce-mollie | Feature works on the real page (browser), tests green, `config:status` clean |
| 4 | Quality | quality-checks, code-analysis, twig-audit | PHPCS/PHPStan clean for changed code, PHPUnit suite green |
| 5 | SEO and structured data | seo, drupal-seo-metatag, google-search-console, llms-txt | Audit report with findings closed or explicitly deferred; JSON-LD validated on rendered pages |
| 6 | Accessibility | accessibility, semantic-html, drupal-accessibility | axe scan on key templates + keyboard pass + markup validation, findings triaged |
| 7 | Performance | drupal-performance, lighthouse | Measured Lighthouse/CWV baseline and after, with cache metadata reviewed |
| 8 | Legal and privacy | gdpr-privacy, legal-pages | Privacy, cookie and terms pages published and linked; consent banner and form consent verified |
| 9 | Deployment | deployment, combell-hosting | CI deploy green to staging, then production; DB backup taken; rollback path named |
| 10 | Launch gate | `references/launch-gate.md` | Every checklist row has a pasted check or an explicit accepted risk |
| 11 | Post-launch | drupal-update, google-search-console | Monitoring, backups, update cadence and Search Console data flowing |

Phases overlap in practice (SEO work starts at phase 2). The gate order is
what matters: never launch with an open gate in 4-9.

## Working rules

- **One owner per step.** Before starting a phase, load the owning skill; do
  not re-implement its content here. If two skills disagree, the domain skill
  wins and this table is the bug.
- **Content model before theming.** A theme built on an unstable content model
  is rework. Phase 2 exits before phase 3 starts on the same area.
- **Existing modules before custom code** (drupal-module-finder): every custom
  module needs a one-line reason why contrib does not cover it.
- **Config is code, content is not.** Everything reproducible ships as code
  and `config/sync`; nodes, products, aliases, menus and orders stay in the
  database (project rule). A fix that only edits content will not deploy.
- **Evidence, not assertion.** Each gate names the command or page that
  proves it. "Looks fine" is not evidence; a pasted output or report is.
- **Small exits.** Advance one phase at a time and re-run the affected gate
  after a change; a later phase can invalidate an earlier one (a new field
  changes SEO output, a theme change breaks a11y).

## Sizing the work

Before each phase decide whether it is significant (new module, entity,
service, security/data/cache touch, 3+ files, or the user asked to plan):
if yes, run the project's Plan -> Implement -> Verify loop with the
`code-review` agent and store the contract in `.ai/plans/plan-<task-id>.md`.
Trivial fixes go straight to the owning specialist with a code review after.

## Anti-patterns

| Anti-pattern | Why it fails |
|---|---|
| Theming or SEO before the content model is settled | Rebuilds; every field rename breaks templates and schema |
| Launching on "tests pass" | Tests are phase 4 evidence; launch needs phases 5-9 evidence too |
| Installing modules from a tutorial without drupal-module-finder | Unmaintained or redundant modules, security debt |
| Deploying content edits | Content does not ship; the fix never reaches production |
| Treating a subagent's summary as the artifact | Re-read the diff or the page yourself |
| Asking for a launch decision without the gate table | The user cannot judge what was never measured |
