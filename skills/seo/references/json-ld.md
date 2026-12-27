# JSON-LD mechanics for Drupal

JSON-LD is JSON that describes linked data: `@context` maps short terms to
IRIs, `@type` names a class, `@id` identifies a node, and the rest are
properties. Google reads JSON-LD from `<script type="application/ld+json">`.
Type selection and Google eligibility: `references/schema-types.md` and
`references/gallery-features.md`; product/offer specifics: `seo-ecommerce`;
Metatag configuration: `drupal-seo-metatag`.

## The node model

```json
{
  "@context": "https://schema.org",
  "@graph": [
    { "@type": "Organization", "@id": "https://example.com/#organization",
      "name": "Example", "url": "https://example.com/" },
    { "@type": "WebSite", "@id": "https://example.com/#website",
      "url": "https://example.com/", "publisher": { "@id": "https://example.com/#organization" } },
    { "@type": "Product", "@id": "https://example.com/product/1#product",
      "name": "Widget", "brand": { "@id": "https://example.com/#organization" },
      "offers": { "@type": "Offer", "price": "19.95", "priceCurrency": "EUR",
                  "availability": "https://schema.org/InStock",
                  "url": "https://example.com/product/1" } }
  ]
}
```

Rules:

- One `@context` at the top; graph entries inherit it. Entries do not repeat it.
- Stable `@id` values (absolute URL + fragment) let nodes reference each other
  (`{ "@id": ... }`) instead of duplicating data. Use `#organization`,
  `#website`, `#webpage`, `#breadcrumb`, `#product`, `#article`.
- `@graph` needs no `@type`; a bare entity does. `@type` may be an array.
- Absolute URLs everywhere (`url`, `image`, `@id`, `itemListElement` items).
- Dates in ISO 8601 format (date or date-time with offset), prices as strings
  with the correct decimal separator, availability as schema.org enum URLs.
- Language: `inLanguage` on the page/article, or `@language` inside a value
  object (`{ "@value": "...", "@language": "nl" }`).
- Values must reflect visible page content. Omit unknown properties: never
  emit placeholders (`[Company]`, `TBD`, `0`).

## Compact patterns

```json
{ "@type": "BreadcrumbList", "@id": "https://example.com/p#breadcrumb",
  "itemListElement": [
    { "@type": "ListItem", "position": 1, "name": "Home", "item": "https://example.com/" },
    { "@type": "ListItem", "position": 2, "name": "Shop", "item": "https://example.com/shop" }
  ] }
```

```json
{ "@type": "Article", "@id": "https://example.com/blog/x#article",
  "headline": "Title", "datePublished": "2026-01-15", "author": { "@type": "Person", "name": "A" },
  "image": ["https://example.com/img.jpg"], "publisher": { "@id": "https://example.com/#organization" } }
```

## Entity identity (knowledge graph linkage)

One entity, one node, one identity across the whole site:

- The Organization node keeps the same `@id` (`https://example.com/#organization`)
  on every page and in every graph; a page repeats only what it needs
  (`{ "@id": ... }` reference), never a second Organization with different data.
- `sameAs` lists real, resolving profiles as absolute URLs, strongest first:
  Wikidata/Wikipedia, LinkedIn, Crunchbase, YouTube, X, Facebook, Instagram,
  GitHub, industry directories. Verify each URL before shipping: a 404 or a
  placeholder is worse than an absent property.
- Keep name, description and contact data identical across those profiles and
  the site (NAP for local businesses): AI systems read agreement as consensus.
- `about` / `mentions` on a page node point at the entities the page is really
  about; entity density is a quality signal only when it matches the content -
  stuffing entity names is keyword stuffing in another shape.
- Product `brand` / `manufacturer` reference the same Organization or Brand
  node; do not alternate between a string and an object for the same entity.

## Emitting from Drupal

1. **Metatag + Schema Metatag** for standard page types: defaults per bundle
   and language, tokens for fields. Prefer config over custom code.
2. **Custom code** only for computed graphs (e.g. product variations, a
   combined graph with cross-references). Attach through the render system:

```php
$build['#attached']['html_head'][] = [
  [
    '#type' => 'html_tag',
    '#tag' => 'script',
    '#attributes' => ['type' => 'application/ld+json'],
    '#value' => Json::encode($graph, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE | JSON_HEX_TAG | JSON_HEX_AMP | JSON_HEX_APOS | JSON_HEX_QUOT),
  ],
  'mymodule_jsonld_product',
];
```

   Add cache metadata (`#cache` tags/contexts for the entities and language
   the graph varies by). `JSON_HEX_TAG` escapes `<` and `>` so a field value
   containing `</script>` cannot break out of the block.
3. **Single emitter per entity.** If Metatag already emits a Product node, do
   not emit a second one in code; extend or replace the first. Check rendered
   HTML for duplicates, not config names.
4. **Multilingual**: tokens resolve in the current language; verify per
   language and remember config overrides for translated defaults.
5. **Caching**: the graph is part of the page; when a product price changes,
   the node's cache tags must invalidate the page or the markup goes stale.

## Detecting and validating

```bash
# every ld+json block from the rendered page (Playwright/curl)
curl -s https://example.com/product/1 | grep -o '<script type="application/ld+json">[^<]*' | sed 's/.*json">//'
```

- Parse each block as JSON (a trailing comma breaks the whole block silently).
- Rich Results Test: only currently supported Google features; a retired type
  is not a failure there.
- Schema.org Validator: vocabulary and required properties.
- Search Console enhancements: only supported types, after indexing.
- Compare entities across emitters; flag missing `@context` on a root node,
  relative URLs, duplicated `@type` for the same entity, and schema for content
  that is not on the page.

## Common defects

| Defect | Fix |
|---|---|
| Two Product nodes for one product | Keep one emitter, merge properties |
| `@graph` entry with its own `@context` | Remove it; inherit from the top |
| Relative `image`/`url` | `Url::fromUri(..., ['absolute' => TRUE])->toString()` |
| Price `0` or `"TBD"` | Omit `offers` until real data exists |
| `aggregateRating` without visible reviews | Remove; it is a Google policy violation |
| FAQPage/HowTo added for SERP benefit | Retired for Google rich results; add only if another consumer needs it |
| Markup cached after an entity change | Add the entity cache tags to the render array |
