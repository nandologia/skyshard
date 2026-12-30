#!/usr/bin/env bash
# Build the stand-alone Windows and Linux games into build/windows and build/linux.
# Needs Godot 4.8 export templates in ~/.local/share/godot/export_templates/4.8.stable/
cd "$(dirname "$0")/.."; G="${GODOT:-$HOME/Applications/godot/Godot_v4.8-stable_linux.x86_64}"
T="$HOME/.local/share/godot/export_templates/4.8.stable"
for f in windows_release_x86_64.exe linux_release.x86_64; do [ -e "$T/$f" ] || { echo "Missing template: $T/$f"; exit 1; }; done
mkdir -p build/windows build/linux; r=0
for p in Windows Linux; do timeout 120 "$G" --headless --path . --export-release $p 2>&1 | grep -E 'ERROR|WARNING|error' ; [ "${PIPESTATUS[0]}" = 0 ] || { echo "$p export failed"; r=1; }; done
ls -la build/windows build/linux; exit $r
