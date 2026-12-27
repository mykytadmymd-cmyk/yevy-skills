---
name: drupal-hooks-events
description: >-
  Drupal hooks and Symfony events for custom modules: procedural vs OOP
  #[Hook] implementations, hook ordering/weights, defining your own hooks,
  event subscribers (services.yml tagging, priorities), and dispatching
  custom events. Use when implementing hook_* functions, OOP hook classes,
  EventSubscriber services, custom Event classes, or when ordering between
  modules matters.
  Examples:
  - user: "Add a hook_form_alter to my module" -> OOP or procedural hook guidance
  - user: "Subscribe to config save events" -> EventSubscriber service example
  - user: "My hook must run before X" -> weight / OrderBefore guidance
  Never use for plugin definitions (see drupal-plugin-types) or general
  scaffolding (see module-scaffold).
---

## Hooks vs events — pick correctly

Hooks and events solve the same problem (react to something, in order):

| | Hooks | Events (Symfony) |
|---|---|---|
| Subscriber | `function {module}_{hook}($arg)` in `.module`, or OOP `#[Hook]` method | Class implementing `EventSubscriberInterface`, registered as a service |
| Registry | Collected on cache rebuild (`module_implements`) | Event dispatcher, by event name + priority |
| Dispatch | `moduleHandler()->invokeAll('my_event', [$arg])` | `event_dispatcher->dispatch($event, MyEvent::EVENT_NAME)` |
| Context | Method parameters | Typed Event object (extends `Drupal\Component\EventDispatcher\Event`) |
| Order | Module weight, then alphabetical | Per-listener priority (higher first, default 0) |
| Reuse | One implementation per module per hook | Many listeners per module; own APIs dispatchable |

Rules of thumb:

- **Reacting to core/contrib extension points** (alter forms, preprocess, entity insert): hooks.
- **Your own module's API** (other code should react to *your* occurrences): dispatch custom events.
- **Ordering between modules matters**: prefer event priorities. For hooks, see ordering below.
- New hooks are only discovered on cache rebuild — always `drush cr` after adding/changing hook implementations (procedural or OOP).

## Procedural hooks (`.module`)

Function name `{module}_{hook}()`, typed parameters matching the hook's
documented signature (verify in core source / api.drupal.org — never guess).
`.module` is the one place static `\Drupal::` calls are acceptable (no
constructor injection available); classes still use DI.

```php
<?php

/**
 * @file
 * Hook implementations for the Event Manager module.
 */

use Drupal\Core\Entity\EntityInterface;

/**
 * Implements hook_entity_insert().
 */
function event_manager_entity_insert(EntityInterface $entity): void {
  if ($entity->getEntityTypeId() === 'event') {
    \Drupal::queue('event_manager_notify')->createItem(['id' => $entity->id()]);
  }
}
```

## Presave: persist a marker with the same save

`hook_entity_presave()` is the last point to change an entity before it is
written, and the only entity hook where your changes are saved by the same
write. Use it to:

- enqueue asynchronous work once per real state change;
- set a processed marker after an inline side effect
  (`$order->setData('stock_reduced', TRUE)`), then check that marker at the
  top so retried saves are no-ops.

Do not save the entity again from `hook_entity_insert/update/postsave`: it
can recurse or hit the entity's update lock. If the side effect is slow, do
the work in a queue worker and keep presave to the enqueue + marker.

## OOP hooks (`src/Hook/`, Drupal 11.1+)

Classes in `src/Hook/` with `#[Hook('short_name')]` methods are discovered
and instantiated automatically — no `services.yml` entry, no tag. Constructor
injection works. Prefer this for new modules targeting 11.2+; keep
procedural hooks as the fallback for older targets. Only install/update
hooks stay procedural (`hook_schema`, `hook_install`, `hook_update_N`,
`hook_post_update_NAME` in `.install` / `.post_update.php`).

