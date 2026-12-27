# MySQL / MariaDB diagnostics for Drupal

Use when a Drupal page or Drush command is slow and the cache layers have been
ruled out (`drupal-performance` SKILL.md diagnoses which layer first). Read
the query evidence before changing SQL or indexes.

## 1. Find the slow queries

Slow query log (DDEV and production; a config change, so ask before prod):

```sql
SET GLOBAL slow_query_log = ON;
SET GLOBAL long_query_time = 1;            -- seconds
SET GLOBAL log_queries_not_using_indexes = ON;  -- noisy: dev only
SHOW VARIABLES LIKE 'slow_query_log_file';
```

In DDEV the log is on the database container; in production use the managed
console or ask the host. Without log access, capture from Drupal:

- `SHOW FULL PROCESSLIST;` while the page hangs: look for `State` like
  `Sending data`, `Copying to tmp table`, `Waiting for lock`.
- Devel's query log or a `Database::startLog('mymodule')` around the suspect
  code, printed with `$this->connection->getLogger()` counts and timings.
- Aggregate the log: `awk` over the slow log grouped by normalized query
  (strip literals) sorted by total time - the in-house replacement for a
  query-analysis tool.

## 2. Read EXPLAIN

```sql
EXPLAIN SELECT ...;
EXPLAIN ANALYZE SELECT ...;   -- MariaDB 10.1+ / MySQL 8: real timings
```

| Column | Read it as |
|---|---|
| `type` | Access order, best to worst: `const/eq_ref > ref > range > index > ALL`. `ALL` on a big table is a scan. |
| `key` | Which index was used; `NULL` = none. |
| `rows` | Estimated rows examined; compare with rows returned. |
| `filtered` | Percent left after the condition; low = examining many rows to keep few. |
| `Extra` | `Using temporary` / `Using filesort` = sort/materialization cost; `Using index` = covering (good); `Using where` = filter after access. |

A query is suspicious when it scans (`ALL`), sorts a large set
(`Using temporary; Using filesort`), or examines orders of magnitude more rows
than it returns.

## 3. Index design

- Leftmost prefix: an index on `(a, b, c)` serves `a`, `a,b`, `a,b,c` - not `b` alone.
- Equality columns first, then range/order columns: `WHERE status = 1 ORDER BY created` wants `(status, created)`.
- Covering index: include every selected column when the query is hot and the rows are few (`Using index`).
- High cardinality first inside the prefix; a boolean-only index is rarely worth its write cost.
- Foreign-key / entity-reference columns (`*_target_id`) need indexes; Drupal field tables usually have them - verify.
- One composite index often replaces two single-column ones; review duplicates (`SHOW INDEX FROM table`).
- Every index slows writes and grows the table: measure before/after with the same query and the same data.

## 4. Locks, deadlocks, transactions

```sql
SHOW ENGINE INNODB STATUS\G   -- latest deadlock, lock waits, active transactions
SELECT * FROM information_schema.INNODB_TRX;
SELECT * FROM information_schema.INNODB_LOCK_WAITS;   -- MySQL; MariaDB has its own views
```

Deadlocks are expected under concurrency: keep transactions short, touch rows
in a consistent order, and retry the whole transaction with backoff. Never
hold a transaction across an HTTP call or a queue enqueue.

## 5. Table and cache bloat (Drupal-specific)

```sql
SELECT table_name, table_rows,
       ROUND(data_length/1024/1024) AS data_mb,
       ROUND(index_length/1024/1024) AS index_mb
FROM information_schema.tables
WHERE table_schema = DATABASE()
ORDER BY data_length + index_length DESC LIMIT 20;
```

- `cache_*` tables are Drupal's cache bins: a huge `cache_default` or
  `cache_discovery` means cache churn or a missing Redis in production, not a
  SQL problem.
- `watchdog` and `sessions` grow forever without a retention policy.
- `search_index` / `search_dataset` bloat slows search.
- `ANALYZE TABLE t;` refreshes optimizer statistics after mass imports
  (MariaDB also supports persistent histograms:
  `ANALYZE TABLE t PERSISTENT FOR COLUMNS (col) FROM DATA;`).

## 6. Drupal query patterns that hurt

| Pattern | Why | Fix |
|---|---|---|
| Views joins over all field tables + `ORDER BY created` | Filesort on a big join | Fewer fields/filters, index the sort column, caching, or a denormalized index table |
| `LIKE '%term%'` on entity tables | Cannot use a B-tree index | Search API or a dedicated indexed table |
| Entity query over field tables without conditions on indexed columns | Full scan | Add indexed conditions, or query the entity table first |
| Loading entities in a loop | N+1 | `loadMultiple()` |
| Deep `range()` pagination | Scans skipped rows | Keyset pagination |
| `ORDER BY RAND()` | Sorts everything | Random id from a count |
| Unbounded `SELECT` into PHP | Memory | `range()` + process in batches |
| One `INSERT` per row in a loop | Round-trip cost | Multi-value insert / transaction |

## 7. MariaDB vs MySQL

- MariaDB is not MySQL 8: different optimizer, JSON handling (LONGTEXT alias),
  no `INVISIBLE` indexes before 11.x, system-versioned tables only in MariaDB.
- Never rely on a MariaDB-only feature from Drupal code that must run on
  MySQL (or the reverse); check the target before using it.
- Auth plugins differ (`unix_socket`/`ed25519` vs `caching_sha2_password`): a
  connection error after an upgrade is often auth, not SQL.

## 8. Safe change procedure

1. Capture the query, its EXPLAIN, and its timing (median of 3 runs on warm cache).
2. Make one change: index, rewrite, or caching.
3. Re-run the same capture on the same data.
4. Keep only measured wins; record before/after in the task notes.
5. On production: check index size and write impact, deploy via config/code
   (update hook for schema), never a manual `ALTER` the codebase does not know about.

## Verification

A fix is verified when the same probe shows the improvement AND the real page
loads faster (Playwright timing or TTFB), with the cache layer unchanged.
