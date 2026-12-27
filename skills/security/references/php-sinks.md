# PHP/JS sink audit (source -> sink)

Grep-able sink inventory for a source-to-sink review. A sink is only a
finding with a traced path from user input: record the source, the transforms,
the sink context and the escaping (or its absence). No trace evidence means
`needs_validation`, never "confirmed exploitable".

## Method

1. Enumerate entry points: routes, forms, AJAX callbacks, webhooks, uploads,
   query/body/header values.
2. Grep the sinks below per class.
3. Trace each candidate: source -> transformations -> sink context.
4. Record `file:line` for source, sink and the check that is present or
   missing.
5. Prove with a bounded local PoC (dummy accounts, dummy data), then stop.

## SQL injection

Sinks: `->query(` / `->exec(` with interpolated SQL; `mysqli_query(`,
`mysqli_multi_query(`; Drupal `query("... $var ...")`; Doctrine
`createQuery` with concatenation; `sprintf`/`implode` building SQL.

Safe-looking but unsafe: `prepare()` without placeholders or without
bindings; `where("$column = :value")` when the column is user-controlled;
`orderBy($user)`, `range($user)`, `fields($user)`.

```bash
grep -rnE '(->query|->exec)\(.*\$' --include='*.php' .
grep -rnE 'orderBy\(\$|->where\(.*\$|mysqli_query' --include='*.php' .
```

Dynamic identifiers (ORDER BY, column, table) are the classic residual:
allowlist them, never quote.

## XSS

| Context | Sinks |
|---|---|
| PHP output | `echo $`, `print $`, `printf(`, `<?=`, `header(`, `setcookie(` |
| Drupal render | `#markup` with variables, `#prefix`/`#suffix`, `Markup::create(` of user data |
| Twig | `\|raw`, `{% autoescape false %}`, `inline_template` with input |
| JS | `innerHTML`, `insertAdjacentHTML`, `document.write`, `eval`, `.html()`, jQuery `.append(` with HTML |

`{{ variable }}` in Twig is escaped; the finding is the raw/unescaped path.
`#allowed_tags` filters tags, it does not make arbitrary HTML safe.

```bash
grep -rnE '#markup|Markup::create' --include='*.php' .
grep -rnE '\|raw|autoescape false' --include='*.twig' .
grep -rnE 'innerHTML|document\.write|\.html\(' --include='*.js' .
```

## SSRF

Sinks: `curl_init(`, `curl_setopt(.*CURLOPT_URL`, `file_get_contents($`,
`fopen($`, `readfile($`, `get_headers($`, `fsockopen(`, Guzzle
`->request($method, $userUrl)`, Drupal `http_client` with a user URL.

Required controls: scheme allowlist (http/https only), resolve DNS and block
loopback/private/link-local/metadata ranges (`169.254.169.254`), re-check the
FINAL URL after redirects, port allowlist, strip userinfo, normalize before
allowlisting.

## File and path handling

Sinks: `include`/`require` with a variable, `fopen`, `file_put_contents`,
`unlink`, `readfile`, `move_uploaded_file`.

Controls: `realpath()` then base-directory prefix check; extension allowlist
AND MIME check AND size limit; private storage for sensitive files; random
names.

## Command execution

Sinks: `system`, `exec`, `shell_exec`, `passthru`, `popen`, `proc_open`,
backticks, Symfony Process with user arguments.

Avoid; when unavoidable use array-form argv (no shell), `escapeshellarg()`
for any shell string, and a fixed command with validated arguments.

## Deserialization, eval, dynamic code

`unserialize(` on user/DB data (prefer JSON), `eval(`, `assert($string)`,
dynamic `new $class`, Twig templates built from user input, `include` of an
uploaded file.

## Session, cookies, JWT

- `session_regenerate_id()` after login and privilege change.
- Cookie flags: `Secure; HttpOnly; SameSite`, narrow `Path`/`Domain`.
- JWT: pinned algorithm, trusted key source, verify `exp`/`nbf`/`iss`/`aud`;
  `kid`/`jku` are untrusted input; never accept `alg: none`.
- Logout clears the session and server-side tokens.
- Password reset and login tokens are random, one-time, expiring, and never
  logged.

## Drupal quick list

```bash
grep -rnE 'database\(\)->query\(' --include='*.php' .
grep -rn 'accessCheck(FALSE)' --include='*.php' .
grep -rnE 'unserialize\(|eval\(|shell_exec|proc_open' --include='*.php' .
grep -rnE 'drupalSettings.*(secret|token|password)' .
```

Also check: Guzzle with user URLs, stream wrappers on user paths,
`field_metatags`-style stored JSON rendered raw, and permissions on the route
(the access-control reference).

## Reporting

Per finding: class, source, sink, context, escaping present/absent,
exploitability (`confirmed` or `needs_validation` + the missing fact), the
smallest fix at the last trusted decision point, and the regression test.
