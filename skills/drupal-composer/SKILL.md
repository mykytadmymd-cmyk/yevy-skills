---
name: drupal-composer
description: >-
  Composer 2 for Drupal 11 (12 next) sites: require/remove/update/outdated/
  audit locally via ssh web, core-recommended pinning, installer paths,
  composer patches (patches-file pattern), Drupal scaffold files, custom
  module composer.json with path repositories, local contrib path-repo
  development, lenient plugin for core transitions, and production rules
  (vendor built in CI from the committed lock, never updated on the server).
  Use when changing composer.json/composer.lock, adding/updating packages,
  applying patches, touching scaffold files, or debugging dependency errors.
  Examples:
  - user: "Require drupal/token" -> ssh web composer require flow + commit lock
  - user: "Update Drupal core" -> bump core-recommended family, dry-run first
  - user: "Patch won't apply" -> patch fix + reinstall package verification
  Never use for npm/Node deps (see module-scaffold Node section) or for the
  full update workflow execution (see drupal-update).
---

# Composer for Drupal (local + production)

**Composer 2 only, Drupal 11 now / 12 next.** Pre-Drupal-11 and
Composer-1-era guidance (Drush Make, `composer/manager`, legacy scaffold
plugin, merge plugin) is deprecated — do not copy it.

## Environment and non-negotiables

- In this environment Composer runs in the web container:
  `ssh web composer …` (never bare `composer`, never `ddev composer` from
  inside the container). Arguments with spaces/`$` need the second quoting
  layer — see the ddev-environment rule. Memory-starved runs:
  `ssh web 'COMPOSER_MEMORY_LIMIT=-1 composer update …'`.
- Commit `composer.json` **and** `composer.lock` together, always.
  `vendor/` and scaffolded web-root files are build output — never commit
  them (root `.gitignore` covers `vendor/`; scaffold manages its own
  web-root `.gitignore` entries).
- Never hand-edit `composer.lock`, `vendor/`, contrib code in
  `www/modules/contrib/`, or scaffolded files (customize via file-mapping,
  below). Never change version constraints without approval.
- This project: `drupal/recommended-project` template, repositories =
  `https://packages.drupal.org/8` (the `/8` path is still correct on
  Drupal 11 — do not "fix" it), `sort-packages: true`.

## How this project is laid out

- **core-recommended pins the transitive set.** The site requires
  `drupal/core-recommended` (which pins `drupal/core` and its libraries to
  core-tested versions) — do not require `drupal/core` directly to fight
  the pins, and do not loosen pinned constraints ad hoc. Core updates =
  bump the family (`core-recommended`, `core-composer-scaffold`,
  `core-project-message`, `core-recipe-unpack`) together, then update.
- **installer-paths**: core → `www/core`, contrib modules/themes/profiles →
  `www/{modules,themes,profiles}/contrib/{$name}`, libraries →
  `www/libraries/{$name}`, Drush extensions → `drush/Commands/contrib/`.
  Custom code (`modules/custom/`, `themes/custom/`) is never
  Composer-managed.
- **allow-plugins** is an explicit allow-list (installers, patches,
  scaffold, codesniffer installer, phpstan extension installer, …). Adding
  a plugin = a deliberate `composer config allow-plugins…` change a reviewer
  must see — never blanket-allow.

## Day-to-day (local)

```bash
ssh web composer require drupal/token:^1.0          # add (updates lock)
ssh web composer require --dev drupal/core-dev      # dev-only dependency
ssh web composer remove drupal/token                # remove + lock update
ssh web composer update drupal/token --with-all-dependencies
ssh web composer outdated 'drupal/*' --direct       # available updates
ssh web composer audit                              # advisories (report != fix available)
ssh web composer validate                           # after editing composer.json by hand
ssh web composer why drupal/some/dep                # who requires this?
```

After any dependency change: `drush cr`, `drush updb -y` if the package
ships DB/config updates, run relevant tests (see **drupal-update** for the
full safe-update workflow), then commit json + lock (+ patch files if any).

## Updating core (11 → latest 11.x → 12)

1. Dry-run/inspect first (`composer outdated`, `composer audit`,
   `composer update --dry-run`) — follow **drupal-update**.
2. Bump the core-recommended family constraints to the target line, then
   `composer update`. Scaffold files refresh during install — review the
   resulting git diff before committing (expect only mapped/customized
   scaffold changes, below).
3. Contrib compatibility: check each contrib module's `core_version_requirement`
   against the target; for pre-release testing only, the **lenient plugin**
   (`drupal/lenient_composer_plugin`) permits installs whose constraints
   exclude the current core — never leave it as a permanent prod crutch,
   and record its removal once constraints allow.

## Patches (this project's pattern)

Patches are defined in **`patches/composer.patches.json`** (committed, with
`patches/*.patch` files and `patches.lock.json`), applied by
`cweagans/composer-patches` at install time; `composer-exit-on-patch-failure`
is on — a failing patch must fail the install loudly. Workflow:

