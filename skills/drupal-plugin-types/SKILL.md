---
name: drupal-plugin-types
description: >-
  Building Drupal plugin types in custom modules: block plugins with
  configuration forms and cache metadata, custom field types/widgets/
  formatters (attributes, schema, property definitions, settings), and
  Views display style plugins. Use when creating a Block plugin, a custom
  field type/widget/formatter, or a Views style plugin, or when a plugin
  is not discovered/showing up.
  Examples:
  - user: "Create a block with a settings form" -> Block plugin + blockForm trio
  - user: "I need a custom field type for seat codes" -> FieldType/Widget/Formatter trio
  - user: "Build a Views format that renders a timeline" -> ViewsStyle plugin skeleton
  Never use for basic scaffolding/routing/queue templates (drupal-code-patterns)
  or for hooks/events (drupal-hooks-events).
---

## Plugin discovery basics

- Plugins are discovered by **directory + PHP attribute** (Drupal 11.1+;
  annotations only for legacy <10.2 compatibility). Class name must equal
  file name, namespace must match the path, module must use a lowercase
  machine name.
- Not discovered? Check: correct directory, attribute class imported,
  `drush cr` run, module enabled, PHP error log clean. A block can list in
  the UI yet fail to place if class/file names mismatch.
- Labels in attributes: `new TranslatableMarkup('...')`, never `t()` calls
  or concatenated strings.

## Block plugins with configuration

Base template (attribute, DI, cache in `build()`): **drupal-code-patterns**
(Block Plugin). Add per-instance settings with the config-form trio —
`blockForm()` (element + `#default_value` from configuration),
`submitConfigurationForm()` (persist with `setConfigurationValue()`),
and read values in `build()` via `$this->configuration` / `getConfiguration()`.

```php
  /**
   * {@inheritdoc}
   */
  public function blockForm($form, FormStateInterface $form_state): array {
    $config = $this->getConfiguration();
    $form['headline'] = [
      '#type' => 'textfield',
      '#title' => $this->t('Headline'),
      '#default_value' => $config['headline'] ?? '',
    ];
    return parent::blockForm($form, $form_state);
  }

  /**
   * {@inheritdoc}
   */
  public function submitConfigurationForm(array &$form, FormStateInterface $form_state): void {
    $this->configuration['headline'] = $form_state->getValue('headline');
    parent::submitConfigurationForm($form, $form_state);
  }
```

Template-rendered blocks: declare the theme hook in `hook_theme()` named
`{module}_<block>` (never `block__…` — that swallows variables), pass
variables as `#name` keys beside `#theme`, and pass render arrays (not
pre-rendered strings) for anything with its own cache metadata. Plain text
goes through `#plain_text`, filtered HTML is a deliberate, reviewed choice.

Cache beyond the `build()` `#cache` array: override `getCacheContexts()`,
`getCacheTags()`, `getCacheMaxAge()` merging with `Cache::mergeContexts()` /
`mergeTags()` / `mergeMaxAges()` over `parent::`. `Cache::PERMANENT` (-1)
never expires on its own; `0` disables caching. Only declare dependencies
the output really has (see **drupal-render-pipeline**).

## Custom field types, widgets, formatters

Three plugin classes, cross-referenced by **id** (not class name):

```
src/Plugin/Field/FieldType/{Name}Item.php
src/Plugin/Field/FieldWidget/{Name}Widget.php
src/Plugin/Field/FieldFormatter/{Name}Formatter.php
```

Field type — attribute, storage schema, typed properties, emptiness:

