#!/usr/bin/env bash
# Smoke tests: statusline.sh must exit 0 and print expected text in every mode.
set -u
DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
fail=0
check() { # check NAME PATTERN OUTPUT
  if printf '%s' "$3" | grep -q -- "$2"; then echo "ok   $1"; else echo "FAIL $1 (missing: $2)"; fail=1; fi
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
exit $fail