```php
<?php

declare(strict_types=1);

namespace Drupal\event_manager\Hook;

use Drupal\Core\Hook\Attribute\Hook;
use Drupal\Core\Queue\QueueFactory;
use Drupal\Core\Entity\EntityInterface;

final class EventManagerHooks {

  public function __construct(
    protected QueueFactory $queueFactory,
  ) {}

  #[Hook('entity_insert')]
  public function entityInsert(EntityInterface $entity): void {
    if ($entity->getEntityTypeId() === 'event') {
      $this->queueFactory->get('event_manager_notify')->createItem(['id' => $entity->id()]);
    }
  }

}
```

## Queue workers (core Queue API)

Enqueueing is half the pattern; the worker is the other half. A core queue worker
is a `#[QueueWorker]` plugin whose **id equals the queue name**, processed by cron
or `drush queue:run <queue_name>` (`drush queue:list` shows them):

```php
<?php

declare(strict_types=1);

namespace Drupal\event_manager\Plugin\QueueWorker;

use Drupal\Core\Plugin\ContainerFactoryPluginInterface;
use Drupal\Core\Queue\Attribute\QueueWorker;
use Drupal\Core\Queue\QueueWorkerBase;
use Drupal\Core\Queue\SuspendQueueException;
use Drupal\Core\Entity\EntityTypeManagerInterface;
use Drupal\Core\Extension\ModuleExtensionList;
use Drupal\Core\StringTranslation\TranslatableMarkup;
use Symfony\Component\DependencyInjection\ContainerInterface;

#[QueueWorker(
  id: 'event_manager_notify',
  title: new TranslatableMarkup('Event notifier'),
  cron: ['time' => 30],
)]
final class EventNotifier extends QueueWorkerBase implements ContainerFactoryPluginInterface {

  public function __construct(
    array $configuration,
    $plugin_id,
    $plugin_definition,
    protected EntityTypeManagerInterface $entityTypeManager,
    protected ModuleExtensionList $moduleList,
  ) {
    parent::__construct($configuration, $plugin_id, $plugin_definition);
  }

  public static function create(ContainerInterface $container, array $configuration, $plugin_id, $plugin_definition): static {
    return new static(
      $configuration,
      $plugin_id,
      $plugin_definition,
      $container->get('entity_type.manager'),
      $container->get('extension.list.module'),
    );
  }

  public function processItem($data): void {
    $entity = $this->entityTypeManager->getStorage('event')->load($data['id']);
    if ($entity === NULL || $entity->get('processed')->value) {
      return; // Stale item: re-check state, never assume it is still valid.
    }
    // ... side effect ...
    $entity->set('processed', TRUE)->save();
  }

}
```

- **`create()` is only called when the plugin implements
  `ContainerFactoryPluginInterface`**; without it the manager uses the raw
  constructor and you get `Too few arguments`.
- Attribute parameters must match the attribute class: `cron` is an array
  (`['time' => N]`), not a scalar `time:`.
- Type-hint concrete classes: in D11 `ModuleExtensionList` does **not**
  implement `ExtensionListInterface`. `Bytes::format()` and
  `FileSystem::exists()` are gone: use core constants, `realpath() + is_file()`,
  plain `filesize()`.
- Core queues have **no duplicate detection**: guard enqueueing (only on a real
  change) and make `processItem()` idempotent (reload, re-check, return on stale
  data; persist a marker for exactly-once writes). An exception leaves the item
  for a later retry; throw `SuspendQueueException` when the whole queue is
  blocked.
- Advanced Queue (`advancedqueue` module) is a different API: config-entity
  queues plus `JobType` plugins with retries, states and duplicate fingerprints.
  Pick one API per piece of work; never mix `QueueWorker` and AQ `JobType` for
  the same queue.
- A kernel smoke test that instantiates the worker through the plugin manager
  catches the factory/DI/attribute failure shapes at once.

## Hook ordering

