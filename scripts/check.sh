#!/usr/bin/env bash
# Checks that the current customization prompt and agent template agree.
# Current pair = highest version of "Claude customization prompt vX.Y.md" in the repo root.
set -uo pipefail
cd "$(dirname "$0")/.."

p=$(ls "Claude customization prompt v"*.md 2>/dev/null | sort -V | tail -1)
[ -n "$p" ] || { echo "FAIL no customization prompt found"; exit 1; }
v=$(sed -E 's/.* v([0-9.]+)\.md$/\1/' <<<"$p")
f="Claude engineer agent template v$v.md"
echo "checking v$v: '$p' + '$f'"
[ -f "$f" ] || { echo "FAIL missing '$f'"; exit 1; }

fail=0
chk() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fail=1; fi; }

# 1. Version strings in the prompt match the filename.
chk "prompt title is v$v" 'head -1 "$p" | grep -qF "(v$v)"'
chk "template check names v$v" 'grep -qF "must be the v$v template" "$p"'
chk "confirmation line is v$v" 'grep -qF "Prompt v$v, template v$v confirmed." "$p"'

# 2. Every backticked item in the prompt's "check the template" paragraph is in the template.
gate=$(grep -m1 '^\*\*Before anything else, check the template' "$p" | sed 's/ If it starts with.*//')
while IFS= read -r item; do
  chk "template has: $item" 'grep -qF -- "$item" "$f"'
done < <(grep -oE '`[^`]+`' <<<"$gate" | tr -d '`')

# 3. Step 13 self-check lines that test only "$f" pass against the raw template.
#    Skipped: checks on other files, and checks that a filled-in AGENTS.md must pass
#    but the template fails by design (placeholders, comments, <lockfile>).
skip='\.claude/|\.gitattributes|"\$c"|no unfilled|no instruction comments'
while IFS= read -r line; do
  eval "$line"
done < <(sed -n '/^### Step 13/,/^```$/p' "$p" | grep '^chk "' | grep -vE "$skip")

# 4. Template length sits inside the prompt's target range.
range=$(grep -oE 'roughly [0-9]+ to [0-9]+ lines' "$p" | head -1)
lo=$(awk '{print $2}' <<<"$range"); hi=$(awk '{print $4}' <<<"$range")
n=$(wc -l <"$f")
chk "template length $n within prompt target $lo-$hi" '[ -n "$lo" ] && [ "$n" -ge "$lo" ] && [ "$n" -le "$hi" ]'

exit $fail
