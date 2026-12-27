# Bootstrapping a Drupal 11 project

From an empty directory to a running site whose configuration is under version
control. The user runs host-level commands (`ddev ...`, `git ...`); the agent
runs everything else through `ssh web`. Never hardcode the docroot: read
`$DDEV_DOCROOT` (this project uses `www`, a fresh DDEV Drupal project usually
`web`).

## 1. Local environment

On the host (user):

```bash
mkdir mysite && cd mysite
ddev config --project-type=drupal11 --docroot=web --php-version=8.4
ddev start
```

Then the agent installs the codebase in the web container:

```bash
ssh web composer create-project drupal/recommended-project:^11 .
ssh web composer require drush/drush
ssh web composer require --dev drupal/core-dev   # phpunit, phpcs, phpstan deps
```

`recommended-project` pins `drupal/core-recommended` (core plus its dependency
locks). Do not `composer update` a fresh project blindly: the lock is a
release, not a suggestion (drupal-composer skill owns version work).

## 2. settings.php

```bash
cp $DDEV_DOCROOT/sites/default/default.settings.php $DDEV_DOCROOT/sites/default/settings.php
chmod 666 $DDEV_DOCROOT/sites/default/settings.php
```

Append (DDEV database defaults are host `db`, user `db`, pass `db`, name `db`):

```php
$databases['default']['default'] = [
  'database' => 'db',
  'username' => 'db',
  'password' => 'db',
  'host' => 'db',
  'port' => '',
  'driver' => 'mysql',
  'namespace' => 'Drupal\\Core\\Database\\Driver\\mysql',
  'prefix' => '',
];

$settings['config_sync_directory'] = '../config/sync';
$settings['hash_salt'] = getenv('DRUPAL_HASH_SALT') ?: 'generate-one-locally';
$settings['update_free_access'] = FALSE;

// Environment overrides stay out of git.
if (file_exists($app_root . '/' . $site_path . '/settings.local.php')) {
  include $app_root . '/' . $site_path . '/settings.local.php';
}

$settings['trusted_host_patterns'] = [
  '^localhost$', '^127\.0\.0\.1$', '^192\.168\..*$', '^.*\.ddev\.site$',
];
```

Production settings (database, salts, reverse proxy, file paths) come from
CI/environment, never from the committed file. Copy the salt from the
environment, never commit a real one.

## 3. Install the site

```bash
ssh web drush site:install standard -y \
  --db-url='mysql://db:db@db/db' \
  --site-name='My site' \
  --account-name=admin --account-pass='admin'
ssh web drush cex -y          # seed config/sync from the installed site
ssh web drush status         # gate: bootstraps, DB connected, config path right
```

Choose `minimal` when the content type will be modeled deliberately; `standard`
only for a quick demo. Every module enabled after this point is a config change
that must be exported.

## 4. Baseline modules (justify each; drupal-module-finder owns the choice)

| Module | Why |
|---|---|
| admin_toolbar | Navigable admin UI |
| pathauto + token | URL policy instead of hand aliases |
| metatag + schema_metatag | Metadata and JSON-LD emitters (drupal-seo-metatag) |
| redirect | 301s for moved content |
| simple_sitemap | Canonical, indexable URLs only |
| seckit | Security headers baseline |
| views_ui / field_ui | Site-building UI; disable per environment if the policy says so |

```bash
ssh web composer require drupal/admin_toolbar drupal/pathauto drupal/metatag \
  drupal/schema_metatag drupal/redirect drupal/simple_sitemap drupal/seckit
ssh web drush en admin_toolbar admin_toolbar_tools pathauto token metatag \
  schema_metatag redirect simple_sitemap seckit -y
ssh web drush cex -y
```

## 5. Repository shape

The user initializes git (`git init`); the agent prepares the ignore file and
reviews what would be committed:

```gitignore
/vendor/
/node_modules/
/web/core/
/web/modules/contrib/
/web/themes/contrib/
/web/sites/default/files/
/web/sites/default/settings.local.php
/web/sites/default/services.local.yml
.ai/
.ddev/.data/
```

Commit `composer.json`, `composer.lock`, `config/sync/`, custom code,
`settings.php` (without secrets), `.ddev/config.yaml`, CI files. Never commit
`vendor/`, built theme assets, or a database dump.

Gate: `ssh web drush status` is healthy, `config:status` reports no changes,
and the first commit contains no secret (`git diff --cached | grep -iE 'password|secret|salt'` reviewed by the user).
