---
name: drupal-decoupled
description: >-
  Decoupled/headless Drupal architecture: JSON:API consumption (sparse
  fieldsets, filters, includes, pagination), CORS configuration, auth
  patterns (public read, session hybrid, OAuth2), useful contrib modules
  (jsonapi_extras, decoupled_router, simple_oauth, openapi), decoupled
  stacks (Druxt, Next for Drupal, Lupus, Octahedroid, NodeHive), Drupal
  Canvas approaches, and preview/caching/security rules. Use when building
  or evaluating a separate frontend against Drupal APIs, or when enabling
  JSON:API/REST for external consumption.
  Examples:
  - user: "Expose products to a Next.js frontend" -> JSON:API + CORS + auth decision
  - user: "Browsers block our API calls" -> cors.config allowlist procedure
  - user: "Druxt vs Next for Drupal?" -> stacks comparison
  Never use for on-site theming (see drupal-theming) or for bespoke internal
  JSON endpoints (see drupal-render-pipeline).
---

# Decoupled Drupal

Drupal as content/API backend, frontend deployed separately (React, Vue,
Astro, Next.js, Nuxt…). Core on this site: **JSON:API and REST are not
enabled** — enabling them is an architecture decision, not a default.

## Decide first: decoupled or not?

Decouple only when the frontend is genuinely separate (different repo/deploy
cadence, omnichannel reuse, separate team/stack). Otherwise theme in Drupal
(**drupal-theming**). Enabling JSON:API publishes a machine-readable
surface of your content model: every enabled resource is attack surface to
audit, cache, and keep compatible. If you can't name the consuming
frontend and its auth model, don't enable it.

## API options (Drupal 11)

| Approach | What | Guidance |
|---|---|---|
| **JSON:API** (core) | Zero-config read API for content entities since 8.7; flexible query language (sparse fieldsets, filters, sort, includes, pagination) | Default choice for decoupled content. Reads respect entity access; writes need per-resource config + permissions |
| **REST + Serialization** (core) | Framework for custom REST resources | REST module's move to contrib is under discussion — for bespoke endpoints prefer custom controllers returning `CacheableJsonResponse` (drupal-render-pipeline) |
| **GraphQL** (contrib `graphql`, `graphql_compose`) | Typed query schema; compose = no-code schema generation | Choose when clients need client-driven schemas beyond JSON:API; evaluate project activity on dgo.to first |
| **Custom Elements / Lupus** (contrib) | Component-oriented page API; view modes drive rendering | Best when the frontend should mirror Drupal display modes/pages rather than raw entities |

Useful satellites: **JSON:API Extras** (field aliases, disable unused
resources — do this before exposing prod), **Decoupled Router** (path/alias/
redirect resolution for frontends; pairs with JSON:API Menu Items and Views
endpoints), **Simple OAuth** (OAuth 2.0 token auth), **OpenAPI** (discoverable
API docs via Swagger UI/ReDoc).

## Consuming JSON:API (patterns that matter)

- Query: `?fields[node]=title,path`, `?filter[status]=1&sort=-created`,
  `?include=field_media.field_media_image&page[offset]=0&page[limit]=20`.
- Response document: `data` / `included` / `links` (pagination) / `meta`;
  errors are JSON:API error objects — handle them, don't assume `data`.
- Clients: `@drupal-api-client/json-api-client` (framework-agnostic),
  `drupal-jsonapi-params` (query building), `next-drupal` (Next.js),
  `drupal-jsonapi-client` (entity-API-like OO client). Prefer a typed
  client over hand-rolled fetch parsing.
- Menus have no core JSON:API resource — use JSON:API Menu Items
  (contrib) or your own endpoint.

React clients (hooks, caching, routing, SSR choices and the a11y/security
traps): `references/react.md`.

## CORS (`cors.config` — verified keys in `core.services.yml`)

Set in the environment services file (`sites/default/services.yml` or the
env services file), **not** config sync:

