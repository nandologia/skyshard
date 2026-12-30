#!/usr/bin/env bash
# Run Godot headless with a time limit; stops at the first script error instead of hanging.
# usage: tools/gd.sh SECONDS [godot args...]
cd "$(dirname "$0")/.."; t=$1; shift; log=$(mktemp)
timeout -k 2 "$t" "${GODOT:-$HOME/Applications/godot/Godot_v4.8-stable_linux.x86_64}" --headless --path . "$@" >"$log" 2>&1 & pid=$!
while kill -0 $pid 2>/dev/null; do
  if grep -q 'SCRIPT ERROR' "$log"; then sleep 0.3; kill $pid 2>/dev/null; break; fi; sleep 0.2
done
wait $pid; rc=$?; grep -vE '^Godot Engine|^$|ObjectDB instances|still in use at exit|core/object/object.cpp:26|core/io/resource.cpp:8' "$log" | head -${LINES_MAX:-60}; grep -q 'SCRIPT ERROR' "$log" && rc=1; rm -f "$log"; exit $rc
