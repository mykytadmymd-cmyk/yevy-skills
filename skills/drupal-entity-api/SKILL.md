---
name: drupal-entity-api
description: >-
  Drupal Entity API for custom modules: content vs configuration entities,
  bundles, entity type attributes and handlers, base field definitions,
  storage CRUD and queries, entity access, links/routes, validation,
  revisions and translations pointers. Use when creating a custom entity
  type, loading/querying entities, checking entity access, or debugging
  entity storage/field definitions.
  Examples:
  - user: "Create a custom content entity for event registrations" -> attribute + fields skeleton
  - user: "Query my custom entities safely" -> storage query + access filtering
  Never use for fields on existing entity types via UI/config (use the UI or
  config-management), or for field *type* plugins (see drupal-plugin-types).
---

## Content vs configuration entities

| | Content entity | Configuration entity |
|---|---|---|
| Storage | Own DB tables (`base_table`, columns from `baseFieldDefinitions()`) | `config` table rows (YAML-exportable) |
| Examples | node, user, media | node types, Views, field configs |
| Revisions/translations | Supported (when declared) | Config translation only |
| Use when | Runtime data users create/edit | Settings/structure exported with the module |

**Bundles** are variants of a content entity type (node types for nodes),
usually themselves a configuration entity (`bundle_entity_type`, with
`bundle_label` and `field_ui_base_route` on the content type). Bundle-less
types are fine for internal data (logs, registrations) — simpler.

## Defining a content entity type

Attribute (Drupal 11 form; annotations are the legacy equivalent). Named
arguments must match `ContentEntityType` in core — verify before use:

```php
<?php

declare(strict_types=1);

namespace Drupal\event_manager\Entity;

use Drupal\Core\Entity\Attribute\ContentEntityType;
use Drupal\Core\Entity\ContentEntityBase;
use Drupal\Core\Entity\EntityStorageInterface;
use Drupal\Core\Entity\EntityTypeInterface;
use Drupal\Core\Field\BaseFieldDefinition;
use Drupal\Core\StringTranslation\TranslatableMarkup;

/**
 * Defines the event registration entity.
 */
#[ContentEntityType(
  id: 'event_registration',
  label: new TranslatableMarkup('Event registration'),
  base_table: 'event_registration',
  entity_keys: [
    'id' => 'id',
    'uuid' => 'uuid',
    'label' => 'label',
  ],
  handlers: [
    'view_builder' => 'Drupal\Core\Entity\EntityViewBuilder',
    'list_builder' => RegistrationListBuilder::class,
    'access' => RegistrationAccessControlHandler::class,
    'form' => [
      'default' => 'Drupal\Core\Entity\ContentEntityForm',
      'add' => 'Drupal\Core\Entity\ContentEntityForm',
      'edit' => 'Drupal\Core\Entity\ContentEntityForm',
      'delete' => 'Drupal\Core\Entity\ContentEntityDeleteForm',
    ],
    'route_provider' => [
      'html' => 'Drupal\Core\Entity\Routing\AdminHtmlRouteProvider',
    ],
  ],
  links: [
    'canonical' => '/admin/event-registrations/{event_registration}',
    'add-form' => '/admin/event-registrations/add',
    'edit-form' => '/admin/event-registrations/{event_registration}/edit',
    'delete-form' => '/admin/event-registrations/{event_registration}/delete',
    'collection' => '/admin/event-registrations',
  ],
  admin_permission: 'administer event registrations',
)]
final class EventRegistration extends ContentEntityBase {

  public static function baseFieldDefinitions(EntityTypeInterface $entity_type): array {
    $fields['id'] = BaseFieldDefinition::create('integer')
      ->setLabel(t('ID'))
      ->setReadOnly(TRUE);
    $fields['uuid'] = BaseFieldDefinition::create('uuid')
      ->setLabel(t('UUID'))
      ->setReadOnly(TRUE);
    $fields['label'] = BaseFieldDefinition::create('string')
      ->setLabel(t('Label'))
      ->setRequired(TRUE)
      ->setTranslatable(TRUE)
      ->setDisplayConfigurable('view', TRUE)
      ->setDisplayConfigurable('form', TRUE);
    $fields['status'] = BaseFieldDefinition::create('boolean')
      ->setLabel(t('Published'))
      ->setDefaultValue(TRUE);
    $fields['created'] = BaseFieldDefinition::create('integer')
      ->setLabel(t('Created'))
      ->setDescription(t('The time the registration was created.'));
    return $fields;
  }

  public function getLabel(): string {
    return (string) $this->get('label')->value;
  }

  public function setLabel(string $label): static {
    $this->set('label', $label);
    return $this;
  }

  public static function preCreate(EntityStorageInterface $storage, array &$values): void {
    parent::preCreate($storage, $values);
    $values['created'] = \Drupal::time()->getRequestTime();
  }

}
```

