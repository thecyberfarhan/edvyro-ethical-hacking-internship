# Task 02: Legal scope and isolated lab

> The written permission, limits and rules for every test in this internship, and the isolated lab the testing happens in.

| | |
| --- | --- |
| Programme | EdVyro Virtual Internship Programme in Ethical Hacking |
| Task | Legal scope and isolated lab |
| Documented | 16 December 2026 |
| Target | DVWA at `http://192.168.122.1:4280` (lab network only) |
| Evidence | [`evidence/`](evidence/) |

## Contents

1. [Legal scope](#1-legal-scope): authorization, what is in and out of scope, rules of engagement, data handling
2. [Isolated lab](#2-isolated-lab): architecture, components, how each part was verified, isolation notes
3. [Evidence](#3-evidence)

## 1. Legal scope

### Why scope comes before testing

Testing a system without the owner's permission is a crime in most countries. In Pakistan, where I am based, unauthorized access to an information system is an offence under the Prevention of Electronic Crimes Act 2016 (PECA). A tester's protection is written permission with clear limits, so every test in this internship sits inside the scope below.

### Authorization

I own and operate every system in scope: the physical Linux host, the Docker containers on it, and the virtual machine I test from. DVWA is open-source software (GPL-3.0), written by its authors to be attacked for training, and I deployed this copy myself.

> I, Farhan Hussain, own and control the systems listed under "In scope" and authorize security testing against them, within the rules below, from 16 December 2026 until the end of the EdVyro internship on 13 February 2027.

### In scope

| Target | Address | What may be tested |
| --- | --- | --- |
| DVWA web application | `http://192.168.122.1:4280` | Every DVWA module, at every security level (low, medium, high, impossible) |
| DVWA's database | Only through the web application | Reached through vulnerabilities in the app (for example SQL injection). The database container itself is not attacked directly, and its port is not published (see [the port check](#verification)). |

### Out of scope

- Any other port or service on the host `192.168.122.1`, and the Docker daemon.
- The host operating system, and breaking out of the DVWA container onto it.
- The attacking VM itself, and anything else on the lab network.
- My home network, the router and every other device on it.
- Any public IP address, domain or third-party service, including the DVWA project's own sites and EdVyro's platforms.
- Denial of service against anything, including the lab host.

### Rules of engagement

- **Where tests come from.** Only from the attacking VM, over the lab network to `192.168.122.1:4280`.
- **What is allowed.** Manual testing through Burp Suite, and automated tools such as Nmap, sqlmap and Hydra, pointed at the in-scope target only.
- **Wordlist and brute-force attacks.** Allowed against DVWA's own login and brute-force module. They stay small enough not to degrade the host.
- **Payloads that call out.** Anything that makes DVWA connect somewhere else (remote file inclusion, out-of-band callbacks, reverse shells) points at a listener on the attacking VM, never at a public host.
- **If something goes outside scope by accident**, testing stops, the event is noted in that task's write-up, and the setup is corrected before continuing.
- **Resetting the target.** The DVWA database can be reset from `setup.php`, and the containers can be recreated, so destructive tests never leave the lab in a broken state.

### Data handling

- The only data in the lab is DVWA's own sample data. No real personal data is used.
- Session IDs, cookies and any other value that could be replayed are redacted in evidence before it is committed. Example: `PHPSESSID=<redacted>` in [`http-headers.txt`](evidence/http-headers.txt).
- Evidence lives in this repository, next to the task it belongs to.

## 2. Isolated lab

### Architecture

The target and the tools are on different machines. DVWA runs in Docker on the physical host, and the testing happens from a KVM virtual machine. The two meet on libvirt's default virtual network, so every test crosses a network the way a real external test would. Nothing in the lab is published to the internet.

```mermaid
flowchart LR
    subgraph HOST["Physical host: Arch Linux, Docker"]
        direction TB
        WEB["dvwa container<br/>Apache 2.4.69 + PHP 8.5.12<br/>published on :4280"]
        DB[("db container<br/>MySQL/MariaDB :3306<br/>not published")]
        WEB -- "Docker network" --> DB
    end
    subgraph VM["Attacking VM: Arch Linux on KVM/QEMU"]
        TOOLS["Burp Suite, Nmap, sqlmap,<br/>Hydra, curl"]
    end
    TOOLS -- "libvirt NAT network 192.168.122.0/24<br/>VM .122 to host .1, port 4280" --> WEB
```

The same thing in text, for anywhere the diagram does not render:

```text
Attacking VM 192.168.122.122 (KVM/QEMU, Arch Linux)
   |
   |  libvirt default NAT network, 192.168.122.0/24
   v
Host 192.168.122.1 (Arch Linux, Docker)
   :4280 -> dvwa container (Apache 2.4.69, PHP 8.5.12)
              |  Docker internal network
              v
            db container (MySQL/MariaDB :3306, not published to the host)
```

### Components

| Component | Details | How it was verified |
| --- | --- | --- |
| Attacking VM | Arch Linux, kernel 7.3.7, KVM/QEMU (Q35 machine), `192.168.122.122/24`, default route via `192.168.122.1` | `systemd-detect-virt`, `hostnamectl`, `ip`: [`attacker-vm.txt`](evidence/attacker-vm.txt) |
| Lab network | libvirt's default NAT network, `192.168.122.0/24`. The host is `.1` on this network. | VM addressing and route in [`attacker-vm.txt`](evidence/attacker-vm.txt) |
| DVWA web container | Apache/2.4.69 (Debian), PHP 8.5.12, served on port 4280 | Nmap service scan: [`nmap-service-scan.txt`](evidence/nmap-service-scan.txt). Response headers: [`http-headers.txt`](evidence/http-headers.txt) |
| DVWA database container | MySQL/MariaDB, database `dvwa`, reached by the web container at host name `db`, port 3306 | DVWA's setup check: [`dvwa-setup.png`](evidence/dvwa-setup.png). Port 3306 closed from the VM: [`nmap-db-port-check.txt`](evidence/nmap-db-port-check.txt) |
| Tools on the VM | Nmap 7.993, sqlmap 1.10.11, Hydra 9.7, curl 8.23.0, Burp Suite | Version output on the VM |

### Verification

Every check below was run from the attacking VM on 16 December 2026, so it shows the lab the way the tester sees it.

**DVWA is up and reachable over the lab network.**

```bash
nmap -sV -p 4280 192.168.122.1
```

```text
PORT     STATE SERVICE VERSION
4280/tcp open  http    Apache httpd 2.4.69 ((Debian))
```

**The database is not exposed.** Only the web port is published. MariaDB is reachable from the DVWA container, not from the network:

```bash
nmap -Pn -p 3306,4280 192.168.122.1
```

```text
PORT     STATE  SERVICE
3306/tcp closed mysql
4280/tcp open   vrml-multi-use
```

(Nmap names port 4280 by its registered service in a plain port scan. The `-sV` scan above identifies it as Apache.)

**The application responds as DVWA, and sends its security level as a cookie:**

```bash
curl -sI http://192.168.122.1:4280/login.php
```

```text
HTTP/1.1 200 OK
Server: Apache/2.4.69 (Debian)
X-Powered-By: PHP/8.5.12
Set-Cookie: security=medium; path=/
Set-Cookie: PHPSESSID=<redacted>; ...; path=/; domain=192.168.122.1
```

**DVWA's own setup check.** See the screenshot [`dvwa-setup.png`](evidence/dvwa-setup.png). The values that matter for later tasks:

| Setting | Value | What it means for testing |
| --- | --- | --- |
| Backend database | MySQL/MariaDB, host `db`, port 3306 | The SQL injection modules have a live database behind them |
| `allow_url_include` / `allow_url_fopen` | Enabled | The File Inclusion module works, including remote inclusion |
| `display_errors` | Enabled | Errors show in responses, which the error-based modules rely on |
| `mod_rewrite` | Enabled | Needed for DVWA's API module |
| API vendor files | Installed | The API module is available |
| Writable `hackable/uploads/` | Yes | The File Upload module can store files |
| reCAPTCHA key | Missing | The Insecure CAPTCHA module will not fully work until a key is added |
| Default security level | `medium` (from the cookie) | Each finding will state the level it was tested at |
| DVWA version | Reported as "Unknown" | The image tag from the host will pin the version instead (see below) |

### Isolation notes

**The DVWA port is not bound to loopback only.** DVWA answers on `192.168.122.1`, the host's address on the libvirt network. That is deliberate: it is what lets the VM reach the target. It also means Docker published port 4280 on at least the libvirt bridge, not just `127.0.0.1`.

**Still to confirm from the host: whether 4280 is published on every interface.** If Docker publishes it on `0.0.0.0`, DVWA is also reachable from the home LAN, which would break the isolation this task is about. On Linux, Docker writes its own firewall rules for published ports, and those rules can bypass host firewalls such as ufw. So the reliable control is the address the port is published on, not a firewall rule. If the check shows `0.0.0.0`, the fix is to publish it on the lab bridge only:

```yaml
# in DVWA's compose file, under the dvwa service
ports:
  - "192.168.122.1:4280:80"
```

The libvirt network has to be up before Docker starts the container, because Docker cannot bind to an address that doesn't exist yet.

### Host-side details still to add

The lab was checked from the network side. These host-side details come from the host itself and get added here when captured:

```bash
docker compose ls
docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
sudo ss -ltnp 'sport = :4280'
```

They pin down the exact DVWA image, show both containers running, and settle the binding question above.

## 3. Evidence

All evidence was captured from the attacking VM on 16 December 2026.

| File | What it shows |
| --- | --- |
| [`attacker-vm.txt`](evidence/attacker-vm.txt) | The VM is a KVM/QEMU guest on `192.168.122.0/24`, routing through the host |
| [`nmap-service-scan.txt`](evidence/nmap-service-scan.txt) | Port 4280 open, Apache 2.4.69 (Debian) |
| [`nmap-db-port-check.txt`](evidence/nmap-db-port-check.txt) | Port 3306 closed, port 4280 open |
| [`http-headers.txt`](evidence/http-headers.txt) | DVWA's login page headers: Apache, PHP 8.5.12, `security=medium` cookie (session ID redacted) |
| [`dvwa-login.png`](evidence/dvwa-login.png) | DVWA's login page, loaded from the VM |
| [`dvwa-setup.png`](evidence/dvwa-setup.png) | DVWA's setup check: database, PHP and module status |
