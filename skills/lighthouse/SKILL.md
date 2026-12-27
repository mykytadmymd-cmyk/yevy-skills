---
name: lighthouse
description: >-
  Run and read Lighthouse audits for this Drupal site: a local probe in a
  rootless container, PageSpeed Insights report triage, Core Web Vitals
  (LCP/FCP/CLS/TBT) findings and fix verification.
  Examples:
  - user: "improve the lighthouse score" -> baseline, read insights, fix, re-run
  - user: "why is LCP 4.8s" -> lcp-breakdown + lcp-discovery insights
  - user: "the PSI report looks broken" -> verify the analyzed URL before trusting it
  Never use for backend query/cache profiling (drupal-performance owns that).
---

# Lighthouse

Lighthouse here is both a CLI probe (repeatable, same input every time) and a
reading discipline: most bad decisions come from trusting one noisy number.

## Probe setup (container without root)

`scripts/setup.sh` builds the whole probe under `/tmp/lh` with no root:
Chrome headless shell, its shared libraries (apt run in userland dirs +
`dpkg -x`), fontconfig with a real font, and the Lighthouse npm package.
Re-run it only when `/tmp/lh` is gone (tmp is wiped on container restart).

Two non-obvious details it encodes:

- `apt-get` as a normal user works if every state/cache dir is redirected
  (`Dir::State::lists`, `Dir::Cache`, `Dir::Cache::archives`,
  `Debug::NoLocking=1`, `APT::Sandbox::User=$(whoami)`) and `.deb`s are
  unpacked with `dpkg -x` + `LD_LIBRARY_PATH`.
- Chrome aborts without fonts (`SkFontMgr_FontConfigInterface ... Not
  implemented`), so `fonts-dejavu-core` + a custom `fonts.conf` are part of
  the setup.

## Running

```bash
/tmp/lh/run.sh <report-name> <url>     # writes /tmp/lh/<report-name>.json
python3 /tmp/lh/summarize.py /tmp/lh/<report-name>.json
```

Probe both surfaces:

- **Production** for absolute scores (same stack as PageSpeed Insights).
- **Local DDEV** (`http://wartburg353partseu.ddev.site`) for before/after
  deltas of a code change: it is slower in absolute terms (no CSS/JS
  aggregation, no font cache headers, `http`), so compare runs against each
  other, never against the production score.

Run twice when a number decides something: single-run failures are noise.

## Reading a Lighthouse 13 report

Category weights: LCP 25, TBT 30, CLS 25, FCP 10, SI 10.

Lighthouse 13 renamed many audits to "insights" (`*-insight`):
`render-blocking-insight`, `image-delivery-insight`, `lcp-discovery-insight`,
`lcp-breakdown-insight`, `cache-insight`, `network-dependency-tree-insight`,
`font-display-insight`, `document-latency-insight`, `third-parties-insight`,
`dom-size-insight`. Old names still appear in docs and older reports.

Triage order for a shared-hosting Drupal site:

1. `lcp-discovery-insight` -- LCP element `loading=lazy` or missing
   `fetchpriority=high` is the classic killer; check `lcp-breakdown-insight`
   to see which subpart (TTFB vs render delay) actually dominates.
2. `render-blocking-insight` -- count and total bytes of blocking CSS/JS.
3. `image-delivery-insight` -- oversized images (a 720px logo displayed at
   99px), missing `srcset`/`sizes`.
4. `cache-insight` -- assets served without cache headers (dev only usually).
5. CLS -- explicit dimensions, fonts, sliders initializing late. Confirm
   first: run the report 2-3 times; a stable number is real, a one-off is
   noise. To find the cause, open the page with CDP throttling
   (`Network.emulateNetworkConditions` + `Emulation.setCPUThrottlingRate`)
   and a `layout-shift` PerformanceObserver injected at document start.
   Read the source rects carefully: they are clipped to the viewport, so
   `previousRect [0,0,0,0]` means the element was outside the viewport
   before, not `display:none`. Record `document.fonts.status` with every
   shift to rule the font swap in or out, and measure the heights of the
   blocks above the shifted node.

`is-on-https`, `redirects-http` and the COOP console error fail on the
`http` dev site: ignore them locally, they are only real on production.

## PageSpeed Insights reports

- The PSI API's anonymous quota can be exhausted; fall back to the web UI.
- A PSI report can analyze an **error page** (404/challenge): before drawing
  any conclusion from the scores, `curl -o /dev/null -w '%{http_code}'` the
  exact analyzed URL and check the failing audits for "unsuccessful HTTP
  status code", missing `<title>`/doctype. Gauges of 100/50 with those
  failures mean the page itself was broken, not slow.
- Field data (CrUX) and lab data are different sections of the report; only
  lab data changes when you optimize code.

## Project findings

Per-page baselines, ranked findings and fix status live in
`.ai/LIGHTHOUSE_ANALYSIS.md`.