- Default: implementations run by **module weight** (lower first; inspect
  with `drush cget core.extension`), ties broken alphabetically by machine
  name. Set weight with `module_set_weight('my_module', WEIGHT)` (e.g. in
  `hook_install()`).
- Drupal 11.2+: order relative to specific modules with the attribute's
  `order` parameter instead of weights —
  `#[Hook('form_alter', order: new OrderBefore(modules: ['other_module']))]`
  using `Drupal\Core\Hook\Order\OrderBefore` / `OrderAfter`. Verify the
  constructor arguments in core (`RelativeOrderBase`) for your version.
- `hook_module_implements_alter()` is the legacy mechanism (pre-11.2).

## Defining your own hooks

Other modules subscribe by implementing `{their_module}_my_event()`.
Dispatch with `invokeAll` and collect/return values as your API requires;
document every hook in `{module}.api.php`:

```php
// In a service (injected ModuleHandlerInterface $moduleHandler):
$this->moduleHandler->invokeAll('event_manager_seat_booked', [$seat]);

// event_manager.api.php:
/**
 * Alters seat data before booking.
 *
 * @param array $seat
 *   Seat data by reference.
 */
function hook_event_manager_seat_booked_alter(array &$seat): void {}
```

## Event subscribers

Register the subscriber as a service tagged `event_subscriber` (or use the
class FQCN as the service id). `getSubscribedEvents()` maps event name →
method, or `[method, priority]` (higher runs first; default `0`).

```yaml
# event_manager.services.yml
  event_manager.config_subscriber:
    class: Drupal\event_manager\EventSubscriber\ConfigSubscriber
    arguments: ['@messenger']
    tags:
      - { name: event_subscriber }
```

```php
<?php

declare(strict_types=1);

namespace Drupal\event_manager\EventSubscriber;

use Drupal\Core\Config\ConfigCrudEvent;
use Drupal\Core\Config\ConfigEvents;
use Drupal\Core\Messenger\MessengerInterface;
use Symfony\Component\EventDispatcher\EventSubscriberInterface;

final class ConfigSubscriber implements EventSubscriberInterface {

  public function __construct(
    protected MessengerInterface $messenger,
  ) {}

  public static function getSubscribedEvents(): array {
    return [
      ConfigEvents::SAVE => ['onSave', 100],
      ConfigEvents::DELETE => 'onDelete',
    ];
  }

  public function onSave(ConfigCrudEvent $event): void {
    $this->messenger->addStatus('Saved config: ' . $event->getConfig()->getName());
  }

  public function onDelete(ConfigCrudEvent $event): void {
    $this->messenger->addStatus('Deleted config: ' . $event->getConfig()->getName());
  }

}
```

Note: listeners on `KernelEvents::REQUEST` that need the current route name
must use priority **32 or less** (they run before the router resolves,
except very early ones).

## Dispatching custom events

Event class extends `Drupal\Component\EventDispatcher\Event` (not Symfony's —
deprecated), carries an `EVENT_NAME` constant (`{module}_<event>`), and
typed readonly data. Dispatch through the injected
`Symfony\Contracts\EventDispatcher\EventDispatcherInterface` — from a
service, or from an OOP hook class as here:

```php
<?php

declare(strict_types=1);

namespace Drupal\event_manager\Event;

use Drupal\Component\EventDispatcher\Event;
use Drupal\user\UserInterface;

/**
 * Fired when a user logs in.
 */
final class UserLoginEvent extends Event {

  public const EVENT_NAME = 'event_manager_user_login';

  public function __construct(
    public readonly UserInterface $account,
  ) {}

}
```

```php
<?php

declare(strict_types=1);

namespace Drupal\event_manager\Hook;

use Drupal\Core\Hook\Attribute\Hook;
use Drupal\event_manager\Event\UserLoginEvent;
use Drupal\user\UserInterface;
use Symfony\Contracts\EventDispatcher\EventDispatcherInterface;

final class UserLoginHook {

  public function __construct(
    protected EventDispatcherInterface $eventDispatcher,
  ) {}

  #[Hook('user_login')]
  public function userLogin(UserInterface $account): void {
    $this->eventDispatcher->dispatch(new UserLoginEvent($account), UserLoginEvent::EVENT_NAME);
  }

}
```

