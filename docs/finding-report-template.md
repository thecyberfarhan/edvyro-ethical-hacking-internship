# Finding report template

Every finding in this internship is written up with these fields, in this order. They follow EdVyro's reporting requirements. An empty field means the work isn't finished, not that the field doesn't apply.

```markdown
## F-NN: <finding title>

| Field | Value |
| --- | --- |
| Affected component | <module, URL and parameter, e.g. /vulnerabilities/sqli/ `id`> |
| DVWA security level | <low / medium / high / impossible> |
| Severity | <rating, with the CVSS 3.1 vector where one applies> |
| Tested | <date and time window of the test session> |

### Scope
<the in-scope target this was found on, and confirmation that it is inside the isolated lab>

### Methodology
<how it was found: manual testing, which tool, which request>

### Evidence
<the request and response, a trimmed tool output, or a screenshot. Secrets are redacted or truncated.>

### Impact
<what an attacker gains, in plain terms>

### Steps to reproduce
1. <numbered steps, from a fresh DVWA database>

### Remediation
<the fix, and how DVWA's "impossible" level handles it where that applies>

### Retest result
<retested after the fix (or at a higher security level): what was tried, and whether it still works>

### Authorization statement
I, Farhan Hussain, own the target of this test and explicitly authorized it under my
[rules of engagement](../tasks/02-legal-scope-and-isolated-lab/rules-of-engagement.md).
Signed: *Farhan Hussain*, <date>
```

Secrets rule: passwords, password hashes, session tokens and keys are never published in full. A report shows only as much as proves the finding, for example the first few characters of a hash.
