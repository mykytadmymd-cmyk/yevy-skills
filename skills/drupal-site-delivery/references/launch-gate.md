# Launch gate

Run against the staging (then production) site, never only locally. Every row
ends in pasted evidence or an explicitly accepted risk with the user's name on
it. Fill the table into `.ai/launch-gate-<date>.md`.

## 1. Technical and content

| Check | How | Evidence |
|---|---|---|
| No placeholder content | Search for lorem, TODO, "Site name", dummy products | List of remaining hits |
| 404 page useful | Load a random missing path | Screenshot + status code |
| Redirect map | Old URLs -> new URLs, one hop, 301 | `drush redirect:list` or config review |
| Contact and forms | Submit each form as anonymous | Stored submission + mail sent |
| Translations complete | `drush locale:check`, browse each language | Untranslated list triaged |
| Cron and queues | `drush cron`, `drush queue:list` | Queue depth after run |
| Search | Search for a common term and an empty term | Results page behaves |
| Admin paths | `/user`, `/admin` as anonymous | 403/redirect |

## 2. SEO and structured data

| Check | How | Evidence |
|---|---|---|
| Unique titles/descriptions | Render key templates, compare | Table of template -> title/description |
| One canonical per page | Rendered HTML | Canonical sample per template |
| robots.txt | `curl $DDEV_HTTP_URL/robots.txt` and production | File pasted |
| Sitemap | Generate, submit, spot-check URLs | Sitemap URL + count |
| JSON-LD valid | Rich Results Test + Schema Validator on rendered HTML | One validated sample per page type |
| OG/Twitter tags | Rendered head | Sample |
| hreflang (multilingual) | Rendered head, reciprocal pairs | Sample per language |
| Search Console | Property verified, sitemap submitted, URL inspected | Screenshot |
| AI bots policy | robots.txt per user-agent, documented decision | File + decision |
| Noindex on non-content | Cart, checkout, search, user pages | Sample |

## 3. Accessibility (WCAG 2.2 AA)

| Check | How | Evidence |
|---|---|---|
| axe scan | Key templates, menu open, dialog open | Report with zero critical/serious or triaged list |
| Keyboard pass | Tab through header, form, dialog, checkout | Notes per trap |
| Focus visible | Every interactive element | Screenshots |
| Contrast | Text and UI components, both themes | List of failures fixed |
| Forms | Labels, errors announced, required state | Error screenshot |
| Markup valid | Nu validator on rendered pages | Errors triaged (infos accepted) |
| Zoom/text spacing | 200% zoom, text spacing override | Screenshot |

## 4. Performance

| Check | How | Evidence |
|---|---|---|
| Lighthouse | Mobile + desktop on staging, 3 runs | Scores + LCP/CLS/INP/TBT |
| Cache metadata | Page cache, render cache, dynamic page cache ON | Headers `X-Drupal-Cache`, `X-Drupal-Dynamic-Cache` |
| Anonymous TTFB | Cold and warm | Timings |
| Images | Right-sized, WebP/AVIF, lazy except LCP | List of offenders |
| Fonts | Only used subsets, preloaded latin | Network waterfall |
| Aggregation/CDN | Production settings, cache max-age | Headers |

Set the budget before measuring (example: LCP < 2.5 s, CLS < 0.1, INP < 200 ms,
Lighthouse >= 90) and record the number, not an adjective.

## 5. Legal and privacy

| Check | How | Evidence |
|---|---|---|
| Privacy policy | Page exists, names real processing, contact | URL + reviewed text |
| Cookie policy + banner | Only consented categories load; reject works | Network trace before/after consent |
| Terms / imprint | Required company data present | URL |
| Consent checkbox | Every personal-data form has required `legal` consent | Form screenshot |
| Analytics | Consent-aware, IP handling documented | Config |
| Retention | Unknowns marked hold-for-verification | List |

## 6. Security and operations

| Check | How | Evidence |
|---|---|---|
| Permissions review | `drush role:list`, admin role minimal | Diff or notes |
| Updates | `composer outdated`, `drush updb` clean | Output |
| Secrets | Not in git; CI secrets set; API keys in password manager | `git log -S` spot check |
| Security headers | `curl -I` | Headers |
| Backups | DB + files backup taken before launch, restore tested | Backup file + restore note |
| Deploy | CI green to staging then production | Run URL |
| Rollback | Previous release + DB backup names | Written procedure |
| Monitoring | Uptime, error log aggregation, cron watchdog | Dashboard URL |
| Mail | Transactional mail sends and is not spam | Test message |
| DNS/SSL | Domain resolves, certificate valid, redirect HTTP->HTTPS | `curl -I`, cert dates |

## 7. Automated gates in CI

Run on the deployed staging URL when the pipeline can, locally otherwise. Each
gate must be able to fail: break its input once and confirm it does.

| Gate | Command | Blocks on |
|---|---|---|
| Config sync clean | `drush config:status` | Any difference |
| Code quality | quality-checks (PHPCS, PHPStan, PHPUnit) | Errors, failing tests |
| Dependency advisories | `composer audit` | Known security advisory |
| Markup validity | Nu checker on key templates | Errors (infos accepted) |
| Broken links | Link checker on home + listing + product | Broken internal links |
| Accessibility | axe on key templates | Critical/serious violations |
| Structured data | `JSON.parse` every `ld+json` block | Any parse error; required props missing |
| Performance budget | Lighthouse mobile on staging | Below the agreed budget |
| Deploy smoke | `curl -I` home + `/user/login` | Non-200 after deploy |

A gate without a threshold and a recorded baseline is decoration: agree the
budget first (example LCP < 2.5 s, Lighthouse >= 90), then gate on it.

## 8. Go/no-go

Write one line per open item: `risk - owner - accepted by - date`.
The user makes the launch decision; the agent prepares the table and never
deploys or changes production itself.
