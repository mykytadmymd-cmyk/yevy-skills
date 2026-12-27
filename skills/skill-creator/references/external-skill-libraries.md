# External Skill Libraries

Reference list of third-party Agent Skills libraries and what each is good for in
this project. All follow the Agent Skills standard (SKILL.md + optional
scripts/resources/examples), so any of them can be installed or borrowed from;
none of them replaces this project's own skills.

## Google skill libraries

| Library | URL | Contents | Relevant here? |
|---|---|---|---|
| google/skills | https://github.com/google/skills | Large catalog of Agent Skills for Google products: Google Cloud (GKE, BigQuery, Cloud Run, IAM, security, monitoring), Gemini platform, Ads, Analytics, developer tools. Ships its own installer and plugins for several harnesses. Apache-2.0. | No. Nothing in it targets Drupal or this site's stack. Use only as an example of large-library organization (`skills/<topic>/<skill>/SKILL.md`). |
| stitch-skills | https://github.com/google-labs-code/stitch-skills | 16 design skills for Google Stitch (https://stitch.withgoogle.com), packaged into 3 plugins (`stitch-design`, `stitch-build`, `stitch-utilities`): generate designs, code-to-design, extract DESIGN.md, React/React Native/shadcn output, prompt enhancement, design taste. Requires the Stitch MCP server (`https://stitch.googleapis.com/mcp`). | Only as an alternative design backend to `ui-design` (UX Pilot). The Stitch MCP server is not configured in this project, so its skills cannot run here as-is. |
| googleworkspace/cli | https://github.com/googleworkspace/cli | `gws` CLI for Google Workspace APIs (Drive, Gmail, Calendar, Sheets, Docs, Chat) plus 100+ `gws-*` skills and recipes. Structured JSON output, `gws auth setup`. The official successor is `gwscli` (https://developers.google.com/workspace/guides/workspace-cli). | No. This project has no Google Workspace integration. |
| agents-cli | https://github.com/google/agents-cli | CLI + skills for building and deploying agents on Gemini platform with ADK (scaffold, ADK code patterns, evals, deploy to Agent Runtime/Cloud Run/GKE, observability). Ships its own CLI installer. | No. This project is a Drupal site, not an agent-building project. |
| demolab | https://github.com/google-gemini/demolab | Creative frontend/design skills: polished web interfaces, parallax scenes, deep research with parallel subagents. | Partly. Compare craft with `frontend-design`, `parallax` and `ui-design`; the stack and tooling are not this project's. |
| science-skills | https://github.com/google-deepmind/science-skills | Hundreds of scientific-research skills (genomics, biology, literature) with `references/` and `scripts/` per skill. | No: different domain. Useful only as an example of a large, well-disclosed skill library. |

## Other skill libraries

