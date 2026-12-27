# Combell API v2 cookbook

Base `https://api.combell.com/v2` (`https://api.combell.nl/v2` for Dutch
accounts). Spec: `https://api.combell.com/v2/documentation/swagger-v2.json`.

## Signing a request without the official client

The official client (`combell/combell-api`) wraps Guzzle and signs for you.
Only reproduce this by hand when PHP is unavailable; compare your header with
the client's output before trusting it.

```
timestamp  = time()
nonce      = uniqid()
pathQuery  = path + ('?' + query when present)
pathQuery  = urldecode(pathQuery) when it differs from its encoded form
bodyHash   = body === '' ? '' : base64(md5(rawBody, true))
valueToSign = apiKey + strtolower(method) + urlencode(pathQuery) + timestamp + nonce + bodyHash
signature  = base64(hmac_sha256(valueToSign, apiSecret))
header     = "Authorization: hmac {apiKey}:{signature}:{nonce}:{timestamp}"
```

```php
function combell_auth_header(string $method, string $pathWithQuery, string $body, string $key, string $secret): string {
  $time = time();
  $nonce = uniqid();
  $path = $pathWithQuery;
  if ($path !== urldecode($path)) {
    $path = urldecode($path);
  }
  $bodyHash = $body === '' ? '' : base64_encode(md5($body, true));
  $valueToSign = $key . strtolower($method) . urlencode($path) . $time . $nonce . $bodyHash;
  $signature = base64_encode(hash_hmac('sha256', $valueToSign, $secret, true));
  return 'hmac ' . $key . ':' . $signature . ':' . $nonce . ':' . $time;
}

$body = json_encode(['domain_name' => 'example.eu']);
$ch = curl_init('https://api.combell.com/v2/domains/registrations');
curl_setopt_array($ch, [
  CURLOPT_POST => true,
  CURLOPT_POSTFIELDS => $body,
  CURLOPT_HTTPHEADER => [
    'Content-Type: application/json',
    'Authorization: ' . combell_auth_header('POST', '/v2/domains/registrations', $body, getenv('COMBELL_API_KEY'), getenv('COMBELL_API_SECRET')),
  ],
  CURLOPT_RETURNTRANSFER => true,
]);
$response = curl_exec($ch);
```

Notes: sign exactly the bytes you send (re-encoding the body invalidates the
hash); include the query string in the path when present; a 401 means the
signature, key or clock is wrong, never "the API is down".

## Pagination and async jobs

- Lists take `skip` (offset) and `take` (page size) query parameters.
- Writes that provision something answer with a `Location` header pointing at
  a job; poll `GET /provisioningjobs/{jobId}` until it finishes and report its
  final state. Do not fire a second identical request while the job runs.

## Endpoint map (v2 spec, 58 paths)

| Area | Endpoints |
|---|---|
| Domains | `GET /domains`, `GET /domains/{domainName}`, `POST /domains/registrations`, `POST /domains/transfers`, `PUT /domains/{domainName}/nameservers`, `PUT /domains/{domainName}/renew` |
| DNS | `GET/POST /dns/{domainName}/records`, `GET/PUT/DELETE /dns/{domainName}/records/{recordId}` |
| Linux hosting | `GET /linuxhostings`, `GET /linuxhostings/{domainName}`; `PUT .../ftp/configuration`, `PUT .../phpsettings/{apcu,memorylimit,version}`, `GET .../phpsettings/availableversions`; `GET/POST .../scheduledtasks`, `GET/PUT/DELETE .../scheduledtasks/{id}`; `PUT .../settings/gzipcompression`; `POST .../sites/{siteName}/hostheaders`; `PUT .../sites/{siteName}/http2/configuration`; `PUT .../ssh/configuration`, `GET/POST .../ssh/keys`, `DELETE .../ssh/keys/{fingerprint}`; `PUT .../sslsettings/{hostname}/{autoredirect,letsencrypt}`; `POST .../subsites`, `DELETE .../subsites/{siteName}` |
| SSL | `GET/POST /sslcertificaterequests`, `GET/PUT /sslcertificaterequests/{id}`, `GET /sslcertificates`, `GET /sslcertificates/{sha1Fingerprint}`, `GET /sslcertificates/{sha1Fingerprint}/download` |
| MySQL | `GET/POST /mysqldatabases`, `GET/DELETE /mysqldatabases/{databaseName}`, `GET/POST .../users`, `DELETE .../users/{userName}`, `PUT .../users/{userName}/{password,status}` |
| Mail | `GET/POST /mailboxes`, `GET/DELETE /mailboxes/{mailboxName}`, `PUT .../{autoforward,autoreply,password}`; `GET /mailzones/{domainName}`, `POST .../aliases`, `PUT/DELETE .../aliases/{emailAddress}`, `PUT .../antispam`, `POST .../catchall`, `DELETE .../catchall/{emailAddress}`, `POST .../smtpdomains`, `PUT/DELETE .../smtpdomains/{hostname}` |
| Accounts | `GET/POST /accounts`, `GET /accounts/{accountId}`, `GET /servicepacks`, `GET /ssh` |
| Windows hosting | `GET /windowshostings`, `GET /windowshostings/{domainName}` |
| Jobs | `GET /provisioningjobs/{jobId}` |

## Verification per area

| Change | Read-back | Real effect |
|---|---|---|
| DNS record | Same record id from the list | `dig @<authoritative ns> name type` |
| Let's Encrypt / certificate | Certificate dates via API | `curl -vI https://<host>` or `openssl s_client` |
| PHP version | `GET .../phpsettings/version` | `ssh web php -v` on production |
| SSH key | Key in `GET .../ssh/keys` | A real connection from the runner |
| Scheduled task | Task in the list | Log line at the next run |
| MySQL user | User list | Connection from the app container |
