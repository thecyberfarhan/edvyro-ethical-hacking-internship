# Task 02: Legal scope and isolated lab

> Safe, legal and reproducible conditions for every test in this internship: a signed scope, an isolated lab, and the evidence that it works.

| Item | Detail |
| --- | --- |
| Programme | EdVyro Virtual Internship Programme in Ethical Hacking |
| Task | Legal scope and isolated lab |
| Objective | Establish safe, legal and reproducible conditions for security testing |
| Documented | 16 December 2026 |
| Target | DVWA at `http://192.168.122.1:4280`, on the lab network only |

## Summary

I set up DVWA in Docker on my own machine and test it from a separate virtual machine on a private virtual network, with nothing exposed to the internet. Before any testing, I wrote and signed rules of engagement that define the target, the allowed techniques, the exclusions and when to stop. Everything in this folder was checked from the testing machine, and the evidence is included.

## Deliverables

| Deliverable | Where |
| --- | --- |
| Lab diagram | [`lab-diagram.svg`](lab-diagram.svg) (also as [PNG](lab-diagram.png)), shown below |
| Setup evidence | [Setup evidence](#setup-evidence) below, with raw output and screenshots in [`evidence/`](evidence/) |
| Signed personal rules of engagement | [`rules-of-engagement.md`](rules-of-engagement.md), and as a [PDF](rules-of-engagement.pdf) |

## Passing checklist

| EdVyro checklist item | Where it is met |
| --- | --- |
| Set up a local target such as OWASP Juice Shop or DVWA | DVWA in Docker on the host, verified from the attacker VM: [Setup evidence](#setup-evidence) |
| Isolate the lab from public networks and document the topology | [Lab diagram](#lab-diagram) and [Isolation from public networks](#isolation-from-public-networks) |
| Define the target, allowed techniques, exclusions and stop conditions | [Rules of engagement](rules-of-engagement.md): scope and testing window (section 4), permitted activities (6), prohibited activities (7), stop conditions (9) |
| Put the work and a short explanation in one public link | This folder, with the [Summary](#summary) above |

## Lab diagram

![Lab topology: DVWA in Docker on the physical host, tested from a KVM virtual machine over the libvirt NAT network, all inside a private home network with no inbound access from the internet](lab-diagram.svg)

In text, for anywhere the image does not load:

```text
Internet
   x  no inbound access (home router NAT, no port forwarding)
Home Wi-Fi network (private, household only)
   Physical host, Arch Linux
     Docker
       dvwa   web app, Apache 2.4.69 + PHP 8.5.12, published on :4280   <- in scope
       db     MySQL/MariaDB :3306, reachable only from dvwa, not published
     libvirt default NAT network, 192.168.122.0/24 (host = 192.168.122.1)
       Attacker VM, 192.168.122.122, KVM/QEMU, Arch Linux
         Burp Suite, Nmap, sqlmap, Hydra, curl
         all tests: VM -> 192.168.122.1:4280
```

## Lab design

### The target and the tester are separate machines

DVWA runs in Docker on my physical host. Testing happens from a separate KVM virtual machine, which reaches the host across libvirt's private NAT network. Every request crosses a real network interface, the way it would in an external test, and the tools stay off the machine that runs the target.

### Why the target is not on localhost only

DVWA's official compose file publishes the app on `127.0.0.1:4280`, which only the host itself can reach. In this lab that would cut off the attacker VM, because to the VM, the host's loopback is a different machine. So DVWA is published where the VM can reach it: the host's address on the libvirt network, `192.168.122.1`. That is a deliberate design choice, and the isolation comes from the layers below instead.

### Isolation from public networks

| Layer | What keeps it isolated | Evidence |
| --- | --- | --- |
| Internet to home network | The home router uses NAT and forwards no ports to the host, so nothing on the internet can open a connection into the lab. | Confirmed by me as the network owner on 16 December 2026, and signed as lab isolation condition 4 in the [rules of engagement](rules-of-engagement.md#5-lab-isolation-conditions) |
| Home network | Private Wi-Fi used by my household only. Not a work, school or public network. | Confirmed by me as the network owner, and signed as lab isolation condition 3 in the [rules of engagement](rules-of-engagement.md#5-lab-isolation-conditions) |
| Attacker VM | On libvirt's default NAT network. It can reach the host, but nothing outside that network can open a connection to it. | [`attacker-vm.txt`](evidence/attacker-vm.txt) |
| Database | Not published at all. Only the DVWA container can reach it, over Docker's internal network. Port 3306 is closed from the VM. | [`nmap-db-port-check.txt`](evidence/nmap-db-port-check.txt) |
| Target port | Only port 4280 (the DVWA web app) is in scope, and only from the VM. | [`nmap-service-scan.txt`](evidence/nmap-service-scan.txt) |

Docker publishes ports by writing its own firewall rules, and those can bypass host firewalls such as ufw. That makes the address a port is published on the control that matters, which is why the published address is part of this design.

## Setup evidence

Every check below was run from the attacker VM on 16 December 2026, so it shows the lab the way the tester sees it.

### The tester is a VM on the lab network

```bash
systemd-detect-virt && hostnamectl && ip -4 -br addr && ip route
```

```text
kvm
  Virtualization: kvm
Operating System: Arch Linux
 Hardware Vendor: QEMU
enp1s0           UP             192.168.122.122/24
default via 192.168.122.1 dev enp1s0 proto dhcp src 192.168.122.122 metric 100
```

### DVWA is up and reachable over the lab network

```bash
nmap -sV -p 4280 192.168.122.1
```

```text
PORT     STATE SERVICE VERSION
4280/tcp open  http    Apache httpd 2.4.69 ((Debian))
```

### The database is not exposed

```bash
nmap -Pn -p 3306,4280 192.168.122.1
```

```text
PORT     STATE  SERVICE
3306/tcp closed mysql
4280/tcp open   vrml-multi-use
```

Nmap names port 4280 by its registered service in a plain port scan. The `-sV` scan above identifies it as Apache.

### The application responds as DVWA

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

### DVWA's own setup check

From [`dvwa-setup.png`](evidence/dvwa-setup.png). These are the values later tasks depend on:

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
| DVWA version | Reported as "Unknown" | The image is recorded from the host instead (see below) |

### Evidence files

| File | What it shows |
| --- | --- |
| [`attacker-vm.txt`](evidence/attacker-vm.txt) | The tester is a KVM/QEMU guest on `192.168.122.0/24`, routing through the host |
| [`nmap-service-scan.txt`](evidence/nmap-service-scan.txt) | Port 4280 open, Apache 2.4.69 (Debian) |
| [`nmap-db-port-check.txt`](evidence/nmap-db-port-check.txt) | Port 3306 closed, port 4280 open |
| [`http-headers.txt`](evidence/http-headers.txt) | DVWA's login page headers (session ID redacted) |
| [`dvwa-login.png`](evidence/dvwa-login.png) | DVWA's login page, loaded from the VM |
| [`dvwa-setup.png`](evidence/dvwa-setup.png) | DVWA's setup check: database, PHP and module status |

## Reproducing the lab

1. On the host, run DVWA with its official Docker Compose setup ([github.com/digininja/DVWA](https://github.com/digininja/DVWA)). It starts two containers: `dvwa` (the web app) and `db` (MariaDB).
2. Change the `ports` line of the `dvwa` service so the app is published on the libvirt address rather than `127.0.0.1`:

   ```yaml
   ports:
     - "192.168.122.1:4280:80"
   ```

   The libvirt network has to be up before Docker starts the container, because Docker cannot bind to an address that doesn't exist yet.
3. Create a KVM virtual machine on libvirt's `default` NAT network and install the testing tools in it.
4. From the VM, run the checks under [Setup evidence](#setup-evidence). The results should match.
5. Open `http://192.168.122.1:4280/setup.php` from the VM, select "Create / Reset Database", then log in with DVWA's documented default account.

### Host-side record

The checks above were all made from the network side. The host's own view (the exact DVWA image, both containers running, and the published address of port 4280) is recorded here from:

```bash
docker compose ls
docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
sudo ss -ltnp 'sport = :4280'
```

*To be added.*