| Library | URL | Contents | Relevant here? |
|---|---|---|---|
| fetcher-skills | https://github.com/fetcher-sh/fetcher-skills | One skill per paid web-data API service (search, social, maps, news, stores) plus a shared payment/auth skill. | No: tool-bound to a paid API this project does not use. Keep the "one skill per service, shared setup skill" layout idea. |
| apidojo-skills | https://github.com/apidojo-io/apidojo-skills | 100 scraping/data-extraction skills around Apify actors, split into primitives and intent skills. | No: social scraping is not this project's work. |
| marketing-skills | https://github.com/kostja94/marketing-skills | 177 marketing skills: SEO/analytics, content, channels, pages and UI components. | Partly: SEO and content checklists overlap `seo`; component guidance overlaps `drupal-theming`. Borrow checklists, not the ecosystem. |
| seo-audit registry | https://seo-audit-pro.surge.sh/ | Registry shard of 57 SEO/perf skills (technical SEO, Core Web Vitals, schema, sitemaps, robots, canonical, hreflang, GSC API). | Partly: its skill list is a useful audit taxonomy; the skills themselves are generic boilerplate with workspace scripts. |
| agents (wshobson) | https://github.com/wshobson/agents | Large general plugin library: accessibility compliance (screen-reader testing, WCAG audit patterns), agent teams (multi-reviewer, parallel debugging, task coordination). | Partly: compare the accessibility and multi-reviewer patterns with `accessibility` and `code-review`; it is a general marketplace, not a Drupal source. |
| ECC | https://github.com/affaan-m/ecc | Huge general skill collection (1000+ skills) with benchmark methodology and many domain packs. | No as a library: too broad to import. Useful only for its benchmark-methodology ideas. |
| claude-skills (jeffallan) | https://github.com/jeffallan/claude-skills | Full-stack dev skills (architecture, API design, chaos engineering, MCP integrations) plus code-review docs. | No: no Drupal; the review workflow is already owned here by `code-review` and the task playbooks. |
| Microsoft skill family | azure-skills, skills, win-dev-skills, power-cat-skills, Dataverse-skills, aspire-skills, power-platform-skills | Azure, Windows, Power Platform, Dataverse, Aspire development with MCP-backed execution. | No: other platforms, not available in this environment. |
| SkillOpt / waza | https://github.com/microsoft/SkillOpt , https://github.com/microsoft/waza | Skill optimization as training (epochs, validation gates) and a Go CLI for graded skill trials. | Partly: keep the validation-set/one-change-at-a-time idea (quality bar, test protocol); drop the CLI and the training metaphor's tooling. |
| Netlify context and tools | https://github.com/netlify/context-and-tools | Platform-primitive skills for Netlify (functions, blobs, caching, deploy). | No: this site deploys to its own server, not Netlify. |
| Grafana skills | https://github.com/grafana/skills | Skills for Grafana dashboards and observability. | No: no Grafana in this project. |
| AWS agent toolkit | https://github.com/aws/agent-toolkit-for-aws | Toolkit and skills for AWS services. | No: no AWS in this project. |
| Office skills | https://github.com/claude-office-skills/skills | Office-document skills (docs, sheets, slides). | No: not part of Drupal development here. |
| skills generator | https://github.com/martinholovsky/claude-skills-generator | Template repository for bootstrapping projects with generated domain skills and setup scripts. | No: templates and install scripts; `skill-creator` owns authoring. |
| anthropic skills | https://github.com/anthropics/skills | Official Anthropic skills: document formats, webapp-testing, frontend-design, canvas-design, skill-creator. | Partly: the frontmatter and progressive-disclosure craft, already reflected here; document-format skills are not this project's work. |
| vercel-labs agent-skills | https://github.com/vercel-labs/agent-skills | Web design guidelines, React best practices, composition patterns, React Native skills. | Partly: `web-design-guidelines` already exists here; composition patterns feed the React reference in `drupal-decoupled`. |
| emilkowalski/skills | https://github.com/emilkowalski/skills | Design-engineering philosophy, animation review standards, animation vocabulary. | Yes: the craft bar and vocabulary are adapted into `motion-design` / `motion-audit`. |
| mattpocock/skills | https://github.com/mattpocock/skills | TypeScript/Next-focused workflow skills (TDD, refactor plans, PRDs, interface design). | No: JS-framework workflow, already covered by the task playbooks here. |
| taste-skill | https://github.com/leonxlnx/taste-skill | Design-taste skills: minimalist/brutalist/soft styles, image-to-code, redesign. | Partly: same ground as `frontend-design`; the anti-generic calibration is what matters and is already there. |
| frontend-design (uxpilot) | https://github.com/uxpilot-ai/frontend-design-skill | The UX Pilot design skill: design screens on a canvas, then implement. | Already here as `ui-design` (same source). |
| extract-design-system | https://github.com/arvindrk/extract-design-system | Reverse-engineer a public site's colors/fonts/spacing into starter token files. | Partly: the idea is good, but it runs an npm CLI; if needed, extract computed styles with Playwright in-house instead. |
| better-auth skills | https://github.com/better-auth/skills | TypeScript auth library setup: sessions, email/password, 2FA, organizations. | Partly: the auth review dimensions (verification, reset tokens, hashing, session lifetime) are generic; the implementation is TS-only and already covered by `security`. |
| firebase agent-skills | https://github.com/firebase/agent-skills | Firebase platform skills (hosting, auth, Firestore, crashlytics, security rules). | No: Firebase is not used in this project. |
| cc-skills-golang | https://github.com/samber/cc-skills-golang | Go development skills (testing, security, fx/dig, swagger, viper/cobra). | No: no Go in this project. |
| OWASP kit registry | https://security-owasp-kit.surge.sh/ | Registry shard of OWASP Top 10 / audit / pentest skills with workspace scripts. | Partly: the audit dimensions overlap `security`; the skills are boilerplate plus installers. |
| Stripe webhook registry | https://stripe-webhook-pro.surge.sh/ | Registry shard for Stripe billing/webhooks/auth skills. | Partly: the webhook dimensions (signature, idempotency, replay) are adapted into `security`'s webhook reference; Stripe itself is not used here (Mollie is). |

