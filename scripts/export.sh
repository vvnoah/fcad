#!/usr/bin/env bash
# export.sh — design -> Godot, in one go.
#
# Usage:  scripts/export.sh            (exports every design in designs/)
#         scripts/export.sh pavilion   (exports just that one)
#
# Steps for each design:
#   1. OpenSCAD renders designs/NAME.scad to an STL (a list of triangles).
#   2. stl2obj.py turns that into godot/models/NAME.obj (metres, Y up).
#   3. Next time Godot opens, it picks up the new OBJ by itself.
#
# OPENSCAD can point to another OpenSCAD program, e.g. an AppImage:
#   OPENSCAD=~/.local/opt/openscad/openscad.AppImage scripts/export.sh

set -euo pipefail                      # stop at the first error
cd "$(dirname "$0")/.."                # run from the project root, wherever we're called from

OPENSCAD="${OPENSCAD:-openscad}"
mkdir -p build godot/models

# No names given? Take every .scad file in designs/.
names=("$@")
if [ ${#names[@]} -eq 0 ]; then
  for f in designs/*.scad; do names+=("$(basename "$f" .scad)"); done
fi

for name in "${names[@]}"; do
  echo "== $name"
  "$OPENSCAD" -o "build/$name.stl" "designs/$name.scad"
  python3 scripts/stl2obj.py "build/$name.stl" "godot/models/$name.obj"
done
