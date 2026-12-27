---
description: Internal page links must use node/entity IDs (never URL aliases or hardcoded paths) in templates, config, and content
---

# Internal links: use node/entity IDs, never aliases

Always reference internal pages by **node/entity ID** (or route + entity ID). Never use a URL alias or a hand-written internal path.

- **Twig/templates**: `{{ path('entity.node.canonical', { 'node': NID }) }}` (or the entity route). Never `/about-us`, never a translated alias.
- **Config (webform confirmation, menus, redirects, link fields)**: use `/node/NID` (or the internal route/entity reference). Never an alias like `/bedankt-voor-uw-bericht`.
- **Content (body/field links, editor-entered URLs)**: link to `/node/NID`. Never an alias.

Why: aliases are per-language and per-environment; a translated page 404s when that language has no alias, and aliases differ across environments. `/node/NID` (and the route form) always resolves.

When you find an alias/hardcoded internal link, replace it with the node ID form. If the node ID is unknown, look it up (`drush sqlq` / node lookup) — do not guess and do not keep the alias.
