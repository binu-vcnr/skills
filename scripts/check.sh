#!/usr/bin/env bash
# House rules for this repo: every skill has a name and description, and no em dash or en dash appears anywhere.
set -euo pipefail
cd "$(dirname "$0")/.."
fail=0
# The UTF-8 bytes of U+2014 and U+2013, matched as bytes so it works with any grep.
if LC_ALL=C grep -rn --include='*.md' --include='*.sh' --include='*.ps1' --include='*.yml' -e $'\xe2\x80\x94' -e $'\xe2\x80\x93' .; then
  echo "Use a hyphen, comma, colon or brackets instead of the em dash or en dash above."; fail=1
fi
for f in skills/*/SKILL.md; do
  head -5 "$f" | grep -q '^name: ' || { echo "$f: missing name in the frontmatter"; fail=1; }
  head -5 "$f" | grep -q '^description: ' || { echo "$f: missing description in the frontmatter"; fail=1; }
done
[ $fail -eq 0 ] && echo "All checks passed."
exit $fail