1. Add the patch file + an entry keyed by package (comment/URL the issue).
2. Verify locally: `ssh web composer reinstall drupal/<package>` must apply
   it cleanly; a fresh CI install (`--no-dev`) must too. Editing an
   *existing* patch file also needs the reinstall — plain
   `composer install` no-ops when the lock is unchanged and silently
   keeps the old patched code. Generate patch files with `diff -u`
   against the pristine package file (hand-written hunks often fail
   GNU patch even when `git apply --check` passes) and verify with
   both checks before installing.
3. When upstream releases the fix: delete entry + file, `composer update`
   the package, commit lock + patches together. Never silence a failing
   patch by disabling exit-on-failure.

## Scaffold files

`drupal/core-composer-scaffold` copies web-root files (`index.php`,
`update.php`, `.htaccess`, `robots.txt`, default settings…) from packages
explicitly allowed in the top-level `composer.json`
(`drupal/core` and `drupal/legacy-scaffold-assets` are implicitly allowed).
Customize via `extra.drupal-scaffold` in the **root** composer.json —
`locations.web-root`, `file-mapping` (replace / append+prepend / `false` to
skip / `overwrite: false` for starter files) — or a
`post-drupal-scaffold-cmd` patch script. Never edit scaffolded copies in
place; local edits are overwritten on update. This project's mappings
(e.g. `development.services.yml` → `env/`, `robots.txt` append from
`env/`, `.editorconfig` skipped) are the pattern to follow. If an update
seems to have no effect, delete/rename the target file and reinstall.

## Custom module dependencies

Two strategies, in order of preference for site-specific modules:

1. **Require third-party libraries in the root composer.json** (simplest for
   site-specific custom modules with no distribution ambitions).
2. **Path repository** for reusable custom modules: the module carries its
   own `composer.json` (`"type": "drupal-custom-module"` for private code,
   `drupal-module` for drupal.org), the root composer.json gains a `path`
   repository for it, and the site requires `<org>/<module>`. The module's
   `drupal/core` constraint must match its info.yml
   `core_version_requirement`. The Wikimedia merge plugin is deprecated —
   don't use it.

Either way, Drupal module dependencies still belong in info.yml
`dependencies:` (Composer doesn't enable modules), and a module needs no
composer.json at all when it has no external PHP dependencies. Run
`composer validate` in the module before committing a new/changed
module composer.json.

## Local contrib development (path/VCS repositories)

To test a local checkout or issue fork of a contrib project instead of the
packaged release: add a `path` (symlink — edits live-update) or `vcs`
(clone — edits need commit + `composer update <pkg>`) repository **first**
in `repositories`, then `composer require drupal/<project>:@dev` (adjust
to the branch, e.g. `dev-1.0.x`). **Local-only repositories must never be
committed** — remove the repository entry and restore the versioned
require before committing shared `composer.json` changes.

## Production server rules

- Vendor is built in CI from the committed lock
  (`composer install --no-dev`) and shipped in the release package
  (see `scripts/DEPLOYMENT.md` / `scripts/deploy-release.sh`). The
  production server never runs `composer update` or `require`
  (constraint drift with no review trail).
- Emergency server-side repair only: `composer install --no-dev
  --prefer-dist --no-interaction` from the committed lock, then
  `drush cr` + `drush updb -y` and verify. Platform PHP on the server must
  match what the lock was generated with (CI: PHP 8.4) — if it differs,
  rebuild in CI instead of installing on the server.
- Lockfile is production truth: if prod vendor and lock disagree, redeploy
  from CI rather than patching by hand.

## Troubleshooting (fast patterns)

- `package not found`: missing repository (add packages.drupal.org/8, see
  above) or wrong name — check `composer show <pkg> --all`.
- Plugin blocked: it's not in `allow-plugins` — deliberate, review the plugin.
- Patch failure: fix the patch against the installed version; verify by
  re-running `composer install` (re-applies patches from the lock), not
  `composer reinstall`; never disable exit-on-patch-failure to ship.
- `composer reinstall` half-removed a package (`Package is not installed:
  <name>-<version>`) after deleting its directory: reinstall is remove +
  install, and the install step can fail. Recover immediately with
  `composer install` (restores missing packages from the lock and applies
  patches) before running any drush command; prefer `composer install`
  after editing patch files in this repo.
- Scaffold file unchanged after update: delete target, reinstall.
- Out of memory: `COMPOSER_MEMORY_LIMIT=-1`.
- Advisory without available fix: report it (see **drupal-update**); don't
  force unsafe updates.

## Verification

- `ssh web composer validate` clean; `git status` shows only intentional
  json/lock/patch/scaffold-mapping changes.
- Fresh-install proof: `composer install --no-dev --prefer-dist` in a clean
  copy/CI matches local behavior (patches apply, scaffold lands).
- Site boots: `drush status`, `drush updb -y` result, `config:status` reviewed.
