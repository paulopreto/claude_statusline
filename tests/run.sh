#!/usr/bin/env bash
# Smoke tests: statusline.sh must exit 0 and print expected text in every mode.
set -u
DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
fail=0
# fictitious account, so the tests never read the real ~/.claude.json
export SL_CLAUDE_JSON="$DIR/tests/sample_claude.json"
check() { # check NAME PATTERN OUTPUT
  if printf '%s' "$3" | grep -q -- "$2"; then echo "ok   $1"; else echo "FAIL $1 (missing: $2)"; fail=1; fi
}
absent() { # absent NAME PATTERN OUTPUT
  if printf '%s' "$3" | grep -q -- "$2"; then echo "FAIL $1 (unexpected: $2)"; fail=1; else echo "ok   $1"; fi
}
run() { COLUMNS=$1 SL_NOEMOJI=${2:-} bash "$DIR/statusline.sh" < "$DIR/tests/sample.json"; }

out=$(run 120); rc=$?
[ $rc -eq 0 ] && echo "ok   exit 0 (wide)" || { echo "FAIL exit $rc"; fail=1; }
check wide-model "Opus 5.5" "$out"
check wide-context "45%" "$out"
check wide-limits "85%" "$out"
check wide-cost 'US\$ 1.23' "$out"
check wide-columns "Context" "$out"

out=$(run 60); check narrow-stacked "ctx" "$out"
out=$(run 120 1); check noemoji-model "Opus 5.5" "$out"
out=$(echo '{}' | COLUMNS=120 bash "$DIR/statusline.sh"); [ $? -eq 0 ] && echo "ok   empty json" || { echo "FAIL empty json"; fail=1; }
out=$(echo 'not json' | COLUMNS=120 bash "$DIR/statusline.sh"); [ $? -eq 0 ] && echo "ok   garbage input" || { echo "FAIL garbage"; fail=1; }

# account segment: plan and e-mail come from SL_CLAUDE_JSON
out=$(run 120); check wide-account-email "user@example.com" "$out"; check wide-account-plan "(Pro)" "$out"
out=$(run 60); check narrow-account-email "user@example.com" "$out"; check narrow-account-plan "(Pro)" "$out"
out=$(COLUMNS=120 SL_HIDE_EMAIL=1 bash "$DIR/statusline.sh" < "$DIR/tests/sample.json")
absent hide-email-hidden "user@example.com" "$out"; check hide-email-plan "(Pro)" "$out"
out=$(COLUMNS=120 SL_NOACCOUNT=1 bash "$DIR/statusline.sh" < "$DIR/tests/sample.json")
absent noaccount-email "user@example.com" "$out"; absent noaccount-plan "(Pro)" "$out"
out=$(echo '{}' | COLUMNS=120 SL_CLAUDE_JSON=/nonexistent/claude.json bash "$DIR/statusline.sh"); rc=$?
[ $rc -eq 0 ] && echo "ok   missing account file" || { echo "FAIL missing account file (exit $rc)"; fail=1; }
absent missing-account-file-plan "(Pro)" "$out"
bad=$(mktemp); echo 'not json' > "$bad"
out=$(COLUMNS=120 SL_CLAUDE_JSON="$bad" bash "$DIR/statusline.sh" < "$DIR/tests/sample.json"); rc=$?
rm -f "$bad"
[ $rc -eq 0 ] && echo "ok   invalid account file" || { echo "FAIL invalid account file (exit $rc)"; fail=1; }
absent invalid-account-file-plan "(Pro)" "$out"
exit $fail
