---
name: drupal-seo-metatag
description: >-
  Drupal 11 SEO implementation with the Metatag and Schema Metatag modules:
  meta title/description defaults, Open Graph and Twitter Cards, canonical
  and robots, hreflang, and schema.org JSON-LD (WebSite, Organization,
  WebPage, Product/Offer for Commerce, BreadcrumbList, Article) — including
  the single-emitter rule vs schema_product, multilingual config overrides,
  and the mandatory pre-launch validation gate. Use when configuring
  Metatag/Schema Metatag defaults, mapping tokens to fields, adding or
  auditing JSON-LD, or checking SEO readiness before go-live. For audits
  use seo; for ecommerce scoring use seo-ecommerce.
  Examples:
  - user: "Set up meta tags and Product schema for products" -> defaults + Offer mapping
  - user: "No meta description or OG tags are rendering" -> defaults audit + token check
  - user: "Check SEO before launch" -> go-live gate in this skill
---

# Drupal SEO: Metatag + Schema Metatag (Drupal 11)

**Go-live requirement:** no site launches with unconfigured meta defaults.
The gate at the bottom of this skill must pass on the rendered pages
(home, product, category, article × each enabled language) before launch.
Source strings are always English; translations arrive via Drupal's
translation layer (see multilingual section).

## Current state (verified on this site, 2026-12-17)

Metatag + Schema Metatag are configured and emit one JSON-LD `@graph` per
page (`Organization` + `Product`/`Offer`). Verified on the full sitemap
(396 URLs, nl/en/de) on 2026-12-20: exactly one `Product` node each, all
merchant-listing required properties present, `availability` correct for
in-stock and out-of-stock products, shipping rates matching the Commerce
shipping methods per country, the `Organization` `logo` resolving (HTTP
200), `brand` as a `Brand` object, up to 3 product images, and
`offers.price` from the default variation's sell price (the parallel
`field_catalog_price` had drifted on 3 products; the token now reads the
variation). Remaining known limitation: `WebPage` entries carry
`name: null`/`url: null` because schema_metatag has no tag plugins for
those properties. Audit rendered output after every config change —
enabled modules with unconfigured defaults emit nothing.

## Layered model

Four independent layers, all required:

| Layer | Module | Job |
|---|---|---|
| Head tags | **Metatag** (+ Open Graph, Twitter Cards, hreflang submodules as needed) | Title, description, canonical, robots, OG/Twitter |
| URLs | Pathauto (+ Redirect) | Clean aliases, redirect on alias change |
| Discovery | Simple Sitemap | XML sitemap (per language, images), excludes |
| Meaning | **Schema Metatag** (JSON-LD) | schema.org types/properties search engines and AI systems consume |

## Metatag configuration architecture

Defaults are configuration (`metatag.metatag_defaults.*`), layered:
**Global** → per-bundle defaults (content types, commerce products,
taxonomy, media) → per-entity overrides (Metatag field on the entity).
Configure in the UI (`/admin/config/search/metatag`) or via drush config
edits on *active* config, then export — never hand-edit `config/sync/`
(see config-management rules, incl. the multilingual index-merge and
locale-rewrite cautions).

Token pitfalls that silently emit empty tags:

- **Media vs file fields**: OG image token differs by field type —
  file field: `[node:field_image:entity:url]`; media field:
  `[node:field_image:entity:field_media_image:entity:url]`. Using the
  `:file:url` chain on a media field fails silently (empty tag).
  Width/height come from the media's file entity the same way.
- **Language-prefixed `[site:url]` in asset paths**: `[site:url]` is the
  current-language site URL (`https://example.com/nl` on Dutch pages), so
  `[site:url]themes/...` becomes `/nlthemes/...` and
  `[site:url]/themes/...` becomes `/nl/themes/...` — both 404. This broke
  the Organization `logo` and the homepage `og:image` on this site. Build
  theme-asset URLs from a language-independent base (or root-relative and
  absolutize), never from `[site:url]`.
- **Nested schema values need `@type`**: see the serialization note below;
  a token that resolves to a plain string for `brand`/`offers`/`logo`
  renders a string where Google expects an object (`brand.name`).
- Verify every token on the bundle's Metatag config page before trusting
  it; browse available tokens there rather than guessing (commerce product
  tokens are bundle-specific).