```php
<?php

declare(strict_types=1);

namespace Drupal\event_manager\Plugin\Field\FieldType;

use Drupal\Core\Field\Attribute\FieldType;
use Drupal\Core\Field\FieldItemBase;
use Drupal\Core\Field\FieldStorageDefinitionInterface;
use Drupal\Core\StringTranslation\TranslatableMarkup;
use Drupal\Core\TypedData\DataDefinition;

/**
 * Provides a seat code field type (code + optional label).
 */
#[FieldType(
  id: 'event_seat_code',
  label: new TranslatableMarkup('Seat code'),
  description: new TranslatableMarkup('Stores a seat code with an optional label.'),
  default_widget: 'event_seat_code_default',
  default_formatter: 'event_seat_code_default',
)]
final class SeatCodeItem extends FieldItemBase {

  public static function schema(FieldStorageDefinitionInterface $field_definition): array {
    return [
      'columns' => [
        'code' => ['type' => 'varchar', 'length' => 32, 'not null' => FALSE],
        'label' => ['type' => 'varchar', 'length' => 255, 'not null' => FALSE],
      ],
    ];
  }

  public static function propertyDefinitions(FieldStorageDefinitionInterface $field_definition): array {
    $properties['code'] = DataDefinition::create('string')
      ->setLabel(t('Seat code'))
      ->setRequired(TRUE);
    $properties['label'] = DataDefinition::create('string')
      ->setLabel(t('Seat label'));
    return $properties;
  }

  public function isEmpty(): bool {
    $code = $this->get('code')->getValue();
    return $code === NULL || $code === '';
  }

}
```

Field settings get the three-step treatment: `defaultFieldSettings()`
defaults, a `field.field_settings.<field_type_id>` config schema mapping in
`config/schema/{module}.schema.yml`, and `fieldSettingsForm()` returning
elements keyed by setting name with `$this->getSetting('...')` defaults.

Widget — `formElement()` returns elements keyed by property name; defaults
come from the current item value:

```php
#[FieldWidget(
  id: 'event_seat_code_default',
  label: new TranslatableMarkup('Seat code'),
  field_types: ['event_seat_code'],
)]
final class SeatCodeWidget extends WidgetBase {

  public function formElement(FieldItemListInterface $items, $delta, array $element, array &$form, FormStateInterface $form_state): array {
    $element['code'] = [
      '#type' => 'textfield',
      '#title' => $this->t('Seat code'),
      '#default_value' => $items[$delta]->code ?? NULL,
      '#maxlength' => 32,
      '#required' => $element['#required'] ?? FALSE,
    ];
    $element['label'] = [
      '#type' => 'textfield',
      '#title' => $this->t('Seat label'),
      '#default_value' => $items[$delta]->label ?? NULL,
      '#maxlength' => 255,
    ];
    return $element;
  }

}
```

Formatter — `viewElements()` returns render arrays (no static renderer
calls in classes); carry cache tags from the items so cached output
invalidates with the entities:

```php
#[FieldFormatter(
  id: 'event_seat_code_default',
  label: new TranslatableMarkup('Seat code'),
  field_types: ['event_seat_code'],
)]
final class SeatCodeFormatter extends FormatterBase {

  public function viewElements(FieldItemListInterface $items, $langcode): array {
    $elements = [];
    foreach ($items as $delta => $item) {
      $elements[$delta] = [
        '#theme' => 'event_manager_seat_code',
        '#code' => $item->code,
        '#label' => $item->label,
        '#cache' => ['tags' => $item->getEntity()->getCacheTags()],
      ];
    }
    return $elements;
  }

}
```

## Views display style plugins

`#[ViewsStyle]` attribute (modern form; the drupal.org tutorial still
shows annotations) on a class in `src/Plugin/views/style/` extending
`StylePluginBase`:

- `defineOptions()` — defaults via `parent::defineOptions()` + your keys.
- `buildOptionsForm()` — admin form for those options (`$this->options`).
- `theme` in the attribute names the template hook
  (`views_view_<id>` → `templates/views-view-<id>.html.twig`), fed by
  `template_preprocess_views_view_<id>()` — keep logic in preprocess,
  presentation in Twig (see **twig-audit** for anti-patterns).
- Ship a ready-made view in `config/install/views.view.<id>.yml` (no
  `uuid:` — see module-scaffold) so the format is usable immediately.

## Verification

- `ssh web drush cr`, then confirm discovery: block in Place Block dialog;
  field type/widget/formatter in the field UI; Views format in display
  settings.
- Kernel test the formatter/widget mapping; check cache tags on output.
- If a plugin silently doesn't appear: directory, namespace, class=file
  name, attribute import, watchdog/PHP log, module enabled.
