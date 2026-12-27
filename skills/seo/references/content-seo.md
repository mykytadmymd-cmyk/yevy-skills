# Content SEO

Content decisions that search engines and AI systems reward. Measurement
(GSC pulls, CTR curve, striking distance, cannibalization data) lives in the
`google-search-console` skill; technical and schema checks live in
`references/technical-audit.md` and `references/json-ld.md`.

## One page, one intent

Before writing, write the brief:

| Brief field | Content |
|---|---|
| Query + intent | The exact query family and whether it is informational, commercial, transactional or navigational |
| Audience | Who asks it, what they already know |
| Outline | H2/H3 phrased as the questions users ask, in answer order |
| Entities | Named products, places, people, standards the page must mention |
| Internal links | 2-5 descriptive links in, 2-5 out (hub, related spokes, conversion page) |
| Schema | The type that matches the visible content (`seo` schema references) |
| Success metric | Query impressions/clicks after 28 days, or a conversion |

Two pages with the same brief are one page: merge before writing.

## Topic clusters

- One **pillar** page for the broad topic, **spokes** for distinct sub-intents.
- The pillar links down to every spoke; each spoke links up to the pillar
  and sideways to at most a few real siblings.
- A spoke needs a different intent, not a different keyword. Near-duplicate
  spokes compete with each other (cannibalization).
- Record the cluster map (pillar, spokes, target query, status) in the
  project notes; it is the plan new content is checked against.

## Cannibalization

Symptoms: two or more URLs alternate for the same query in Search Console,
or one query's clicks split across pages.

1. Pull query+page rows for the query family.
2. Classify: true duplicate intent, or the same words with different intent
   (e.g. "ship" logistics page vs "ship" product)? Only the first is a defect.
3. Action per class: **differentiate** (rewrite titles/intro, retarget), **merge**
   (best URL keeps, 301 the rest, combine content), **canonical** only when one
   page is a pure variant, **noindex** only for thin utility pages, **no action**
   when intents differ.
4. Re-measure after 28 days. Never merge two pages with different intents just
   because of keyword overlap.

## Decay and refresh

- Compare equal GSC windows (28 vs previous 28, or 90 vs 90) per page.
- Diagnose which variable fell: position (competition, lost links, intent
  drift), CTR (SERP feature, title mismatch), impressions (demand or index),
  clicks only (tracking or SERP layout).
- A 20% drop is a screening heuristic, not proof: seasonality, updates,
  tracking changes and small samples produce it too.
- Actions: refresh (update facts, examples, prices, dates), consolidate
  (merge thin siblings), prune (redirect or noindex when the page serves no
  one), or leave it (seasonal).
- Update `dateModified` only when the content actually changed; fake
  freshness is detectable and erodes trust.

## Fan-out coverage (AI search)

An AI engine decomposes one query into sub-queries ("fan-out") and answers
from passages that cover them. Coverage means the site answers those
sub-queries somewhere, ideally on one page or a linked cluster.

1. Collect sub-queries: ask the engine variants of the query, read related
   questions and People Also Ask, note the follow-ups the answers imply.
2. Map each sub-query to the URL that answers it. Table: sub-query -> URL ->
   covered / partial / missing.
3. Fill gaps by extending the best page or writing a spoke; do not create a
   near-duplicate page for every phrasing.
4. Re-check later: fan-out is a heuristic reconstruction, not an API - report
   it with the queries used and the date.

## Information gain

What the page adds over what already ranks for the same query: original
data, first-hand tests, real photos, measured numbers, expert analysis,
synthesis of scattered sources. Judge per dimension with evidence (where does
this fact come from?) - it is a human call, not a metric. No gain means do
not publish a new page: merge into the existing best resource or add the
missing dimension first.

## Scaled pages: anti-templating tests

Before generating pages from data + template, run each candidate through:

| Test | Question | Fail action |
|---|---|---|
| Page existence | Who does this URL serve, when, what distinct problem, what unique information? | Merge, reposition or cancel |
| Swap | Swap the entity/city/product name in H1, claims, FAQ, conclusion. Does the copy still hold? | Lacks page-specific substance |
| Paragraph belonging | Why is this paragraph on this URL and not the hub or a sibling? | Delete, move or rewrite |
| Structural necessity | Does this optional section serve the task, or was it copied? | Drop it |

Shared facts, legal text and product specs stay consistent across pages;
the thesis, scenarios, objections, evidence and CTA rationale differ per URL.
After launch, prune from GSC data (pages with no impressions or no clicks
over a full window) instead of keeping the whole set forever.

## E-E-A-T signals

Experience, expertise, authoritativeness, trust - written, not claimed:

- Named author with a real bio and credentials; `author` in Article schema
  matching the visible byline.
- First-hand detail: what was tested, photos of the real thing, numbers only
  you have.
- Cited sources with dates; link out to primary sources.
- About, contact, editorial policy and corrections pages reachable.
- Reviews only from real, visible customer reviews (see seo-ecommerce).

## Extractability (AI search)

- Answer first: the direct answer in the first 1-2 sentences under the
  heading, then the detail.
- Self-contained passages: no unresolved "it/this/they" referring outside the
  passage; a passage should survive being quoted alone.
- Fact density: specific numbers, dates, names and entities beat adjectives.
- Structured blocks: definitions, numbered steps, comparison tables,
  pros/cons, TL;DR.
- Passage and answer lengths in circulation (~40-60 word answers, ~135-170
  word passages) are heuristics from small studies, not measured optima -
  use them as a check, never as a quota.

## Writing anti-patterns

| Anti-pattern | Why it fails |
|---|---|
| Keyword stuffing | Measurably lowers AI visibility and reads badly |
| Scaled thin pages | Doorway-style content is spam risk |
| AI filler sections | No unique value; prune before publishing |
| Two pages for one intent | Cannibalization |
| Dates bumped without edits | False freshness |
| Claims without sources | Weakens E-E-A-T and can be wrong |
