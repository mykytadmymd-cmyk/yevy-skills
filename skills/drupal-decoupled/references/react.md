# React frontend against Drupal

React (function components, hooks) is the most common decoupled client. This
reference is the Drupal-specific shape, not a React tutorial: the data comes
from JSON:API, the routes from Drupal aliases, and editor previews are real.

## App shape

```
src/
  api/        jsonapi client, auth, types for each resource
  routes/     one component per Drupal route/template
  components/ presentational, mirrors SDC/paragraph components
  hooks/      useNode, useMenu, useView, useCurrentUser
```

Map Drupal's model 1:1: a node bundle -> a resource type, a paragraph
bundle -> a component, a view mode -> a component variant. Do not invent a
second content model in the frontend.

## Composition patterns

- **No boolean prop proliferation**: `isPrimary`, `hasIcon`, `isCompact` on
  one component becomes a `variant` with a closed set, or separate
  components.
- **Compound components**: the parent owns state in context; children read
  it (`<Tabs><Tabs.List><Tabs.Tab/></Tabs.List><Tabs.Panel/></Tabs>`). The
  API reads like HTML and the internals stay free.
- **Pass elements, not flags**: `icon={<CartIcon/>}` instead of `hasIcon`.
- **Render props / children as function** when a slot needs state
  (`<Panel>{(open) => ...}</Panel>`).
- **Context**: a typed hook with a guard (`if (!ctx) throw new Error(...)`),
  provider exported beside it. Do not duplicate server data in context when
  a query cache already owns it.
- **Controlled and uncontrolled**: accept `value` + `onChange` or
  `defaultValue`, never both silently; derive the active one once.
- **React 19**: `ref` is a normal prop (no `forwardRef`), `use()` reads
  promises and context, form actions replace manual submit state.
- **Drupal mapping**: one component per SDC, props mirror `component.yml`,
  slots become children. Data fetching stays at route level; presentational
  components take plain values.
- Use `useId()` for label/ARIA ids, `key` from a stable id (never the array
  index for reorderable lists).

## Fetching JSON:API

- Use a typed client (`@drupal-api-client/json-api-client` or
  `drupal-jsonapi-params`) instead of hand-rolled `fetch` parsing. The
  document has `data`/`included`/`links`/`meta` and errors are JSON:API
  error objects.
- One hook per resource, with loading / error / empty states:

```jsx
function useNode(uuid) {
  const [state, setState] = useState({ status: 'loading' });
  useEffect(() => {
    const controller = new AbortController();
    fetchNode(uuid, { signal: controller.signal })
      .then(data => setState({ status: 'ready', data }))
      .catch(error => {
        if (error.name !== 'AbortError') setState({ status: 'error', error });
      });
    return () => controller.abort();
  }, [uuid]);
  return state;
}
```

- Cache instead of refetching on every mount: TanStack Query or SWR gives
  request deduplication, stale-while-revalidate and retries. A hand-rolled
  cache is a bug farm.
- Normalize relationships with `?include=` and resolve `included` by type+id;
  do not fetch each referenced entity separately (N+1 over HTTP).
- Pagination comes from `links.next`/`links.self`; keep the cursor in the URL
  for shareable state.
- Filters/sorts are query params (`?filter[...]`, `?sort=`, `fields[...]`):
  build them with the params library and keep them allowlisted server-side.

## Routing and languages

- Resolve Drupal paths with Decoupled Router (`/router/translate-path?path=...`):
  you get the entity resource, its view mode, and metatags. Do not reimplement
  alias logic in the client.
- Client routes mirror Drupal templates: listing, detail, taxonomy, user.
- One URL prefix per language (`/nl`, `/en`) matching Drupal; set `lang` on
  the document and render translated menus/blocks from the same prefix.
- 404: Drupal's 404 is a real route; render a useful page, not a blank SPA.

## Menus, blocks, breadcrumbs

- Menus: JSON:API Menu Items or a custom `CacheableJsonResponse` endpoint
  (drupal-render-pipeline). Cache them with the menu's cache tags.
- Breadcrumbs: Drupal's breadcrumb builder or a computed `BreadcrumbList`
  matching the visible trail.
- Region content: prefer Drupal-rendered Custom Elements (Lupus) over copying
  block logic into React.

## Forms and writes

- Anonymous writes: use Drupal's form via webform or a headless endpoint;
  re-implementing server validation in React duplicates a contract.
- Session hybrid: CSRF token required; send credentials only with an
  allowlisted origin and `supportsCredentials`.
- OAuth: bearer token in memory (not localStorage for long-lived tokens),
  refresh rotation, PKCE for public clients.
- Always render server validation errors next to the field and announce the
  summary (see accessibility).

## Rendering modes

| Mode | When | Drupal consequence |
|---|---|---|
| CSR | Authenticated app, dashboards | Slow first paint; cache nothing per user |
| SSR (Next/Remix) | Content site needing SEO | Fetch on the server, cache JSON:API responses with tags |
| SSG/ISR | Marketing/catalog pages, slow-changing | Invalidate on Drupal publish via webhook (tag-based) |
| Preview | Editor drafts | Authenticated, short-lived, never indexed |

Whatever the mode, the HTML a crawler receives must contain the title, meta,
canonical and JSON-LD for the page (seo skill). A CSR-only content site is an
SEO decision, not a default.

## Performance

- Code-split per route; ship the minimum for first paint.
- Images: request Drupal image styles matching the slot, add `srcset`/`sizes`,
  set width/height to prevent CLS, lazy-load below the fold, never the LCP image.
- Avoid request waterfalls: parallel-fetch independent resources; preload
  critical JSON when SSR.
- Measure before memoizing: React DevTools Profiler or Lighthouse; `useMemo`
  everywhere is noise.

## Accessibility (React-specific traps)

- JSX is HTML: keep native elements, labels, landmarks, heading order.
- Focus management on route change: move focus to the `<h1>` or main region,
  announce the new page (SPA users get no reload feedback).
- Dialogs: trap focus, restore on close, `aria-modal`, Escape.
- Async states: live-region announcements for loading/errors, not only
  spinners.
- Buttons that toggle: `aria-expanded` only when state is actually rendered.

## Security

- The bundle is public: no API secrets, no admin tokens.
- Escape by default; `dangerouslySetInnerHTML` only on Drupal-sanitized output
  (text formats) and still reviewed.
- Disable unused JSON:API resources, test anonymous access leaks, and keep
  CORS to explicit origins (SKILL.md).
