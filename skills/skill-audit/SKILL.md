---
name: skill-audit
description: >-
  Audit local agent skills (SKILL.md files) for clarity, trigger quality,
  structure, and actionable instructions. Use when creating/reviewing skills
  in .claude/skills or checking why a skill triggers poorly.
  Examples:
  - user: "audit our skills" -> score/review each SKILL.md with fixes
  - user: "why doesn't this skill trigger" -> diagnose description/triggers
  - user: "review this new SKILL.md" -> spec/quality checklist + concrete edits
  Never use to invent project facts; verify commands/paths against the repo.
---

# Skill Audit

Review skills as agent-consumable instructions (not docs for humans). Goal: a skill
that triggers correctly, is small enough to load, and tells the agent exactly what to do.

## Scope

- Default: `.claude/skills/*/SKILL.md` in this repo.
- If a path/name is given, audit only that skill.
- Read the skill fully before judging it; compare against 1-2 good local skills.

## Checklist (score each 0/1/2)

1. **Frontmatter**: `name` matches folder (lowercase, hyphenated); `description` says
   what + when; includes concrete trigger examples; states "Never use for..." when needed.
2. **Trigger quality**: description contains terms a user would say; not vague ("helps with code");
   no overlap/conflict with a neighboring skill (say which one wins).
3. **Scope & boundaries**: clear inputs/outputs; explicit non-goals; handoff to the right skill
   for adjacent work (e.g. security audit vs drupal-security-coverage-prep).
4. **Actionability**: numbered workflow; commands are real and runnable for this environment
   (DDEV/`ssh web`/project paths); no placeholders presented as commands.
5. **Evidence & safety**: requires evidence (file:line/command output) before claims; marks
   unknowns; no secrets/PII; no destructive instructions without confirmation.
6. **Size & structure**: short sections, bullets, templates; no filler; progressive disclosure
   (main SKILL.md small; details in `references/` only if needed).
7. **Correctness**: file paths, tool names, Drupal/APIs, and versions match this repo;
   no stale/hardcoded machine paths; no conflicting rules.

## Output

```md
# Skill Audit — <scope>
**Skills:** <n>  **Pass (>=11/14):** <n>  **Needs work:** <n>

## Results
| Skill | Score | Main issue | Fix |
|---|---:|---|---|
| <name> | <0-14> | <one line> | <specific edit> |

## Top fixes (prioritized)
- <skill>: <exact change to frontmatter/workflow>

## Notes
- Overlaps/conflicts: <skill A vs B -> rule>
- Not checked / assumptions: <...>
```

When asked to fix, apply minimal edits that preserve meaning and project conventions.
Do not rename skills or change behavior without stating it.