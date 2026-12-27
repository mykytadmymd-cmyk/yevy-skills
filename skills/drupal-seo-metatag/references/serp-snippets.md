# SERP snippet optimization

The title link and description Google shows are a rendering of your tags,
not a copy: Google rewrites both when it thinks the query needs it. Optimize
for the rewrite to be unnecessary - the tag matches the page.

## Width, not character count

| Element | Typical desktop budget | Mobile |
|---|---|---|
| Title link | ~600 px, roughly 50-60 Latin chars | narrower, ~40-50 |
| Description | ~920 px, roughly 150-160 Latin chars | ~120 chars |

Characters are an approximation: capital letters and wide glyphs truncate
early, `i`/`l` late. Prefer short and complete over exactly 60.

## Title formulas per page kind

- Homepage: `{Brand} - {what you sell or do}` (e.g. `Wartburg 353 Parts - OEM
  parts and spares`). The brand is the query for navigational searches.
- Product: `{Product name} {distinguishing attribute} | {Brand}` - do not
  repeat the brand when the product name already contains it.
- Category/listing: `{Category} - {narrower term} | {Brand}`.
- Article/guide: `{Headline} | {Brand}` when the headline does not already
  name the brand.
- Utility pages (cart, account, legal): `{Page} | {Brand}` and usually
  noindex.

Avoid: `Home`, `Welcome`, ALL CAPS, keyword lists separated by pipes,
`| Brand | Brand`, and boilerplate titles that repeat across templates.

## Description patterns

1. Sentence one: what the page actually contains.
2. Sentence two: the differentiator (price, availability, shipping,
   condition, warranty, model years, coverage).
3. Optional soft CTA ("Order before 15:00 for same-day dispatch" only when
   true).

Use the node summary / product teaser / body summary token - real text, not a
sitewide boilerplate. Never stuff keywords, never repeat the title verbatim,
no `Click here`.

## What Google uses beyond your tags

- Sitename above the title: derived by Google (WebSite schema `name`,
  `og:site_name`, domain history); it can and does override it.
- Dates, ratings, price, availability as rich details only when visible
  content and valid structured data agree (see `seo` schema references).
- The breadcrumb line comes from the URL path or `BreadcrumbList`.

## Measuring a change

- GSC: Performance -> query + page, compare equal windows (28 vs previous
  28 days) for the exact template.
- Change one template at a time; record before/after CTR and average
  position. A CTR change at a different position is not the title's doing.
- Low-position pages have low CTR regardless of copy: fix ranking first.
- Keep the change for 28 days of final data before judging it.

## Drupal traps

- Metatag's `trim_suffix` adds an ellipsis when it truncates; a token that
  already truncates itself (commerce description excerpt) is not trimmed
  twice.
- Per-language title/description patterns: translate the human text, never
  the tokens (see the multilingual section of the SKILL).
- The rendered head is the source of truth: `curl -s <url> | grep '<meta'`,
  not CLI-computed values (they resolve tokens in the current language).
