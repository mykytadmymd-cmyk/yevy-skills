# Skill Quality Bar

What a good skill looks like, and how to prove this one is one.

## Anatomy

```
.claude/skills/<name>/
├── SKILL.md          required - frontmatter + instructions
├── references/       optional - detail read only when a branch needs it
├── scripts/          optional - deterministic helpers, run not read
└── assets/           optional - files used in output (templates, fixtures)
```

- **Directory name**: lowercase, hyphenated, unique in the library.
- **`SKILL.md`**: always that exact filename.
- **References** are one level deep: `SKILL.md` links them directly. A
  reference that links another reference hides material from the agent that
  loaded the first.
- **Scripts** are for repeatable, checkable work (a validator, a scanner, a
  generator), not for prose the model should reason about. Keep them
  dependency-free when the environment allows it.

## Frontmatter contract

```yaml
---
name: skill-name          # must equal the directory name
description: >-           # the only thing loaded before the skill triggers
  ...
---
```

The description does three jobs:

1. **Says what the skill does** - the outcome, not the topic.
2. **Lists the branches that trigger it** - the distinct cases a user would
   arrive with, phrased as they would say them.
3. **Sets the boundary** - what it is not for, naming the skill that owns that
   instead when one exists.

This project follows the habit of adding an `Examples:` block (prompt ->
action) and a closing `Never use for ...` line. Keep it. One trigger per
branch; synonyms that rename one branch are one branch written twice.

Avoid a description that only names the topic ("Drupal SEO"). It will not
trigger, and it does not tell the agent which of two similar skills to pick.

## Body

- **Open with the outcome** in one or two sentences: what exists after the
  skill ran.
- **Steps come in order**, each with a completion criterion - the condition
  that tells the agent the step is done. A step without one invites
  premature completion.
- **Explain the why** behind non-obvious instructions. A rule with a reason
  generalizes; an unexplained absolute is followed blindly or skipped.
- **Imperative voice**: "Run the validator", not "the validator could be run".
- **Tables for decisions**, not for prose. A table is a decision aid when the
  rows are alternatives and the columns are criteria; otherwise it is a list
  in disguise.
- **No narration** of what the skill itself is doing, no "in this section we
  will", no history of your drafting.

## Progressive disclosure

Three levels:

1. **Metadata** (name + description) - always in context.
2. **Body** - loaded when the skill triggers. Target under ~500 lines; past
   that, the agent's attention thins even if the tokens fit.
3. **References / scripts** - reached only through a pointer from the body.

Move down a level when material is needed only by some branches. Keep it
inline when every branch needs it. A reference longer than ~300 lines opens
with a table of contents.

## Writing

- **Leading words**: reuse a compact, established term for a recurring idea
  (`ledger`, `batch`, `pin`) and repeat it as a token instead of re-explaining
  the idea each time.
- **Prompt the positive**: say what to do. A prohibition drags the forbidden
  behavior into context; keep it only as a hard guardrail, paired with the
  target behavior.
- **Single source of truth**: one meaning, one place. If another skill or rule
  owns it, point there instead of restating.
- **No no-ops**: a line the agent would do anyway by default costs attention
  and buys nothing. Delete the sentence, not a word from it.
- **No environment restatement**: paths, versions and flags the agent can read
  live are a cache that goes stale. Keep only what cannot be looked up.

## Anti-patterns

| Smell | Why it fails | Fix |
|---|---|---|
| Tool tutorial (install, login, flags) | Goes stale and names things out of scope | Keep the workflow, drop the tooling |
| Wall of absolutes | Model follows the letter, misses the goal | Explain the why, keep one guardrail |
| Reference inlined in the body | Every trigger pays for it | Move to `references/` with a pointer |
| Duplicate of an existing skill | Two sources of truth drift apart | Merge, or point to the owner |
| Link list | No behavior changes | Add the decision each link feeds |
| All context, no steps | Reads like an article | Rewrite around the workflow |
| Placeholder left behind | `TODO`, `[Insert]`, `example.com` | Validate and fix before presenting |

## Test protocol

Cheap, ordered, and skipped only with a stated reason:

1. **Trigger test.** Write 10-20 short queries: half should trigger, half are
   near-misses that should not (same keywords, different need). For each,
   ask: does the description decide it correctly? Fix the description, not
   the queries, unless a query is unrealistic.
2. **Task test.** Pick 2-3 realistic prompts the skill should handle. Run one
   with the skill and one without (or against the previous version) and
   compare outputs. For procedural skills use a subagent for the run so it is
   not graded by the same context that wrote it.
3. **Human review.** For subjective output (tone, design, judgment), hand the
   results to the user instead of inventing assertions.
4. **Mutation check.** If a check or script was added, break its input on
   purpose once and confirm it fails. A check that never fails checks
   nothing.
5. **Optimization loop.** Keep a small held-out set of realistic prompts
   (5-10, written before tuning). Change one thing at a time, run the whole
   set, keep the change only when it improves the set without regressing any
   prompt, and record the before/after. Stop when three changes in a row buy
   nothing: a plateau is the signal to reconsider the shape, not to keep
   tweaking words.

## Checklist

- [ ] `name` equals the directory, lowercase-hyphenated
- [ ] `description` states the outcome, the trigger branches and the boundary
- [ ] Body opens with the outcome and has ordered steps with completion criteria
- [ ] Reference only some branches need is disclosed behind a pointer
- [ ] Every relative path exists; validator passes
- [ ] No external tool, installer or other ecosystem named (volatile facts may
      name where to verify them)
- [ ] No restated environment facts, no dead absolutes, no placeholders
- [ ] Related skills point here (and here points back), no duplicated topic
- [ ] Test protocol run or explicitly skipped with a reason
- [ ] User has seen the result and been asked for feedback
