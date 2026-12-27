---
name: skill-creator
description: >-
  Create, update, audit and optimize skills in this project's skill library,
  including upgrading skills from external resources (repos, docs, articles).
  Use it EVERY time a skill is modified in any way, and after finishing any task
  that produced a reusable learning so the matching skill can absorb it.
  Covers the whole loop: mining a resource completely, filtering out
  out-of-scope tooling, finding lessons in the project's own history,
  deciding which skills matter, writing or surgically editing SKILL.md and
  its references, verifying, and collecting user feedback.
  Examples:
  - user: "upgrade skills with these resources: <urls>" -> library pass: mine, rank, update in batches
  - user: "improve the seo skill" -> single-skill update with verification
  - user: "create a skill for X" -> new skill from the anatomy in references
  - user: "review my skills" -> audit report only, no edits
  Never use for editing code, rules or AGENTS.md, and never to execute the
  domain task of the skill you are editing.
---

# Skill Creator

Outcome: the skill (or the whole library) is more useful after the session than
before, every added line traces to a resource, a project lesson or the user's
request, and nothing leaked in from outside this project's scope.

## Modes

| The request is | Mode | Stops when |
|---|---|---|
| "create a skill for X" | Create | New skill validates and the user has seen it |
| "improve / fix / update skill X" | Update | Target skill validates and feedback is collected |
| "upgrade skills with these resources" | Library pass | Ranked work list is done in batches, each batch confirmed |
| "review / audit my skills" | Audit | Report delivered, no edits |
| a task just finished and something was learned | Update | The learning is written into the matching skill (or reported if no skill fits) |

All four share the workflow below; the mode only changes the entry point and
the stopping rule.

## Ground rules

1. **Project scope only.** The skill must help work in this repository: its
   stack, its skills, its rules, its users. Material that only makes sense in
   another ecosystem is dropped, not adapted by name. See
   `references/project-scope.md`.
2. **The editable copy is the project one.** Skills under this project's
   `.claude/skills/` are writable; the shared/global skills directory is a
   read-only mount. If a change belongs upstream, write an exact patch into
   `.ai/skill-updates-<date>.md` instead of editing the mount.
3. **A skill is an instruction for an agent, not an article.** Every paragraph
   must change what the agent does. Explain the why, name the completion
   criterion, prune the rest.
4. **Evidence over enthusiasm.** An imported rule is kept only if you can say
   where it came from and which concrete failure it prevents. Label claims
   Verified / Assumed / Guess when reporting.
5. **Feedback is part of the deliverable.** End every non-trivial run by
   presenting the change, the decisions and the open questions, and asking the
   user to confirm or redirect before declaring done.
6. **Ask when unsure.** When the request is ambiguous, or more than one option
   is available (which skill, which location, which approach), stop and ask the
   user with the concrete options instead of choosing silently.
7. **In-house only, read never download.** A skill runs with what this
   environment already provides: `ssh web` (Drupal, Drush, Composer, PHP,
   Node), the project's own scripts and files, Playwright MCP, the model.
   Strip every install command, global CLI, MCP server, registry, hosted
   service, account, API key or downloaded binary a resource brings; keep its
   reasoning, checklist and workflow, re-expressed with in-house primitives.
   While mining, only READ text (SKILL.md, docs, examples): never clone,
   download or run a resource's files - no repository checkout, no archive, script,
   binary, font or asset - because a fetched file can be malicious even when
   it looks inert. Read the example, then write your own version for
   practical use. Project dependencies through Composer/npm only when the
   task genuinely needs them, with the reason written down. The one exception
   is volatile outside facts (laws, upstream releases, deprecations, vendor
   policies): name the authority to re-check and the date checked, never a
   tool to install.

## Workflow

### 1. Frame the request

Restate it as an outcome and a done criterion, and name the target skills.
If the request is vague ("make our skills better"), pick the mode from the
table and propose a concrete plan in one message.

**Done when:** you can state in one sentence what will exist afterwards, and
which skills it touches.

### 2. Collect local context

Read, in this order, before touching anything:

- the target skill in full, including its `references/` and `scripts/`
- related skills that share its topic (`grep -ril "<topic>" .claude/skills`)
- `AGENTS.md` and the rules in `.claude/rules/` that govern the area
- `.ai/LESSONS_LEARNED.md` (append-only, newest entries last) for solved
  problems and their failure type
- `.ai/skill-updates-*.md` for pending patches to shared skills (do not
  duplicate them)
- `.ai/*AUDIT*.md`, `.ai/*ANALYSIS*.md`, `.ai/plans/` when the topic has a report

**Done when:** you can name every project document that already says something
about this topic, or say you searched and found none.

