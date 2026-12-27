# Readable filter URLs (category / condition)

Agents follow links; a filter URL with a numeric term ID (`?category=4`) is
opaque to them and to search engines. Make the values readable at the URL
boundary and keep numeric IDs working as a fallback:

- **Outbound**: rewrite the exposed widget's URL-facing data only (`data-url`,
  `data-bef-value`, hidden inputs) in `hook_preprocess_bef_links()`. Do NOT
  re-key the Views `#options` array: Better Exposed Filters derives the
  selected state and hidden inputs from `#value` (still a term ID), so
  re-keying breaks the active state and drops the hidden input.
- **Inbound**: map slugs back to term IDs in `hook_views_pre_build()` before
  the facet filter builds its query (`$view->getExposedInput()` /
  `$view->setExposedInput()`). Accept numeric IDs unchanged.
- **Slug source**: transliterate the term's label in the current content
  language (localized slugs: `remmen` on /nl, `brakes` on /en, `bremsen` on
  /de). Resolve deterministically on collisions.
- **facets_pretty_paths does not help on a views block**: its route alteration
  only covers view page displays (`Views::getApplicableViews('uses_route')`) or
  facet sources with a path; a catalogue block on a node page has neither
  (`FacetSourcePluginInterface::getPath()` returns NULL). The module's
  exposed-filter coder option alone produces no pretty path there.
- Document the final patterns in `llms.txt` (`?category=<slug>`,
  `?condition=<slug>`, `?search_api_fulltext=...`) with one worked example per
  language.
