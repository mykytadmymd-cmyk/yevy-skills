# Drupal integration for /llms.txt

Three paths, cheapest first. Docroot is `$DDEV_DOCROOT` (`www` here); Drupal
tooling runs through `ssh web`.

## Path A - static file (no code)

1. Write `www/llms.txt` (UTF-8, LF) and commit it; it ships with the code on deploy.
2. Nothing to enable and no cache metadata: the web server serves an existing
   file before Drupal's front controller (`try_files` in the DDEV nginx config).
3. Verify with the curl block in SKILL.md.

Use it when the content changes with releases. Remove the file before adding a
route at `/llms.txt`: the static file always wins.

## Path B - the llm_support recipe (no custom code)

The recipe provides full llms.txt support for Drupal 10.3+ and includes:

| Module | Job |
|--------|-----|
| `llms_txt` | Authoring and output of the `/llms.txt` file |
| `markdownify` | Markdown output per entity (the `.md` mirrors) |
| `token_filter` | Token support in the text format used to author the file |

```bash
ssh web composer require drupal/llm_support
ssh web drush recipe recipes/llm_support
ssh web drush cr
ssh web drush config:status        # expect only your new config
```

Then configure the modules from their settings pages (the project pages and
`/admin/help` are the source of truth; do not guess UI paths) and author the file
in the UI. Export config after changes (`ssh web drush cex -y`) and check the
diff for unrelated drift.

To take the modules without the recipe:

```bash
ssh web composer require drupal/llms_txt drupal/markdownify drupal/token_filter
ssh web drush en -y llms_txt markdownify token_filter
```

No `llms-full.txt` is produced: a full-site content dump is usually too large to
be useful, and the recipe does not support it.

## Path C - custom module (dynamic, full control)

Only when the file must be generated from content or needs logic the modules do
not offer. Example module `llms_txt_custom`:

`llms_txt_custom.info.yml`

```yaml
name: 'LLMs.txt'
type: module
description: 'Publishes a curated /llms.txt index for LLM agents.'
package: SEO
core_version_requirement: ^10.3 || ^11
dependencies:
  - drupal:node
```

`llms_txt_custom.routing.yml`

```yaml
llms_txt_custom.index:
  path: '/llms.txt'
  defaults:
    _controller: '\Drupal\llms_txt_custom\Controller\LlmsTxtController::build'
    _title: 'llms.txt'
  requirements:
    _permission: 'access content'
```

`src/Controller/LlmsTxtController.php`

```php
<?php

declare(strict_types=1);

namespace Drupal\llms_txt_custom\Controller;

use Drupal\Core\Cache\CacheableMetadata;
use Drupal\Core\Cache\CacheableResponse;
use Drupal\Core\Controller\ControllerBase;
use Drupal\node\NodeInterface;

/**
 * Serves the /llms.txt index.
 */
final class LlmsTxtController extends ControllerBase {

  /**
   * Builds the llms.txt response.
   *
   * @return \Drupal\Core\Cache\CacheableResponse
   *   The Markdown response, tagged with everything it depends on.
   */
  public function build(): CacheableResponse {
    $site_config = $this->config('system.site');

    // All links below are absolute, so no `Base URL:` line is needed. If you
    // add one, it must be the directory of this file (https://site/), never
    // the front page: on a multilingual site <front> resolves to /en or /nl.
    $lines = [
      '# ' . $site_config->get('name'),
      '',
      '> ' . ($site_config->get('slogan') ?: 'Information for LLM agents.'),
      '',
      '## Pages',
      '',
    ];

    $node_storage = $this->entityTypeManager()->getStorage('node');
    $nids = $node_storage->getQuery()
      ->accessCheck(TRUE)
      ->condition('status', 1)
      ->condition('type', ['page', 'article'], 'IN')
      ->sort('title')
      ->range(0, 50)
      ->execute();

    $cacheability = new CacheableMetadata();
    $cacheability->addCacheTags($this->entityTypeManager()->getDefinition('node')->getListCacheTags());
    $cacheability->addCacheableDependency($site_config);
    $cacheability->addCacheContexts(['url.site']);

    foreach ($node_storage->loadMultiple($nids) as $node) {
      if (!$node instanceof NodeInterface) {
        continue;
      }
      $access = $node->access('view', NULL, TRUE);
      $cacheability->addCacheableDependency($access);
      if (!$access->isAllowed()) {
        continue;
      }
      $cacheability->addCacheableDependency($node);
      $lines[] = sprintf(
        '- [%s](%s)',
        $node->getTitle(),
        $node->toUrl('canonical', ['absolute' => TRUE])->toString(),
      );
    }

    $response = new CacheableResponse(implode("\n", $lines) . "\n", 200, [
      'Content-Type' => 'text/plain; charset=utf-8',
    ]);
    $response->addCacheableDependency($cacheability);

    return $response;
  }

}
```

Notes:

- Run `ssh web drush cr` after adding the route: routing is cached.
- The response stays cacheable for anonymous users; node and config saves
  invalidate it through the tags, and the access results carry their own contexts.
- Extend the query with what actually matters (more bundles, taxonomy pages,
  specific fields) and keep the annotations honest.
- Emit Markdown directly. Do not `render()` a themed page into the response.

### Multilingual

- With URL language negotiation the route also answers at `/xx/llms.txt`; per
  the spec, a file at `/xx/llms.txt` covers the URLs under `/xx/`.
- Decide once: one file per language (filter content by the current language and
  add `languages:language_interface` and `languages:language_content`) or one
  master file with absolute URLs for every language. Never mix languages
  without a label.

### Advertise the file in page heads

```php
/**
 * Implements hook_page_attachments().
 */
function llms_txt_custom_page_attachments(array &$attachments): void {
  $attachments['#attached']['html_head_link'][] = [
    'rel' => 'describedby',
    'href' => '/llms.txt',
  ];
}
```

For the `rel="alternate" type="text/markdown"` counterpart, point it at the real
mirror URL your setup serves (Markdownify's pattern, verified on the page), never
at a guessed suffix.