- Empty token results omit the tag — an empty description in output means
  the token resolved empty, not that Metatag is broken.

**Tag families to configure (defaults matter most):**

| Family | Baseline |
|---|---|
| Title | Unique per page; target ≲60 chars; pattern `[current-page:title] \| [site:name]`-style per bundle |
| Description | Unique, ~150–160 chars of *real* summary text (node summary/body summary/product description); never keyword-stuffed, never sitewide boilerplate on product pages |
| Canonical | Self-referencing absolute URL per language; never cross-language canonicals |
| Robots | `index, follow` default (add `max-image-preview:large, max-snippet:-1, max-video-preview:-1` where policy allows); `noindex` for admin, user, cart, checkout, search-result and utility pages |
| Open Graph | `og:title`, `og:description`, `og:image` (+ `:alt`, width/height), `og:type`, `og:url`, `og:site_name`, `og:locale` (`en_US` format per language) |
| Twitter | `summary_large_image` with title/description/image parity with OG |
| Images | 1200×630 (1.91:1), JPG/PNG, ≲1 MB, absolute URL, descriptive alt text always |

Snippet formulas (title/description patterns per page kind, width-based
truncation, how to measure a change): `references/serp-snippets.md`.

## Schema Metatag configuration

Schema Metatag maps schema.org types/properties onto Metatag defaults
(their values are tokens), emitting `<script type="application/ld+json">`.

**Feature support first:** Schema Metatag offering a type does not mean
Google currently renders it. Before configuring a type for a search
appearance, check the type status in the `seo` skill's
schema-types reference: FAQPage, HowTo, WebSite `SearchAction`,
ClaimReview, VehicleListing, CourseInfo, SpecialAnnouncement,
EstimatedSalary, LearningVideo and PracticeProblem earn no Google rich
result — configure them only for a named non-SERP consumer, and never
promise the retired appearance. Configure per page kind:

| Page kind | Types (single `@graph`, stable `@id`s) |
|---|---|
| Frontpage | `WebSite` + `Organization` (name, url, logo, sameAs only if real) |
| Product | `Product` + `Offer` (+ `BreadcrumbList` from the visible breadcrumb) |
| Category/taxonomy | `WebPage`/`CollectionPage` + `BreadcrumbList` |
| Article/page | `Article` with author, `datePublished` matching visible dates, image, publisher |
| Generic | `WebPage` with name/description/url |

**Single-emitter rule:** exactly one module emits each type per page.
This site also has `schema_product` enabled (Product emitter) — after
configuring either module, audit rendered pages: if two Product blocks
(or conflicting Offers) appear, disable the other emitter's output for
that type. Never ship duplicates.

**Product/Offer mapping for this Commerce site:**

- `name` ← product title; `description` ← real product description token.
- `image` ← `field_product_images` is multi-value (cardinality -1) but the
  metatag field currently emits only index 0. To emit several, serialize an
  array of absolute URLs (Google recommends 16x9, 4x3 and 1x1, each at
  least 50K pixels). All image URLs must resolve.
- `sku`/`mpn` ← part-number field token (verified).
- `brand` ← must be a serialized `Brand` object
  (`['@type' => 'Brand', 'name' => ...]`). This site uses `[site:name]`,
  which renders as a plain string; Google documents `brand.name` on a
  `Brand` type.
- `offers.price` ← the variation's sell price token, never a parallel
  product field: this site's `schema-price` token reads
  `field_catalog_price`, which had drifted from the charged price on one
  product (8.75 in markup vs 8.95 on the page). `priceCurrency` ← store
  currency (EUR here).
- `availability` ← `field_in_stock` boolean: TRUE →
  `https://schema.org/InStock`, FALSE → `OutOfStock` (verified on both
  values; add `LimitedAvailability` only with a confirmed business
  threshold). `itemCondition` ← condition field mapped to
  `NewCondition`/`UsedCondition`/`RefurbishedCondition` (verify actual
  field values first).
- `shippingDetails` / `hasMerchantReturnPolicy` ← built in
  `wartburg_shipping_payment_metatags_alter()` from the shipping methods
  and the return-fee field. Keep `merchantReturnDays` an integer (it is
  currently the string `"14"`). A standard policy belongs on
  `Organization` (`hasShippingService`, `hasMerchantReturnPolicy`);
  product-level values are for overrides only.
