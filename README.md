# EdVyro Ethical Hacking Internship

> Five guided ethical hacking tasks, worked in my own isolated lab and documented with real evidence.

## At a glance

| Key | Value |
| --- | --- |
| Kind | Field note |
| Status | Active |
| Programme | EdVyro Virtual Internship Programme in Ethical Hacking |
| Period | 15 December 2026 to 13 February 2027 |
| Target | DVWA, self-hosted in Docker |
| Scope | Authorized testing only |
| Skill area | Web and API testing |
| License | CC-BY-4.0 |

## Why

EdVyro's programme is five guided tasks, and each one is submitted as a public project link that a reviewer opens to check the work. This repository holds every practical task: one folder per task, each with its own write-up and the evidence behind it, and that folder's link is what gets submitted.

## What this shows

- **Lab design with a real attacker and target split.** The attacking tools run in a separate virtual machine and reach DVWA across a virtual network, the way an external tester would. See [Task 02](tasks/02-legal-scope-and-isolated-lab/).
- **Testing under written rules.** A signed rules-of-engagement document sets the legal basis, the scope and the stop conditions before any test runs: [`rules-of-engagement.md`](tasks/02-legal-scope-and-isolated-lab/rules-of-engagement.md).
- **Verification from the attacker's side.** The lab was confirmed working with a service scan, HTTP headers and DVWA's own setup check, all captured from the attacking VM. The raw output is in [`tasks/02-legal-scope-and-isolated-lab/evidence`](tasks/02-legal-scope-and-isolated-lab/evidence/).

## Scope

All testing in this repository targets one system: the DVWA instance in my own lab, reached at `http://192.168.122.1:4280` from the attacking VM. No other host, network or third-party service is in scope.

## Method

- Every task starts from EdVyro's instructions and pass checklist. Each checklist item maps to something in the task folder.
- Findings are only written up after they have been reproduced. Each one comes with the request, the response and the DVWA security level it was found at.
- Session cookies, tokens and anything else that could be replayed are redacted before they are committed.

## What's inside

| Task | Folder | Status |
| --- | --- | --- |
| 01: Share the offer letter on LinkedIn | [`tasks/01-share-offer-letter-on-linkedin`](tasks/01-share-offer-letter-on-linkedin/) | Done and submitted |
| 02: Legal scope and isolated lab | [`tasks/02-legal-scope-and-isolated-lab`](tasks/02-legal-scope-and-isolated-lab/) | Done: lab diagram, setup evidence, signed rules of engagement |
| 03: Local recon and attack surface map | [`tasks/03-local-recon-and-attack-surface`](tasks/03-local-recon-and-attack-surface/) | Done: sanitized command log, service inventory, attack surface diagram, 24 hypotheses |
| 04: Web testing lab | [`tasks/04-web-testing-lab`](tasks/04-web-testing-lab/) | Done: 10 findings with evidence, root cause, impact and fixes |
| 05: Penetration test report and retest | [`tasks/05-pentest-report-and-retest`](tasks/05-pentest-report-and-retest/) | Done: full report (MD + PDF) with retest appendix; 6 of 10 findings verified resolved |

Findings use one shared format: [`docs/finding-report-template.md`](docs/finding-report-template.md).

## Findings

Task 04 confirmed ten findings against the lab DVWA with sanitized evidence, and Task 05 reports them and verifies closure: the six code-level findings are resolved on retest, the other four have proposed remediations. Task 02 records how the lab is built and isolated; Task 03 maps the attack surface.

## About the certificate

Joining, the tasks and the reviews were free. The certificate was not: partway through, I found out it costs ₹199 for interns outside India. EdVyro's terms list it as an optional extra. I finished all five tasks and chose not to pay, so there is no certificate here. The work and its evidence are in the task folders.

## Limitations

- DVWA is a deliberately vulnerable training application. Results show testing method and reporting, not the security of any real product.
- The lab runs on one machine. Anything that depends on a real network (latency, filtering, segmentation between sites) is outside what it can show.

## Responsible use

Everything here was done against an intentionally vulnerable application that I host and control. Only test systems you own or have written permission to test.

## License

Written work in this repository is licensed under [CC BY 4.0](LICENSE). DVWA itself is GPL-3.0 and belongs to its authors: [github.com/digininja/DVWA](https://github.com/digininja/DVWA).
