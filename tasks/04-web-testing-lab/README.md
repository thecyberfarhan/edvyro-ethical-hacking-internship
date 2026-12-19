# Task 04: Web testing lab

> Web security concepts turned into reproducible findings against the lab DVWA, each with evidence, root cause, business impact and a secure-coding fix.

| Item | Detail |
| --- | --- |
| Programme | EdVyro Virtual Internship Programme in Ethical Hacking |
| Task | Web testing lab |
| Objective | Connect web security concepts to reproducible findings and secure-coding fixes |
| Target | `http://192.168.122.1:4280` (DVWA), inside the isolated lab from [Task 02](../02-legal-scope-and-isolated-lab/) |
| Security level | low (the baseline where each issue reproduces; the fixes point at DVWA's `impossible` source, and [Task 05](../05-pentest-report-and-retest/) retests at that level) |
| Tested | 20 December 2026, from the attacker VM |

## Summary

Working from the attack surface mapped in [Task 03](../03-local-recon-and-attack-surface/), I confirmed ten findings across the four required areas: authentication, access control, input handling and security headers. Each one was reproduced against my own DVWA with a single request, and the request and response are saved as evidence with session IDs, tokens and password hashes redacted or truncated. Every finding below has a root cause and a secure-coding fix, not just a label.

## Deliverable

The sanitized finding table is in the [next section](#findings). Per-finding detail (evidence, root cause, business impact, remediation) follows it, and the raw request/response for each is in [`evidence/low/`](evidence/low/). The test harness that produced them is [`evidence/test-dvwa.sh`](evidence/test-dvwa.sh).

## How this was tested

A single script, [`test-dvwa.sh`](evidence/test-dvwa.sh), logs in (the DVWA password is typed at a prompt, never stored), sets the security level, and runs one check per finding, saving each request and response. It is re-run at `impossible` in Task 05 to prove the fixes. The checks are non-destructive: the CSRF check sets the password to its current value, and the stored-XSS check adds one guestbook entry, which a database reset clears.

```bash
./evidence/test-dvwa.sh low
```

## Findings

| ID | Finding | Area | Severity | Evidence |
| --- | --- | --- | --- | --- |
| F-01 | SQL injection in the `id` parameter | Input handling | Critical | [`input-sqli.txt`](evidence/low/input-sqli.txt) |
| F-02 | OS command injection in the `ip` parameter | Input handling | Critical | [`input-cmdi.txt`](evidence/low/input-cmdi.txt) |
| F-03 | File inclusion / path traversal in `page` | Access control | High | [`ac-fi.txt`](evidence/low/ac-fi.txt) |
| F-04 | Stored XSS in the guestbook | Input handling | High | [`input-xss-stored.txt`](evidence/low/input-xss-stored.txt) |
| F-05 | Reflected XSS in the `name` parameter | Input handling | Medium | [`input-xss-reflected.txt`](evidence/low/input-xss-reflected.txt) |
| F-06 | Cross-site request forgery on password change | Access control | Medium | [`ac-csrf.txt`](evidence/low/ac-csrf.txt) |
| F-07 | No brute-force protection on login | Authentication | Medium | [`auth-bruteforce.txt`](evidence/low/auth-bruteforce.txt) |
| F-08 | Session cookie without HttpOnly, SameSite or Secure | Authentication | Medium | [Task 03 headers](../03-local-recon-and-attack-surface/evidence/04-http-headers.txt) |
| F-09 | Missing HTTP security headers | Security headers | Low | [`headers.txt`](evidence/low/headers.txt) |
| F-10 | Passwords stored as unsalted MD5 | Authentication | Medium | [`input-sqli.txt`](evidence/low/input-sqli.txt) |

Severity uses the usual scale (Critical, High, Medium, Low), judged by impact and ease of exploitation in this application.

## Finding detail

### F-01 SQL injection (Critical)

- **Affected component:** `/vulnerabilities/sqli/`, parameter `id`.
- **Evidence:** `id=1' UNION SELECT user, password FROM users#` returned every row of the `users` table. All five accounts came back, with their password hashes ([`input-sqli.txt`](evidence/low/input-sqli.txt), hashes truncated).
- **Root cause:** user input is concatenated straight into the SQL query with no parameterisation or escaping.
- **Business impact:** an attacker reads the entire database, including every user's credentials, without logging in. This is the highest-impact issue: it leads directly to account takeover and full data disclosure.
- **Remediation:** use parameterised queries (prepared statements) for every database call, as DVWA's `impossible` level does with PDO bound parameters. Never build SQL by string concatenation.

### F-02 OS command injection (Critical)

- **Affected component:** `/vulnerabilities/exec/`, parameter `ip`.
- **Evidence:** `ip=127.0.0.1;id` ran the shell command after the ping; the response contains `uid=33(www-data) gid=33(www-data)` ([`input-cmdi.txt`](evidence/low/input-cmdi.txt)).
- **Root cause:** the value is passed into a shell command without validation, so shell metacharacters such as `;` are interpreted.
- **Business impact:** arbitrary command execution on the server as the web user. From here an attacker can read files, pivot and attempt to escalate. Equal-highest impact alongside F-01.
- **Remediation:** never pass user input to a shell. Validate the input against a strict pattern (here, a well-formed IP address) and use a function that takes arguments as a list rather than a shell string, as the `impossible` level does.

### F-03 File inclusion and path traversal (High)

- **Affected component:** `/vulnerabilities/fi/`, parameter `page`.
- **Evidence:** both `page=/etc/passwd` and `page=../../../../../../etc/passwd` returned the file's contents (`root:x:0:0:` and `www-data:x:33:33:`) ([`ac-fi.txt`](evidence/low/ac-fi.txt)).
- **Root cause:** the `page` value is passed to an include with no allow-list or path checking. The server also has `allow_url_include` enabled (seen in [Task 03](../03-local-recon-and-attack-surface/evidence/12-php-ini.txt)), so a remote URL could be included too, which raises this toward remote code execution.
- **Business impact:** an attacker reads arbitrary files on the server (configuration, credentials, source), and with remote inclusion could run their own code.
- **Remediation:** only include files from a fixed allow-list of known names; reject any value containing a path separator or `..`; and turn off `allow_url_include` and `allow_url_fopen`.

### F-04 Stored cross-site scripting (High)

- **Affected component:** `/vulnerabilities/xss_s/`, guestbook fields `txtName` and `mtxMessage`.
- **Evidence:** a `<script>` payload submitted to the guestbook was stored and returned unencoded on the next page load ([`input-xss-stored.txt`](evidence/low/input-xss-stored.txt)).
- **Root cause:** input is saved and later rendered into the page without output encoding.
- **Business impact:** the script runs in the browser of every user who views the page, not just the attacker. Because the session cookie has no HttpOnly flag (F-08), that script can steal sessions. Stored XSS is more serious than reflected because it needs no lure; victims only have to visit a normal page.
- **Remediation:** encode all user data on output for its HTML context, validate on input, and set the HttpOnly flag so script cannot read the cookie.

### F-05 Reflected cross-site scripting (Medium)

- **Affected component:** `/vulnerabilities/xss_r/`, parameter `name`.
- **Evidence:** `name=<script>alert(1)</script>` was reflected into the response unencoded ([`input-xss-reflected.txt`](evidence/low/input-xss-reflected.txt)).
- **Root cause:** the parameter is echoed into the page without output encoding.
- **Business impact:** an attacker who gets a victim to open a crafted link runs script in the victim's session. Lower than stored XSS because it needs the victim to follow the attacker's link.
- **Remediation:** encode output for the HTML context (for example `htmlspecialchars` with `ENT_QUOTES`), as the `impossible` level does.

### F-06 Cross-site request forgery (Medium)

- **Affected component:** `/vulnerabilities/csrf/`, password change.
- **Evidence:** the password change is a plain GET with no anti-CSRF token, and returned `Password Changed.` ([`ac-csrf.txt`](evidence/low/ac-csrf.txt)). The test set the password to its current value, so nothing actually changed.
- **Root cause:** the state-changing request carries no unpredictable token, so any page can forge it on the user's behalf.
- **Business impact:** a victim who visits an attacker's page while logged in can have their password changed without their knowledge, leading to account takeover.
- **Remediation:** require a per-request anti-CSRF token on every state-changing action (DVWA uses `user_token`), use POST, and set the session cookie's SameSite attribute.

### F-07 No brute-force protection (Medium)

- **Affected component:** `/vulnerabilities/brute/`, login.
- **Evidence:** five wrong passwords in a row each returned the same `incorrect` message, with no lockout, delay or CAPTCHA ([`auth-bruteforce.txt`](evidence/low/auth-bruteforce.txt)).
- **Root cause:** failed logins are not counted, rate-limited or slowed.
- **Business impact:** an attacker can try passwords as fast as the server answers, so weak passwords fall quickly. The credentials and login travel over plain HTTP as well, which compounds it.
- **Remediation:** add rate limiting and a lockout or increasing delay after repeated failures, log failed attempts, and serve the site over HTTPS.

### F-08 Insecure session cookie (Medium)

- **Affected component:** the `PHPSESSID` session cookie.
- **Evidence:** the cookie is set with no HttpOnly, no SameSite and no Secure attribute ([Task 03 headers](../03-local-recon-and-attack-surface/evidence/04-http-headers.txt); Nmap's `http-cookie-flags` script reported "httponly flag not set" in [Task 03](../03-local-recon-and-attack-surface/evidence/03-nmap-service-scripts.txt)).
- **Root cause:** the application does not set secure cookie attributes.
- **Business impact:** without HttpOnly, any XSS (F-04, F-05) can read the session cookie; without SameSite, the cookie rides cross-site requests (F-06); without Secure, it can cross plain HTTP. These flags are the cheap controls that blunt three other findings.
- **Remediation:** set `HttpOnly`, `SameSite=Strict` (or `Lax`) and `Secure` on the session cookie, and serve the site over HTTPS.

### F-09 Missing HTTP security headers (Low)

- **Affected component:** all responses.
- **Evidence:** no `Content-Security-Policy`, `X-Frame-Options`, `X-Content-Type-Options`, `Referrer-Policy` or `Strict-Transport-Security` on any page ([`headers.txt`](evidence/low/headers.txt)).
- **Root cause:** the server and application send no security headers.
- **Business impact:** no defence-in-depth. A CSP would limit the damage of the XSS findings, `X-Frame-Options` would prevent clickjacking, and `X-Content-Type-Options` would stop MIME sniffing. On their own these are low severity, but they are the safety net missing under the higher findings.
- **Remediation:** add the headers at the web-server or application layer: a restrictive `Content-Security-Policy`, `X-Frame-Options: DENY`, `X-Content-Type-Options: nosniff`, a `Referrer-Policy`, and `Strict-Transport-Security` once HTTPS is in place.

### F-10 Passwords stored as unsalted MD5 (Medium)

- **Affected component:** the `users` table, `password` column.
- **Evidence:** the hashes recovered in F-01 are 32-character MD5. Two different accounts (`admin` and `smithy`) share the same hash prefix, which means the same password produces the same hash, so no per-user salt is in use ([`input-sqli.txt`](evidence/low/input-sqli.txt), hashes truncated).
- **Root cause:** passwords are hashed with fast, unsalted MD5.
- **Business impact:** if the database is exposed (which F-01 allows), the hashes fall almost instantly to wordlists and rainbow tables, turning a data leak into full credential compromise.
- **Remediation:** store passwords with a slow, salted password hash such as bcrypt or Argon2 (PHP's `password_hash`), and migrate existing hashes on next login.

## Coverage of the required areas

| Required area | Findings |
| --- | --- |
| Authentication | F-07 (brute force), F-08 (session cookie), F-10 (password storage) |
| Access control | F-03 (file inclusion), F-06 (CSRF) |
| Input handling | F-01 (SQLi), F-02 (command injection), F-04 (stored XSS), F-05 (reflected XSS) |
| Security headers | F-09 |

## Limitations

- Findings were confirmed at DVWA's `low` level, the baseline for the concepts. Task 05 retests the same checks at `impossible` to show the fixes hold.
- The Broken Access Control module (`bac`) returned account data for a requested `user_id`, which is a lead worth a deeper look, but the single response captured was too thin to write up as a confirmed finding, so it is left out of the table rather than overstated.
- Password hashes are shown truncated to their first 8 characters, enough to prove the finding without publishing a usable secret.

## Authorization statement

I, Farhan Hussain, own the target of this testing and explicitly authorized it under my [rules of engagement](../02-legal-scope-and-isolated-lab/rules-of-engagement.md). All of it took place inside the testing window, from the attacker VM, against `192.168.122.1:4280` only.

Signed: *Farhan Hussain*, 20 December 2026
