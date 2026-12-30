---
name: deployment
description: >-
  Operate and audit this project's GitHub Actions deployment pipeline: build
  on the runner, rsync release to the server, drush updb/cim, database
  backups. Use when asked about deploy, release, staging vs production,
  deployment failures, rollback, deploy secrets, or CI gate triage.
  Examples:
  - user: "why did the deploy fail?" -> log-first CI gate triage, class the failure
  - user: "how does production get deployed?" -> pipeline map + invariants
  - user: "roll back the last deploy" -> rollback options from the backups
  Never use to perform a deploy yourself (git writes and production changes
  are the user's) and never for Drupal module updates on the local site
  (drupal-update owns those).
---

# Deployment (GitHub Actions -> server)

Read-only operator's map of the real pipeline. This skill carries the
pipeline map and invariants; `scripts/DEPLOYMENT.md` is the runbook
supplement (setup, secrets, exclusions, troubleshooting signatures and
recoveries). `scripts/deploy-release.sh` is the ground truth for step
order — read it before changing any deploy file.
Never run a deploy: agents inspect, diagnose and prepare; the user pushes.

## Ground truth files

| File | Role |
|---|---|
| `.github/workflows/deploy.yml` | Triggers, build job, staging/production deploy jobs |
| `scripts/deploy-release.sh` | What actually runs on the runner and over SSH |
| `scripts/DEPLOYMENT.md` | Runbook: setup, secrets, exclusions, troubleshooting signatures + recoveries (no step map — that is this skill + the script) |
| `.deployignore` | Single source of rsync excludes (packaging + live sync) |

The production host is Combell: DNS, SSL, PHP version and SSH keys on the
host side belong to the `combell-hosting` skill, not to this pipeline.
Drupal.org contrib modules use GitLab CI instead: see
`references/gitlab-ci-drupal.md`.

## Pipeline map

| Event | Target |
|---|---|
| Push to `main` | `staging` GitHub Environment |
| Push to `prod` | `production` GitHub Environment |
| Manual **Run workflow** | staging only (production cannot be started manually) |

Three jobs: **build** (ubuntu-latest) checks out the branch, validates
`composer.json`, runs `composer install --no-dev`, builds the theme
(`npm ci` + `npm run build`), packages the tree with `.deployignore` and
uploads `deployment-package`; **deploy_staging / deploy_production** download
that artifact and run `bash scripts/deploy-release.sh` with environment-scoped
secrets (`SSH_HOST`, `SSH_USER`, `SSH_PRIVATE_KEY`, `SSH_KNOWN_HOSTS`,
`DEPLOY_PATH`, optional `SSH_PORT`).

The script, in order: validates path/host inputs, configures SSH with a pinned
host key, unpacks the artifact, rebuilds theme assets and the pinned
friendly-challenge widget (SHA-256 verified), creates a pre-deploy DB dump when
server Drush works, rsyncs (content-based `--checksum`, no `--delete`), mirrors
`config/sync`, prunes stale code files (Step 5c, before any Drush command),
runs `drush cr` / `updb -y` / `cim -y`, imports `nl`/`de` interface
translations, then creates and verifies the post-deploy dump.

## Invariants (audit any change against these)

- **Content is not deployed.** Only tracked code and `config/sync` reach production; content entities (nodes, products and their field values, path aliases, redirects, menus, terms, metatag field values, orders) stay in the database. Never plan a fix as a content edit - fix it in code or config, or hand it to an editor.
- `permissions: contents: read` at workflow level; no `write-all`.
- Secrets are environment-scoped, never repo-wide, never echoed.
- SSH host key is pinned (`SSH_KNOWN_HOSTS`, `StrictHostKeyChecking=yes`);
  the private key is validated before use.
- Production is gated by the `production` environment (add required
  reviewers there; see DEPLOYMENT.md) and only by a `prod` push.
- The deploy sync never deletes server files: `settings.php`,
  `sites/default/files`, `env/` and `db-backups/` survive. Only `config/sync`
  is mirrored and code trees are pruned, both with guards. The prune
  (Step 5c) covers `modules`, `themes`, `profiles` and `core` extensions plus
  `vendor` packages, and runs **before any Drush command** — that ordering is
  load-bearing: a file deleted upstream inside a shipped extension (e.g.
  `entity.views.inc` in entity 1.9, whose hook moved to `entity.module`)
  otherwise survives the no-`--delete` sync and fatals the first `drush cr`
  with a redeclare error. Pruning only ever deletes inside shipped roots;
  code of extensions absent from the artifact is kept.
- Nothing is built on the server: `node_modules` never ships, and the server
  has no Node.js (module runtime code must degrade gracefully there).
- `vendor/` is built in CI from the committed lock; never `composer update`
  on the server.
- Every dangerous remote command is fed a validated path list (no unquoted
  interpolation).

## Checking a deploy (read-only)

```bash
gh run list --workflow=deploy.yml --limit 10      # when gh is authenticated
gh run view <run-id> --log-failed                 # failing steps only
gh run view <run-id> --job <job-id> --log         # one job, full log
```

No `gh` access: ask the user for the run URL or the log excerpt. Never guess
a deploy's state from the branch alone.

## CI gate triage (before re-running anything)

A red check is a claim, not a diagnosis. Establish three things from the log:
what failed (read the FIRST error, not the tail), which class it is
(**bug** = deterministic, **flaky** = intermittent, **environment** = version,
secret, runner or cache, **pipeline** = the workflow itself is wrong), and
whether this change caused it (compare with the base branch's recent runs).
Then recommend exactly one action. Re-running a flaky test without fixing it
is not an action.

## Deploy tail and update-hook traps

Order on the target: `drush updatedb -y` (**loop** until `updatedb:status` is
clean) → `drush cr` → `drush cim -y` → `drush cr` → `drush deploy:hook -y` →
verify. `drush deploy` does updb → cim → cr → deploy:hook (plus cache warm on
11.2+), but it does not loop updb and does not check the result afterwards.

- **Update hooks run before config import.** A `hook_update_N()` cannot rely
  on config, fields or modules that only arrive in this deploy's import.
  Enable the module inside the hook, or put the work in a Drush deploy hook
  (`my_module.deploy.php`), which runs after the import and has its own
  tracking collection.
- **A killed `updb` strands maintenance mode.** Drush turns it on and appends
  the restore as the batch's last operation; if the process dies, the restore
  never runs, and a retry preserves the now-stranded "on" value. Check
  `drush maint:status` (exit 3 = on) after any non-zero/killed updb, finish
  the updates, then `drush maint:set 0` + `drush cr`.
- **Update hooks are "once per database".** A hook that writes to a shared
  external store (payment provider, cloud, SaaS) re-fires from every clone or
  stale environment that runs updb. Prefer a deliberate one-off command; if a
  hook must do it, gate on durable per-item state you control (an out-of-band
  revert leaves nothing the hook can see) and skip external writes outside
  production.
- **`custom_field` `addColumn()` / `addExtraColumns()` / `removeColumn()`
  truncate and then batch-restore.** An interrupted updb can silently empty
  the field (valid empty values, no error). Snapshot the dedicated data and
  revision tables inside the hook before calling it, and check the `batch`
  and `queue` tables after a suspect run before trusting it.
- **Service arity, Drush command discovery, vendor skew.** A constructor
  change must ship with the `services.yml` that wires it; a Drush command
  missing after deploy usually means a stale container or an unshipped
  `drush.services.yml`; committing `vendor/` for a git-state host produces
  autoloader skew (`ComposerAutoloaderInit not found`).

## Post-deploy verification

The workflow's green run means the script finished with verified backups and
Drupal commands exit 0. Then check the observable surface:

1. Public site: `curl -sS -o /dev/null -w '%{http_code} %{time_total}\n' https://<site>/`
   (expect 200) and one authenticated path such as `/user/login`.
2. `config:status` on the server is clean if you have server access; a
   pending-import state means `cim` did not fully apply.
3. Watchdog errors: `drush watchdog:show --severity=Error --count=20`.
4. One real user journey (product page, add to cart, checkout as far as
   safe) via the browser agent.

Theme/module `.po` files are imported after `cim` with
`drush locale:import --type=not-customized --override=not-customized <lang> <path>`
(path relative to the docroot), never `locale:update` (network fetch + config
rewrites). Re-check `config:status` afterwards: the import can rewrite base config
for objects sourced from a non-default language.

## Rollback

Files are never deleted and the pre-deploy dump is `db-backups/before-<UTC>.sql.gz`
(post-deploy: `after-...`). A full rollback is: restore the `before` dump on the
server, then redeploy the previous commit through the workflow so files match
again (rsync overwrites only changed content). Config import is one-way: the
database restore, not a hand `cim`, is the reliable path. These operations run
on the server with production credentials, by the user - prepare the exact
commands, never execute them yourself.

## Common mistakes

- Running `bash scripts/deploy-release.sh` locally: it needs `RUNNER_TEMP`
  and the SSH secrets; it is written for the Actions runner.
- Committing build output (`vendor/`, `node_modules/`, theme dist) instead of
  letting CI build it.
- Editing `.deployignore` without checking both packaging and live sync use it.
- `composer update` on the server or manual rsync instead of the workflow.
- Treating a skipped pre-deploy backup as success: it is reported, and a
  deploy without a rollback point deserves a second look.
- Diagnosing from the last lines of a failed log (the first error is the cause).

## Update hooks run before config import

The deploy script runs `updb` BEFORE `cim`, so an update hook that needs a newly
imported field or config will not see it on the first deploy. Guard for its
absence (or leave a state flag that cron completes after the import); an update
hook never runs twice.
