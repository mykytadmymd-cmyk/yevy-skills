---
name: drupal-performance
description: >-
  Optimize Drupal performance hot spots in DDEV: measure-first profiling,
  cache layers/tags/contexts, N+1 and index fixes, Core Web Vitals.
  Examples:
  - user: "the product page is slow" -> cold baseline, locate layer, fix cause, re-prove
  - user: "this View is slow" -> EXPLAIN + query/index fix
  - user: "logged-in pages bypass the cache" -> hunt the max-age 0 culprit
  Never use for full audit reports (performance-audit skill owns those);
  never fix slowness by disabling caches wholesale.
---

# Drupal Performance (tiny)

Distilled from grasmash `drupal-performance` (DDEV measurement workflow),
thomasroger76 `drupal-performance` (cache-layer decision table,
anti-patterns), and immamdouhaboammar agency/Riqor performance-engineer
skills (diagnosis checklist). Commands run via `ssh web` here.

## Measure first — DDEV reality check

- **The metric that maps to production is cold-render REAL-SQL query count
  per route, not local wall-clock.** Local DDEV runs the DB in the same
  container (~0.1 ms/query); production runs a networked DB at ~1 ms+/query,
  so a 1,500-query cold render is ~0.15 s locally and ~2 s in production.
  Counting queries is environment-invariant; xhprof/Lighthouse locally
  amortize the dominant cost to nothing and everything "looks optimal".
  Subtract cache-backend reads first (`cache_render`, `cache_config`,
  `cache_discovery`, `cache_default`, `cache_data` are Redis in production):
  what stays networked SQL is entity/field/config-source/`key_value` loads
  plus `cachetags`. Budget per route and treat a count regression as the
  failure.
- **Cold is common, not "one-time".** Authenticated Dynamic Page Cache is
  per-user: every user's first hit per route (and every hit after eviction)
  is cold. "Slow even warm" usually means cold hit often.
- **Lighthouse measures the frontend layer** (LCP/TBT/CLS/bytes). Check
  TTFB/Server Response Time first to know which layer you are in; CSS/JS
  work cannot fix a backend TTFB.
- Production APM traces (e.g. Sentry) are the production source of truth:
  read DB span COUNT + DB time and `http.client` spans per transaction,
  segmented by `x-drupal-dynamic-cache` HIT vs MISS.
- Frontend/Core Web Vitals probe: run Lighthouse locally (no root needed)
  with the **lighthouse** skill; score production, compare dev runs only to
  each other.
- Local DDEV DB runs on the same host: timings are compressed vs
  production. Absolute local numbers mislead; **deltas on the same probe**
  are the evidence. Never optimize by feel.
- Baseline **cold**: `ssh web drush cr`, then time the first hit per route
  **per user type** (anonymous and authenticated behave differently —
  Page Cache vs Dynamic Page Cache). Take the median of repeated cold runs.
- Fast probe for service/query timing without a browser:

  ```bash
  ssh web drush php:eval "print_r(...)"   # time one service call / query, compare before/after
  ```

- Diagnose **which cache layer** is slow before touching anything:

  ```
  Varnish/CDN → Page Cache (anon) → Dynamic Page Cache (per-user parts)
  → BigPipe (streamed personalized blocks) → Render Cache → DB/entities
  ```

- Fundamental rule: **granular cache, not nuclear cache.** `drush cr` is a
  debug tool, not a production fix. Every slow page has one precise cause.

## Decision table (symptom → layer → fix)

