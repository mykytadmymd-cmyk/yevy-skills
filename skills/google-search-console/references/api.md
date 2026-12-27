# Google Search Console API recipes

Distilled from acedatacloud `google-search-console` and openclaudia
`search-console` (curl patterns), with filter/pagination/limit details
from the same sources and the Open Analytics GSC skill. Base host:
`https://searchconsole.googleapis.com`. Read-only scope:
`https://www.googleapis.com/auth/webmasters.readonly`.

## Auth and property discovery

The bearer token lives in an environment variable — never print it,
commit it, or paste it into a report:

```bash
test -n "${GOOGLE_SEARCH_CONSOLE_TOKEN:-}" && echo set || echo unset
AUTH="Authorization: Bearer $GOOGLE_SEARCH_CONSOLE_TOKEN"

# Verified properties. siteUrl here is the exact property id to reuse,
# URL-encoded, in every later call.
curl -sS -H "$AUTH" "https://searchconsole.googleapis.com/webmasters/v3/sites"
```

Failures return `{"error":{"code","message","status"}}` — show verbatim.
`401` = token expired/rejected (re-authenticate). `403` = this account
cannot access that property (check ownership/permissions, wrong
property form). `400` = malformed request (dates outside the 16-month
window, bad filter). `429` = rate limited: back off, batch less.

URL-encode `siteUrl` before embedding it (plain `urllib.parse.quote`
with `safe=''`), e.g. `sc-domain%3Awartburg353parts.eu` or
`https%3A%2F%2Fwartburg353parts.eu%2F`.

## Date windows (Pacific, final data only)

```python
from datetime import datetime, timedelta
from zoneinfo import ZoneInfo
today = datetime.now(ZoneInfo("America/Los_Angeles")).date()
end = today - timedelta(days=4)          # latest final day
start = end - timedelta(days=27)         # 28-day window
prev_end = start - timedelta(days=1)
prev_start = prev_end - timedelta(days=27)
print(start, end, prev_start, prev_end)
```

## Search Analytics query

```bash
curl -sS -X POST -H "$AUTH" -H "Content-Type: application/json" \
  -d '{
    "startDate": "2026-01-01", "endDate": "2026-01-28",
    "dimensions": ["query", "page"],
    "type": "web", "dataState": "final",
    "rowLimit": 25000, "startRow": 0
  }' \
  "https://searchconsole.googleapis.com/webmasters/v3/sites/$SITE/searchAnalytics/query"
```

Dimensions: `query`, `page`, `country`, `device`, `date`,
`searchAppearance`. Filters (`dimensionFilterGroups`) take
`dimension` + `operator` (`equals`, `contains`, `includingRegex`,
`notEquals`, ...) + `expression`, e.g. page contains `/onderdelen/`.
Property totals for reconciliation: same call with no `query`
dimension. Paginate with `startRow` until a page returns fewer rows
than `rowLimit`, and record truncation — a capped pull supports no
all-clear claim. Responses: `rows[].keys` in dimension order, plus
`clicks`, `impressions`, `ctr` (0–1 float), `position` (average,
lower is better). Parse with `jq` or a short `python3 -c` reader;
keep raw dumps out of the repository.

Targeted trend for one query/page: `dimensions: ["date"]` plus a
`dimensionFilterGroups` equality filter on that query or page.

## URL Inspection

```bash
curl -sS -X POST -H "$AUTH" -H "Content-Type: application/json" \
  -d '{"inspectionUrl":"https://wartburg353parts.eu/en/example","siteUrl":"sc-domain:wartburg353parts.eu"}' \
  "https://searchconsole.googleapis.com/v1/urlInspection/index:inspect"
```

Read `inspectionResult.indexStatusResult`:
`verdict`, `coverageState`, `robotsTxtState`, `indexingState`,
`lastCrawlTime`, `crawledAs`, and the user-declared vs Google-selected
canonical fields. Quota is 2,000 inspections/day/property: inspect
selectively (priority pages, pages that lost clicks, canonical
disputes, recently shipped URLs), batch from a URL file, and filter
output to non-`Submitted and indexed` verdicts. Inspection never
requests indexing.

## Sitemaps

```bash
# List submitted sitemaps (submitted/indexed counts, warnings, errors,
# lastSubmitted/lastDownloaded per sitemap in .sitemap[]).
curl -sS -H "$AUTH" "https://searchconsole.googleapis.com/webmasters/v3/sites/$SITE/sitemaps"

# Submit (PUT) / remove (DELETE) — only after showing the exact
# property + sitemap URL to the user and getting approval. The sitemap
# URL must be absolute and on the verified property.
curl -sS -X PUT -H "$AUTH" "https://searchconsole.googleapis.com/webmasters/v3/sites/$SITE/sitemaps/<ENCODED_SITEMAP_URL>"
```

Submission is not an indexing guarantee and deletion does not deindex
URLs. Re-list after submitting/removing and report before/after state
from the response, not from expectation.

## Limits and gotchas

- Search Analytics: `rowLimit` max 25,000 per call; daily top-rows cap
  per search type applies on top — paginate and disclose truncation.
- URL Inspection: 2,000/day/property (tighter than analytics).
- Dates: max 16 months back; last 2–3 days are partial/preliminary —
  use `dataState: final` and the minus-4-days rule from SKILL.md.
- Two property shapes (`sc-domain:` vs URL-prefix) are different
  datasets; mixing them silently undercounts. Use the exact `siteUrl`.
- `country` dimension values are ISO alpha-3; `device` is
  `DESKTOP`/`MOBILE`/`TABLET`; `searchAppearance` values come back
  from the API as-is — group, don't rename by guess.

## Adjacent Google APIs (pick the right one)

| Need | API | Rule |
|---|---|---|
| This property's queries, pages, indexing, sitemaps | Search Console API (above) | The only source of truth for GSC data |
| Explore/confirm an endpoint or parameter interactively | Google APIs Explorer (`developers.google.com/apis-explorer`) | Use it to verify a method exists before scripting it; OAuth as the property owner |
| What ranks now for a query (SERP sample) | Custom Search JSON API (`developers.google.com/custom-search/v1/overview`) | Needs an API key + Programmable Search Engine id; returns a paginated top-10 sample, not a personalized browser SERP |
| Page-level structured-data check | Rich Results Test / Schema Validator | Validation only, no ranking data |

Custom Search is SERP sampling for research: never mix it with Search
Console rows, and never present it as the site's own performance data. Its
free tier is small and the paid quota is capped per day — check the current
limits on the overview page before planning volume.

