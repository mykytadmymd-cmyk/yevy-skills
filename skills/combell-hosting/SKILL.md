---
name: combell-hosting
description: >-
  Work with this project's Combell hosting and the Combell public API v2:
  domains, DNS records, SSL certificates and Let's Encrypt, Linux hosting
  settings (PHP version, SSH keys, scheduled tasks, GZIP, HTTP/2) and the
  production SSH target used by the deploy.
  Examples:
  - user: "point the staging domain at the new server" -> DNS record read, proposed change, read-back
  - user: "which PHP version does production run?" -> linuxhosting detail read
  - user: "renew the SSL certificate" -> certificate/Let's Encrypt status and procedure
  - user: "the deploy cannot SSH into production" -> SSH configuration and host-key check
  Never use for deploying the site (deployment owns the pipeline) or for
  local DDEV work (the ddev-environment rule owns that).
---

# Combell Hosting

Combell is the hosting provider for production. The deployment pipeline
reaches it over SSH; `scripts/DEPLOYMENT.md` is the ground truth for the SSH
target and is read before changing any deploy file. The Combell control panel
and API manage everything around the code: domains, DNS, certificates and
hosting settings.

## Facts and boundaries

- Production SSH host: the `SSH_HOST` CI secret; its host key fingerprint is
  verified with Combell through a trusted channel before use.
- API base: `https://api.combell.com/v2` (Dutch accounts:
  `https://api.combell.nl/v2`). Interactive documentation:
  `https://api.combell.com/v2/documentation`, machine spec
  `.../swagger-v2.json`.
- Credentials: API key + secret issued by Combell. They live in the password
  manager / CI secrets, never in git, never in a skill or an example file.
- The API mutates real infrastructure. Treat every non-GET call like a
  production deploy: confirm the exact domain/record with the user first,
  make one change, read it back.

## Authentication (HMAC)

The official client (`combell/combell-api`, Guzzle) signs each request; use
it when PHP is available rather than hand-rolling the header:

```bash
ssh web composer require combell/combell-api
```

The signature, when you must reproduce it (curl, one-off script):

```
Authorization: hmac <apiKey>:<base64(hmac_sha256(valueToSign, apiSecret))>:<nonce>:<timestamp>
valueToSign = apiKey + lowercase(method) + urlencode(pathWithQuery) + timestamp + nonce + bodyHash
bodyHash    = body === '' ? '' : base64(md5(rawBody, true))
nonce       = uniqid();  timestamp = time()
```

`pathWithQuery` is urldecoded first when it differs from its encoded form.
The full derivation with a runnable PHP example is in
`references/api-cookbook.md`.

## Read first

```php
$client = new \Combell\Client([
  'base_uri' => 'https://api.combell.com',
  'combell_api_key' => getenv('COMBELL_API_KEY'),
  'combell_api_secret' => getenv('COMBELL_API_SECRET'),
]);

$domains = $client->get('/v2/domains');
$records = $client->get('/v2/dns/example.com/records');
$hosting = $client->get('/v2/linuxhostings/example.com');
```

Prefer `ssh web drush php:script -` with the client installed over ad-hoc curl:
the signing is easy to get subtly wrong and the API answers 401 without saying why.

## What lives where

| Need | API area | Notes |
|---|---|---|
| Domains owned, details, renew state | `/v2/domains` | Read before any change |
| Register / transfer | `/v2/domains/registrations`, `/transfer` | Costs money; user decides |
| Nameservers | `PUT /v2/domains/{domain}/nameservers` | Changes where DNS lives |
| DNS records | `/v2/dns/{domain}/records` CRUD | Record id per entry; read back after write |
| SSL certificates | `/v2/sslcertificates`, `/sslcertificaterequests` | Request, validate, download |
| Let's Encrypt + HTTPS redirect | `.../sslsettings/{host}/letsencrypt`, `/autoredirect` | Hosting-level |
| PHP version, memory, APCu | `/v2/linuxhostings/{domain}/phpsettings/*` | Read available versions first |
| SSH access | `/v2/linuxhostings/{domain}/ssh/*` | Keys and configuration |
| Scheduled tasks | `/v2/linuxhostings/{domain}/scheduledtasks` | Cron on the host |
| GZIP, HTTP/2 | `.../settings/gzipcompression`, `.../http2/configuration` | Performance toggles |
| Subsite / host header | `.../subsites`, `.../sites/{site}/hostheaders` | Multi-site layouts |
| Mail zone | `/v2/mailzones/{domain}` | Aliases, catch-all, anti-spam |

## Common procedures

### DNS change

1. `GET /v2/dns/{domain}/records` and find the exact record (type, name, value, TTL).
2. Show the user the before/after table and get an explicit yes.
3. `PUT /v2/dns/{domain}/records/{recordId}` (or POST a new record).
4. Read back the list and paste the changed record as evidence.
5. Note propagation (TTL): verification may need to wait or query the
   authoritative nameserver directly.

### PHP / hosting setting

1. Read the current value (`GET .../phpsettings/version` or hosting detail).
2. Read the available versions before proposing a target.
3. Change one setting, read it back, then run the site check
   (`drush status`, front page) before touching the next.

### SSL

- Let's Encrypt: check the domain resolves to this hosting, then enable at
  hosting level; verify the certificate dates with
  `openssl s_client -connect <host>:443` or `curl -vI https://<host>`.
- Paid certificate: create a request, complete domain validation, download
  the certificate and install it in the panel; verify dates after install.
- Never claim HTTPS is fixed from the panel alone: fetch the site and read
  the certificate chain.

### SSH for deploys

- Add the CI public key at `/v2/linuxhostings/{domain}/ssh/keys`, confirm it
  appears in the list, and remove stale keys.
- Host key: `ssh-keyscan -p 22 -t ed25519 <host>` on the deploy machine, then
  compare the fingerprint with Combell support (trusted channel) before
  adding it to `known_hosts`. `scripts/DEPLOYMENT.md` holds the exact steps.

## Verification

Every change is verified by a read-back of the same endpoint plus the real
effect: DNS via `dig` against the authoritative server, SSL via the served
certificate, PHP via `ssh web php -v` on the production host, SSH via a real
connection from the runner. Paste both outputs before reporting success.

## Anti-patterns

| Anti-pattern | Why it fails |
|---|---|
| Changing DNS/SSL/PHP from memory of the panel | The API is the record; state may already differ |
| Hand-rolled HMAC without comparing to the client | Silent 401s, wrong body hash |
| Editing production settings to fix a deploy failure | Root cause is usually the pipeline or code; see deployment |
| Claiming a certificate is valid from an order status | Only the served certificate proves it |
| Putting the API key in a script or a commit | Credential leak; rotate and remove |
