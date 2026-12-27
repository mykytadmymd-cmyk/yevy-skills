# Webhook security

A webhook endpoint is a public, unauthenticated route whose only authentication
is the provider's signature. Treat everything in the request as attacker-
controlled until verified.

## Verify

- **Sign the raw body**, exactly as received. Do not parse JSON, re-encode and
  then hash: key order and whitespace change the bytes.
- Recompute the provider's scheme (HMAC-SHA256 of timestamp + raw body is
  common), compare with `hash_equals()`, never `===` (timing).
- The secret comes from the environment (`settings.php`/CI secret), never from
  config sync or code. One secret per environment.
- **Timestamp tolerance**: reject events older than a few minutes (±5 min is
  typical) to bound replay. A valid signature on an old payload is still a
  replay.
- During secret rotation accept the old and new secret for the overlap window.

## Process

- **Idempotency**: providers retry with at-least-once delivery. Persist the
  event id and make processing idempotent (unique key + "already processed"
  check, or an upsert keyed by the provider object).
- **Do not trust the payload for state changes.** For payments, reload the
  object from the provider API and check amount, currency, status and
  reference before marking an order paid. The webhook is a notification, not
  the source of truth.
- **Ordering is not guaranteed**: two events for the same object can arrive
  out of order. Compare the object's state from the reload, not the event
  sequence.
- **Respond fast**: verify, enqueue the work and return 2xx. A slow handler
  gets retried and piles up duplicates. Failures return 5xx only when you want
  a retry.
- Queue workers re-check state on load (the entity may have changed since the
  event).

## Endpoint shape in Drupal

```yaml
my_module.webhook:
  path: '/webhook/payment'
  defaults:
    _controller: '\Drupal\my_module\Controller\WebhookController::receive'
  requirements:
    _access: 'TRUE'        # expected: the signature is the gate
    _method: 'POST'
```

- `_access: TRUE` is correct here only because the controller verifies the
  signature before doing anything; document that in the controller.
- CSRF tokens do not apply to server-to-server calls; do not add `_csrf_token`.
- Add flood control / rate limiting on the route.
- Never log the raw payload with customer data, tokens or secrets: log the
  event id, type and the verification result.
- Alert on repeated signature failures: that is either a wrong secret or
  someone probing the endpoint.
- Return a minimal body (`["status" => "ok"]`); no stack traces.

## Provider differences

- **Signed payloads** (Stripe-style): verify the header signature over the raw
  body, then act on the parsed event.
- **Id-only webhooks** (Mollie-style): the body carries an object id and no
  signature. Fetch the object from the provider API with your stored API key,
  confirm its status, and only then change local state - this is the "reload
  from provider" rule as the only defense. See the `drupal-commerce-mollie`
  skill for the gateway implementation.

## Checklist

- [ ] Signature verified over the raw body with `hash_equals`.
- [ ] Timestamp tolerance enforced; replay rejected.
- [ ] Event id persisted; processing idempotent.
- [ ] State changed only after reloading the object from the provider.
- [ ] Enqueued work, fast 2xx, retries handled.
- [ ] Secret from environment; rotation path documented.
- [ ] Logs contain no payload secrets/PII; failures alert.
- [ ] Route requires POST, flood-limited, documented `_access: TRUE`.
- [ ] Tested with: valid event, tampered body, old timestamp, duplicate event,
      out-of-order event, invalid signature.
