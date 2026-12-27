# Alternative design backends

UX Pilot is this project's design canvas. When it is unavailable (no connection, no
credits) and the user still wants a designed-then-built screen, these are the options,
in order of preference.

## 1. Design directly in HTML (always available)

Write the screen as semantic HTML/CSS in the project's own stack (see the SDC and
semantic-html rules), show it to the user, and iterate on their feedback. No design
tool needed. This is the fallback in `SKILL.md` (way B).

## 2. Google Stitch (only when its MCP server is configured)

Stitch (https://stitch.withgoogle.com) is a design tool with an MCP server at
`https://stitch.googleapis.com/mcp`. It is NOT configured in this project; use it only
after the user adds the server (setup: https://stitch.withgoogle.com/docs/mcp/setup/,
API key from Stitch Settings) and it appears in the session's MCP tools.

The public Stitch skill library (https://github.com/google-labs-code/stitch-skills,
16 skills in 3 plugins) maps onto this project's workflow like this:

| Stitch skill | Use it for | This project's equivalent |
|---|---|---|
| `generate-design` | New screens from text or images, variants, edits | UX Pilot canvas generation |
| `code-to-design` | Turn existing frontend code into a Stitch design | Reverse of step 5 (build in code) |
| `extract-design-md` | Design system extracted from source into DESIGN.md | The theme's design tokens (`variables.css`) |
| `manage-design-system` | Apply a DESIGN.md theme to screens | SDC/theme tokens |
| `enhance-prompt` / `taste-design` | Sharpen a vague brief before generating | Step 2 (write the brief) |
| `upload-to-stitch` | Upload local HTML/assets to a project | - |

Rules: never commit a Stitch API key; keep the same brief-in, build-in-code loop; the
final implementation always lands in this project's code, not in the design tool.

## 3. Other tools

Any design tool the user already has (Figma exports, screenshots) works as input for
the brief: the deliverable here is the built screen, not the tool.