| Symptom | Fix |
|---|---|
| Anonymous pages slow | Page Cache (core, on by default) — check it is not bypassed |
| Logged-in pages slow | Dynamic Page Cache blocked by something `max-age: 0` — find that block/render array |
| Personalized blocks block rendering | BigPipe on (core) — lazy placeholders stream after HTML |
| Content stale after edit | Missing cache tags on the render array |
| Cache invalidates too often | Contexts too broad — prefer `url.path` over `url`, `route` over global |
| One truly dynamic part | Targeted `'max-age' => 0` on that render array only |
| Varnish/CDN in front | Purge module + `X-Drupal-Cache-Tags` invalidation, or it serves stale forever |
| Slow SQL | Slow query log + `EXPLAIN`; add indexes (`hook_schema` `indexes:`) for custom tables. Deep dive: `references/mysql-mariadb-diagnostics.md` |
| N+1 on entity references | `loadMultiple($ids)` once, or Views with joins — never load in a loop |
| Save request does heavy side work (syncs, mails, indexing) | Move non-critical side effects to a queue worker (see drupal-code-patterns, Queue API); keep response-critical writes synchronous and make sure cron runs |
| PHP re-reads files per request | OPcache: `validate_timestamps=0` in prod + `drush cr` on deploy; benchmark JIT (`opcache.jit=1255`, PHP 8.1+) before enabling |
| CSS/JS unaggregated in prod | `system.performance` preprocess flags |
| LCP slow | BigPipe + lazy-load below-fold images; size the hero correctly |
| CLS | Explicit image dimensions; `font-display: swap` |
| INP lag | Reduce blocking JS; correct `once()` usage (see drupal-javascript) |

## Core Web Vitals diagnosis

Field data (CrUX / PageSpeed Insights) says **whether** real users have a problem;
a Lighthouse run says **where** in the page it comes from. Get both, then break the
failing metric down before changing code.

| Metric | Phase breakdown (find the dominant one) | Drupal levers |
|---|---|---|
| LCP | TTFB -> resource load delay -> resource load duration -> element render delay | Cache layers for TTFB; preload + `fetchpriority="high"` on the LCP image and no `loading="lazy"` on it; correct responsive image style; aggregated CSS; BigPipe |
| CLS | Attribute each shift to its element (images without dimensions, injected banners, late fonts) | Explicit width/height, reserve space for messages/banners, metric-matched font fallbacks (font-loading skill) |
| INP | Long tasks and the interaction that blocks; main-thread work from scripts/third parties | Fewer/smaller behaviors, defer non-critical JS, remove unused libraries, correct `once()` |

Rank fixes by estimated savings, change one thing, re-run the same probe (same
URL, same strategy, median of 3) and keep only measured wins. A field-data pass
after a deploy needs 28 days of traffic; lab improvement is not proof for users.

## Anti-patterns (stop on sight)

- `drush cr` / `cache()->deleteAll()` as a production "fix" — masks the cause.
- Global/per-page `'max-age' => 0` to kill a stale-content bug — destroys
  cache hit rates site-wide (the classic backfired optimization).
- Render arrays without `#cache` (tags + contexts + max-age) — stale or
  over-invalidated output.
- Loading entities in loops/templates, calling entity methods in Twig,
  queries inside loops → batch-load, move logic to preprocess/services.
- Loading all entities just to count them → count query instead.
- Unindexed `field_*` columns behind slow Views/entity queries.
- Varnish without the Purge module; BigPipe disabled; `opcache` timestamps
  validated per-request in production.
- The uncacheable footer block/module that silently disables Dynamic Page
  Cache for every authenticated request — find it via cache debug output
  (`X-Drupal-Dynamic-Cache` headers), don't blanket-disable caching.
- Queueing work without an idempotency guard, or without a running cron:
  it either runs twice or silently never runs.

## Diagnosis checklist

Before changing anything, establish: caching posture (Page/Dynamic Page
Cache, BigPipe, any `max-age: 0` offenders), which elements are uncacheable
and why, slowest queries/Views and their columns, tag/context coverage
(too broad or too narrow), frontend weight (aggregation, image styles,
lazy loading), infrastructure (PHP/OPcache/FPM sizing, cache backend
Redis/Memcache, proxy/CDN), CWV baseline (LCP/INP/CLS, mobile) for key
templates, and which past "optimizations" already backfired here.

## Prove the fix

Re-run the identical cold probe after the change (same route, same user
type): report before/after numbers, query counts, and cache-hit behaviour.
Warm-only or single-run numbers are not proof. Export config after
settings changes per project config rules (`ssh web drush cex` — review
pending config first).

## Search API views caching

A view whose query plugin is Search API defaults to the `search_api_none` cache
and `max-age: 0`, so every filter click re-executes and re-renders. Set the
display's cache plugin to `search_api_tag` (query results) or `tag` (rendered
output) with explicit lifespans, keep cache contexts (`url.query_args`,
`user.permissions`) correct, and measure before/after with the AJAX response
timing instead of assuming it helped.
