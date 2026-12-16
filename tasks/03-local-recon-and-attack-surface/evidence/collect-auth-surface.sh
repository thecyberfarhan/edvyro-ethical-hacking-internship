#!/usr/bin/env bash
# Collect the authenticated attack surface of the lab DVWA: for every module page, the forms,
# input names and parameterised links. Only names are recorded, never values.
# The DVWA login is typed in at the prompt and never stored. The cookie jar is a temp file,
# removed on exit. Refuses to run against anything but the in-scope lab target.
set -euo pipefail
U="http://192.168.122.1:4280"
HERE="$(cd "$(dirname "$0")" && pwd)"
OUT="$HERE/18-auth-surface.txt"
JAR="$(mktemp)"; trap 'rm -f "$JAR" "$JAR.page"' EXIT

read -rp 'DVWA username: ' DV_USER
read -rsp 'DVWA password: ' DV_PASS; echo

token() { curl -s -b "$JAR" -c "$JAR" "$1" | python3 -c "import re,sys; m=re.search(r\"name='user_token' value='([0-9a-f]+)'\", sys.stdin.read()); print(m.group(1) if m else '')"; }
TOK="$(token "$U/login.php")"
curl -s -b "$JAR" -c "$JAR" -o /dev/null --data-urlencode "username=$DV_USER" --data-urlencode "password=$DV_PASS" --data "Login=Login&user_token=$TOK" "$U/login.php"
unset DV_PASS
if [ "$(curl -s -o /dev/null -w '%{http_code}' -b "$JAR" "$U/index.php")" != 200 ]; then echo "Login failed, nothing collected."; exit 1; fi
LEVEL="$(grep -E '\ssecurity\s' "$JAR" | awk '{print $7}')"

PAGES="index.php security.php vulnerabilities/brute/ vulnerabilities/exec/ vulnerabilities/csrf/ vulnerabilities/fi/
vulnerabilities/upload/ vulnerabilities/captcha/ vulnerabilities/sqli/ vulnerabilities/sqli_blind/ vulnerabilities/weak_id/
vulnerabilities/xss_d/ vulnerabilities/xss_r/ vulnerabilities/xss_s/ vulnerabilities/csp/ vulnerabilities/javascript/
vulnerabilities/authbypass/ vulnerabilities/open_redirect/ vulnerabilities/bac/ vulnerabilities/cryptography/ vulnerabilities/api/"
{
  echo "# Authenticated attack surface, collected $(date '+%Y-%m-%d %H:%M:%S %z') from the attacker VM"
  echo "# Logged in as a DVWA user (credentials typed at a prompt, not stored). DVWA security level: ${LEVEL:-unknown}"
  echo "# Only form methods, actions, input names and parameter names are recorded; no values."
  for p in $PAGES; do
    code="$(curl -s -o "$JAR.page" -w '%{http_code}' -b "$JAR" "$U/$p")"
    title="$(python3 -c "import re,sys; t=re.search(r'<title>(.*?)</title>', open(sys.argv[1]).read(), re.S); print(t.group(1).split('::')[0].strip() if t else '')" "$JAR.page")"
    echo; echo "== /$p  [HTTP $code]  $title"
    python3 "$HERE/forms.py" < "$JAR.page"
  done
  rm -f "$JAR.page"
  echo; echo "== /phpinfo.php  [HTTP $(curl -s -o /dev/null -w '%{http_code}' -b "$JAR" "$U/phpinfo.php")]  (reachable after login; content not recorded)"
} > "$OUT"
curl -s -o /dev/null -b "$JAR" "$U/logout.php"
echo "Done: $OUT"
