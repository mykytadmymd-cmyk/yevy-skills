---
name: claude-global-dir
description: >-
  The project .claude directory must always be a symlink to the global
  ~/projects/.claude shared by every project using this DDEV setup. Use when
  skills/agents edits do not appear in ~/projects/.claude, when .claude is a
  real directory instead of a symlink, when sync-claude-skills deleted the
  link, or at session start before editing anything under .claude/. The
  enforcing script is .ddev/commands/host/sync-claude-skills (post-start hook).
---

# Global Claude dir (~/projects/.claude)

## Invariant

- Project `.claude` is a **symlink** to the global `~/projects/.claude` —
  one shared Claude/agents/skills tree for every project using this DDEV
  setup. It is never a real directory and never a per-project clone.
- `.ddev/commands/host/sync-claude-skills` enforces this on every
  `ddev start` (post-start hook in `.ddev/config.yaml`): ensures the global
  dir exists (clones the yevy-skills repo if missing, fast-forward pull if
  it is that repo), merges a legacy real `.claude` clone into it (newer
  files win, `.git` excluded), then replaces it with the symlink.
- Agent containers mount the global dir at the same absolute path
  (`${HOME}/projects/.claude` in `.ddev/docker-compose.opencode2.yaml`)
  so the symlink resolves inside the containers as well.

## Check (session start, before editing anything under .claude/)

```bash
# host
test -L .claude && readlink .claude
# expected: /home/<user>/projects/.claude

# inside an agent container
readlink -f .claude/skills
```

## Fix

```bash
# host — idempotent; safe to run any time
ddev sync-claude-skills
# or simply: ddev restart   (post-start hook runs the same script)
```

The first run after a legacy clone merges the clone into the global dir
(newer files win) before linking, so project-local skill edits made while
`.claude` was a real directory are preserved.

## Failure modes

- **`.claude` is a real directory** — the old version of
  `sync-claude-skills` deleted the symlink and cloned the skills repo into
  the project on every start. Fixed in the script; run it once (above) to
  merge + link. Until then, edits under `.claude/` do not reach
  `~/projects/.claude`.
- **Script refuses (foreign git origin / unknown real dir)** — it exits
  non-zero without touching anything. Move the directory aside manually,
  re-run the script, then merge back anything needed by hand.
- **Dangling symlink in-container** — the compose mount for
  `${HOME}/projects/.claude` is missing; check
  `.ddev/docker-compose.opencode2.yaml` volumes.
- **Global dir missing** — the script clones the skills repo there;
  a failed clone (offline) leaves an empty global dir and a dangling-free
  but empty symlink — re-run when online.

## Rules for agents

- Never `rm` the `.claude` symlink, never clone a skills repo into the
  project `.claude`, never create `.claude/skills/...` through a real
  directory as a substitute for the link.
- Edit skills/agents/rules only through the symlink (host path
  `~/projects/.claude/...` via the project `.claude` link).
- Project `AGENTS.md` carries the same invariant for sessions that do not
  load this skill.
