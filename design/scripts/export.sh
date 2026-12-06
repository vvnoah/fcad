#!/usr/bin/env bash
# export.sh — designs -> Godot, in one go.
#
# Usage:  scripts/export.sh            (exports every design in designs/)
#         scripts/export.sh room       (exports just that one)
#
# Two kinds of design, same result (godot/models/NAME.obj, in metres, Y up):
#   NAME.FCStd  FreeCAD: drawn floor plans and parametric sketches
#               -> freecad_export.py recomputes it and writes the OBJ
#   NAME.scad   OpenSCAD: designs written as code
#               -> OpenSCAD makes an STL, stl2obj.py turns it into the OBJ
# Next time Godot opens (or the web build is made), it picks up the new OBJ.
#
# OPENSCAD / FREECADCMD can point to other programs, e.g.
#   OPENSCAD=~/.local/opt/openscad/openscad.AppImage scripts/export.sh

set -euo pipefail                      # stop at the first error
cd "$(dirname "$0")/.."                # run from the project root, wherever we're called from

OPENSCAD="${OPENSCAD:-openscad}"
FREECADCMD="${FREECADCMD:-freecadcmd}"
mkdir -p build godot/models

# No names given? Take every design in designs/ (FreeCAD backup files *.FCBak are skipped).
names=("$@")
if [ ${#names[@]} -eq 0 ]; then
  for f in designs/*.FCStd designs/*.scad; do
    if [ -e "$f" ]; then names+=("$(basename "${f%.*}")"); fi
  done
fi

for name in "${names[@]}"; do
  echo "== $name"
  rm -f "godot/models/$name.obj"        # so a failed export can't leave an old model behind
  if [ -e "designs/$name.FCStd" ]; then
    FCAD_IN="designs/$name.FCStd" FCAD_OUT="godot/models/$name.obj" \
      "$FREECADCMD" -c "exec(open('scripts/freecad_export.py').read())" 2>&1 | grep -v '^FreeCAD\|^(C)\|LGPL'
  elif [ -e "designs/$name.scad" ]; then
    "$OPENSCAD" -o "build/$name.stl" "designs/$name.scad" 2>/dev/null
    python3 scripts/stl2obj.py "build/$name.stl" "godot/models/$name.obj"
  else
    echo "no designs/$name.FCStd or designs/$name.scad"; exit 1
  fi
  # freecadcmd keeps going after a Python error, so check the result really appeared
  [ -s "godot/models/$name.obj" ] || { echo "export of $name failed"; exit 1; }
done