- `aggregateRating`/`review` **only** from real, approved, visible
  reviews (this site has approved product reviews, currently not emitted)
  — never invent ratings, counts, prices, dates, or `sameAs`
  links. Absent data = absent property, not a placeholder. Eligibility
  is per parent type: an `Organization`/`LocalBusiness` rating for
  reviews the business itself controls (incl. embedded widgets) earns
  no stars, and some markets restrict displaying self-collected ratings
  at all — run the review check in the `seo` skill's
  schema-types reference before recommending either property.

**Honesty rules (from schema.org practice):** markup must match visible
page content (dates, prices, breadcrumb labels); `FAQPage`/`HowTo` are
deprecated-for-rich-results — don't sell them as SERP wins; prefer
absolute URLs for `@id`/`url`/`image`. Omit unverified properties and
keep a TO CONFIRM list in `.ai/` notes — never literal placeholder text
in a Metatag/Schema Metatag default (an empty token already omits the
tag). Keep JSON-LD server-rendered in the initial HTML (Schema Metatag
does this): never move Product/Offer price/availability markup to JS
injection, which makes Google's Shopping crawls less frequent and less
reliable. For custom JSON-LD built in preprocess/Twig instead of Schema
Metatag, escape `<` as `\u003c` in the serialized JSON at the HTML
embedding boundary so a value containing `</script>` cannot break out
of the block.

**Custom schema tags: the stored shape and where the code lives.**

- Nested schema values are stored as PHP-serialized arrays **including the `@type`
  sub-key** (`['@type' => 'Offer', 'price' => ...]`,
  `['@type' => 'ImageObject', 'url' => ...]`). A plain string, or an assoc array
  without `@type`, is silently dropped by `outputValue()`: `image`/`offers`/`logo`
  just never render. Serialize with `SchemaMetatagManager::serialize([...])`.
- Custom tokens registered via `hook_token_info_alter()` stay literal in
  `Token::replace()`: `Token::generate()` seeds `$replacements` only from keys returned
  by `hook_tokens`, so an alter-only token must be detected through
  `isset($context['tokens']['name'])`, not `isset($replacements['name'])`.
- `hook_metatags_alter()` must live in a **module**: `ModuleHandler::alter()` invokes
  module implementations only, never `.theme` ones. Do not touch the metatag
  `#attached` key from a theme's `page_attachments_alter()` either: theme alters run
  before module alters (Metatag overwrites your mutation), and re-adding the key
  throws `LogicException`.

**Entity graph (`sameAs`) and `speakable`:** `sameAs` is the strongest entity
signal in structured data. List only real, resolving profiles, as absolute
URLs, one per platform, in priority order (Wikipedia/Wikidata, LinkedIn,
YouTube, X, Facebook, Instagram, GitHub, industry directories). Verify each
URL with a fetch before shipping: a 404 or a placeholder is worse than an
absent property. Keep name and description consistent across those profiles,
because AI systems read agreement as consensus. Optionally add `speakable`
to Article schemas with CSS selectors pointing at the summary or key-takeaway
blocks when the page has clearly identifiable answer passages.

## Multilingual configuration

- Defaults are per-language via config translation overrides (the site
  default language is `en`; `nl`, `en` and `de` all use URL prefixes):
  translate human text (titles, descriptions) through the translation
  layer; **never translate tokens, URLs, machine names, or enum values**
  (schema property names stay English schema.org terms).
- `og:locale` per language (`nl_NL`, `en_US`, `de_DE`); hreflang
  alternates include self + each translation + `x-default` pointing at
  the default-language URL.
- After any locale operation, re-check `drush config:status` — locale can
  rewrite unrelated config (see config-management rules).

## Validation workflow (offline first)

1. Render each page kind × language; assert head tags present and unique
   (title, description, canonical, OG quartet, twitter parity).
2. Extract every `ld+json` block; `JSON.parse` each (a block that doesn't
   parse is a launch blocker); check required props per type (Product:
   name/image/offers.price/priceCurrency/availability; Organization:
   name/url/logo). A `@graph` container needs no `@type` and its entries
   inherit the document `@context` — never flag either as missing.
3. Duplicate scan: one emitter per type, across **all** formats —
   including Microdata/RDFa repeating the same entity in templates; no
   two conflicting Product/Offer blocks; canonical == OG url == schema
   url (modulo trailing slash rules).
