# Drupal access control recipes

Access is decided server-side at three layers: route requirements, entity
access, and in-code checks. Every layer must be present where it applies;
hiding UI is never a control.

## AccessResult: the only return type for access logic

```php
use Drupal\Core\Access\AccessResult;
use Drupal\Core\Session\AccountInterface;

public function access(AccountInterface $account): AccessResultInterface {
  return AccessResult::allowedIfHasPermission($account, 'administer mymodule')
    ->andIf(AccessResult::allowedIf($this->isPublished()))
    ->addCacheableDependency($this->node);
}
```

| Result | Meaning |
|---|---|
| `allowed` | Grants access; at route level any allowed wins over neutral |
| `forbidden` | Denies; a forbidden result wins over allowed |
| `neutral` | "No opinion" - not the same as allowed; other checkers decide |
| `allowedIf($cond)` / `allowedIfHasPermission()` | Conditional helpers |
| `andIf()` | Both must allow (combine requirements) |
| `orIf()` | Either may allow |
| `addCacheableDependency($x)` | Required: entity/config/context the result depends on |
| `cachePerPermissions()` / `cachePerUser()` | Cache contexts for account-dependent results |

Forgetting cache metadata makes access results cached for the wrong user.
Never return a bare boolean from an access callback.

## Route requirements

```yaml
mymodule.report:
  path: '/mymodule/report'
  defaults:
    _controller: '\Drupal\mymodule\Controller\ReportController::view'
    _title: 'Report'
  requirements:
    _permission: 'view mymodule reports'
    # or _entity_access: 'node.view', _csrf_token: 'TRUE', _role: 'administrator'
```

- `_permission` for capability; `_entity_access` when the route has an entity
  parameter; `_csrf_token` on state-changing routes (or use Form API).
- `_custom_access: '\Drupal\mymodule\Access\MyAccess::access'` for logic
  beyond a permission; the class returns an AccessResult with cacheability.
- `_access: 'TRUE'` only for genuinely public routes (login, front page);
  it is a red flag on anything that mutates or shows private data.
- `access content` means "can view content", not "is trusted": never use it
  as the only gate for admin-ish pages.
- Custom requirement names need a service tagged
  `{ name: access_check, applies_to: _my_check }`.

## Entity access

- `$entity->access('view', $account)` / `'update'` / `'delete'` /
  `'create'`: returns a boolean by default (pass `TRUE` for the AccessResult
  with cache metadata).
- `hook_entity_access()` (and the per-type `hook_ENTITY_TYPE_access()`) adds
  or alters decisions; return an AccessResult, never a bool.
- `hook_node_access()` is a separate legacy path - node grants are for
  complex per-node audiences; `accessCheck(TRUE)` on a node query applies
  grants, but on other entity types it only adds a tag nobody alters.
- Custom entities: implement `EntityAccessControlHandler` or use the default
  and add `hook_entity_access`; test with two dummy accounts.

## Query access (the classic bypass)

```php
// Node queries: accessCheck(TRUE) applies node grants.
$nids = $nodeStorage->getQuery()->accessCheck(TRUE)->condition('status', 1)->execute();

// Other entity types: load, then filter.
$ids = $storage->getQuery()->accessCheck(FALSE)->condition('status', 1)->execute();
$visible = array_filter($storage->loadMultiple($ids),
  fn ($e) => $e->access('view', $account));
```

`accessCheck(FALSE)` is acceptable only with an explicit, documented reason
(admin listing behind a permission, internal processing) and never in a
public controller. Counts and totals must be computed after the filter or
with equivalent conditions, otherwise they leak hidden rows.

## In-code checks

- `$this->currentUser()->hasPermission('...')` (inject `current_user` or
  `AccountInterface`), not `\Drupal::currentUser()` in classes.
- `$this->currentUser()->isAuthenticated()` is not a permission.
- Check the same permission at every entry point: controller, AJAX callback,
  form submit, Drush command (Drush has its own users/options), queue worker
  (runs as anonymous unless you pass an account).
- `#access => FALSE` removes the element from output and ignores its input;
  `#states` only hides it visually - the value still submits. Use `#access`
  for permissions, `#states` for user-driven disclosure.

## Permission definitions

```yaml
# mymodule.permissions.yml
'view mymodule reports':
  title: 'View my module reports'
  description: 'See the report page and its exports.'
  restrict access: true   # marks it as sensitive in the UI
```

Permissions are the durable contract: name them by capability, not role,
and never grant admin-only permissions to the anonymous role.

## Checklist for a new route or endpoint

1. Requirement chosen and justified (`_permission`, `_entity_access`,
   `_custom_access`) - no `_access: TRUE` without a reason.
2. AccessResult carries cache contexts/tags when account- or entity-dependent.
3. Input validated to type; entity loaded via the parameter converter.
4. CSRF: Form API, or `_csrf_token` on a custom mutation.
5. Tested with anonymous, a low-privilege account and an admin; assert the
   403/200 and that restricted data is absent from the 403 body.
6. Cache metadata on the response (access result included).
