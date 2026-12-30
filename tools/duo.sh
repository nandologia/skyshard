#!/usr/bin/env bash
# Solo, host and partner runs in parallel, headless. usage: tools/duo.sh [seconds]
cd "$(dirname "$0")/.."; s=${1:-10}; d=$(mktemp -d); export LINES_MAX=25
tools/gd.sh $((s+15)) -- --drive=solo --secs=$s --fast=3 >$d/solo 2>&1 & tools/gd.sh $((s+15)) -- --drive=host --secs=$((s+3)) >$d/host 2>&1 & (sleep 1.5; tools/gd.sh $((s+13)) -- --drive=join --secs=$s >$d/join 2>&1) & wait
for f in solo host join; do echo "== $f"; cat $d/$f; done; rm -r "$d"
