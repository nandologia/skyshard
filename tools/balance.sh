#!/usr/bin/env bash
# Race balance report: fights in parallel, then AI-vs-AI matches. usage: tools/balance.sh [reps] [match seeds...]
cd "$(dirname "$0")/.."; r=${1:-2}; shift
{ for p in "concord brood" "brood choir" "choir concord"; do echo "50 -s scripts/tests/balance.gd -- $p $r"; done
  for s in "$@"; do for p in "concord brood" "brood concord" "brood choir" "choir brood" "choir concord" "concord choir"; do echo "55 -s scripts/tests/match.gd -- $p $s 25"; done; done
} | xargs -P 6 -L 1 tools/gd.sh
