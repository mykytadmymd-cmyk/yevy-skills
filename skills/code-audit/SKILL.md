---
name: code-audit
description: >-
  Audit a codebase for correctness, Drupal/JS patterns, duplication, security
  red flags, test gaps, and dependency health. Produces a prioritized findings
  report (HIGH/MEDIUM/LOW) with file:line evidence and a fix plan.
  Examples:
  - user: "audit this module for code quality and bugs" -> scoped findings report
  - user: "review the theme code for issues" -> theme-focused audit + fix plan
  - user: "do a code audit before merge" -> diff-aware audit with blockers
  Never use for a security-coverage drupal.org application (drupal-security-coverage-prep)
  or to auto-fix findings in the same pass (report only, then fix deliberately).
---

# Code Audit

Read-first audit. Report findings with evidence; do not refactor while auditing.
Adapted for this repo's stack: Drupal 11 (PHP/Twig/YAML), theme JS/CSS (Tailwind/SDC),
DDEV, Composer + npm.

## Scope

- If the user names a path/module/theme, audit only that scope.
- Otherwise audit the changed area first (`git diff --name-only`, then relevant files),
  then widen only when the change touches shared code.
- Exclude generated/vendor output unless asked: `vendor/`, `node_modules/`, `dist/`,
  `build/`, `.git/`, compiled assets.
- For visual/UX polish audits use `web-design-guidelines` / `frontend-design`; for a11y runtime scans use `accessibility`. This skill covers code correctness/maintainability.

## Workflow

1. **Context (2-3 lines).** Identify the target (module/theme/config), its language(s),
   entry points, and the standards that apply (Drupal coding standards, project AGENTS.md,
   theme SDC rules, accessibility/security rules).
2. **Collect signals (parallel where independent).** Read the code; run cheap checks:

```bash
# Changed files / scope
git diff --name-only -- <path>

# PHP syntax (per file, via web container)
ssh web php -l $DDEV_DOCROOT/modules/custom/<module>/<file>.php

# Drupal/PHP static checks (when configured)
ssh web ./vendor/bin/phpcs --standard=Drupal,DrupalPractice <path>
ssh web ./vendor/bin/phpstan analyse <path>

# JS/CSS build signal (theme)
cd www/themes/custom/<theme> && npm run build
```

Skip a tool if it is not installed/configured; note it as "not run" (not "clean").
3. **Review these categories.** Record only evidenced findings:

- **Correctness/logic**: broken conditions, null/empty edge cases, wrong API usage,
  missing return/validation, Drupal render/cache correctness (cache metadata, invalidation).
- **Security**: trust-boundary issues (unescaped output, raw SQL, missing access checks,
  unsafe file handling, secrets). Use the `security` skill for depth; don't duplicate guesses.
- **Drupal patterns**: DI (no `\Drupal::` in services), typed code, hook/service boundaries,
  config/schema issues, cache contexts/tags/max-age, entity/query access.
- **Frontend (Twig/JS/CSS)**: semantic/accessible markup, no jQuery-new-code, behavior
  attachment (`Drupal.behaviors`/`once`), BEM/low specificity, no duplicated component logic.
- **Duplication/maintainability**: real repeated logic/constants worth extracting (not cosmetic).
- **Tests/verification**: missing or weak coverage for changed behavior; note the smallest
  valuable test to add. Treat "build passed" as not verification.
- **Dependencies**: `composer audit` / `npm audit --omit=dev` only when relevant; flag
  actionable vulns, not noise.

4. **Classify severity** by impact, not taste:
   - HIGH = bug/security/data-loss/access issue, or blocks merge/deploy.
   - MEDIUM = likely defect, maintainability risk, missing important coverage.
   - LOW = small consistency/style improvement.

## Finding format

One finding per line, evidence first:

```
- [HIGH|MEDIUM|LOW] <short description> — `<file:line>` (and `<file:line>`)
  Why: <impact>  Fix: <smallest safe fix>  Verify: <command/check>
```

Max ~15 findings per category; merge duplicates. No prose preamble, no generic praise.

## Report

```md
# Code Audit Report

**Scope:** <path/module/theme>  **Stack:** <Drupal 11 / theme JS/CSS / ...>
**Findings:** <N> (<H> high, <M> medium, <L> low)
**Checks run:** <commands/tools>  **Not run:** <tool + reason>

## High
## Medium
## Low

## Fix plan (ordered)
1. <blocker/correctness first>
2. <security>
3. <tests>
4. <cleanup>

## Verification
- [ ] Relevant tests pass
- [ ] phpcs/phpstan clean for touched code (or baseline unchanged)
- [ ] Build/assets rebuilt if frontend changed
- [ ] Behavior verified on the real page/command
```

Omit empty severity sections. If no issues: state "No evidenced issues found" and list
what was checked and any residual risk/not-run areas.