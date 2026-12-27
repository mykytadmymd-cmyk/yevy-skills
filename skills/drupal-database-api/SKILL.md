---
name: drupal-database-api
description: >-
  Drupal Database API for custom tables: injected Connection usage, dynamic
  select queries, inserts/upserts/merges, updates/deletes, static queries
  with placeholders, and transactions. Use when a module needs its own
  tables or bulk SQL. Prefer Entity/Config storage APIs for entity and
  configuration data — direct SQL is for custom tables only.
  Examples:
  - user: "Add a dynamic query with conditions and sorting" -> select builder pattern
  - user: "Upsert rows without duplicate-key errors" -> upsert() pattern
  Never use for reading/writing entities (see drupal-entity-api) or config
  (see config-management).
---

## Rules of engagement

- **Almost never raw SQL for entity/config data.** Use entity storage or
  the Config API. The Database API is for your own tables (logs, queues,
  counters) and bulk operations storage can't express.
- Inject `Drupal\Core\Database\Connection` (`database` service) — never
  `\Drupal::database()` in classes. Procedural `db_*` functions are
  deprecated; don't use them.
- **Always placeholders.** `query()` prefixes tables written as `{name}` —
  braces *inside a quoted value* get rewritten to `""`. Bind anything
  containing braces: `query('... data = :data', [':data' => '{}'])`.
- Table names in builders are plain (no braces needed); the builder
  prefixes them.

## Dynamic SELECT

```php
<?php

declare(strict_types=1);

namespace Drupal\event_manager\Service;

use Drupal\Core\Database\Connection;

final class RegistrationCounter {

  public function __construct(
    protected Connection $connection,
  ) {}

  /** @return array<string, string> event id => registration count */
  public function countsByEvent(int $minCreated): array {
    $rows = $this->connection->select('event_registration', 'r')
      ->fields('r', ['event_id'])
      ->condition('r.created', $minCreated, '>=')
      ->groupBy('r.event_id')
      ->execute()
      ->fetchAllAssoc('event_id');
    return array_map(fn ($row) => $row->count, $rows);
  }

}
```

Fluent parts: `fields($alias, [...])` / `addField()` (use `addField` when
you need a column alias different from the name), `condition()` (single,
expression objects for OR groups via `orConditionGroup()`), `join()` /
`leftJoin()`, `orderBy()`, `range($start, $length)`, `countQuery()` for
totals, `distinct()`. Fetch modes: `fetchAllAssoc($key)`, `fetchCol()`
(single column list), `fetchObject()` / `fetchClass()` for DTOs. Always
`execute()` explicitly — builders don't run until then (or on iteration).

## Writes

```php
// Insert (batch-friendly):
$this->connection->insert('event_registration_log')
  ->fields(['event_id', 'message'])
  ->values([$eventId, $message])
  ->values([$eventId, $otherMessage])
  ->execute();

// Upsert: update on conflict of the key, insert otherwise.
$this->connection->upsert('event_registration_counter')
  ->fields(['event_id', 'total'])
  ->key('event_id')
  ->values(['event_id' => $eventId, 'total' => $total])
  ->execute();

// Update / delete (always condition-scoped):
$this->connection->update('event_registration_log')
  ->fields(['processed' => 1])
  ->condition('id', $id)
  ->execute();
```

`merge()` is the conditional variant (key match → `condition()`/`update`
fields via `fields()`/`expression()`, else insert). `expression('COUNT(id)')`
covers aggregates the builder can't express(fields).

## Static queries (rare)

For genuinely static SQL only, with named placeholders:

```php
$ids = $this->connection->query(
  'SELECT id FROM {event_registration} WHERE event_id = :event_id ORDER BY created DESC',
  [':event_id' => $eventId],
)->fetchCol();
```

Never interpolate user input into the string, even "trusted" ids — cast or
bind. Prefer the builder whenever the query shape varies at runtime.

## Transactions

All-or-nothing multi-write units:

```php
$transaction = $this->connection->startTransaction();
try {
  $this->connection->insert('event_registration')->fields([...])->values([...])->execute();
  $this->connection->update('event_seat')->fields(['taken' => 1])->condition('id', $seatId)->execute();
}
catch (\Exception $e) {
  $transaction->rollback();
  throw $e;
}
```

(`rollback()` itself throws `TransactionRollbackException` in some flows —
let inner code catch the original exception; verify details in core
`Connection::startTransaction()` for your version.)

## MariaDB / MySQL dialect notes

Drupal's MySQL-family driver runs on MariaDB in DDEV and often in production.
Write SQL portable across both; these are the traps.

- **LIKE with user input**: escape wildcards with
  `$this->connection->escapeLike($term)` and bind
  `'%' . $this->connection->escapeLike($term) . '%'`; a raw `%` turns a search
  into a full scan with surprising matches.
- **Deep pagination**: `range(50000, 20)` scans 50 000 rows. For large tables
  page by key (`condition('id', $lastId, '>')` + `orderBy('id')` +
  `range(0, N)`).
- **ONLY_FULL_GROUP_BY** is on in modern sql_mode: every non-aggregated column
  must be grouped or aggregated.
- **JSON**: MariaDB `JSON` is `LONGTEXT` with a validity check; MySQL has a
  binary type. Do not rely on JSON-path indexes across both.
- **Deadlocks are normal** under concurrency: catch the wrapper, retry the
  whole transaction a bounded number of times with backoff - never inside the
  open transaction.
- **utf8mb4 index length**: 4 bytes per character; keep indexed varchar
  lengths within the InnoDB limit (191 chars is the safe legacy figure).
- **ORDER BY RAND()** sorts the whole table: pick random ids from a count, or
  a random key column.
- **Explicit columns** in `fields()` keep covering indexes usable; avoid
  selecting everything "just in case".
- **InnoDB** for every table with writes or transactions (Drupal's default).
- Slow-query diagnosis (EXPLAIN reading, slow log, locks, bloat): the
  `drupal-performance` skill, its `mysql-mariadb-diagnostics` reference.

## Errors

Write failures throw `Drupal\Core\Database\DatabaseExceptionWrapper`
(wraps `PDOException`). Catch it (or `DatabaseException`) at service
boundaries, log with the logger including SQL context you can safely
share, and convert to domain results — don't leak raw SQL/driver messages
to users (see **security** skill).

## Verification

- Kernel test against the test database: insert/upsert/select round-trip,
  transaction rollback leaves no partial writes.
- `EXPLAIN` any hot query; index condition/sort columns in your schema.
- Grep your diff for string interpolation into `query()` calls — zero
  tolerance.
