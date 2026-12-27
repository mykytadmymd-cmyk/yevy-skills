---
description: Class references — import with use at top of file, never fully-qualified paths in hooks or bodies
paths:
  - "**/modules/custom/**/*.php"
  - "**/modules/custom/**/*.module"
  - "**/modules/custom/**/*.install"
  - "**/modules/custom/**/*.theme"
  - "**/themes/custom/**/*.theme"
---

# Class References

Import every class at the top of the file with `use` and use the short
name everywhere — in hook signatures and in bodies alike. Never write a
fully-qualified `\Drupal\...` path inline.

```php
// WRONG: fully-qualified path in the signature.
function mymodule_form_alter(array &$form, \Drupal\Core\Form\FormStateInterface $form_state, string $form_id): void

// RIGHT: imported at the top, short name in the signature.
use Drupal\Core\Form\FormStateInterface;

function mymodule_form_alter(array &$form, FormStateInterface $form_state, string $form_id): void
```

Detection from the project root:

```bash
grep -rnP 'function\s+\w+\([^)]*\\Drupal\\' www/modules/custom www/themes/custom --include='*.module' --include='*.theme' --include='*.php'
grep -rnP '\\(Drupal)\\(Core|Component)\\[A-Z]' www/modules/custom www/themes/custom --include='*.module' --include='*.theme' --include='*.php'
```

Static service-locator calls (`\Drupal::request()`, `\Drupal::service()`)
in procedural `.theme`/`.module` code are the existing convention and are
not class paths — this rule covers namespaced class names, not the
`\Drupal::` facade.
