# Schema types: Google feature status

Schema.org validity does not establish Google feature eligibility. Before
recommending markup for a search appearance, check Google's currently
supported features:
https://developers.google.com/search/docs/appearance/structured-data/search-gallery

Status below was checked upstream in October 2026 and re-verified against
that gallery on 2026-12-17 (every gallery feature page downloaded and read).
Features retire without notice — re-check the gallery before recommending a
type for a SERP appearance. Per-feature required/recommended properties:
`gallery-features.md` in this directory.

## Cross-cutting structured-data rules (Google's general guidelines)

These apply on top of each feature's own rules. Violating a quality rule can
keep syntactically valid markup out of search results, or get it treated as
spam.

- **Format**: JSON-LD (recommended), Microdata or RDFa. One entity per node,
  multiple types per page via `@graph` with stable `@id`s.
- **Access**: never block the pages or the structured data from Googlebot
  with `robots.txt`, `noindex` or access control.
- **Content**: follow the spam policies; keep it up to date; mark up only
  content visible to readers; no irrelevant or misleading markup; never
  impersonate or misrepresent who you are. Feature-specific content policies
  still apply (for example JobPosting).
- **Relevance**: the markup must be a true representation of the page, not
  of some other page's content.
- **Completeness**: every required property of the feature; the more
  recommended properties, the higher the quality signal. Google never
  guarantees a rich result, however complete the markup is.
- **Location**: markup lives on the page it describes. Duplicate pages of the
  same content should all carry the same markup, not only the canonical one.
- **Specificity**: use the most specific applicable schema.org type and
  property.
- **Images**: relevant to the page, and crawlable and indexable.
- **Multiple items on a page**: nest related items under the main one, or
  list them individually; link related items with `@id` (for example Recipe
  and its VideoObject). Always include the type of the page's main purpose
  and all visible reviews, not a subset.

## Supported — recommend when the content matches

Required = Google's required properties (per the upstream skill tables and
the gallery docs); always confirm against the type's own Google doc.

| Type | Use for | Required | Recommended notes |
|---|---|---|---|
| Organization | Company identity | none documented (include `name`, `url`) | `logo`, `sameAs` (real profiles only), `contactPoint` |
| LocalBusiness | Local business pages | `name`, `address` | `geo`, `telephone`, `openingHoursSpecification`, `priceRange` |
| WebSite | Site identity / site names | `name`, `url` | No `SearchAction`: the sitelinks search box was retired Nov 2024 |
| Article / BlogPosting / NewsArticle | Blog posts, news | none documented (include `headline`, `image`, `datePublished`, `author`) | `dateModified`, `publisher` (Organization + logo), `description`, `mainEntityOfPage` |
| Product | Product pages | `name`, `image`, `offers` | Full Product/Offer rules: **seo-ecommerce** skill |
| BreadcrumbList | Pages with visible breadcrumbs | `itemListElement` (position, name, item) | Names/items must match the visible breadcrumb |
| Event | Events, webinars | `name`, `startDate`, `location` | `endDate`, `image`, `description`, `offers`, `eventAttendanceMode`/`eventStatus` enums |
| SoftwareApplication | SaaS / app pages | `name`, `offers.price`, one of `aggregateRating`/`review` | `applicationCategory`, `operatingSystem`, real ratings only |
| JobPosting, Course list (Course + ItemList), Recipe, ProfilePage, Person, VideoObject, DiscussionForumPosting, QAPage, Education Q&A | Their matching content | per Google doc for the type | Course *list* is live; the detailed Course Info result is retired (below) |

Also active per upstream: `Service`, `Offer`, `ProductGroup` (grouped
variants — check the current Product doc before use), `Review` and
`AggregateRating` (**after** the review check below), `BroadcastEvent`,
`Clip`, `SeekToAction` for video.

## No Google rich results — keep only for a named non-SERP consumer

Explain the distinction and ask which consumer needs the markup; never
recommend these to obtain the retired appearance. Missing retired-feature
reports in Rich Results Test / Search Console are not a broken
implementation, and existing markup is flagged Info, not Critical.

- **FAQPage** — Google rich results retired for **all** sites on
  2026-05-27 (supersedes the Aug 2023 government/health restriction);
  feature docs removed June 2026. Any AI-citation benefit is unconfirmed.
  Genuine user-submitted Q&A pages use **QAPage** instead.
- **HowTo** — rich results removed September 2023. Structure instructional
  content with clear step headings instead; no schema-driven SERP benefit.
- **Dataset** — *not* discontinued: consumed by Google Dataset Search only,
  with no Google Search rich-result surface. Do not advise removal as if
  killed.

## Retired — never recommend

| Type | Retired | Replacement / handling |
|---|---|---|
| SpecialAnnouncement | Jul 2025 | None. `Event` if time-bounded, else `Article`/`WebPage` |
| ClaimReview | Jun 2025 | No SERP replacement. Google's Fact Check Explorer still consumes it — fact-checking publishers may keep it |
| EstimatedSalary | Jun 2025 | `JobPosting` with `baseSalary` for specific roles |
| LearningVideo | Jun 2025 | `VideoObject` (still live) |
| CourseInfo (detailed single-course result) | Jun 2025 | Course list rich result (Course + ItemList carousel) |
| VehicleListing | Jun 2025 | `Product` with vehicle-specific properties, if sold online |
| PracticeProblem | Deprecated 2025-12-30; tooling removed from Jan 2026 | None named |

Tooling note: Search Console / Rich Results Test support for CourseInfo,
ClaimReview, EstimatedSalary, LearningVideo, SpecialAnnouncement and
VehicleListing was removed 2025-12-30 (docs removed the same day; Search
Console API through December 2025). Do not send anyone to validate retired
types there — the Schema.org Validator only checks vocabulary.

Still supported despite phase-out noise: **Book Actions** (the June 2025
phase-out banner was removed on 2025-12-30 because a Search feature still
uses the markup), **QAPage**, **DiscussionForumPosting**, Education Q&A.

## Reviews: eligibility and jurisdiction check

Run this before recommending, generating, or keeping `Review` /
`AggregateRating` on **any** parent type (`Product`, `Service`,
`LocalBusiness`, `Organization`, `CreativeWorkSeries`, …):

- **Google's self-serving rule (everywhere):** if the reviewed entity
  controls the reviews about itself, its `LocalBusiness` / `Organization`
  pages are ineligible for the star feature — including reviews embedded
  via third-party widgets. Ratings must be sourced directly from users.
  Eligibility is per parent type: a Product rating follows the Product /
  review-snippet rules, so never assume one parent's eligibility transfers
  to another. Sources: the review-snippet and structured-data-policies
  docs under developers.google.com/search.
- **Jurisdiction:** some markets and regulated verticals (healthcare is
  the common case; Singapore's Healthcare Services Regulations are the
  worked example upstream) restrict a provider displaying or reproducing
  reviews/ratings about itself as advertising — separately from Google
  eligibility. Treat this as a prompt to check the site's market rules,
  not a global rule, and never present it as legal advice: flag existing
  rating markup for the client's compliance/legal review. Where a market
  restricts it, do not generate rating markup and do not list it as a
  missing opportunity.
- Fake reviews are rejected; incentivized reviews only with a clear,
  prominent on-page disclosure.

## Sources

- Google retirement posts: 2023/08 HowTo/FAQ changes, 2024/10 sitelinks
  search box, 2025/06 simplifying-search-results, and the FAQ removal
  note under developers.google.com/search/updates.
