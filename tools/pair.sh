#!/usr/bin/env bash
# One pairing, both sides of the map. usage: [TUNE=..] [P=4] tools/pair.sh brood choir SEED...
cd "$(dirname "$0")/.."; a=$1; b=$2; shift 2
for s in "$@"; do echo "55 -s scripts/tests/match.gd -- $a $b $s ${MIN:-9}"; echo "55 -s scripts/tests/match.gd -- $b $a $s ${MIN:-9}"; done | xargs -P ${P:-4} -L 1 tools/gd.sh | grep RESULT | python3 tools/lead.py
