#!/usr/bin/env bash
# Compare trial numbers side by side. usage: tools/tune.sh "vanguard.dmg=6,ripper.hp=50" "..."   (prints each pairing's scores)
cd "$(dirname "$0")/.."
for t in "$@"; do for p in "concord brood" "brood choir" "choir concord"; do printf '%s\0' "$t|$p"; done; done |
xargs -0 -P 6 -I{} bash -c 'x="{}"; r=$(TUNE="${x%%|*}" tools/gd.sh 50 -s scripts/tests/balance.gd -- ${x##*|} ${REPS:-1} | sed -E "s/(A-att|B-att|meet) //g"); echo "[${x%%|*}] $r"' | sort
