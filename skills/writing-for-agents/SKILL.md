---
name: writing-for-agents
description: Write documents an agent consumes predictably: skills, AGENTS.md/CLAUDE.md, rules and docs reached by a pointer. Covers context pointers and their trigger branches, the two loads (context vs cognitive), the information hierarchy and progressive disclosure, completion criteria, leading words, negation, and pruning. Use when creating or editing a skill, an agent instruction file, or any reference an agent must find and follow.
---

# Writing for Agents

An agent takes the same *process* every run; it does not produce the same output. A
document for an agent is therefore judged by how reliably it makes that process land:
does the agent reach the right material at the right moment, and know when it is done?

## Context pointers

A **context pointer** is a reference in context that names out-of-context material and
encodes the condition for reaching it. A skill's `description` is one; a line in
`AGENTS.md` naming a doc is the same object. The pointer's *wording*, not its target,
decides when the agent reaches it.

A pointer does two jobs: state what the material is, and list the **branches** that
should trigger it (a branch is a distinct case the document handles). Rules:

- Front-load the leading word: the pointer is where triggering happens.
- One trigger per branch. Synonyms that rename one branch are one branch written
  twice: collapse them.
- Cut identity the body already carries.
- Every always-loaded pointer costs on every turn: prune it harder than the body.

## The two loads

- **Context load**: always-loaded material spending tokens and attention every turn
  (an `AGENTS.md` line, a skill description).
- **Cognitive load**: the human's cost of remembering which document exists and when
  to reach for it. The human is the index. Spend it where human judgement matters.

Material reached only through a pointer escapes context load at the price of the
pointer line; material with no pointer rides entirely on cognitive load.

## Information hierarchy

Rank each piece by how immediately the agent needs it:

1. **In-file step**: what the agent does, in order.
2. **In-file reference**: consulted on demand (a review's rules, this skill).
3. **Disclosed reference**: pushed to a separate file behind a pointer, loaded only
   when it fires.

**Progressive disclosure** is the move down this ladder. It protects the top from
bloat, not just tokens. Branching is the cleanest disclosure test: inline what every
branch needs; disclose what only some branches reach.

**Co-location** is the within-file companion: a concept's definition, rules and
caveats under one heading, so reading one part brings its neighbours.

**Sprawl** is the failure mode: a document too long even when every line is live.
Attention thins across the excess. Cure: disclose reference, split by branch or
sequence.

## Steps and completion criteria

Every step ends on a **completion criterion**: the condition that tells the agent the
work is done.

- **Clarity**: can the agent tell done from not-done? A vague bound ("understanding
  reached") invites **premature completion**: ending before the step is genuinely
  done. Defend by sharpening the bound first (cheap, local); only if it stays fuzzy
  and the rush is observed, split the sequence so later steps are out of view.
  Hiding only works across a real context boundary (hand-off or subagent).
- **Demand**: how much it requires. "Every modified model accounted for" forces
  thoroughness where "produce a change list" does not.

The strongest criteria are checkable and exhaustive.

## When to split a document

Splitting spends one of the two loads, so split only when the cut earns it:

- **By sequence**: split where visible later steps tempt the agent to rush the
  current one.
- **By invocation**: a model-invoked skill keeps a description (front-loaded context
  load, discoverable by the agent and other skills); a user-invoked skill drops it
  (zero context load, but only the human can reach it). Pick model-invocation only
  when the agent or another skill must reach it.

When user-invoked skills multiply beyond what you can remember, add a **router
skill**: one user-invoked skill naming the others and when to use each.

## Leading words

A **leading word** is a compact concept already in the model's pretraining that the
agent thinks with while running the document (*lesson*, *tracer bullet*, *red*).
Repeated as a token, never as a sentence, it accumulates a distributed definition
and anchors a region of behavior for a few tokens.

Prefer existing words over coined ones (a made-up word recruits no priors and costs
definition tokens). Hunt for triads spelled out at three sites: each collapses into
one token ("fast, deterministic, low-overhead" → *tight*).

**Negation is the failure mode beside it**: steering by prohibition drags the
forbidden behavior into context. Prompt the positive ("write one-line comments")
so the banned behavior is never spoken; keep a prohibition only as a hard guardrail
you cannot phrase positively, and pair it with the positive target.

## Pruning

- **Single source of truth**: one authoritative place per meaning. Duplication costs
  maintenance and inflates a meaning's prominence past its real rank.
- **The environment is a source of truth** (`package.json`, config, layout,
  `--help`). A document restating it is a **cache**: keep only what the agent cannot
  look up (unwritten conventions, the reason behind a choice, the gotcha no config
  confesses).
- **Relevance**: every line must still bear on what the document does. Otherwise it
  is **sediment**: stale layers that settle because adding feels safe and removing
  feels risky.
- **No-ops**: an instruction the model already obeys by default pays load to say
  nothing. The test is model-relative: settle it by running the document, not by
  debate. Delete the whole sentence, not words from it.

## Skill checklist

- [ ] `name` matches the directory, lowercase-hyphenated; `description` states what
      it does and the branches that trigger it.
- [ ] Steps have checkable completion criteria.
- [ ] Reference that only some branches need is disclosed behind a pointer.
- [ ] One meaning per place; no restated environment facts.
- [ ] Leading words used where a triad repeats; prohibitions phrased positively.
- [ ] A reader can tell what to do first, and when they are done.

## Related

- `skill-creator` - the end-to-end workflow for creating, updating or auditing
  a skill: mining resources, ranking what matters, verifying, collecting feedback.

