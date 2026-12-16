# Reads HTML on stdin and prints its attack surface without any values:
# each form (method, action, input names and types) and each link that carries query parameters.
import sys
from html.parser import HTMLParser
from urllib.parse import urlsplit, parse_qs

class Surface(HTMLParser):
    def __init__(self):
        super().__init__()
        self.forms, self.links, self.form = [], set(), None
    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        if tag == 'form':
            self.form = {'method': (a.get('method') or 'get').upper(), 'action': a.get('action') or '(same page)', 'fields': []}
            self.forms.append(self.form)
        elif tag in ('input', 'select', 'textarea', 'button') and self.form is not None:
            self.form['fields'].append(f"{a.get('name', '(no name)')} ({a.get('type', tag)})")
        elif tag == 'a' and '?' in (a.get('href') or ''):
            u = urlsplit(a['href'])
            if 'view_source' not in u.path and 'view_help' not in u.path:
                self.links.add(f"{u.path or '(same page)'}?{'&'.join(sorted(parse_qs(u.query, keep_blank_values=True)))}")
    def handle_endtag(self, tag):
        if tag == 'form':
            self.form = None

s = Surface()
s.feed(sys.stdin.read())
for f in s.forms:
    print(f"  FORM {f['method']} {f['action']}: " + (', '.join(f['fields']) or 'no fields'))
for l in sorted(s.links):
    print(f"  LINK {l}")
if not s.forms and not s.links:
    print('  (no forms or parameterised links)')
