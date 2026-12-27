---
name: drupal-core-modules
description: >-
  Compressed reference for Drupal core modules and themes (Drupal 11, 12
  next): what each module does, when to enable it, lifecycle states
  (experimental/deprecated/obsolete), deprecated-to-contrib replacements,
  and which core themes to use or avoid. Use when deciding whether to enable
  a core module, planning a core upgrade, replacing a deprecated extension,
  or choosing a base/admin theme.
  Examples:
  - user: "Can I enable the Ban module?" -> deprecated in 11.3, contrib for D12
  - user: "What replaces Claro?" -> Default Admin (experimental) / contributed Claro
  - user: "Do I need the SDC module?" -> No: obsolete stub, SDC is core render since 10.3
  Never use for implementing module APIs (use drupal-apis/the pointed skill) or
  for contrib module selection (use drupal-module-finder).
---

# Core modules & themes (compressed reference)

Ground truth on any site: `ssh web drush pm:list` (enabled) and each
extension's `.info.yml` `lifecycle:` key. Full list: local core ships 81
modules + 7 themes; this skill covers the ones that matter for building.

## Lifecycle states — read these first

| State | Meaning | Action |
|---|---|---|
| *(stable, default)* | Fully supported | Use freely |
| `experimental` | Being evaluated for core; not fully supported, may change | Test only; never depend on it in prod without a fallback |
| `deprecated` | Still shipped, **removed in the next major** (often → contrib project) | Plan the replacement now; check Upgrade Status |
| `obsolete` | Cannot be installed; kept as an empty stub for old sites | Uninstall; functionality lives elsewhere |

Replacing a deprecated core module with its contrib version: require the
contrib project with Composer, `drush cr`, `drush updb -y` — discovery
searches `core/modules` **last**, so the contrib copy wins automatically
(verify on `/admin/modules`). If an installed extension depends on the
deprecated core module, require the contrib version explicitly.

**This site today** (verify with `pm:list` before relying on it): core
enabled include node, views(+ui), media(+library), taxonomy, comment,
ckeditor5, layout_builder(+discovery), content_moderation, workflows,
navigation, big_pipe, dynamic/page cache, automated_cron, ban, dblog,
config(+translation), language/locale, search is **not** used (Search API
contrib instead). Themes enabled: wartburg (front, `stable9` base), claro +
gin in admin.

## Foundation & content model

| Module | What | Notes |
|---|---|---|
| `system`, `field`, `field_ui`, `text`, `options`, `datetime`(+`_range`), `link`, `file`, `image`, `taxonomy`, `node`, `user` | The irreducible core: entities, fields, users/roles/permissions | `text_with_summary` field type moved out of `text` in 11.5 → contributed `text_with_summary`; update to 11.5+ first when planning D12 |
| `telephone` | Telephone field type | **Deprecated 11.4, removed 12** → contributed `telephone`; don't build new deps on it |
| `responsive_image`, `breakpoint` | `<picture>` output + shared breakpoint definitions | Pair with image styles; see drupal-theming |
| `filter`, `editor`, `ckeditor5` | Text formats, editor integration | CKEditor 4 module removed in D10 — never reintroduce; project rule: don't style CKEditor, preserve `ckeditor5_stylesheets` |
| `block`, `block_content` | Block placement + custom block types | See drupal-plugin-types for code blocks |
| `media`, `media_library` | Media entities + picker UI | Default for all reusable media (see AGENTS.md media rules) |
| `comment` | Comments | Enabled here; core move-to-contrib is under policy discussion — watch, don't pre-migrate |

## Building pages & finding content

| Module | What | Notes |
|---|---|---|
| `views`, `views_ui` | Listings/displays framework + admin UI | Custom display styles: drupal-plugin-types |
| `search`, `search_node`, `search_help` | Core search pages/plugins | **Deprecated 11.5, removed 12** → contributed `search`. This project uses Search API (contrib) instead — see drupal-search-api |
| `layout_builder`, `layout_discovery`, `field_layout` | Drag-and-drop layouts; register layouts | `field_layout` **deprecated 11.4 → removed 12** (contrib successor); Layout Builder move-to-contrib is under discussion — watch before building new deps on it |
| `layout_builder_expose_all_field_blocks` | Exposes every field as a block (auto-installed flag module) | Deprecated; uninstalling improves performance — test first |
| `path`, `path_alias`, `menu_link_content`, `menu_ui` | Aliases, manual menu links + UI | Pathauto (contrib) usually generates aliases on this site |

## Editorial workflow

