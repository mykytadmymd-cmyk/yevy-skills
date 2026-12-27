# Technical SEO audit checklist

Run layer by layer in this order: if crawling or rendering is broken, every
later finding is noise. For each row record URL + observed evidence, not an
impression. Unmeasured fields are marked as such.

## Layer 0 - Scope and baseline

- URLs inspected (sample size of the full scope), date, target markets and
  languages, business goal per template.
- Raw vs rendered HTML compared for one page per template.
- Search Console access confirmed (queries, pages, indexing reasons).
- Never invent traffic, volume, rankings or CWV: only measured data.

## Layer 1 - Crawlability

| Check | Evidence |
|---|---|
| `robots.txt` 200, blocks admin/private paths only, never CSS/JS/images needed for rendering | File pasted |
| `Sitemap:` directive in robots.txt | Line |
| No accidental global `Disallow: /` | File |
| Meta robots / `X-Robots-Tag`: noindex only where intended (cart, checkout, search, user pages) | Header + meta sample |
| Crawl restrictions (disallow) distinguished from indexing directives (noindex); robots.txt never used to keep a page out of the index (a blocked page can still be indexed from links, and its noindex is never seen) | Notes |
| Server errors 5xx absent for crawler-fetched URLs | Log or GSC page report |
| Rate limiting / bot blocking serves 200 to legitimate crawlers | User-agent test evidence |
| AI tokens decided deliberately | Search/answer crawl (`OAI-SearchBot`, `Claude-SearchBot`, `PerplexityBot`, `Googlebot`) vs training (`GPTBot`, `ClaudeBot`, `CCBot`, `Google-Extended`, `Applebot-Extended`) vs user-triggered (`ChatGPT-User` - not gated by robots.txt) |
| `llms.txt` (if present) reachable | Not disallowed for the answer bots meant to read it |

## Layer 2 - Rendering

- Key content and links exist in the initial HTML (Drupal renders server-side;
  BigPipe placeholders must not hide the main content from crawlers).
- View source (curl) contains title, meta, canonical, main text and links;
  if only in the DOM after JS, a browser-only feature is the cause.
- No `noindex` injected by JS in a way that conflicts with the HTML.
- Lazy content not the only copy of important text (tabs, accordions,
  carousels: content in DOM even when visually collapsed is fine).

## Layer 3 - URLs, redirects, canonicalization

| Check | Rule |
|---|---|
| One host and one protocol | http->https, www->non-www (or the reverse), single hop |
| Redirect status | 301/308 for permanent moves, 302/307 only temporary |
| No chains or loops | A -> B -> C collapses to A -> C |
| Trailing slash, case, index.php | One canonical form, normalized |
| Query parameters | Facets/filters: canonical to the clean listing or noindex thin combinations; never infinite crawl space |
| Canonical | Absolute URL, self-referencing on canonical pages, never to a redirect or 404 |
| Pagination | `rel=next/prev` is not a Google signal; keep pages crawlable and unique-titled |
| 404/410 | Real missing pages return 404, not 200 with an error page |

Google's handling of the response (Search Central, `http-network-errors`):

| Response | Effect on Google Search |
|---|---|
| 2xx | Content is considered; a 200 never guarantees indexing |
| 3xx | Followed up to 10 hops; 301/308 is a strong canonical signal, 302/303/307 weak; only the target is indexed |
| 4xx (except 429) | URL dropped from the index; 404/410 right for gone pages; 401/403 are not crawl-rate controls |
| 429 / 5xx | Crawl slows and the URL is retried; persistent errors eventually drop it |
| Network / DNS error | Treated like 5xx; already-indexed URLs can vanish within days when unreachable |
| 200 with an error page | Soft 404: excluded from Search |

Canonical contradictions that make Google discard the hint (check each URL's
canonical target, not just the tag):

| Contradiction | Why it loses |
|---|---|
| Canonical -> noindex URL | Two signals say "don't index", the target says "index another" |
| Canonical -> redirect / 404 | Canonical must be a 200 final URL |
| Canonical chain (A -> B -> C) | Google may drop the chain; point A directly at C |
| noindex + canonical on one page | Conflicting directives on the same URL |
| Canonicalized away but listed in sitemap | Sitemap must list only canonical URLs |
| Duplicate cluster without a chosen canonical | Google picks one; make the choice explicit |
| Non-reciprocal hreflang | Each pair must point back; check x-default |
| hreflang to a non-canonical or non-200 URL | Invalid alternate |

Canonical preference, strongest first: redirects, `rel="canonical"`, sitemap
inclusion (weak). Google also prefers HTTPS and URLs inside an hreflang
cluster, and a canonical must be in the same language as the page.

