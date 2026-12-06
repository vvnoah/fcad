# freecad_export.py — FreeCAD design -> OBJ for Godot. Called by export.sh:
#   FCAD_IN=designs/room.FCStd FCAD_OUT=godot/models/room.obj \
#     freecadcmd -c "exec(open('scripts/freecad_export.py').read())"
#
# It opens the file, recomputes it (so spreadsheet changes are applied),
# and exports the *end results*: solids that no other object uses.
# In room.FCStd that's "Room" (Walls and DoorHole are used by it, so they're skipped).
#
# The triangles go through the same writer as the OpenSCAD route (stl2obj.py),
# so the mm -> m and Z-up -> Y-up conversion lives in one place.

import os
import sys
import FreeCAD as App

sys.path.insert(0, os.path.abspath("scripts"))
from stl2obj import write_obj

src, out = os.environ["FCAD_IN"], os.environ["FCAD_OUT"]
doc = App.openDocument(os.path.abspath(src))
doc.recompute()

triangles = []
for obj in doc.Objects:
    shape = getattr(obj, "Shape", None)
    if shape is None or shape.isNull() or not shape.Solids:
        continue                      # sketches, spreadsheets, empty things
    if any(hasattr(user, "Shape") for user in obj.InList):
        continue                      # used by another object, so not an end result
    points, tris = shape.tessellate(1.0)   # 1.0 = allowed error in mm: plenty for walls
    triangles += [tuple((p.x, p.y, p.z) for p in (points[a], points[b], points[c])) for a, b, c in tris]
    print(f"exporting {obj.Name}")

if not triangles:
    raise SystemExit(f"{src}: no solids to export")
write_obj(triangles, out)
