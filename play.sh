#!/usr/bin/env bash
# Start Skyshard on Linux.
cd "$(dirname "$0")"; G="${GODOT:-$HOME/Applications/godot/Godot_v4.8-stable_linux.x86_64}"
[ -x "$G" ] || { echo "Set GODOT to your Godot 4.8 program, e.g. GODOT=~/Godot_v4.8-stable_linux.x86_64 ./play.sh"; exit 1; }
[ -d .godot/imported ] || "$G" --headless --path . --import      # first run only
exec "$G" --path . "$@"