Handlers worth knowing: `storage` (default SQL), `storage_schema`
(indexes), `access` (extend `EntityAccessControlHandler` — without one,
`admin_permission` gates everything), `views_data`, `translation`.
Links alone create no routes — they work with a `route_provider` handler
(generates `entity.{type}.*` routes) or your own `routing.yml`;
`$entity->toUrl('edit-form')` resolves them. Cache clears are required
after any entity-type definition change.

## Working with entities (storage via injected manager)

Never static `Entity::load()`/`Node::load()` in OO code — inject
`EntityTypeManagerInterface` and use storage (testable, decoupled):

```php
use Drupal\Core\Entity\EntityTypeManagerInterface;

final class RegistrationService {

  public function __construct(
    protected EntityTypeManagerInterface $entityTypeManager,
  ) {}

  public function findPublished(): array {
    $storage = $this->entityTypeManager->getStorage('event_registration');
    $ids = $storage->getQuery()
      ->condition('status', 1)
      ->sort('created', 'DESC')
      ->range(0, 50)
      ->accessCheck(TRUE)
      ->execute();
    $entities = $storage->loadMultiple($ids);
    // accessCheck() filters nodes only. For custom content entities it adds
    // a query tag nothing alters — filter by access after loading, and
    // compute any totals after this filter (see security rules).
    return array_filter($entities, fn ($e) => $e->access('view'));
  }

}
```

- Create: `$storage->create([...])->save()` (not persisted until save;
  `enforceIsNew(TRUE)` to insert with a preset id). Batch-load with
  `loadMultiple()` — never `load()` in loops.
- Access: `$entity->access('view'|'update'|'delete', $account)`; for
  create-access without an entity use the access control handler:
  `$this->entityTypeManager->getAccessControlHandler('event_registration')->createAccess(...)`.
- The same query/access/total rules as the **security-rules** apply:
  counts and aggregates must be computed after the access filter.

### Field semantics

A field's meaning matters more than its data type: `price` is what is
charged, `list_price` is the pre-discount ("was") price, `title` is not
`label`. Never mirror a derived value into a field with different semantics
(copying `price` into `list_price` makes every line look discounted) and never
overwrite a field whose meaning you are not maintaining. Write a derived value
only to the field that owns that meaning, or compute it where it is consumed.

## Validation, revisions, translations (pointers)

- `$entity->validate()` runs field/entity constraints regardless of entry
  path (forms, REST, code) — validate programmatically created entities.
- Revisionable/publishable/translatable are opt-in declarations
  (`revision_table`, `translatable: TRUE`, revision UI handlers) — adding
  them later is a migration; decide at creation.
- Computed (dynamic) field values: `computed` property classes on base
  fields — see official Entity API docs before inventing workarounds.

### Access and source-field traps

- **A form display is not enough.** `ProfileFormWidget` skips its access
  check for new accounts, but on `/user/{uid}/edit` it requires profile
  create/update access: grant the role's generated permissions
  (`create <type> profile`, `update own <type> profile`) in the same pass as
  the display config, or the section silently stays `#access = FALSE`.
- **Media source field:** `$entity->getSource()->getConfiguration()['source_field']`,
  not `getSource()->getMetadata()` (that is a per-field metadata collector
  needing `($entity, $field_name)` in D11).

## Schema changes on installed sites

Changing `baseFieldDefinitions()` after install does nothing until the
entity definition is updated: ship an idempotent `hook_update_N` /
`hook_post_update_NAME` that updates field storages and the entity type
(see Update API docs), and test it by running it twice.

## Verification

- Enable the module; confirm the table exists
  (`ssh web drush sqlq "SHOW TABLES LIKE 'event_registration'"` — quote
  carefully through `ssh web`).
- Kernel test: create → load → query (with access filtering) → delete.
- `drush cr` after every definition change; watch for entity-definition
  update warnings in watchdog.
