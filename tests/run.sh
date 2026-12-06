#!/usr/bin/env bash
# tests/run.sh — check the design -> Godot pipeline without needing OpenSCAD.
#   1. convert a hand-made STL cube with stl2obj.py
#   2. let Godot import it and run the scene for 120 frames with no window
#   3. fail if Godot printed an error or didn't load the model
set -euo pipefail
cd "$(dirname "$0")/.."

python3 scripts/stl2obj.py tests/cube.stl godot/models/testcube.obj

# FreeCAD route, if FreeCAD is installed: the room must export to a non-empty OBJ
if command -v freecadcmd >/dev/null; then scripts/export.sh room; fi
godot --headless --path godot --import >/dev/null 2>&1
out=$(godot --headless --path godot --quit-after 120 2>&1)
echo "$out" | tail -3
if echo "$out" | grep -q "ERROR"; then echo "FAIL: Godot reported an error"; exit 1; fi
echo "$out" | grep -q "loaded model: testcube.obj" || { echo "FAIL: model not loaded"; exit 1; }
echo "PASS"
