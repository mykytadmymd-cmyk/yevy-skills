# Upstream contribution (when the patch should not stay local)

A local patch in `patches/composer.patches.json` is a debt. When the fix is
generic, contribute it upstream and retire the patch after the release. This
file is the workflow; the consumer side stays in SKILL.md.

## 1. Search before writing

- Search the project issue queue for the exact error, function name or
  symptom. An existing issue with an MR means: review it, test it, comment -
  do not open a duplicate.
- Note the issue status (Active, Needs review, Reviewed, Fixed) and the
  branch/version it targets.
- Confirm the bug exists in the installed version, not only in a newer
  checkout: reproduce on a clean copy of the matching branch.

## 2. Prepare the fix

- Work in a clean clone of the project (not in `vendor/` of this site).
- Branch from the branch matching the installed release.
- Keep the change minimal and in the project's style; add or update tests
  when the project has them; run its coding standards if configured.
- Record the reproduction: steps, expected, actual, environment
  (Drupal/PHP versions, module version).

## 3. Issue and fork

- Open the issue (or comment on the existing one) with the reproduction,
  proposed fix and the patch/MR link. drupal.org issue creation is a
  CAPTCHA-protected web UI: the user submits it, the agent prepares the text.
- Create the issue fork from the issue page (web UI, user action) and note the
  fork branch name shown there.
- Clone the fork, branch `{issue-number}-{short-description}`, commit with
  `Issue #{issue}: {description}`, push.

## 4. Merge request and patch file

- Open the MR against the target branch from the fork (web UI or the MR link
  the fork prints).
- Generate the patch for local use:

  ```bash
  git diff <target-branch>... > MODULE_ISSUE_NUMBER_DATE.patch
  ```

  Name it as SKILL.md documents, put it in `patches/`, add the entry with the
  issue URL.
- When updating a patch: regenerate it on top of the current target branch and
  attach an **interdiff** (the diff between the old and new patch) in the
  issue comment - reviewers read the delta, not the whole patch again.
- Rebase when the target moves; a patch that no longer applies is a patch
  that will silently stop being applied.

## 5. Retire the local patch

When the fix is merged and released:

1. `composer update` the module to a release containing it.
2. Remove the entry from `patches/composer.patches.json` and delete the file.
3. Verify the fix exists in the installed code (grep the installed file for
   the changed line), not only that composer stopped complaining.
4. Close the loop in the issue if you opened it (status Fixed, thank the
   reviewers).

## 6. Etiquette and accuracy

- One issue per problem; do not hijack another issue for an unrelated fix.
- Test on the supported Drupal versions the project declares.
- Credit co-authors and reviewers; do not edit someone else's fork.
- Never paste a patch you did not test as "works"; say what you verified.
- Keep the local patch and the MR in sync or retire one of them - two diverging
  versions of the same fix is how a regression ships twice.
