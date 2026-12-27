---
name: google-search-console
description: >-
  Query and interpret Google Search Console data (performance, indexing,
  sitemaps, URL inspection) for one property and turn it into ranked,
  evidence-backed SEO actions. Use when asked why traffic or clicks dropped,
  for top queries/pages, CTR or title rewrites, striking-distance keywords,
  cannibalization, index/sitemap problems, or a GSC audit.
  Examples:
  - user: "why did our clicks drop last week?" -> windowed drop analysis with cause checks
  - user: "which keywords are stuck on page 2?" -> striking-distance queries ranked by upside
  - user: "is this product URL indexed?" -> URL inspection verdict and canonical check
  Never use for the on-page or technical fixes themselves (seo and
  drupal-seo-metatag own those) or product schema (seo-ecommerce); never
  invent traffic, volume or rankings without pulled rows.
---

# Google Search Console

Turn one property's Search Console data into a short, ranked list of what
to fix, what to learn from and what to leave alone. Every finding names
its rows, its date window and whether it is a measurement or a heuristic.
Distilled from iannuttall `search-console`, kostja94 Open Analytics
`google-search-console`, openclaudia `search-console`, illyism
`google-search-console`, acedatacloud `google-search-console`, NotFair
`search-console` workflow and mvanhorn `pp-google-search-console`
(Printing Press) — concepts adapted, API recipes in
[references/api.md](references/api.md), exact thresholds in
[references/analysis-rules.md](references/analysis-rules.md).

## Access — check before pulling anything

- **Property**: list sites first and use the exact `siteUrl` returned.
  `sc-domain:example.com` (domain property) covers every protocol and
  subdomain; `https://example.com/` covers one prefix only. They are
  different properties — state which one every report uses. For this
  site prefer `sc-domain:wartburg353parts.eu` when present; never
  analyse the `.ddev.site` dev host as production evidence.
- **Read path, in preference order**: (1) Search Console API via curl
  with an OAuth bearer token in `$GOOGLE_SEARCH_CONSOLE_TOKEN`
  (scope `webmasters.readonly`; check presence without printing it);
  (2) an MCP client already configured in this environment exposing
  Search Analytics / URL Inspection / Sitemaps tools; (3) the web UI in
  the browser when a signed-in Google session exists. Hosted MCPs that
  hold Google tokens on a third party are a trust decision — only with
  the user's explicit approval for that exact service.
- **Context to record up front**: brand spellings (this site: `wartburg
  353`, `wartburg353parts`, `wartburg 353 parts` — most checks exclude
  brand queries because brand searchers click regardless of title);
  release/migration/tracking-change dates (deploy log) so drops are
  checked against them before blaming Google; search type (web unless
  the job is images/video/News/Discover) and language segments
  (`/nl`, `/en`, `/de` URL prefixes group via the `page` dimension).

## Date windows

Search Console dates are Pacific time and the newest days are still
processing. Latest *final* day = today in `America/Los_Angeles` minus
4 days; in the API set `"dataState": "final"` (or omit it), in the UI
stop the range before the dotted preliminary tail.

| Job | Window |
|---|---|
| Overview, CTR checks, striking distance, decay, cannibalization | 28 days ending on latest final day |
| Traffic drops, AI-style query scan | 90 days ending on latest final day |
| Previous period | Same length, ending the day before the window starts |

API history is capped at 16 months; older comparisons need repeated
pulls kept locally over time — say so instead of estimating.

## Pull discipline

- Pull `query` + `page` rows together for nearly every check (add
  `date`/`country`/`device`/`searchAppearance` only when the question
  needs them). Request totals for reconciliation *without* the `query`
  dimension: anonymized queries are withheld, so query rows never sum
  to site totals, and query vs page aggregation counts differ by design.
- Clean rows before analysis: strip `#fragment` from URLs, merge same
  query (lowercased, spaces collapsed) on the same URL by summing
  clicks/impressions and impression-weighting position. Never average
  already-aggregated CTR/position rows naively.
- Paginate (`rowLimit` max 25,000 + `startRow`); a capped pull supports
  no all-clear claim. `ctr` is 0–1, `position` lower is better.
- Errors are evidence: show API error bodies verbatim. `401` = token
  expired/rejected (re-auth), `403` = account lacks that property,
  `400` usually = bad dates/filters (see references/api.md).

## Checks (exact rules in references/analysis-rules.md)

1. **Overview** — clicks/impressions/CTR/position vs previous period,
   by device; other search types (image/video/News/Discover) on their
   own lines, never added to web. Flag likely-automated segments
   (rule in references) and report totals with and without them.
2. **Site CTR curve** — build the yardstick from this property's own
   rows (position ≤ 10, non-brand, 75th percentile per position bucket,
   clamped to the built-in fallback curve); judge rows against it,
   never against fixed global CTR floors alone.
3. **Low CTR / quick wins / high CTR** — rank title-rewrite candidates
   by click shortfall vs the curve; read the high-CTR pages first for
   what already wins clicks here before rewriting anything.
4. **Striking distance & second page** — position >10–20 rows/pages
   ranked by impressions × distance weight; confirm indexable,
   self-canonical and internally linked before touching content.
5. **Content decay** — compare each row with the previous period;
   diagnose lost position / lost CTR / lost impressions / lost clicks
   by the first matching rule; group by folder (one template often
   explains many rows). A vanished row is “not returned”, never zero.
