# Project Scope

What "in scope" means here, and where the project already keeps its answers.

## Map

| Path | What it holds | Editable |
|---|---|---|
| `.claude/skills/<name>/` | This project's skills - the library you work on | Yes |
| `.claude/rules/` | Always-loaded rules (workflow, coding, testing, security, translations) | Only when the request is about rules |
| `AGENTS.md` | The project's agent guide: conventions, environments, commands | Only when asked |
| `.ai/` | AI working notes: lessons, audits, plans, scripts, reports | Yes - this is where AI output goes |
| Shared/global skills mount | Skills shared across projects | No - read-only; propose a patch instead |

AI-generated content belongs in `.ai/`, never in the project root. The
exceptions are tooling-required locations: `.claude/` (skill discovery),
`AGENTS.md` itself, config sync, `settings.php` and shipped module
translations.

## Authority order

When sources disagree, the higher one wins:

1. `AGENTS.md` and `.claude/rules/` - the project's stated law.
2. The project's existing skills and their conventions.
3. This skill's general guidance.
4. The external resource - last, and never by name.

A skill that contradicts a rule is a bug in the skill, even if a resource
recommended it.

## Lessons sources

Read these before deciding anything; they are how the project remembers:

- `.ai/LESSONS_LEARNED.md` - append-only log, newest entries last. Each entry
  has a failure type (confabulation, assumption error, knowledge gap, stale
  knowledge, environment quirk) and an "Applies to" target. A lesson that
  repeats is a signal to patch the named skill, not to log it again.
- `.ai/skill-updates-*.md` - exact patches pending for shared skills that are
  read-only from here. Never duplicate or contradict an earlier patch.
- `.ai/*AUDIT*.md`, `.ai/*ANALYSIS*.md`, `.ai/SITE_*.md` - domain findings that
  skills should already encode or be updated to encode.
- `.ai/plans/` - implementation contracts from previous tasks.

## Scope test

Keep an item only if all four answers are yes:

1. **Useful here** - does it help someone working in this repository?
2. **Not already owned** - is it absent from the rules, `AGENTS.md` and the
   other skills? (If it exists, update the owner instead.)
3. **Actionable in-house** - can the agent do something with it using tools
   this environment already has (no install, account, MCP server or external
   service)? Volatile facts (law, upstream versions) are the exception: a
   pointer to the authority is allowed when the value must be re-checked.
4. **Durable** - will it still be true after the next version bump, or is it
   a fact the agent can look up live?

A no to any question sends the item to the drop list with that reason.

## Related-skill consistency

Skills are a graph, not a pile:

- Before writing, `grep -ril "<topic>" .claude/skills` and read the hits'
  descriptions.
- One topic has one owner. If the new material belongs to another skill,
  update that one and point to it instead of forking the topic.
- Maintain the pointers in both directions: the owner's description should
  let an agent find it from the case the neighbor describes.
- After editing, re-read the neighbors' "Never use for" lines: a boundary
  that just became false is a stale pointer.

## Domain priorities in this project

Where a topic is relevant, weight correctness in this order: security and
access control, Drupal API correctness, SEO and structured data, UI/UX and
accessibility, performance and caching, testing, tooling. This is a ranking
of consequences, not a list of required skills: a skill about commit messages
should not grow an accessibility section just because the project cares.

## Recording the work

- Working ledger and mined-resource notes: `.ai/skill-upgrades-<date>.md`.
- Pending patches for shared skills: `.ai/skill-updates-<date>.md`, as exact
  insertion/replacement blocks with file and location.
- Never write a report into the skill's own directory or the project root.
