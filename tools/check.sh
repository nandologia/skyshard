#!/usr/bin/env bash
# Parse-check every script in parallel; prints file:line for each problem.
cd "$(dirname "$0")/.."; G="${GODOT:-$HOME/Applications/godot/Godot_v4.8-stable_linux.x86_64}"
find scripts -name '*.gd' | xargs -P 6 -I{} bash -c "timeout 20 '$G' --headless --path . --check-only -s {} 2>&1 | grep -A1 -E 'SCRIPT ERROR' " | grep -vE '^--' | paste - - | grep -vE 'Could not resolve class|Failed to compile depended|depended scripts' | sort -u | head -${1:-20}