6. **Cannibalization** — non-brand queries (≥50 impressions demand)
   split across ≥2 pages with ≥10 impressions and ≥10% share each;
   compare intent before merging anything.
7. **Traffic drops & updates** — step-change test on 90 days of daily
   data, then match the step date (±3 days) against the Search Status
   Dashboard; check releases and data anomalies before claiming an
   update hit. URL-inspect pages that lost almost everything first.
8. **AI-style queries** — pattern-match agent/chat phrasing in 90-day
   queries (patterns in references); this is a heuristic — GSC does
   not label AI Mode traffic, and the Generative AI performance report
   has pages and impressions plus clicks and average CTR (Google Search
   Central, Dec 2026 update), but no query dimension and no API. Output
   is pages that should answer up front.
9. **Brand vs non-brand** — split both ways (saved brand names and
   Google's branded-queries classification); disagreement beyond the
   rule threshold means a brand spelling is probably missing.

Site adaptation: bare part/OEM numbers are high-intent product queries
on a parts catalogue — do **not** drop digit-only queries as
low-actionability here the way generic rules do; treat them as
actionable unless they carry no product context at all.

## Indexing and sitemaps

- URL Inspection is the page-level check (Google-selected vs declared
  canonical, coverage/robots state, last crawl) and is quota-tight
  (2,000/day/property): use it selectively — priority pages, pages that
  lost clicks, canonical disputes — and batch from a file when checking
  many. Inspection reports state; it never requests indexing, and its
  live test does not check duplicate/canonical conditions.
- Separate intentionally excluded pages (cart, checkout, account, legal
  utilities) from target pages before calling coverage a problem;
  rich-result/CWV issue groups are samples, not inventories.
- The Page indexing report lists URLs, not sitemaps. Its example list is
  capped at 1,000 and is not exhaustive; totals are Google's view of the
  property, not your page count. The goal is the canonical version of
  every important page indexed: 100% coverage is not a goal and
  duplicate/alternate pages should stay unindexed.
- For one URL use URL Inspection (the report has no URL filter). For a
  small site Google says the report is often unnecessary: answer "is
  anything indexed" first with `site:<domain>`, `site:<domain> <topic>`
  and `site:<exact-url>` searches.

### Page indexing reasons → action

Triage by the reason given for each URL, never by the total
(Google's definitions: support.google.com/webmasters/answer/7440203).

| Reason | Meaning | Action |
|---|---|---|
| Indexed | In the index | Nothing here |
| Crawled - currently not indexed | Crawled, Google chose not to index | Common, not necessarily a defect: improve content, canonical and internal links for important pages; request indexing selectively |
| Discovered - currently not indexed | Known, crawl rescheduled | Check server availability/speed, robots.txt, links and sitemap; wait |
| Alternate page with proper canonical tag | Canonical is indexed | Nothing. Language alternates are NOT detected by Search Console |
| Duplicate without user-selected canonical | Google chose a canonical | Declare the canonical explicitly |
| Duplicate, Google chose different canonical than user | Google disagrees with yours | Inspect both; your canonical must be a similar page |
| Page with redirect | Redirecting URL is not indexed | Confirm intent; only the target can be indexed |
| Blocked by robots.txt | Crawl blocked | Intentional? Fix robots.txt. It does not prevent indexing: use noindex |
| Blocked due to noindex | Indexing blocked | Intentional for cart/account/utility; otherwise remove tag/header |
| Soft 404 / 404 / 401 / 403 / 5xx / redirect error | Status-based | Fix by type: 4xx drops the URL, 5xx and network errors are retried |

### Sitemaps report

- List submitted sitemaps and diff them against the live sitemap routes
  before calling a gap a regression. Submit/remove only after showing
  the exact property + sitemap URL and getting approval; verify the
  sitemap is fetchable first (200 to Googlebot, allowed by robots.txt,
  valid XML, URLs inside the property scope).
- "Success" means Google read the file, never that it indexed the URLs.
  A sitemap is a discovery hint and a weak canonical signal: deleting it
  does not deindex its URLs, and omitting a URL does not prevent
  indexing.
- To validate a fix, filter the report by a sitemap containing only the
  affected priority pages, then Validate fix: it takes up to ~2 weeks
  and stops at the first remaining instance.

## Read without overclaiming

- Missing is not zero (withheld/anonymized queries, top-rows only);
  capped is not complete; query and page totals disagree by counting
  method. Say “Search Console didn't return this query”, never
  “this query gets no traffic”.
- The CTR curve is a heuristic yardstick, not Google data: a gap says
  where to look, never why (intent, SERP features and AI answers move
  CTR too). Timing is not cause — check releases, seasonality and
  Google's data-anomalies page.
- Clicks are not sessions: put GA organic-search sessions beside clicks
  and all-channel sessions beside that before calling it a search
  problem. Judge fixes at 28 days of final data (7 = early warning;
  compare 7/28/56 days after go-live with the same lengths before).

## Deliver

1. One line: property, window (start–end, final data, web), previous period.
2. Overview table (current vs previous), brand split both ways,
   automated segment named and handled.
3. One table per check that found something (top 10): query, page,
   position, impressions, clicks, CTR, expected CTR or rule met, action.
4. Checks that found nothing — and why (no rows / too little data / capped).
5. Three to five next actions in order, each tied to its rows; mark
   every heuristic number as heuristic.

Fixes themselves go through the `seo` / `drupal-seo-metatag` skills;
this skill stops at evidence-backed diagnosis. Never commit raw GSC
query dumps to the repository.
