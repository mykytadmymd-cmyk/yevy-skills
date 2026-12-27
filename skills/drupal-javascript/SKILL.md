---
name: drupal-javascript
description: >-
  Write Drupal JavaScript: behaviors with once(), libraries, Form API AJAX
  callbacks and custom AJAX commands, drupalSettings, and AJAX refresh
  handling. Use for any *.src.js, custom AJAX endpoint/command, or
  library wiring in a module or theme.
  Examples:
  - user: "add a behavior for the gallery" -> behaviors + once() pattern
  - user: "dependent select via AJAX" -> Form API #ajax callback pattern
  - user: "custom AJAX command for cart updates" -> AjaxCommands + CommandInterface pair
  Never use for implementing another component's logic (feature ownership
  lives in its SDC — see project AGENTS.md) or for non-Drupal frontend code.
---

# Drupal JavaScript (tiny)

Distilled from edutrul `drupal-javascript` + `drupal-form-ajax` plus the
project patterns formerly in AGENTS.md. Vanilla/Drupal JS only — no jQuery
unless already present. Edit `*.src.js`; rebuild with the theme build.

## Libraries

```yaml
# my_module.libraries.yml
my-behavior:
  version: 1.0
  js:
    js/my-behavior.js: {}
  css:
    component:
      css/my-style.css: {}
  dependencies:
    - core/drupal
    - core/once
```

Attach from Twig with `{{ attach_library('my_module/my-behavior') }}`.
SDC components get their library automatically from the component — check
`.component.yml` `libraryOverrides` before adding manual attaches.

## Behavior pattern

Behaviors run on initial load **and** after AJAX-inserted/replaced content.
Use `once()` so re-attaches never double-initialize:

```js
((Drupal, once) => {
  Drupal.behaviors.myFeature = {
    attach(context) {
      once('my-feature', '.my-component', context).forEach((el) => { /* init */ });
      const wrapper = context.nodeType === 1 ? context.closest('.my-component') : null;
      if (wrapper) { /* update after AJAX replace */ }
    },
  };
})(Drupal, once);
```

**Never scope `once()` to `body` (or any container that only matches at first load) when the target can arrive later.** On an AJAX response Drupal prepends the behaviors JS and runs `attachBehaviors(document)` *before* inserting the new markup (burning the once mark with zero matches), then runs `attachBehaviors(newElement)` after insertion: the already-marked body ignores it. Bind the specific selector with the incoming `context` instead: `once('message-close', '.message-close', context).forEach(...)`, and use `el.closest('.message')` in the handler.

Check the spelling of `libraryOverrides` (plural) in `component.yml`: the singular `libraryOverride` is silently dropped by core, so the assets just never load.

## Safety

- Guard missing DOM nodes before `querySelector`/`addEventListener`:
  `const btn = el.querySelector('.btn'); if (!btn) return;`
- Never overwrite a behavior object inside `attach`; unique `once()` ids
  per feature; clean up in `detach` when needed.
- Plain text via `textContent` — never `innerHTML` with response/user data
  (see security skill: commands inserting HTML need escaped render output).

### Form submit & keyboard guards

- Cross-reload attempt tracking: listen to the form `submit` event,
  derive the panel from `event.submitter?.closest('[data-login-panel]')`
  — never `click` (click fires before native validation → stale state
  when the browser blocks submit; guest/outside-panel submitters are
  correctly untracked; missing submitter → store nothing). Store JSON
  `{panel, ts}` with a short expiry (120s), read-and-remove
  unconditionally, `try/catch` storage; clear it on full-page attach on
  pages without the component.
- Enter-to-submit handlers: bail when the target is/inside `a, button,
  select, textarea` (or the feature container, e.g. `.captcha`) OR
  `event.defaultPrevented` — enhanced-select handlers (SlimSelect:
  replaces selects site-wide) `return false` = preventDefault only, the
  event keeps bubbling; without the bail, Enter-to-pick submits the
  form. Text inputs still Enter-submit.
- Single-node relocation preserves widget state/value — see
  `.claude/rules/login-pane-captcha-forms.md` for the instance.
- Keyboard handlers on a synced slider must drive the **controller**, not the
  synced strip: Swiper Thumbs `slideTo()` is a no-op when every thumb already
  fits (the strip cannot scroll), so Enter on a focused thumbnail leaves the
  main slide unchanged. Slide the main instance, or trigger the thumb's click.

## AJAX refresh handling

- After AJAX replaces content, `attach` runs again with the new context:
  read values from the refreshed markup (e.g. read `.view-header` total,
  then update `.product-count`) and handle both initial load and the
  AJAX-updated wrapper (`context.closest(...)` above).
- Announce state changes users must hear with `Drupal.announce()` — never
  hand-rolled `aria-live` regions (see accessibility skill).

## Form AJAX callbacks

`#ajax` properties drive dependent selects/refreshes without full reloads:

```php
$form['type'] = ['#type' => 'select', '#ajax' => [
  'callback' => '::updateOptions', 'wrapper' => 'options-wrapper', 'event' => 'change',
]];
```

Callbacks return the rebuilt element (or an `AjaxResponse` with
`ReplaceCommand`/`HtmlCommand`/`InvokeCommand`/`MessageCommand`);
`$form_state->setRebuild(TRUE)` forces a rebuild on submit. Form callbacks
ride the form CSRF token; custom AJAX routes validate tokens explicitly
(see security skill).

## Custom AJAX commands

Pair a JS command with a PHP `CommandInterface`:

```js
Drupal.AjaxCommands.prototype.myCommand = function (ajax, response) {
  document.querySelector(response.selector).textContent = response.data;
};
```

```php
final class MyCommand implements CommandInterface {
  public function __construct(private readonly string $selector, private readonly string $data) {}
  public function render(): array {
    return ['command' => 'myCommand', 'selector' => $this->selector, 'data' => $this->data];
  }
}
```

## Cross-component hooks & settings

- Render hooks other components' JS needs as Twig data attributes
  (`data-<feature>`, `data-<option>`) — never set another
  component's hook attributes from your behavior: behaviors attach in
  library load order, so the other component may already have run `once()`.
- `drupalSettings`: public data only — never secrets/tokens/PII (rule
  owned by the security skill).
