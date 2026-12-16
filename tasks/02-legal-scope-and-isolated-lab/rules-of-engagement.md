# Personal Rules of Engagement

**Programme:** EdVyro Virtual Internship Programme in Ethical Hacking\
**Tester and system owner:** Farhan Hussain\
**Effective:** 16 December 2026 to 13 February 2027\
**Testing window:** see section 4

PDF copy: [rules-of-engagement.pdf](rules-of-engagement.pdf)

## 1. Purpose

This document sets the legal and technical limits for every security test I carry out during the EdVyro internship. Any test that does not fit inside these limits does not happen.

## 2. Legal basis

Accessing a computer system without the owner's permission is a criminal offence in most countries. In Pakistan, where I live and work, unauthorized access to an information system is an offence under the Prevention of Electronic Crimes Act 2016 (PECA). My permission to test comes from ownership: I own and control every system listed in section 4, and I give that permission here in writing.

## 3. Authorization

I, Farhan Hussain, am the owner and sole operator of the systems listed under "In scope". I authorize security testing against them, within the rules in this document, for the duration of the EdVyro internship.

The target, Damn Vulnerable Web Application (DVWA), is open-source software (GPL-3.0) built to be attacked for training. I deployed and run this copy myself. It holds no real data.

## 4. Scope

### In scope

| Target | Address | Permitted |
| --- | --- | --- |
| DVWA web application | `http://192.168.122.1:4280`, reached from my attacker VM | Testing of every DVWA module at every security level |
| DVWA's database | Only through the web application | Access gained through application vulnerabilities, such as SQL injection |

### Testing window

Testing happens only inside the internship period, 16 December 2026 to 13 February 2027. Each task's write-up records the date and time its tests were run. Nothing is tested outside that period, or outside a session recorded in a write-up.

### Out of scope

- Any other port or service on the lab host `192.168.122.1`, and the Docker daemon.
- The host operating system, including escaping the DVWA container onto it.
- My attacker VM and anything else on the lab network.
- My home network, the router and every other device connected to it.
- Any public IP address, domain or third-party service, including the DVWA project's sites and EdVyro's platforms.
- Other EdVyro participants: their systems, labs, accounts and submissions.
- Denial-of-service testing against any system, including the lab.

## 5. Lab isolation conditions

I keep the lab in this state for as long as testing continues:

1. DVWA runs only on my physical host, inside Docker. Its database container is not published to the network.
2. Testing is done only from my attacker VM, which reaches the host over libvirt's private NAT network (`192.168.122.0/24`).
3. The lab sits on my private home network, used by my household only. It is not connected to a work, school or public network.
4. No port on my home router forwards traffic to the lab host, and none will be added. DVWA is never exposed to the internet.
5. If any of these conditions changes, testing stops until the lab is back in this state.

## 6. Permitted activities

- Manual testing through Burp Suite.
- Automated tools such as Nmap, sqlmap and Hydra, pointed only at the in-scope target.
- Wordlist and brute-force attacks against DVWA's own login and brute-force module, kept small enough not to degrade the host.
- Any payload that makes DVWA connect out (remote file inclusion, out-of-band callbacks, reverse shells) points at a listener on my attacker VM, never at a public host.

## 7. Prohibited activities

- Testing anything listed as out of scope.
- Exposing DVWA, or any other part of the lab, to the internet.
- Scanning public IP ranges, or any internet-wide survey or mass scan.
- Publishing secrets: passwords, password hashes, session tokens, API keys or private keys. Where a finding depends on one, the report shows only enough of it to prove the point.
- Using real credentials, real personal data or third-party data anywhere in the lab.
- Reusing techniques learned here against any system without that system owner's written permission.

## 8. Data and evidence handling

- The only data in the lab is DVWA's sample data.
- Session IDs, cookies and any other value that could be replayed are redacted before evidence is published.
- Evidence is kept with the task it belongs to in my internship repository.

## 9. Stop conditions

I stop testing immediately if:

- a test reaches, or might have reached, anything out of scope;
- the host or lab network behaves in a way I cannot explain;
- any lab isolation condition in section 5 is no longer true.

Before testing again, I record what happened in that task's write-up and correct the cause.

## 10. Reset and end of testing

The DVWA database can be reset from its setup page, and the containers can be recreated, so destructive tests never leave the lab broken. When the internship ends, the authorization in this document ends with it.

## Signature

I have read these rules and will follow them for the whole internship.

**Name:** Farhan Hussain\
**Role:** Tester and system owner\
**Signature:** *Farhan Hussain*\
**Date:** 16 December 2026
