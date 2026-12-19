# Task 03: Local recon and attack surface map

> Careful service discovery and evidence collection against the lab DVWA only: what is running, what it reveals, and every input worth testing.

| Item | Detail |
| --- | --- |
| Programme | EdVyro Virtual Internship Programme in Ethical Hacking |
| Task | Local recon and attack surface map |
| Objective | Practise careful service discovery and evidence collection without scanning public targets |
| Target | `http://192.168.122.1:4280` (DVWA), inside the isolated lab from [Task 02](../02-legal-scope-and-isolated-lab/) |
| Testing window | 16 December 2026, 22:46 to 22:58 (UTC+5), one recon session |
| Tested from | Attacker VM `192.168.122.122` |

## Summary

In one twelve-minute session from the attacker VM, I confirmed the target sits inside the isolated lab. I then enumerated its single web service, its versions, headers, cookies and routes, and every input on every page, before and after login. Discovery stayed on the in-scope target. I did not scan the host's other ports, because they are out of scope. Every command is in a sanitized log, and each observation is mapped to a hypothesis for the testing tasks that follow.

## Deliverables

| Deliverable | Where |
| --- | --- |
| Sanitized command log | [`evidence/command-log.txt`](evidence/command-log.txt): every command, timestamped, with the output file it produced. Also laid out step by step in [Recon procedure](#recon-procedure). |
| Service inventory | [Service inventory](#service-inventory) below |
| Attack surface diagram | [`attack-surface.svg`](attack-surface.svg) (also as [PNG](attack-surface.png)), shown below |
| Observation to hypothesis map | [Observations and hypotheses](#observations-and-hypotheses) below |

## Checklist

| Step | Where it is done |
| --- | --- |
| Record the target address | `192.168.122.1`, port `4280`: [Target and scope check](#1-target-and-scope-check) |
| Confirm it is inside the isolated lab | Same `/24` as the VM, reached directly with no router hop, private address space: [`01-scope-check.txt`](evidence/01-scope-check.txt) |
| Enumerate services and versions | [Service inventory](#service-inventory) |
| Enumerate routes | [Routes](#4-routes) |
| Enumerate headers | [HTTP layer](#3-http-layer) |
| Enumerate visible inputs | [Inputs](#5-inputs) |
| Map each observation to a hypothesis | [Observations and hypotheses](#observations-and-hypotheses) |
| No public targets scanned | Every request went to `192.168.122.1:4280`, apart from a state check of port 3306 on the same host. See the end of the [command log](evidence/command-log.txt). |

## Method

Recon was planned around the rules of engagement, not around the tools:

- **Scope first.** The host `192.168.122.1` is my personal workstation, and only DVWA's port 4280 is in scope. So port discovery covered the two lab ports (4280, and 3306 to prove the database is not exposed), not the host's full range.
- **Low noise.** Routes were taken from DVWA's public source tree and confirmed one request each, instead of brute-forcing the target. One wordlist pass then checked for anything outside the source tree, capped at 40 requests per second.
- **Sanitized logging.** Every command ran through a logger that records the time and purpose, and saves the output with session IDs and anti-CSRF tokens replaced by `<redacted>`. No secret appears in the evidence. Where a file contains one (the config template's database password), it is redacted.
- **Authenticated pages, recorded without credentials.** Module pages need a login. I ran [`collect-auth-surface.sh`](evidence/collect-auth-surface.sh), which asks for the DVWA login at a prompt, records only form fields and parameter names (never values), deletes its cookie file and logs out. It refuses to run against any target but the lab.

## Recon procedure

The commands in the order they were run, from the attacker VM. Exact timestamps and full output are in the [command log](evidence/command-log.txt).

**1. Confirm the target is inside the lab** ([`01`](evidence/01-scope-check.txt))

```bash
ip -4 -br addr show enp1s0
ip route get 192.168.122.1
```

**2. Services, on the two lab ports only** ([`02`](evidence/02-nmap-scoped.txt), [`03`](evidence/03-nmap-service-scripts.txt))

```bash
nmap -Pn -p 3306,4280 192.168.122.1
nmap -Pn -sV -sC -p 4280 192.168.122.1
```

`-sC` runs Nmap's default scripts, which are the safe, non-intrusive set.

**3. HTTP layer: headers, methods, error page, robots, fingerprint** ([`04`](evidence/04-http-headers.txt) to [`08`](evidence/08-whatweb.txt))

```bash
for p in / /login.php /setup.php /about.php /instructions.php; do curl -s -o /dev/null -D - "http://192.168.122.1:4280$p"; done
curl -s -i -X OPTIONS http://192.168.122.1:4280/login.php
curl -s -i -X TRACE http://192.168.122.1:4280/
curl -s -i http://192.168.122.1:4280/does-not-exist-recon-check
curl -s -i http://192.168.122.1:4280/robots.txt
whatweb -a 3 http://192.168.122.1:4280/login.php
```

**4. Routes: candidates from DVWA's public source, one request each** ([`09`](evidence/09-route-candidates.txt), [`10`](evidence/10-route-probe.txt))

```bash
gh api 'repos/digininja/DVWA/git/trees/master?recursive=1' -q '.tree[].path' > tree.txt   # read from GitHub, not from the target
while read p; do curl -s -o /dev/null -w '%{http_code}\t%{size_download}\t%{redirect_url}\t/'"$p"'\n' "http://192.168.122.1:4280/$p"; done < evidence/09-route-candidates.txt
```

A 302 to `login.php` means the route exists behind the login, 403 means it exists with listing blocked, 404 means it is absent.

**5. Anything outside the source tree, rate-limited** ([`15`](evidence/15-ffuf-content.txt))

```bash
ffuf -u http://192.168.122.1:4280/FUZZ -w /usr/share/seclists/Discovery/Web-Content/common.txt -rate 40 -t 5 -fc 404
```

**6. Files the route check found served without login** ([`11`](evidence/11-changelog-version.txt) to [`14`](evidence/14-config-template.txt), [`16`](evidence/16-gitattributes.txt))

```bash
curl -s http://192.168.122.1:4280/CHANGELOG.md | head -12
curl -s http://192.168.122.1:4280/php.ini
curl -s http://192.168.122.1:4280/database/sqli.db.dist | head -c 16 | xxd   # file type only; the file is not kept
curl -s http://192.168.122.1:4280/config/config.inc.php.dist                 # the password value is redacted in the evidence
curl -s http://192.168.122.1:4280/.gitattributes
```

**7. Visible inputs, before and after login** ([`17`](evidence/17-unauth-forms.txt), [`18`](evidence/18-auth-surface.txt))

```bash
for p in login.php setup.php; do curl -s "http://192.168.122.1:4280/$p" | python3 evidence/forms.py; done
./evidence/collect-auth-surface.sh
```

[`forms.py`](evidence/forms.py) prints each form's method, action and input names, never values. [`collect-auth-surface.sh`](evidence/collect-auth-surface.sh) asks for the DVWA login, runs `forms.py` on every module page, then logs out and deletes its cookie file.

**8. Map and record.** Each result went into the [service inventory](#service-inventory), the [attack surface diagram](#attack-surface-diagram) and one or more [hypotheses](#observations-and-hypotheses).

## Attack surface diagram

![Attack surface map: the attacker VM reaches DVWA on port 4280, the only network entry point. Pages without login: login and setup forms, publicly served files, version disclosure. Session layer: PHPSESSID without HttpOnly or SameSite, a client-set security cookie. After login: 20 module routes grouped as injection, files, cross-site scripting, authentication and session, access control and redirects, and client-side, crypto, API and settings. The MariaDB database is reached only through the application.](attack-surface.svg)

## Service inventory

| Host | Port | State | Service | Version | Evidence |
| --- | --- | --- | --- | --- | --- |
| `192.168.122.1` | 4280/tcp | open | HTTP, Apache httpd | Apache 2.4.69 (Debian), PHP 8.5.12 | [`03-nmap-service-scripts.txt`](evidence/03-nmap-service-scripts.txt), [`08-whatweb.txt`](evidence/08-whatweb.txt) |
| `192.168.122.1` | 3306/tcp | closed | MySQL/MariaDB | not exposed; the app reaches it inside Docker as `db:3306` | [`02-nmap-scoped.txt`](evidence/02-nmap-scoped.txt) |
| `192.168.122.1` | other ports | not scanned | | out of scope under the rules of engagement | |

| Layer | Detail | Evidence |
| --- | --- | --- |
| Application | DVWA. Its changelog's top entry is "v1.10 (Not Yet Released)". The `ai` module in DVWA's current source is absent (404), so this is an older build. | [`11-changelog-version.txt`](evidence/11-changelog-version.txt), [`10-route-probe.txt`](evidence/10-route-probe.txt) |
| Database | MySQL/MariaDB, database `dvwa` | DVWA setup check ([Task 02](../02-legal-scope-and-isolated-lab/evidence/dvwa-setup.png)) |
| Session | `PHPSESSID` (24-hour lifetime) and a `security` cookie set to `medium` | [`04-http-headers.txt`](evidence/04-http-headers.txt) |
| Transport | Plain HTTP only | [`04-http-headers.txt`](evidence/04-http-headers.txt) |

## Findings by area

### 1. Target and scope check

```text
enp1s0           UP             192.168.122.122/24
192.168.122.1 dev enp1s0 src 192.168.122.122
192.168.122.0/24 dev enp1s0 proto kernel scope link src 192.168.122.122
```

The target is directly attached on the VM's own `/24`, with no gateway between them, and sits in private RFC 1918 address space (`192.168.0.0/16`).

### 2. Services

```text
PORT     STATE  SERVICE
3306/tcp closed mysql
4280/tcp open   vrml-multi-use

PORT     STATE SERVICE VERSION
4280/tcp open  http    Apache httpd 2.4.69 ((Debian))
| http-cookie-flags:
|   /:
|     PHPSESSID:
|_      httponly flag not set
|_http-server-header: Apache/2.4.69 (Debian)
|_http-title: Did not follow redirect to login.php
| http-robots.txt: 1 disallowed entry
|_/
```

### 3. HTTP layer

| Check | Result | Evidence |
| --- | --- | --- |
| Security headers | None: no `Content-Security-Policy`, `X-Frame-Options`, `X-Content-Type-Options` or `Referrer-Policy` on any entry page | [`04-http-headers.txt`](evidence/04-http-headers.txt) |
| Version banners | `Server: Apache/2.4.69 (Debian)`, `X-Powered-By: PHP/8.5.12`, and the server signature on the 404 page | [`04-http-headers.txt`](evidence/04-http-headers.txt), [`06-not-found.txt`](evidence/06-not-found.txt) |
| Cookies | `PHPSESSID` has no `HttpOnly`, no `SameSite`, no `Secure` (HTTP only). `security=medium` is set as a normal client cookie. | [`04-http-headers.txt`](evidence/04-http-headers.txt) |
| Methods | `TRACE` is disabled (405). `OPTIONS` is handled by PHP like a normal request. | [`05-http-methods.txt`](evidence/05-http-methods.txt) |
| `robots.txt` | `Disallow: /` | [`07-robots.txt`](evidence/07-robots.txt) |

### 4. Routes

Candidate paths came from DVWA's public source tree ([`09-route-candidates.txt`](evidence/09-route-candidates.txt), 75 paths), and each was requested once ([`10-route-probe.txt`](evidence/10-route-probe.txt)):

| Result | Routes |
| --- | --- |
| 200 without login | `login.php`, `setup.php`, `about.php`, `instructions.php`, and files: `CHANGELOG.md`, `README*.md` (18 languages), `COPYING.txt`, `SECURITY.md`, `security.txt`, `php.ini`, `robots.txt`, `config/config.inc.php.dist`, `database/sqli.db.dist` |
| 302 to `login.php` (exists, needs login) | `index.php`, `security.php`, `phpinfo.php`, `logout.php`, and 20 modules under `vulnerabilities/`: `api`, `authbypass`, `bac`, `brute`, `captcha`, `cryptography`, `csp`, `csrf`, `exec`, `fi`, `javascript`, `open_redirect`, `sqli`, `sqli_blind`, `upload`, `weak_id`, `xss_d`, `xss_r`, `xss_s`, plus `view_source.php`, `view_source_all.php` and `view_help.php` |
| 403 (exists, listing blocked) | Every directory: `config/`, `database/`, `docs/`, `dvwa/`, `external/`, `hackable/` (and `uploads/`, `flags/`, `users/`), `tests/`, `vulnerabilities/`, plus `server-status` |
| 404 (absent) | `vulnerabilities/ai/`, `compose.yml`, `.git/HEAD`, `.github/`, `vendor/` |

A wordlist pass (SecLists `common.txt`, 4,750 words) found nothing outside the source tree, apart from `.gitattributes`, a harmless repository file: [`15-ffuf-content.txt`](evidence/15-ffuf-content.txt).

### 5. Inputs

**Without login** ([`17-unauth-forms.txt`](evidence/17-unauth-forms.txt)):

| Page | Method | Inputs |
| --- | --- | --- |
| `login.php` | POST | `username`, `password`, `Login`, `user_token` (hidden, anti-CSRF) |
| `setup.php` | POST | `create_db`, `user_token` |

**After login**, at security level medium ([`18-auth-surface.txt`](evidence/18-auth-surface.txt)):

| Module | Method | Inputs |
| --- | --- | --- |
| `brute` | GET | `username`, `password`, `Login` |
| `exec` | POST | `ip`, `Submit` |
| `csrf` | GET | `password_new`, `password_conf`, `Change` |
| `fi` | GET | `page` (from the menu link) |
| `upload` | POST (file) | `uploaded`, `MAX_FILE_SIZE` (hidden), `Upload` |
| `captcha` | POST | `step` (hidden), `password_new`, `password_conf`, `Change` |
| `sqli` | POST | `id` (select list), `Submit` |
| `sqli_blind` | POST | `id` (select list), `Submit` |
| `weak_id` | POST | one button, no named inputs |
| `xss_d` | GET | `default` (select list) |
| `xss_r` | GET | `name` |
| `xss_s` | POST | `txtName`, `mtxMessage` (textarea), `btnSign`, `btnClear` |
| `csp` | POST | `include` |
| `javascript` | POST | `token` (hidden), `phrase`, `send` |
| `authbypass` | none in the HTML | the page has no form, so its requests have to be captured through a proxy |
| `open_redirect` | GET | `redirect`, through `source/medium.php` |
| `bac` | GET | `user_id`, `action` |
| `cryptography` | POST | `token` (textarea) |
| `api` | POST | `name`, sent by a script button |
| `security.php` | POST | `security` (select list), `seclev_submit`, `user_token` |

`phpinfo.php` is reachable after login. Its content was deliberately not recorded. Links to YouTube help videos on two module pages are external and out of scope, so they are not part of the map.

## Observations and hypotheses

Each observation is something seen in this recon. Each hypothesis is what it could mean, to be confirmed or ruled out in a later task under the [rules of engagement](../02-legal-scope-and-isolated-lab/rules-of-engagement.md). None of these is a confirmed vulnerability yet.

| # | Observation | Hypothesis | How it gets tested |
| --- | --- | --- | --- |
| H-01 | `database/sqli.db.dist` is served without login and is a full SQLite 3 database | Anyone on the network can download application data without authenticating | Download it in the lab and inspect its tables, reporting only table names and row counts |
| H-02 | `config/config.inc.php.dist`, `php.ini` and `CHANGELOG.md` are served without login | Configuration and version details help an attacker plan, and can carry default credentials | Review each file's contents against what a public site should expose |
| H-03 | `setup.php` and its database reset form are reachable without login | An unauthenticated user can reset the application's data | Submit the form from a logged-out session (destructive, so done last, then reset) |
| H-04 | Exact versions in `Server`, `X-Powered-By` and the 404 signature | Version disclosure narrows the search for known vulnerabilities | Check the disclosed Apache and PHP versions against public advisories |
| H-05 | No security headers on any page | Pages can be framed (clickjacking) and nothing limits scripts if XSS is found | Test framing from a page on the attacker VM; record the absence of CSP for the XSS tasks |
| H-06 | `PHPSESSID` has no `HttpOnly` and no `SameSite` | A script running in the page could read the session cookie, and cross-site requests carry it | Confirm together with the XSS and CSRF hypotheses below |
| H-07 | The security level is a plain client cookie | The client may be able to choose its own security level | Change the cookie value and check which level the server applies |
| H-08 | Plain HTTP only | Credentials and session cookies cross the network in clear text | Capture a login with a packet sniffer on the lab network |
| H-09 | `sqli` and `sqli_blind` take `id` from a select list | The value is only restricted in the browser, so the server may trust whatever is sent | Send modified `id` values through Burp Suite and compare responses |
| H-10 | `exec` takes an `ip` value for a network check | The value may reach an operating-system command | Test input handling through Burp Suite, at each security level |
| H-11 | `fi` takes a `page` value from the menu link | The page parameter may include files the user should not reach | Request alternative values for `page` and compare the responses |
| H-12 | `upload` accepts files, and `hackable/uploads/` exists | The server may accept and store files that it later runs | Upload test files of different types and check how they are stored and served |
| H-13 | `xss_r` `name`, `xss_s` `txtName`/`mtxMessage` and `xss_d` `default` are echoed into pages | User input may be written into HTML or JavaScript without encoding | Submit marker strings and see where and how they appear in the response |
| H-14 | `csrf` changes the password with a GET request and no token field | A password change could be triggered from another site | Build a test page on the attacker VM that issues the request |
| H-15 | `brute` sends username and password in a GET query string | The login can be guessed repeatedly, and credentials end up in logs and history | Measure whether repeated failed attempts are limited or slowed |
| H-16 | `captcha` keeps a hidden `step` field | The CAPTCHA step may be skipped by changing the step value | Replay the second step directly. The reCAPTCHA key is missing in this lab, which limits this module. |
| H-17 | `weak_id` is a single button with no inputs | The value it generates may be predictable | Collect several values and look for a pattern |
| H-18 | `bac` takes a `user_id` | One user may read or change another user's record | Change `user_id` while logged in as a lower-privilege user |
| H-19 | `authbypass` has no form; its data comes from script requests | Its backend endpoints may not check who is asking | Capture its requests in Burp Suite and replay them as another user |
| H-20 | `open_redirect` takes a `redirect` value | The application may forward users to any address | Request a redirect to a page on the attacker VM |
| H-21 | `csp` takes an `include` value, and `javascript` takes a `token` and a `phrase` | Client-side controls may be bypassed | Review the page's policy and scripts, then test inputs against them |
| H-22 | `cryptography` takes a `token` | The token may be built with weak or reversible cryptography | Collect tokens and analyse their structure |
| H-23 | `api` sends `name` through a script | The API may accept more fields, or versions, than the page uses | Capture the API calls and look for undocumented endpoints or fields |
| H-24 | `phpinfo.php` is available to any logged-in user | Full server configuration is exposed to low-privilege users | Note what a logged-in user can see, without publishing the page |

## Limitations

- One security level (medium) was observed. Inputs can differ at low, high and impossible.
- Discovery on the host stopped at the in-scope ports, by design.
- Two modules (`authbypass`, `api`) send requests from JavaScript, so their full set of endpoints needs a proxy capture, which is planned for the testing tasks.

## Authorization statement

I, Farhan Hussain, own the target of this recon and explicitly authorized it under my [rules of engagement](../02-legal-scope-and-isolated-lab/rules-of-engagement.md). All of it took place inside the testing window recorded above, from the attacker VM, against `192.168.122.1:4280` only.

Signed: *Farhan Hussain*, 16 December 2026

## Evidence files

| File | What it shows |
| --- | --- |
| [`command-log.txt`](evidence/command-log.txt) | The sanitized command log: every command, its purpose and its output file |
| [`01-scope-check.txt`](evidence/01-scope-check.txt) | The target is on the VM's own lab network |
| [`02-nmap-scoped.txt`](evidence/02-nmap-scoped.txt) | Port state of 3306 and 4280 |
| [`03-nmap-service-scripts.txt`](evidence/03-nmap-service-scripts.txt) | Service, version and safe default scripts on 4280 |
| [`04-http-headers.txt`](evidence/04-http-headers.txt) | Headers and cookies of the entry pages |
| [`05-http-methods.txt`](evidence/05-http-methods.txt) | OPTIONS and TRACE handling |
| [`06-not-found.txt`](evidence/06-not-found.txt) | What the 404 page discloses |
| [`07-robots.txt`](evidence/07-robots.txt) | `robots.txt` |
| [`08-whatweb.txt`](evidence/08-whatweb.txt) | Technology fingerprint |
| [`09-route-candidates.txt`](evidence/09-route-candidates.txt) | Paths taken from DVWA's public source tree |
| [`10-route-probe.txt`](evidence/10-route-probe.txt) | Status, size and redirect of each path |
| [`11-changelog-version.txt`](evidence/11-changelog-version.txt) | Version marker from the changelog |
| [`12-php-ini.txt`](evidence/12-php-ini.txt) | The publicly served `php.ini` |
| [`13-sqlite-file-type.txt`](evidence/13-sqlite-file-type.txt) | The served `.dist` database is SQLite 3 (first 16 bytes only) |
| [`14-config-template.txt`](evidence/14-config-template.txt) | Settings in the served config template (password redacted) |
| [`15-ffuf-content.txt`](evidence/15-ffuf-content.txt) | Content discovery results |
| [`16-gitattributes.txt`](evidence/16-gitattributes.txt) | The served `.gitattributes` |
| [`17-unauth-forms.txt`](evidence/17-unauth-forms.txt) | Inputs on pages without login |
| [`18-auth-surface.txt`](evidence/18-auth-surface.txt) | Inputs on every page after login |
| [`collect-auth-surface.sh`](evidence/collect-auth-surface.sh), [`forms.py`](evidence/forms.py) | The collector used for the authenticated pages |
