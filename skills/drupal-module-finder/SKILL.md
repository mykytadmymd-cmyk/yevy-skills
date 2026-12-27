---
name: drupal-module-finder
description: >-
  Find, evaluate and install the right Drupal contributed module for a
  problem. Use whenever a task needs a module that may already exist, core
  may cover it, or a composer command is needed.
  Examples:
  - user: "is there a module for X?" -> check core/already-installed first, then search
  - user: "which module should handle Y?" -> evaluate candidates (maintenance, security coverage, version support)
  - user: "install the module for Z" -> composer require with constraint + enable + verify
  Never use for writing custom modules (module-scaffold / drupal-code-patterns
  own building code); this skill only chooses existing modules.
---

# Drupal Module Finder

Tiny version distilled from
<https://github.com/ivanboring/drupal-module-finder> (machine-name search
workflow + evaluation fields; CLI `drupal-module-finder` if present on PATH,
otherwise drupal.org project pages via web fetch). All commands run via
`ssh web` in this environment.

## 1. Check what is already available first

Before searching for anything new:

- **Core**: if a core module covers the need (check
  `ssh web drush pm:list --type=module` and core's module list), enable it
  instead of adding a dependency.
- **Already downloaded**: modules present in `composer.json` /
  `$DDEV_DOCROOT/modules/contrib` but not enabled
  (`ssh web drush pm:list --status=disabled --type=module`). Prefer
  enabling one of those over adding a new dependency.

Only search when neither covers the need.

## 2. Search by problem, one need per search

Describe the problem in plain language — never a module name, never the
word "module", one capability per search (split broad goals into single
needs and search each separately):

```bash
drupal-module-finder semantic-search "send private messages between users"
# no CLI? search drupal.org: https://www.drupal.org/project/project_module?search_api_fulltext=<terms>
```

Carry each candidate's **data name** (machine name, e.g. `privatemsg`)
into follow-up checks (`module-info <data_name>`, `--fields=` to trim).

## 3. Evaluate candidates

| Field | What it decides |
|---|---|
| Development status | Actively maintained vs unsupported/obsolete — reject unsupported |
| Security coverage | Covered (security advisory process) strongly preferred |
| Drupal version coverage | Must cover the site's major (10/11) |
| Project usage + stars | Trust signals; low usage = higher risk |
| Latest release date | Staleness; prefer releases within ~12 months |
| Maintainers / supporting orgs | Bus factor and backing |

## 4. Install (exact command from the project release page)

```bash
ssh web composer require 'drupal/<name>:^<compatible-version>'
ssh web drush en <name> -y
ssh web drush pm:list --status=enabled --type=module | grep <name>  # verify
```

Then read the module README/docs before configuring: check its config
schema, permissions, and any post-install steps. Export config after
enabling if it ships configuration (`ssh web drush cex -y` rules apply —
review pending config first).

## Rules of thumb

- Core > already-downloaded > new contrib, in that order.
- Security-covered + actively maintained + version-matched beats feature-rich.
- One focused search per need; rephrase instead of broadening the query.
- Give the user the exact composer command with version constraint — never
  a guessed unversioned `composer require drupal/<name>`.
