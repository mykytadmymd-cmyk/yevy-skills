---
name: drupal-patches
description: >-
  Manage Drupal Composer patches for this project: the committed patches file
  (patches/composer.patches.json), patch naming, applying and re-applying
  patches with cweagans/composer-patches, proving a patch landed in the
  docroot, and retiring patches once upstream ships the fix. Use when adding,
  updating, removing or debugging a patch, when an install reports a patch
  failure, or when a core/contrib bug fix must be carried locally.
  Examples:
  - user: "apply this drupal.org patch" -> fetch the MR diff, save, add the entry, verify
  - user: "patch won't apply" -> check against the package, regenerate, reinstall
  - user: "upstream fixed it" -> remove entry and file, update the package, commit the lock
  Never use for generic Composer require/update work (drupal-composer) or for
  committing vendor changes (patch files/lock only).
---

# Drupal patches

Patches are declared in **`patches/composer.patches.json`** (committed together
with `patches/*.patch` and `patches.lock.json`) and applied by
`cweagans/composer-patches` at install time. `composer-exit-on-patch-failure`
is enabled: a failing patch must fail the install loudly.

## Add a patch: the canonical entry shape

```json
{
    "patches": {
        "drupal/MODULE": {
            "Short description [https://www.drupal.org/i/ISSUE_NUMBER]": "./patches/MODULE_ISSUE_NUMBER_DATE.patch"
        }
    }
}
```

Rules:

- The key is the **Composer package name** (`drupal/core`, `drupal/mollie`,
  `mollie/mollie-api-php`, …), not the project or module label.
- `MODULE` in the file name is the package name after the vendor: `core`,
  `mollie`, `facets_pretty_paths`. `ISSUE_NUMBER` is the drupal.org issue id
  (or the MR number when there is no issue). `DATE` is the day the
  patch was captured.
- The description is one short line, English, ending with the issue URL in
  square brackets. It becomes the composer install output, so it must say what
  the patch does: "Guard against a render array without #attached in
  AjaxRenderer [https://www.drupal.org/i/3614993]".
- Local file patches use `./patches/...` (relative to the project root).
  Remote patches may point at the diff URL instead
  (`https://git.drupalcode.org/project/drupal/-/merge_requests/17529.diff`);
  prefer a local file when the diff could change or disappear.
- Keep the JSON valid and sorted by package; do not reformat unrelated entries.

## Get the patch

- Merge request: `https://git.drupalcode.org/project/<project>/-/merge_requests/<n>.diff`
- Issue attachment: the `https://www.drupal.org/files/issues/...patch` link on the issue.
- Never retype a diff: download it (`curl -sL -o patches/<name>.patch <url>`).

## Apply and verify

`composer install` applies every entry when a package is installed
(CI builds vendor from the lock this way).

Local re-apply of an already installed package:

```bash
# contrib packages
ssh web "cd /var/www/html && composer reinstall drupal/<package>"
```

`composer reinstall` is unreliable here: it deletes the package and then fails
with `Package is not installed` (observed for `drupal/core` and `drupal/gin`).
Recover with `ssh web "cd /var/www/html && composer install"`, which reinstalls
the package from the lock and applies every patch. Never do this on production.

Verify the code, not the command output. In this environment `git apply`
resolves paths against the repository root, so always pass `--directory`:

```bash
git apply --check -p2 --directory=www/core patches/core_3630297_20261217.patch
git apply -p2 --directory=www/core patches/core_3630297_20261217.patch  # manual apply
grep -rn 'type="button" class="help-icon' www/core/themes/default_admin/templates/form/
```

`drupal/core` patches use `-p2` (`extra.patchLevel` in composer.json); contrib
packages use `-p1` with `--directory=www/modules/contrib/<name>` (or
`www/themes/contrib/<name>`).

## When a patch fails

1. Read the composer output: which file, which hunk.
2. Check the package version: the patch was generated for another version.
3. Regenerate the patch against the pristine package file (`diff -u`), keeping
   only the intended hunks.
4. Reinstall the package (above) and confirm the install applies every patch.

Never silence a failure by disabling `composer-exit-on-patch-failure` and never
"fix" it by editing vendor directly as the only change.

## Retire a patch

When upstream ships the fix: delete the entry and the file, `composer update`
the module, verify the fix is in the installed code, and commit the lock, the
patches file and the removed file together. A patch left behind after the fix
either fails to apply or double-applies. The contributor side (opening the
issue, issue fork, MR, interdiff, retiring the patch) is in
`references/upstream-contribution.md`.

## Do not

- Commit `vendor/` or the docroot packages; only composer.json, composer.lock,
  `patches/*` and `patches.lock.json`.
- Patch test-only or platform-specific (e.g. Windows-only) issues: they add
  risk without changing the site.
- Put a patch in `patches/` without an entry in the JSON: it will never apply.
