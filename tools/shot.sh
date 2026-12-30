#!/usr/bin/env bash
# Run Godot with a real (tiny, unfocused) window so it can render. usage: tools/shot.sh SECONDS [args...]
cd "$(dirname "$0")/.."; t=$1; shift
timeout -k 2 "$t" "${GODOT:-$HOME/Applications/godot/Godot_v4.8-stable_linux.x86_64}" --path . --windowed --resolution 64x64 --position 0,1000 --audio-driver Dummy "$@" 2>&1 | grep -E 'ERROR|error|at:|^\[|FPS|RESULT|warn' | head -${LINES_MAX:-30}
