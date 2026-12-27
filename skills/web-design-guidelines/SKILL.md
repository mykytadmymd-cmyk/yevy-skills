---
name: web-design-guidelines
description: >-
  Review UI code for Web Interface Guidelines compliance. Use when asked to
  review UI, audit UX/accessibility/design, or check a page against best practices.
  Examples:
  - user: "review my UI" -> file/pattern review with guideline findings
  - user: "audit design/UX of this page" -> concrete issues + fixes
  - user: "check this against best practices" -> guideline-based pass
  Never use as a license to ignore project Drupal/accessibility rules; project
  AGENTS.md and accessibility/semantic-html skills win on conflicts.
metadata:
  author: vercel
  version: "1.1.0"
  argument-hint: <file-or-pattern>
---

## Project adaptation (read first)

Direction reference only: consult this skill when choosing the visual direction for a new or redesigned surface/screen — not as a checklist for every design or code change. Project rules win on conflicts: AGENTS.md (SDC ownership, BEM/build workflow, icons-over-backgrounds, static-media workflow), semantic-html + accessibility skills (landmarks, focus, contrast, reduced motion), drupal-javascript + drupal-theming (behaviors, SDC/Twig/PCSS). Translate framework-specific guidance: React components -> SDC components; Tailwind utilities -> project tokens/PCSS; do not introduce a framework this theme doesn't use.
# Web Interface Guidelines

Review files for compliance with Web Interface Guidelines.

## How It Works

1. Read the bundled guidelines at [references/command.md](references/command.md)
2. Read the specified files (or prompt user for files/pattern)
3. Check against all rules in the guidelines
4. Output findings in the terse `file:line` format

## Guidelines Source

The rules are bundled with this skill in the [references/command.md](references/command.md) file. Read that file before each review. Do not fetch rules from the network.

The snapshot is pinned to a specific upstream commit:


SHA-256: `d246b026f4f29b5823a9cc857f9edf3d2507002e055e32040cadeaf3b38e0234`

The file contains all the rules and output format instructions.
Where it says `$ARGUMENTS`, use the files or pattern the user asked to review.

## Updating the Guidelines

To update the snapshot to a newer upstream version:

1. Get the latest commit SHA: `gh api repos/vercel-labs/web-interface-guidelines/commits/main --jq .sha`
2. Download it: `curl -fsSL https://raw.githubusercontent.com/vercel-labs/web-interface-guidelines/<SHA>/command.md -o references/command.md`
3. Review the changes, then update the Source URL and SHA-256 above (`shasum -a 256 references/command.md`)
4. Regenerate `skills/web-design-guidelines.zip` so it matches the updated folder

## Usage

When a user provides a file or pattern argument:
1. Read [references/command.md](references/command.md)
2. Read the specified files
3. Apply all rules from the guidelines
4. Output findings using the format specified in the guidelines

If no files specified, ask the user which files to review.
