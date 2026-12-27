# GitLab CI for Drupal contrib (not this site's pipeline)

This project deploys with GitHub Actions (`SKILL.md`). Drupal.org contrib
modules and themes use GitLab CI on `git.drupalcode.org`. This reference is
for work on a contrib project or a drupal.org issue fork.

## The one file to add

`.gitlab-ci.yml` at the project root, copied from the Drupal Association
template:
`https://git.drupalcode.org/project/gitlab_templates/-/raw/main/gitlab-ci/template.gitlab-ci.yml`
(add it through the GitLab UI: New file -> select the template, or commit it
from a fork/MR branch).

The template includes three centrally maintained files, so the project stays
current without edits:

```yaml
include:
  - project: $_GITLAB_TEMPLATES_REPO
    ref: $_GITLAB_TEMPLATES_REF
    file:
      - '/includes/include.drupalci.main.yml'
      - '/includes/include.drupalci.variables.yml'
      - '/includes/include.drupalci.workflows.yml'
```

Do not copy those include files into the project; only the template is
committed.

## What the pipeline runs

| Job area | Checks |
|---|---|
| Composer | `composer validate`, `composer.lint` |
| PHP | phpcs (Drupal/DrupalPractice), phpstan, phpunit (kernel/functional as configured) |
| Frontend | eslint, stylelint, twig-cs-fixer, cspell |
| Security | secret detection |
| Compatibility | upgrade status, Drupal CMS variant |
| Browser | nightwatch (when opted in) |

The default runs on merge requests, tags, the default branch, and manually.

## Variants (Drupal/PHP matrix)

Opt in with variables in your `.gitlab-ci.yml`:

| Variable | Tests against |
|---|---|
| `OPT_IN_TEST_CURRENT` | Current stable Drupal (default 1) |
| `OPT_IN_TEST_MAX_PHP` | Highest supported PHP |
| `OPT_IN_TEST_PREVIOUS_MINOR` | Previous Drupal minor |
| `OPT_IN_TEST_PREVIOUS_MAJOR` | Previous Drupal major |
| `OPT_IN_TEST_NEXT_MINOR` | Next minor (auto-on during beta/rc) |
| `OPT_IN_TEST_NEXT_MAJOR` | Next major |
| `OPT_IN_TEST_DRUPAL_CMS` | Drupal CMS variant |

```yaml
variables:
  OPT_IN_TEST_PREVIOUS_MAJOR: 1
  OPT_IN_TEST_MAX_PHP: 1
```

Override variables, never the included template files.

## Local validation

- YAML syntax: `yamllint .gitlab-ci.yml` (or any YAML parser).
- The templates repository ships local check scripts (`scripts/run-local-checks.sh`);
  fetch them only if you are working inside a checkout of the templates.
- PHPCS/PHPStan/PHPUnit locally match the pipeline's checks: run them in
  the web container against the module (`ssh web ./vendor/bin/phpcs ...`).

## Common problems

| Symptom | Cause |
|---|---|
| Pipeline does not start | No `.gitlab-ci.yml` on the branch, or workflows exclude the event |
| phpcs fails on files you did not touch | The job checks the whole project; fix or exclude with a documented reason |
| Wrong Drupal version tested | Variant variables missing in your file |
| Job not present | Opt-in variable not set |
| MR pipeline green but default branch red | Different workflow rules per branch; check the default-branch run |

## Boundaries

- This file is not a deploy pipeline: it tests a contrib module.
- This project's deployment stays `deployment` (GitHub Actions -> server).
- Drupal.org issue work follows the contrib workflow, not this repo's rules.