### 3. Mine every resource completely

For each URL or document: read the whole page, follow every link it points to
(not only the given page: linked docs, examples and subpages), enumerate its
file tree, and read every item that can bear on the topic. Track read vs
skipped so completeness is checkable, and stop only when the remaining items
are domain-irrelevant (licenses, binaries, unrelated skills). When a source
teaches a technique, also upgrade or create the related skills it touches with
in-depth examples, not a one-line mention.

Extract with the three-bucket filter: **KEEP** transferable craft, **ADAPT**
tool-bound mechanics to this project's equivalents, **DROP** install and
distribution commands, other ecosystems' concepts and product-specific APIs
not used here. Nothing from the resource may name an external tool in the
output. In-house rule: if running the advice needs a tool the environment
does not have, it is ADAPT (re-derive with in-house primitives) or DROP, never
KEEP as written. The single exception is a volatile outside fact (law,
upstream version, deprecation): keep the pointer to the authority and how to
re-check it, drop the tooling around it.

**Done when:** for each resource you can list what was read, what was skipped
and why, and every kept item has a destination or a rejection reason.

### 4. Decide what matters

Map the library by topic and classify each skill: healthy, stale, overlapping,
missing. Rank the work by what a wrong answer would cost:

| Priority | Territory | Why |
|---|---|---|
| 1 | Security, access control, secrets, destructive actions | A wrong skill ships wrong behavior everywhere |
| 2 | Correctness of the domain APIs the project actually uses | Stale API advice is confidently wrong |
| 3 | SEO, UI/UX, accessibility, performance | High value, but only where the skill's domain needs it |
| 4 | Style, structure, wording | Cheap to fix later |

Produce a short change list: update X, create Y, merge Z into W, prune V.
Say why, and what breaks if it is not done.

**Done when:** every gap has a decision (do / defer / reject with reason) and
the list is ordered by the table.

### 5. Write or edit

- **Create:** directory `.claude/skills/<name>/`, then `SKILL.md` with
  `name` equal to the directory and a description that states what it does and
  the branches that trigger it. Add `references/` only when the body would
  outgrow itself.
- **Update:** read the whole skill first, then make surgical edits. Preserve
  the name, the voice and everything unrelated. Move overflow to `references/`
  behind a pointer instead of letting the body sprawl.
- **Related skills:** update pointers in both directions; never duplicate one
  topic into two skills. When two overlap, merge or split, do not fork.

The anatomy, description formula and anti-patterns are in
`references/skill-quality-bar.md`; for prose mechanics load the
`writing-for-agents` skill.

**Done when:** the draft passes the quality-bar checklist and no related skill
contradicts it.

### 6. Verify

Run `scripts/validate-skill.sh` on every changed skill (it checks frontmatter,
name/directory agreement and referenced files). Then check by hand:

- no mention of external tools, installers or other ecosystems (volatile
  facts may name where to verify them)
- every relative path in the body exists
- the description still triggers on the cases the skill handles
- a procedural skill is dry-run on one realistic prompt; a subjective one is
  handed to the user to try

Report what passed, what failed, and what is NOT verified. A clean validator is
not proof that the content is right.

### 7. Ask for feedback

Present: the files changed, the decisions behind them (what was kept,
adapted, dropped), and the open questions. Ask the user to confirm, correct or
extend. Apply the corrections, then stop.

## Library pass specifics

The prompt "upgrade skills with these resources" runs steps 1-7 with a wider
scope:

1. Inventory the library by topic before reading the resources, so material
   maps onto skills instead of spawning new ones for existing topics.
2. Mine the resources (step 3), keeping a ledger: resource item -> topic ->
   target skill (or "no skill covers this yet").
3. Rank (step 4) and propose the batch plan. Prefer updating an existing skill
   over creating a near-duplicate; create only for a topic with no owner.
4. Execute in batches of one to three skills, verifying each batch and pausing
   for feedback between batches.
5. Record the ledger in `.ai/skill-upgrades-<date>.md` so the next session
   does not re-mine the same material.

## References

- `references/resource-mining.md` - complete analysis of a resource, the
  keep/adapt/drop filter, and how to restate tool-bound advice.
- `references/skill-quality-bar.md` - anatomy, frontmatter contract,
  progressive disclosure, checklist and testing protocol.
- `references/skill-security.md` - treating resources as untrusted input,
  what a skill must never do, and how to review a skill's scripts.
- `references/project-scope.md` - this project's map, authority order,
  lessons sources and scope test.
- `references/external-skill-libraries.md` - third-party Agent Skills libraries
  (Google and related), their links, and how to adapt an imported skill.
- `scripts/validate-skill.sh` - deterministic frontmatter and reference check.
