---
name: llms-txt
description: >-
  Author, serve and verify llms.txt files (llmstxt.org, v2.1) that give LLM
  agents a curated Markdown index of a site, and integrate them into Drupal
  10/11: static docroot file, the llm_support recipe (llms_txt + markdownify +
  token_filter), or a custom module route with correct cacheability. Use when
  asked about /llms.txt, AI-friendly site indexes, Markdown mirrors of pages,
  or making a Drupal site consumable by coding agents.
  Examples:
  - user: "create an llms.txt for this site" -> curate sections and author the file in spec format
  - user: "make our Drupal site AI-friendly" -> pick the integration path, install and author
  - user: "why does /llms.txt return a Drupal page?" -> route/static-file/access diagnosis
  Never use for general SEO audits (seo owns those) or for meta tags and JSON-LD (drupal-seo-metatag).
---

# llms.txt (llmstxt.org v2.1)

A `/llms.txt` file is a small Markdown index that tells an LLM agent what a site
contains and where the LLM-friendly version of each thing lives. The detail stays
behind links; the file itself must stay small enough to fit in a context window.

**It is a proposal, not a standard.** Treat it as an optional, low-risk
experiment on top of crawlability, semantics and metadata (see the `seo`
skill's AI-search section), never as a ranking factor, a robots.txt replacement
or a training-data directive. robots.txt says what may be fetched; llms.txt
helps an agent that already fetched something.

## Format contract (v2.1)

UTF-8 Markdown, at the site root or ANY subpath (`/docs/llms.txt`). A file covers
the URLs under its path; when several apply, agents use the most specific one.

Sections, in this exact order:

| # | Element | Required |
|---|---------|----------|
| 1 | Optional byte-order mark (BOM) | no |
| 2 | H1 with the project or site name | **yes** (the only required section) |
| 3 | Blockquote with a short summary | recommended |
| 4 | Standalone line `Base URL: https://.../` (relative links resolve against it; parsers add the trailing `/`) | no |
| 5 | Free Markdown detail: paragraphs, lists, code blocks, H3+ subheadings (H1 and H2 are reserved) | no |
| 6 | H2 sections, each with an optional summary paragraph and a file list of `- [name](url): notes` | no, repeatable |

Rules that break parsers when ignored:

- Links are relative to `Base URL:` (or the file's own URL when omitted) or absolute.
- The file list is a Markdown list; every item is a hyperlink `[name](url)` plus
  an optional `: notes` suffix.
- No H2 for prose: an H2 opens a section whose list entries are expected to be links.
- Keep it curated: link the pages that answer agent questions, not the whole sitemap.

Minimal example:

```markdown
# Wartburg 353 Parts

> Spare parts shop for the Wartburg 353: catalogue, fitment data and manuals.

Base URL: https://example.com/

Key facts: prices are EUR incl. VAT; English pages live under /en/.

## Shop

- [Product catalogue](en/catalogue.md): every part with price and availability
- [Fitment guide](en/fitment.md): which part fits which model year

## Manuals

- [Repair manual](en/manual.md): the full workshop manual
```

## Companion files (llms-full.txt)

The proposal describes optional companion files next to the index; the
common one is `/llms-full.txt`, which holds the full text behind the links
so an agent reads everything in one fetch instead of following each URL.
Same rules as the index: public content only, one file per language path,
UTF-8 text/plain (or text/markdown), regenerated when content changes. It
does not replace `/llms.txt` (agents look for the index first) and it can
be large - keep the index small and put the bulk here.

## Markdown mirrors and link relations

The proposal also asks for a clean Markdown version of each page at the same URL:
append `.md` (`page.html` -> `page.html.md`) or replace the extension
(`page.html` -> `page.md`); extensionless URLs get `index.md`. Advertise the pair:

```html
<link rel="alternate" type="text/markdown" href="/page.md">
<link rel="describedby" href="/llms.txt">
```

The same relations can be sent as an HTTP header (works for non-HTML resources
and needs no page change):

```
Link: </page.md>; rel="alternate"; type="text/markdown", </llms.txt>; rel="describedby"
```

Only advertise a mirror URL you actually serve. On Drupal, `markdownify` provides
per-entity Markdown output (see the reference).

## Drupal integration

Pick the smallest path that meets the need:

| Need | Path | Trade-off |
|------|------|-----------|
| Hand-curated file, changes with releases | Static `www/llms.txt` | Zero moving parts; no UI, no dynamic content |
| Editors maintain it in the UI, plus Markdown mirrors | `llm_support` recipe: `llms_txt` + `markdownify` + `token_filter` | No custom code; verify config after apply |
| Generated from content, custom sections or per-language logic | Custom module route | Full control; you own cache metadata and access |

Full commands, module code and configuration notes:
`references/drupal-implementation.md`. Readable filter URL mapping (SEO slugs
for category/condition): `references/readable-filter-urls.md`.

## Auditing an existing file

Fetch it first (commands below), then check in order:

1. **Shape**: H1 on the first line; H2 sections contain link lists only
   (no H2 for prose).
2. **Links**: every list item is `[name](url)` with a note; relative URLs are
   fine only with a `Base URL:` line.
3. **Liveness**: every listed URL returns 200 and serves the promised
   resource - a redirect to the homepage is a stale entry, not a pass.
4. **Coverage**: compare with the sitemap and main navigation; report
   important pages it misses and entries that no longer exist.
5. **Access**: robots.txt does not block the AI agents the file is for.
6. **Freshness**: titles in the file match the live page titles.
7. **Honesty**: no admin paths, unpublished content, API keys or personal
   data; an llms.txt alone does not make a site "AI-optimized" - say so.
8. **Edits**: when updating the file, diff it and justify every removed word.
   Extend the H1 and summary instead of rewriting them: identity words such as
   "specialist", the brand, model names and the country are entity signals an
   agent matches on, so a keyword-focused rewrite that drops them loses what
   the old file already communicated. Add new terms next to the old ones.

## Verification (always on the served URL)

Run against `$DDEV_HTTP_URL` on DDEV, the real domain in production:

```bash
# 1. Anonymous fetch: 200, text/plain (or text/markdown), no redirect to HTML
curl -sS -D - "$DDEV_HTTP_URL/llms.txt" -o /tmp/llms.txt

# 2. Shape: H1 first, H2 sections, every list item is a link
head -1 /tmp/llms.txt
grep -n '^## ' /tmp/llms.txt
grep -nE '^\s*- ' /tmp/llms.txt | grep -vE '^\s*[0-9]+:\s*- \[[^]]+\]\([^)]+\)' || echo "OK: all list items are links"

# 3. Every listed URL resolves
grep -oE '\]\([^)]+\)' /tmp/llms.txt | sed -E 's/^\]\((.*)\)$/\1/' | while read -r url; do
  case "$url" in http*) ;; *) url="${DDEV_HTTP_URL%/}/${url#/}" ;; esac
  printf '%s %s\n' "$(curl -s -o /dev/null -w '%{http_code}' "$url")" "$url"
done
```

For a custom module, also prove cache invalidation: edit a listed node, save it,
refetch `/llms.txt` without `drush cr` and see the new title. A file that only
updates after a cache clear is mis-tagged.

## Pitfalls

- **Leaking non-public content**: query with `accessCheck(TRUE)`, published only,
  and check access before listing. llms.txt is public.
- **Missing cache metadata** on a generated file: stale until `drush cr`. Use
  `CacheableResponse` plus tags/contexts (reference implementation).
- **Static file vs route conflict**: an existing `www/llms.txt` is served before
  Drupal, so a route at the same path never runs. Keep exactly one.
- **Contradicting robots.txt**: do not publish llms.txt while blocking the AI
  user agents you want to serve; decide per agent and document it.
- **Listing HTML pages** when Markdown mirrors exist: the point is token efficiency.
- **Oversharing**: no admin paths, unpublished titles, API keys or user data.
- **Serving HTML**: a themed Drupal page at `/llms.txt` is not the file.
- **Unlabeled multilingual mixes**: one file per language path, or label each section.
- **Write once, never update**: regenerate on content change or add a deploy
  check; no hardcoded node IDs in a static file (they outlive the content).

## Related skills

- **seo** - AI-search context (GEO/AEO), crawlability and the honest role of llms.txt
- **drupal-seo-metatag** - meta tags, JSON-LD, sitemap and robots around it
- **drupal-module-finder** - evaluating the contrib modules before installing
- **drupal-code-patterns** - routing/controller patterns used by the custom module path
