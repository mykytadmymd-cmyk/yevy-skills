# Exact analysis rules

Thresholds behind the checks in SKILL.md, distilled from iannuttall
`search-console` (section-rules + ai-queries references), illyism
workflow thresholds and the Open Analytics GSC skill. Every marked
rule is a heuristic yardstick, not a Google rule.

## Rows before any check

- Drop rows with no query/URL, impressions ≤ 0, clicks > impressions,
  CTR outside 0–1, or position < 1.
- Strip `#fragment`; merge same query (Unicode-normalized, lowercased,
  spaces collapsed) on same URL: sum clicks/impressions, weight
  position by impressions, recompute CTR.
- **Brand query**: contains a saved brand term at word boundaries
  (case-insensitive). Without saved names, derive terms from the domain.
- **Low-actionability** (excluded from CTR/striking/cannibalization):
  no letters, number-only, one word with digits, search operators
  (`site:`, `filetype:`, `inurl:`, `intitle:`, `intext:`), bare domain,
  long pasted operator dumps. *Site adaptation:* bare part/OEM numbers
  are actionable product queries on a parts catalogue — keep them when
  they carry product context, drop only context-free numbers.
- **Flagged** (kept, ranked after unflagged): likely-automated
  (starts with 4+ digits + colon, snake_case token, 20+ words, or 8+
  ASCII words with no common function word) or navigational-other
  (names another site's domain/login).

## Impression minimums (heuristic)

Minimum = ceil(site query+page impressions in window × 0.0002)
(1 per 5,000), clamped: CTR checks floor 30 / ceiling 200; striking
distance floor 10 / ceiling 100. Fixed: second page 50/page;
cannibalization 50/query demand.

## Site CTR curve (heuristic)

Rows: position ≤ 10, non-brand, actionable. Bucket by whole position
(1–10); a URL with ≥30 bucket impressions is a sample. With enough
samples (≥1,000 sample impressions, ≥5 samples, ≥3 with clicks),
expected CTR = 75th percentile of sample CTRs (zeros included),
clamped to 0.5×–1.5× the fallback, forced non-increasing, judged URL
excluded from its own curve. Fallback (position 1–10):
27%, 15%, 10%, 7%, 5%, 3.5%, 2.5%, 2%, 1.5%, 1.2%.
Cross-check only with fixed floors (e.g. pos 1–1.5 <14% CTR is a leak
candidate) — the site curve wins disagreements.

## CTR checks

- **Low CTR**: position < 4, impressions ≥ CTR minimum, CTR < 0.6×
  expected. Rank by shortfall (expected×impressions − clicks).
- **Quick wins**: position 4–10, impressions ≥ minimum, CTR below
  curve. Priority = impressions × (expected − actual CTR).
- **High CTR**: per page over non-brand position-≤10 rows; judged at
  ≥ minimum impressions and ≥10 expected clicks; list at ≥1.25×
  expected. Read these pages before rewriting anything.

## Striking distance / second page

Rows position >10–20 at striking minimum, excluding brand,
low-actionability and sitelinks (≥3 pages, same query, identical
impressions+position). Priority = impressions × clamp((21−pos)/10,
0.1, 1). Second page: same band grouped by page (impression-weighted
position), keep ≥50 impressions. Verify indexable + self-canonical +
internally linked before content changes.

## Content decay (28d vs previous 28d)

Eligible: previous clicks ≥2, loss ≥1 click and ≥20%, non-brand.
Missing current row = URL shift (another URL has the query) or not
returned (never zero). Diagnosis, first match wins: position worse
by >1 → lost position; impressions ≥90% of before and CTR <80% →
lost CTR; impressions <90% → lost impressions; else lost clicks.
Group by folder/template.

## Cannibalization

Demand from query-only rows (fallback query+page). Skip brand/
low-actionability and demand <50. Keep pages with ≥10 impressions
and ≥10% of the query's page impressions; need ≥2; skip if one kept
page holds >80% share. First review target = most clicks. Compare
intent (and Google-selected canonical via inspection) before merging;
different intents stay separate and get clearer titles.

## Automated impressions (heuristic)

Flag a device (or a country within other devices, max 5) when all:
≥1,000 impressions and ≥5% of site, average position ≤10, CTR
<0.1× the rest (rest needs ≥20 clicks). Report totals with/without;
exclude from CTR checks; never delete its clicks; never flag clicks
that rose with impressions.

## Traffic drops and update impact (heuristic)

Drops: 90 days daily final clicks/impressions (count missing days,
winsorize at 5th/95th percentile). Step date = split (≥7d before,
≥3d after) maximizing |mean diff| × √(before×after/all). Sudden =
7-day medians either side differ by ≥2 pooled SDs in the shift
direction; sustained = z ≥3 for the whole after-period. No step:
last 7d vs before, significant at |z| ≥2. Match updates within ±3
days of the step (Search Status Dashboard). Update impact: compare
whole weeks from update start (≤28d, final data only) with the same
length just before vs 8 earlier same-length weekly-shifted periods;
outside normal only if bigger than all 8; <50 clicks before = not
enough data; wait a week after a core update finishes before judging.

Pages keeping ≤20% of ≥3 previous-28d clicks: URL-inspect each before
treating it as a ranking loss.

## Brand split

By saved names (contains term) and by Google's `brandedClassification`
(domain properties only, from 2025-11; absent = not classified, never
zero). Under 50 clicks = too small to judge. Disagreement when
|brand-click difference| > max(20, 25% of the larger) ⇒ a spelling is
probably missing; safe to add a spelling when ≥80% of clicks it would
catch are Google-branded and it has ≥5 brand clicks.

## AI-style queries (heuristic; GSC does not label AI Mode)

Lowercase/trim; first match wins (RE2 patterns also usable as API
`includingRegex` filters):

| Kind | Pattern (adapt `\|` to `|`) |
|---|---|
| agent prompt | `^(search the web for\|browse the web\|find sources)\|do not invent\|return the [0-9]+ most relevant\|include source urls\|context: location\|do not include location\|question: \|reply only with\|the model you are using` |
| tracker | `\. ?my location is \|\?\. ?my( \|$)\|^evaluate the .+ on ` |
| reply | `^(yes\|yeah\|yep\|ok\|okay\|sure\|yes please\|go on\|continue\|keep going\|tell me more\|why not\|how so\|really\|exactly\|show me\|and then\|thanks\|thank you\|got it\|what else\|anything else)[?!.,]*$` |
| follow-up | `^(what\|how) about .{1,40}$\|^(and\|so\|ok so\|okay so\|but) (what\|which\|how\|why) ` |
| operator | `(^\|\s)-?(site\|before\|after\|intitle\|inurl\|intext\|filetype):\|"[^"]*" or "` |
| pronoun | `\b(it\|its\|they\|them\|their\|this\|these\|those)\b` under 10 words, minus exceptions (names brand, time use of "this week", weather/time/distance "it", "is it safe/legal/worth…", definition asks, IT sense) |
| chat | `\b(please\|can you\|could you\|give me\|show me\|tell me\|i want\|i need\|i have\|i am\|should i\|do i need\|is it worth\|help me\|walk me through)\b\|^(what\|how\|why\|is\|does\|can\|will\|would) (it\|that\|this\|they)\b` |
| long | `^(\S+\s+){9,}\S+$` |

Drop as noise (count separately): spaced letters, broken encoding,
pasted tool/agent text (“here are the…”, “system:”, “you are a…”).
Group rewordings (shared meaningful words ≥0.6, rare words weighted);
a trail = ≥2 distinct reply/follow-up/pronoun turns reaching one page
on one day (last 28d). Output is the page answering those questions up
front — counts are floors, since rare queries are withheld.

## Fix follow-up

After a change goes live, compare clicks/impressions for the page (or
query+page) at 7, 28 and 56 days after vs equal lengths before, once
final data covers them. 7 days = early warning; judge at 28. A change
after the fix shows what happened, not that the fix caused it.
