#!/usr/bin/env bash
# Rebuild all 3D models, one Blender process per race. usage: tools/models.sh [concord brood choir props]
cd "$(dirname "$0")/.."; [ $# = 0 ] && set -- concord brood choir props
printf '%s\n' "$@" | xargs -P 4 -I{} bash -c 'blender -b --factory-startup --python "$PWD/tools/blender/make.py" -- {} 2>&1 | grep -E "MODEL|FAILED|Error|File .*(kit|{})\.py"'
