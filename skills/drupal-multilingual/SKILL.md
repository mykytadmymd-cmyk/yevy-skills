---
name: drupal-multilingual
description: >-
  Multilingual Drupal without silent regressions: config overrides versus base
  config, default-language behaviour, locale:import/update side effects,
  interface translation storage, webform/block_content translations,
  language-scoped redirects, and rendered-page verification.
  Examples:
  - user: "add a language / translate config" -> overrides + rendered verification
  - user: "this translation doesn't show" -> override/default-language/storage diagnosis
  - user: "import a .po file" -> safe locale import without config drift
  Never use for writing source strings in code (translations rule) or for
  single-language config export/import (config-management).
---

# Multilingual Drupal

Translations fail silently: the YAML looks perfect, the CLI readback looks perfect, and
the page still renders English. Every rule here comes from a bug that passed review
because nobody checked the rendered page.

## The one rule that prevents most bugs

**Verify on the rendered page in that language, never on CLI-computed values alone.**
`drush config:get` runs in the current language and can show a computed value the page
never uses. `curl -s 'http://site/en/page' | grep '<meta\|<label'` is the proof.

## Config overrides vs base config

Drupal stores per-language config overrides in `config/sync/language/<lang>/<name>.yml`.

- **The default language never uses overrides.** If the site default is `en`, English
  renders the BASE config; `language/en/*.yml` is inert for it. Put English text in the
  base config, and complete the NL/DE overrides with their translations.
- When changing base config, check the non-default overrides first: they may be partial
  (one of nine labels), and changing base alone regresses the rest to English.
- Overrides merge **by index** into sequences (base order matters; an override can
  replace item N, never append).
- Use `und` (not `zxx`) for language-neutral content that must follow the page
  language: URL negotiation only treats `und` as "current language", so a `zxx` entity
  link renders unprefixed and 404s on translated pages.

### translate_english (D11)

`language.translate_english` is a container parameter set from **`locale.settings`
config**, not `settings.php`:

```bash
ssh web drush config:set locale.settings translate_english true -y && ssh web drush cr
```

Needed when `en` is the default language but base config is sourced from `nl`:
`LanguageConfigFactoryOverride` returns NullStorage for `en` while this is false, so
every `en` override is silently discarded.

## locale:import and locale:update rewrite config

Both operations can write into **base** config (when an object's langcode is `nl`) and
normalize schema keys on save.

- `drush config:status` immediately before and after every `locale:import` /
  `locale:update` / `drush en` / `drush updb`. Export only your task's files.
- Restore an unwanted base rewrite with
  `\Drupal::configFactory()->getEditable($name)->set(...)->save()`, not by another `cim`.
- Deploy theme/module `.po` files with a direct import, not `locale:update`:

  ```bash
  drush locale:import --autocreate-language --type=not-customized \
    --override=not-customized <lang> modules/custom/<module>/translations/<module>.<lang>.po
  ```

  (path relative to the docroot). Direct import does no network fetch and no config
  rewrite; verify `config:status` is clean before and after.
- Importing config after a locale operation can also revert customized interface
  translations: diff `locales_target` rows before/after a `cim` that follows locale work.

## Interface translation storage

- **Always pass context to `findString()`.** Two `locales_source` rows can share the
  source string (`Consent` with context `klaro` and with `''`); without
  `['source' => $s, 'context' => '']` the translation lands on the wrong row and "does
  not take". If a translation seems ignored, list every lid for that source and compare
  contexts before re-adding.
- `$storage->createTranslation([...])->save()` fails ("The string cannot be saved",
  `Merge::key()` assertion). Write `locales_target` directly instead: resolve the lid
  from `locales_source` by source + context, upsert placeholders + `customized = 1`,
  read it back, `drush cr`. **lids differ per environment**: never hardcode one.
- Source strings are always English and wrapped in `t()` / `|t` / `Drupal.t()`
  (see the translations rule).

## Content and config translation traps

| Symptom | Cause | Fix |
| --- | --- | --- |
| Block edit page 500s in `en`/`de` (`Html::escape(): null given`) | Translation created without the `info` label field | Every `block_content` translation sets `info`; assert every translation has a non-empty label |
| Webform nested (flexbox) labels untranslated | `initElementsRecursive()` matches translations by bare key; nested children never match | `hook_webform_element_alter()` setting `#title`/`#submit__label` per langcode, mirroring the override YAML |
| Menu link titles never translate | `menu_link_content` titles are content entity translations, not interface strings | Translate as content; don't rewrite them from deploy scripts |
| A translated redirect 404s | Redirect lookup is language-scoped | language `und` + explicit localized target `internal:/en/<path>`; verify raw HTTP 301s |
| A working redirect disappears | Re-saving an unchanged alias triggers redirect's alias hook, which deletes same-source redirects | Skip the alias save when alias+langcode+path are unchanged |
| Header blocks reorder per language | Equal block weights tie-break on the *translated* label | Give distinct weights on purpose |
| `config:status` dirty right after `locale:update` | Overrides identical to the source are never stored, so locale's update deletes them | Follow the deploy with `drush cim -y` + a clean status |
| Labels in the wrong language right after `drush cr` | Drush fakes `HTTP_ACCEPT_LANGUAGE: en`; config override language can differ from interface language | Check `languageManager()->getCurrentLanguage()` vs `getConfigOverrideLanguage()`; delete `cache_discovery` rows ending `:<lang>` and reload via a web request |

## Adding a language: checklist

1. Add the language (`/admin/config/regional/language/add`, or create the
   `configurable_language` entity: `drush php:eval '$l = \Drupal::entityTypeManager()->getStorage("configurable_language")->create(["id" => "de", "label" => "German"]); $l->save();'`),
   then enable the negotiation methods you need.
2. `drush locale:update` needs a writable `sites/default/files/translations` directory
   ("destination directory 'translations://' is not properly configured" otherwise).
3. Shipped config translations: `locale.config_manager->updateConfigTranslations($names, [$lang])`
   (only for module-shipped config; site-built config needs manual overrides).
   For `en` when it is not the default, this is the only way to generate `language/en`.
4. Admin config-entity list pages load entities override-free: check a translated label
   on a form or page (`/xx/node/add`), not on `/admin/structure/...`.
5. Verify a rendered page per language, plus `config:status`.

## Verification snippets

```bash
# Which languages and overrides exist
ssh web drush config:status --state=Different
# Read an effective value (remember: current-language dependent)
ssh web drush config:get locale.settings translate_english
ssh web 'drush php:eval "print \Drupal::languageManager()->getLanguageConfigOverride(\"nl\", \"views.view.product_catalog\")->get(\"label\");"'
# Rendered proof
curl -s 'http://localhost:PORT/nl/page' | grep -o '<label[^>]*>[^<]*' | head
# Interface string rows for one source
ssh web 'drush sqlq "SELECT lid, context, source FROM locales_source WHERE source = '\''Consent'\''"'
```


## Config language traps

- The default language renders the BASE config; an override for it is ignored.
  Keep the base config in the site's default language (English source) and
  complete the other languages' overrides before switching - copy the old base
  strings into that language's override first so its users do not regress.
- Terms are not translatable entities: pathauto aliases them only in their own
  language. Aliases for other languages are content unless a hook maintains
  them (`taxonomy_term_insert`/`taxonomy_term_update` plus an update hook),
  which is the only deployable way to keep `/category`, `/categorie` and
  `/kategorie` in step.