| Module | What | Notes |
|---|---|---|
| `content_moderation`, `workflows` | Publication states + transitions (moderation state machines) | Work together; moderation states are config entities |
| `workspaces` | Full-site staging/preview (workspace publishing) | Not enabled here; heavyweight — adopt deliberately |
| `history` | New/updated read markers | **Deprecated 11.4, removed 12** (contrib successor announced) |
| `contact` | Site/user contact forms | **Deprecated 11.4, removed 12** → contrib. Prefer Webform (contrib, enabled here) for new forms |
| `migrate` | Migration framework (source/process/destination plugins) | API stays in D12; `migrate_drupal`/`migrate_drupal_ui` are **deprecated (11.3/11.4) and removed in 12** with no contrib successor — migrate D6/D7 → D11 first, then upgrade. See drupal-migration |

## Admin & editor UX

| Module | What | Notes |
|---|---|---|
| `navigation` | Current admin UI (sidebar) | Replaces `toolbar` — **toolbar removed in D12** (contributed `toolbar` exists if ever needed) |
| `contextual`, `settings_tray`, `shortcut` | In-place links/editing shortcuts | `settings_tray` + `shortcut` **deprecated 11.5 → removed 12** (contrib successors) |
| `help` | Help pages/block | `help_topics` is an obsolete stub (merged into help in 10.2) — uninstall if present |
| `inline_form_errors` | Errors next to fields | Accessibility default-on in practice; keep enabled |
| `update` | Update status checks/notifications | Hosted-package status only; our updates flow through Composer (drupal-composer) |
| `announcements_feed` | Drupal community announcements block | Deprecation/removal under policy discussion |

## i18n & configuration

| Module | What | Notes |
|---|---|---|
| `language`, `locale` | Languages + interface translation | Source strings stay English (translations rule) |
| `content_translation`, `config_translation` | Translate entities / config | Config translation needs schema types + `*.config_translation.yml` (module-scaffold) |
| `config` | Config import/export UI + `drush cim/cex` backend | See config-management skill for drift rules |

## Infrastructure & APIs

| Module | What | Notes |
|---|---|---|
| `dynamic_page_cache`, `page_cache`, `big_pipe` | Anonymous/dynamic caching + streaming | Cacheability rules: drupal-render-pipeline |
| `automated_cron` | Cron on real page views | Ensure external cron also exists on prod; don't rely solely on traffic |
| `ban` | IP bans | **Deprecated 11.3, removed 12 → contributed `ban` (enabled here — plan the swap before D12)** |
| `dblog`, `syslog` | DB / syslog logging | Prefer one sink per environment; see drupal-debugging |
| `basic_auth` | HTTP Basic Auth provider | Security-sensitive (credentials over the wire) — security skill review before enabling |
| `rest`, `serialization`, `jsonapi` | REST framework + JSON:API | `rest` move-to-contrib under discussion; prefer custom controllers for bespoke JSON (drupal-render-pipeline) |
| `package_manager` | **Experimental**: staged Composer installs/updates API | Testing only — production updates stay on the deploy pipeline (drupal-composer) |
| `mysql` (enabled here), `mysqli` (experimental), `pgsql`, `sqlite` | Database drivers | Exactly one active driver per site; sqlite for tests |
| `phpass` | Legacy password hashing for pre-Drupal-7 hashes | Compatibility only; never a reason to keep old hashes |
| `sdc` | — | **Obsolete empty stub** since before 11.0. SDC needs no module (core render system since 10.3). Never enable |

## Core themes

| Theme | Role | Guidance |
|---|---|---|
| `claro` | Admin theme (pre-11.5 default) | **Deprecated in 11.5, removed in 12** → plan Default Admin (below) or contributed Claro. This site runs claro + Gin (contrib) |
| `default_admin` | Successor admin theme | `lifecycle: experimental` locally — evaluate in dev, adopt per upgrade plan |
| `olivero` | Front-end demo theme | **Deprecated 11.5, removed 12** → contributed Olivero. Never base production theming on it |
| `stable9` | Markup-freeze base theme (D9 markup) | **Deprecated** in core info; contributed `stable9` supports 11.3+/12. Wartburg uses it as base — plan the contrib swap before D12 |
| `stark` | Bare-bones test theme | Testing/debugging only, never production front-end |
| `starterkit_theme` | Hidden starterkit generator | The recommended starting point for new themes (D10+ stopped shipping Classy/Stable as starters) |
| `twig` | Theme *engine* stub, not a usable theme | Ignore |

Removed long ago (contrib only if ever needed): Bartik, Seven, Classy,
Stable (non-9), Color module, Aggregator, Book, Forum, RDF, HAL,
Quick Edit, Statistics, Tour, Actions UI, Activity Tracker — don't reach
for them in new work; check Upgrade Status for the current successor list.

## Verification

- `ssh web drush pm:list --filter=<module> --status=enabled` before
  assuming anything is on/off.
- Before any core upgrade: Upgrade Status module report + this skill's
  lifecycle table; assign each deprecated-enabled module a contrib
  replacement or removal.