In `services.yml` the hook class needs no entry (auto-registered); the
dispatcher injection is autowired by Drupal's hook discovery.

## Token API (`hook_token_info` / `hook_tokens`)

Declare token types/tokens in `token_info` (`types` with `needs-data`,
`tokens` per type with `name`/`description`/`type`), supply values in
`tokens($type, $tokens, $data, $options, BubbleableMetadata $metadata)` keyed
by the original `[type:token]` string — omit tokens you don't replace.
Always bubble cache metadata: add the data entity's cache tags (and any
library attachments) to `$bubbleable_metadata`, or replaced output caches
wrongly. OOP forms (`#[Hook('token_info')]`, `#[Hook('tokens')]` with
`StringTranslationTrait`) are the Drupal 11.1+ pattern:

```php
<?php

declare(strict_types=1);

namespace Drupal\event_manager\Hook;

use Drupal\Core\Entity\EntityInterface;
use Drupal\Core\Hook\Attribute\Hook;
use Drupal\Core\Render\BubbleableMetadata;
use Drupal\Core\StringTranslation\StringTranslationTrait;
use Drupal\event_registration\Entity\EventRegistrationInterface;

final class EventRegistrationTokens {

  use StringTranslationTrait;

  /**
   * Implements hook_token_info().
   */
  #[Hook('token_info')]
  public function tokenInfo(): array {
    return [
      'types' => [
        'event_registration' => [
          'name' => $this->t('Event registrations'),
          'needs-data' => 'event_registration',
        ],
      ],
      'tokens' => [
        'event_registration' => [
          'eid' => [
            'name' => $this->t('Registration ID'),
            'description' => $this->t('The registration ID.'),
          ],
          'label' => [
            'name' => $this->t('Registration label'),
            'description' => $this->t('The registration label.'),
          ],
        ],
      ],
    ];
  }

  /**
   * Implements hook_tokens().
   */
  #[Hook('tokens')]
  public function tokens(string $type, array $tokens, array $data, array $options, BubbleableMetadata $metadata): array {
    $replacements = [];
    $registration = $data['event_registration'] ?? NULL;
    if ($type === 'event_registration' && $registration instanceof EventRegistrationInterface) {
      $metadata->addCacheTags($registration->getCacheTags());
      foreach ($tokens as $name => $original) {
        $replacements[$original] = match ($name) {
          'eid' => (string) $registration->id(),
          'label' => $registration->label(),
          default => $replacements[$original] ?? '',
        };
      }
    }
    return $replacements;
  }

}
```

Adjust `hook_token_info_alter()` / `hook_tokens_alter()` only with a clear
reason (you are changing another module's public tokens). Consume tokens
via the injected `token` service (`Token::replace($text, $data)`), never
with string replacement of your own.

## Verification

- `ssh web drush cr` after adding/changing any hook or subscriber.
- Kernel test: call the dispatcher/hook path and assert the subscriber ran
  (see **drupal-testing**); assert ordering with two subscribers at
  different priorities.
- Manually trigger the event (save config, log in) and observe the effect.
- Probing an alter hook: `ModuleHandler::alter('foo', $arg)` dispatches
  `hook_foo_alter()`, not `hook_foo()`, so it silently does nothing for a
  hook named `hook_search_api_query_alter` (that one is invoked as
  `alter('search_api_query', $query)`). To call every implementation of a
  named hook, use `invokeAllWith('hook_name', fn (callable $hook, string
  $module) => $hook($arg))` and print the module names.
- Update hooks: `hook_update_N()` lives in `<module>.install`;
  `hook_post_update_NAME()` is only discovered in
  `<module>.post_update.php` ("Post update function ... not found"
  otherwise).