```yaml
parameters:
  cors.config:
    enabled: true
    allowedOrigins: ['https://www.example.com']
    allowedMethods: ['GET', 'POST', 'PATCH', 'DELETE']
    allowedHeaders: ['Content-Type', 'Authorization']
    exposedHeaders: ['Link', 'X-Drupal-Cache']
    maxAge: 3600
    supportsCredentials: true
```

Defaults are `enabled: false` with `allowedOrigins: ['*']` — enabling CORS
without narrowing origins exposes the API to every site. `*` combined with
`supportsCredentials: true` is both invalid in browsers and a security
hole; credentialed CORS requires an explicit origin allowlist.
Verify with a preflight `OPTIONS` request from the frontend origin.

## Authentication patterns

1. **Public read**: anonymous JSON:API reads still pass through entity
   access (unpublished/restricted content stays hidden) — verify with
   cache-busting checks per role before launch.
2. **Same-site hybrid**: session cookies when frontend shares the domain —
   simplest, still needs CORS credentials + CSRF care on writes.
3. **OAuth 2.0 bearer tokens** (Simple OAuth): the cross-origin standard;
   short-lived access tokens, refresh rotation, scopes = least privilege.
4. **HTTP Basic Auth**: only behind HTTPS and only deliberately (see
   **security** skill) — never the default for a public frontend.

## Caching & previews

- JSON:API responses are cacheable and carry entity cache tags — publish
  via normal invalidation; at a CDN use tag-based purging
  (see cache-tags/Varnish guidance in **performance-audit**).
- Respect `Cache-Control`/ETag (`If-None-Match` → 304) in clients; don't
  cache authenticated responses in shared caches.
- Previews of unpublished content must be authenticated and short-lived —
  preview tokens/URLs are credentials; never expose draft data to
  anonymous JSON:API reads by weakening resource access.

## Stacks (evaluate current activity on dgo.to/GitHub before adopting)

| Stack | Shape | Pick when |
|---|---|---|
| Druxt | Vue components resolved by entity/bundle/view-mode; site module renders from block layout + menus (JSON:API + Decoupled Router/Menu Items/Views) | Display-mode-driven Vue frontend |
| Next.js for Drupal (`next`) | Full-featured Next integration: inline preview, instant publishing, webform/search/i18n examples; JSON:API primary, GraphQL support | Next.js shop needing editor experience |
| Lupus Decoupled | Component page-API (Custom Elements); auth, previews, paths, metatags, redirects out of the box; low-code response customization via UI | Whole-site component rendering with Drupal-processed pages |
| Octahedroid Drupal Decoupled | DX-focused quick-start: starters, OAuth preconfigured, demos | Fast evaluation across Next/Remix/Astro/React Router |
| NodeHive | Platform: visual editor, multi-site "Spaces", dashboards; GraphQL/JSON:API/REST | Multi-site/API-first platform needs |

## Drupal Canvas approaches

1. **Canvas code components synced out** (`@drupal-canvas/cli`): components
   authored in Canvas's browser JS editor (React/JSX), synced to the
   external project; decoupled rendering fetches Canvas data via API
   without Drupal-side processing.
2. **Canvas External JS Components** (`canvas_extjs`, contrib): write JS in
   any framework, deploy independently; CSR or full SSR; pairs with Lupus
   Decoupled for Drupal-processed page APIs (e.g. blocks backed by Views).
   Trade-off: you give up the Canvas editor UI for framework freedom.

## Security checklist before enabling anything

- Disable every JSON:API resource the frontend doesn't consume
  (JSON:API Extras); re-audit after content-model changes.
- Test anonymous access leaks (unpublished, restricted bundles, user
  entities) with role-based probes.
- HTTPS everywhere; tokens/secrets in environment settings, never
  committed config or frontend bundles (public clients can't hold secrets —
  use PKCE/public-client grants).
- Rate-limit/flood-protect write endpoints; validate through entity APIs
  so constraints apply on API writes too.

## Verification

- `curl` the resource URLs: shape, pagination links, 403s for restricted
  content, cache headers.
- Browser preflight from the real frontend origin; credentialed requests
  only with allowlisted origins.
- Frontend build against staging with the same lock/config that will ship;
  preview flow end-to-end (draft → preview → publish).