## Layer 4 - Sitemaps

- Discovery hint, not an indexing guarantee: a sitemap can get URLs
  crawled, never force them indexed; removing a URL does not deindex it.
- Only 200, canonical, indexable, final URLs; no redirects, no noindex,
  no 404. Absolute URLs, UTF-8, entity-escaped values.
- Limits: 50,000 URLs or 50 MB uncompressed per file → split and submit a
  sitemap index. Google ignores `<priority>` and `<changefreq>`;
  `<lastmod>` is used only when consistently accurate (real significant
  update, W3C datetime with an offset when a time is given).
- Sitemap inclusion is a weak canonical signal: never list one URL while
  `rel="canonical"` points at another.
- hreflang alternates may be declared per URL entry: reciprocal,
  absolute, pointing at canonical 200 pages.
- robots.txt `Sitemap:` line: absolute URL, not blocked by robots.txt.
- Regenerated after route/alias/taxonomy changes (simple_sitemap: cron and
  manual generation, check the generation log).
- Submitted in Search Console and Bing; "read" is not "indexed"; errors
  reviewed.

## Layer 5 - Internal linking

- Navigation depth: any important page reachable in <= 3 clicks from home.
- Descriptive anchors (never "click here"); links are real `<a href>`.
- Orphan pages: compare sitemap URLs against incoming internal links (a
  crawl or a link-graph script).
- Breadcrumbs rendered and matching `BreadcrumbList`.
- Related content and hub pages connect the catalog/blog clusters.
- Paginated and filtered listings link onward, not only back.

## Layer 6 - Metadata and on-page

- Title unique, intent-matching, primary keyword, < 60 chars; description
  unique, <= 155 chars, reason to click.
- One `<h1>` per page matching intent; heading levels not skipped.
- Images: descriptive filenames, `alt` present, right-sized, WebP/AVIF with
  fallback; LCP image not lazy-loaded.
- Open Graph + Twitter cards complete (title, description, image absolute,
  type, url).
- Content: unique value, first-hand detail, author/trust signals, dates.

## Layer 7 - Core Web Vitals

| Metric | Budget | Common Drupal cause |
|---|---|---|
| LCP <= 2.5 s | Hero image/text | Lazy-loaded LCP image, no preload/fetchpriority, render-blocking CSS |
| CLS <= 0.1 | Layout stability | Missing image dimensions, late fonts, injected banners |
| INP <= 200 ms | Interaction latency | Heavy JS behaviors, unbatched DOM writes |
| TTFB <= 0.8 s | Server response | Page cache bypassed, uncached views, cold cache, slow queries |

Measure on staging with Lighthouse (mobile) three times and keep the median;
confirm field data in Search Console when available. Fix the cause, then
re-measure with the same probe. Font loading: `font-loading` skill. Caching and
query work: `drupal-performance` skill.

## Layer 8 - Structured data

- Extract every `ld+json` block from rendered HTML; also microdata/RDFa.
- One emitter per entity (duplicate emitters are a defect).
- Valid JSON, `@context`, `@type`, absolute URLs, ISO dates, real values.
- Validation: Rich Results Test (supported Google features), Schema.org
  Validator (vocabulary), Search Console enhancements (only supported types).
- Details and Drupal emission: `references/json-ld.md`; product/offer rules:
  `seo-ecommerce`; Drupal config: `drupal-seo-metatag`.

## Layer 9 - International and mobile

- `hreflang`: reciprocal pairs, region codes correct, `x-default` set on the
  selector page; no hreflang to non-canonical or non-200 URLs.
- `<html lang>` correct per page; content actually translated (not machine
  filler).
- Mobile: viewport meta, no horizontal scroll, tap targets, readable size,
  same content as desktop (mobile-first indexing).

## Layer 10 - Measurement loop

- Search Console: performance (date window comparable, last 28 days vs
  previous), pages indexed/not indexed reasons, Core Web Vitals, URL inspection
  for a fixed sample, sitemaps. Triage the Page indexing reasons, not the
  total (status table: `google-search-console` skill); validate a fix by
  sitemap subset (up to ~2 weeks).
- Bing Webmaster Tools for Bing-specific issues.
- Analytics consent-aware and not double counting.
- Re-audit after ~28 days: page changes need a full comparable window.
- Keep the running issue context in `.ai/seo-audit-<date>.md`.

## Report shape

```
## Technical SEO audit: <site> (<date>, <n>/<scope> URLs)
Layers checked: 1..10 (list skipped + why)
Confirmed defects: URL(s) · evidence · impact · fix · verify
Opportunities: ...
Unverified / needs data: ... (missing fact + safe check)
Limitations: sample, tools not run, unmeasured fields
```