## Drupal skill libraries

Domain libraries to compare this project's own Drupal skills against. They
follow the same Agent Skills standard; borrow the depth, never the install
instructions.

| Library | URL | Strength |
|---|---|---|
| drupal-agent-resources | https://github.com/madsnorgaard/drupal-agent-resources | Drupal expert/security/migration skills, DDEV expert, reviewer agent |
| drupal-claude-skills | https://github.com/grasmash/drupal-claude-skills | Config management, API endpoints, Canvas/SDC, design review, contrib management |
| drupal-skill | https://github.com/omedia/drupal-skill | Backend/frontend/tooling split with DDEV and Drush workflows |
| drupal-ai | https://github.com/edutrul/drupal-ai | Caching, access, config, debugging, Drush, DTT, contrib management |
| drupal-workflow | https://github.com/gkastanis/drupal-workflow | Brainstorming, conventions, delegation, hook patterns, security, service DI |
| drupaltools/skills | https://github.com/drupaltools/skills | Lifecycle checklist, best-practices audit, weighted code review, contrib code search, GitLab CI |
| hussainweb/skills | https://github.com/hussainweb/skills | Drupal 12 module scaffolding with OOP hooks, upgrade and review skills |
| claude-skills (camoa) | https://github.com/camoa/claude-skills | Scope -> research -> design -> implement -> review workflow with gates |
| drupal-radix-skill | https://github.com/doxigo/drupal-radix-skill | Radix base-theme subthemes, SDC components, Bootstrap variables |

## Related libraries linked from the sources

- Agent Skills standard: https://agentskills.io
- skills.sh installer: https://skills.sh
- Android skills: https://github.com/android/skills
- Flutter skills: https://github.com/flutter/skills
- Dart skills: https://github.com/dart-lang/skills
- Firebase skills: https://github.com/firebase/agent-skills
- Google Maps skills: https://github.com/googlemaps/agent-skills
- Google Cloud Storage extension: https://github.com/gemini-cli-extensions/google-cloud-storage
- Stitch docs / MCP setup: https://stitch.withgoogle.com/docs/mcp/setup/
- agents-cli docs: https://google.github.io/agents-cli/

## Adapting an external skill for this project

The external skills assume other harnesses and other stacks. When importing one:

**Keep it in-house.** The skill must run with the tools this environment
already has. Strip installation, package-manager bootstraps, MCP servers,
registries, accounts and hosted services; keep the craft and re-express the
mechanic with in-house primitives. A library that exists only to drive its own
product is documentation, not a skill - do not import it. The one exception is
a volatile outside fact (law, upstream version, vendor policy), where naming
the authority to re-check is the point.

1. **Rename to the OpenCode contract**: `name` must be lowercase kebab-case and match
   the directory name. Upstream names such as `stitch::generate-design` are invalid
   here; rename directory and frontmatter together (e.g. `stitch-generate-design`).
2. **Map the tools**: upstream instructions name `web_fetch`, `run_command` or MCP
   tools that do not exist here. Rewrite them to this project's tools (`webfetch`,
   `ssh web ...`, Playwright MCP) or mark the step unavailable.
3. **Ignore `allowed-tools`**: OpenCode ignores it and it restricts nothing in
   either harness; do not rely on it for safety.
4. **Drop the stack assumptions**: install commands, cloud projects, API keys and
   MCP servers that this project does not have. A skill that cannot run is not a
   skill, it is documentation.
5. **Keep what is portable**: checklists, design principles, validation steps and
   file formats (e.g. Stitch's DESIGN.md idea, agents-cli's eval methodology).
6. **Respect the license** on copied text (Apache-2.0 for google/skills; check each
   repository) and keep the attribution in the skill file.

Prefer extending an existing skill over creating a near-duplicate: design material
belongs under `ui-design` / `frontend-design`, skill-authoring material under
`skill-creator`. Create a new skill only for a topic with no owner.
