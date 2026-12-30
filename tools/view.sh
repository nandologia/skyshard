#!/usr/bin/env bash
# Screenshots of an AI-played match, rendered offscreen. usage: OUT=dir tools/view.sh NAME [driver args...]
cd "$(dirname "$0")/.."; n=$1; shift; mkdir -p "$OUT/$n"; tools/shot.sh "${T:-50}" res://scripts/tests/offscreen.tscn -- --drive=solo --ai=1 --out="$OUT/$n" "$@" | grep -vE 'cleanup|clear|still in use' | sed "s/^/$n: /"
