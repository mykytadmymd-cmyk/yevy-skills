---
name: drupal-commerce-mollie
description: >-
  Mollie payments for this Drupal Commerce site: the mollie + mollie_commerce
  modules, the local patches applied to them, mapping Mollie API errors (422
  etc.) to the payload that caused them, verifying a payment payload without
  charging anyone, and where the API keys live. Use when a Mollie payment
  fails, when changing the mollie patches, or when working on a checkout
  payment step backed by Mollie. Examples:
  - user: "fix mollie: 422 Non-existent body parameter" -> payload key fix in the patch
  - user: "Klarna is not offered at checkout" -> billingAddress + lines check
  - user: "the payment failed in checkout" -> mollie.ERROR -> mollie_commerce.ERROR -> root cause
  Never use for generic patch mechanics (drupal-composer) or non-Mollie payment gateways.
---

# Commerce + Mollie

## Stack

- `drupal/mollie` in `www/modules/contrib/mollie` (submodule `mollie_commerce`),
  API library `mollie/mollie-api-php` in `vendor/`.
- Flow: Commerce checkout payment step -> mollie_commerce gateway ->
  `Drupal\mollie\Entity\PaymentStorage::createTransactionFromEntity()` creates the
  Mollie payment -> redirect/webhook at `/mollie/redirect|webhook/mollie_commerce/{order}`.
- API keys: `$settings['mollie.settings']` in `env/settings.local.php`,
  `env/settings.staging.php`, `env/settings.production.php`. Never print them;
  test keys start with `test_`.

## Reading a failure

The log chain reports the symptom last; fix the first error, never the outer two:

1. `mollie.ERROR: Mollie\Api\Exceptions\ApiException ... (422: Unprocessable Entity):
   Non-existent body parameter "billingAddress.organization" ... Did you mean:
   "billingAddress.organizationName"? ... Request body: {...}`
   -> the root cause. Mollie names the bad key (often the correct one) and the Request
   body shows exactly what was sent.
2. `mollie_commerce.ERROR: EntityStorageException: An error occurred while creating the payment.`
   -> consequence of 1.
3. `commerce_payment.ERROR: We could not start your payment.` -> consequence of 2.

Typical causes: a payload key that is not Mollie's (Drupal address properties are NOT
Mollie field names), missing `billingAddress`/`lines` for Klarna, lines that do not
reconcile with the amount. Check keys against https://docs.mollie.com/reference.

## Where the payload is built

`PaymentStorage::createTransactionFromEntity()` merges `buildCommerceKlarnaValues()`
for context `mollie_commerce` (from `patches/mollie-klarna-billing-lines.patch`):

- `billingAddress` from the order billing profile + order email; every key must be
  Mollie's spelling (`givenName`, `familyName`, `streetAndNumber`, `postalCode`,
  `city`, `country`, `email`, `organizationName`).
- `lines` from order items (vatRate derived from tax adjustments) plus a shipping or
  discount remainder reconciled against the payment amount.
- Returns NULL when the order, billing profile, email or currency is incomplete, so
  other payment methods keep working exactly as before (Klarna then silently
  disappears from hosted checkout).

## Verifying a payload without charging anyone

Exercise the real method with reflection on a local order (drush php:script from
stdin, see ddev-environment for quoting):

```php
$order = \Drupal::entityTypeManager()->getStorage('commerce_order')->load(<ORDER_ID>);
$mollieStorage = \Drupal::entityTypeManager()->getStorage('mollie_payment');
$payment = $mollieStorage->create([
  'context' => 'mollie_commerce',
  'context_id' => (string) $order->id(),
  'amount' => $order->getTotalPrice()->getNumber(),
  'currency' => $order->getTotalPrice()->getCurrencyCode(),
]);
$ref = new \ReflectionMethod($mollieStorage, 'buildCommerceKlarnaValues');
$ref->setAccessible(TRUE);
print json_encode($ref->invoke($mollieStorage, $payment), JSON_PRETTY_PRINT);
```

If the local order's organization is empty, set it in memory only
(`$address->setOrganization('Test GmbH')`) to exercise the branch; the entity
storage static cache makes it visible to the method's own load. A real API call
needs a confirmed test key - do not call with an unverified key.

## Editing a mollie patch

Patches for the mollie modules: `open-payment-cancel`,
`offsite-form-throw-payment-gateway-exception`, `redirect-targeted-query`,
`klarna-billing-lines` (+ `mollie-api-php-remove-curl-close`), declared in
`patches/composer.patches.json`.

1. Edit the patch file, and mirror the same change in the live patched file under
   `www/modules/contrib/mollie` (gitignored, but the running site uses it).
2. Prove the patch still applies with GNU patch in the web container:

```bash
mkdir -p tmp/patchcheck/src/Entity
cp www/modules/contrib/mollie/src/Entity/PaymentStorage.php tmp/patchcheck/src/Entity/
ssh web "cd tmp/patchcheck && patch -R -p1 --dry-run < ../../patches/mollie-klarna-billing-lines.patch"
# after editing the patch: reverse for real, then forward-apply the new patch and diff
```

3. `ssh web drush cr`, then probe the payload (above).
4. Deploy rebuilds the module from the committed patch (vendor/contrib is built in
   CI), so the patch file - not the live copy - is what ships.

Never `composer reinstall drupal/mollie`: it can half-remove the package (see
`.ai/LESSONS_LEARNED.md`). `composer install` is the recovery.

## Project commerce notes (Wartburg)

- Keep cart/checkout/coupons/footer-menu/header cart count/comment components intact.
- BTW/VAT: `btw` EU-VAT tax type applies only when the store has `tax_registrations` (currently `BE`) — without one the plugin returns no zones and no tax is ever charged. `prices_include_tax` is on (shelf prices VAT-inclusive). Verify after tax changes via order refresh (adjustments + unchanged totals), not just config display.
- Shipping amounts currently carry no BTW extraction — confirm with the accountant before changing.