4. Visible-content match: prices, availability, dates, breadcrumb names.
5. On a public URL only: Google Rich Results Test + schema.org validator
   + OG debuggers. The Rich Results Test is sign-in gated: anonymously it
   answers "Log in and try again" for both URL and code modes, so without a
   signed-in session record `blocked: sign-in required` (never "pass") and
   fall back to Search Console URL Inspection / the Merchant listings
   report; the schema.org validator still checks vocabulary anonymously.
   On DDEV/localhost that status is `needs_api`, never
   reported as "pass". Free meta checkers behave differently:
   metatags.online analyzes exactly one URL per request (loop over the
   page kinds) and flags og/twitter description as "not identical" to the
   description even when the raw attributes are byte-identical - it
   compares differently escaped strings, so verify in the raw HTML before
   believing it; heymeta.com renders client-side, so drive it with a
   browser, not curl. Before trusting any PageSpeed Insights report,
   `curl -o /dev/null -w '%{http_code}'` the exact analyzed URL and scan the
   failing audits for missing title/doctype/HTTP errors: PSI happily scores an
   error or challenge page (Performance 100 / Accessibility 50) as if it were
   the product page.
6. Verify on rendered HTML, not on CLI-computed values: the stored per-entity
   overrides live in `field_metatags` (JSON); the `metatag` field is computed from
   them, and token resolution in CLI uses the current language, not the inspected
   translation. `curl -s <url> | grep '<meta'` is the proof.
7. Sitemap generation from the CLI needs the site URI:
   `drush --uri="$DDEV_PRIMARY_URL" simple-sitemap:generate`, then assert
   `grep -c 'http://default' sitemap.xml` is 0. Without `--uri` every entry gets
   `http://default/...`.

## Go-live gate (blocking)

- [ ] Titles/descriptions unique and non-empty on all indexable templates × languages
- [ ] Canonical self-referencing; robots sane (noindex only where intended)
- [ ] OG + Twitter complete with alt text and dimensions; images absolute URLs
- [ ] JSON-LD parses; required properties present; exactly one emitter per type
- [ ] Product Offer price/currency/availability/condition match the buy box
- [ ] Hreflang complete incl. `x-default`; `og:locale` correct per language
- [ ] Sitemap current (Simple Sitemap, per-language) and referenced in robots.txt
- [ ] AI crawler access in robots.txt decided per agent (search vs training) and documented
- [ ] No placeholder tokens (`{{`), no empty-tag token failures (spot-check media token chains)

## Common mistakes

- Configuring modules but never the defaults (the current site state).
- Wrong token chain for media fields → silently empty `og:image`.
- Two modules emitting Product JSON-LD with different prices.
- Schema claiming ratings/prices/dates the page doesn't show.
- `og:image` relative URL or missing `:alt`/dimensions.
- Editing `config/sync/` by hand instead of active config + `cex`.
- Translating tokens/URLs in config overrides.

## Related skills

- **seo** — audits, technical/on-page/AI-search analysis (finds the gaps)
- **seo-ecommerce** — product-page scoring and visibility analysis
- **drupal-core-modules** — what Metatag/Schema/Pathauto/Sitemap enable
- **config-management** (via drupal-apis) — safe config export/import and multilingual pitfalls

## Metatag traps verified here

- The editable per-entity field is `field_metatags` (type metatag); the `metatag`
  field is computed from it. CLI-computed values resolve tokens in the current
  language, so inspect the RENDERED head per language, never
  `$node->get('metatag')` from drush.
- `[site:url]` has no trailing slash: `[site:url]themes/...` renders
  `/enthemes/...`. Write `[site:url]/themes/...`.
- schema_metatag's `arrayTrim()` drops every `empty()` value, so
  `minValue => 0` (or `'0'`) never reaches the JSON-LD. Use a non-zero value.
- `metatag.settings` `trim_suffix` adds an ellipsis to trimmed tags; a token that
  truncates itself (commerce description-excerpt) is not trimmed twice.
- Merchant listings: `returnFees: ReturnShippingFees` requires
  `returnShippingFeesAmount`; `brand` satisfies "global identifier" when no GTIN
  exists; `shippingDetails.deliveryTime.handlingTime` needs min AND max.
