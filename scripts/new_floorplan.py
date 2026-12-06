# new_floorplan.py — makes a starting floor plan in FreeCAD: designs/room.FCStd
#
# Run once (it won't overwrite an existing file):
#   freecadcmd -c "exec(open('scripts/new_floorplan.py').read())"
#
# After that you *draw*: open designs/room.FCStd in FreeCAD and
#   - click "Params" and change sizes in the Property panel (length, width, wall, height, door), or
#   - double-click "FloorPlan" to edit the sketch in Sketcher.
# Everything is parametric: walls and door follow Params and the sketch.
#
# What's inside:
#   Params    a VarSet: named lengths with units (8 m, 20 cm, ...)
#   FloorPlan sketch: an outer and an inner rectangle; the space between is the wall
#   Walls     the sketch pushed up to "height" (FreeCAD fills the ring between the rectangles)
#   DoorHole  a box the size of the door
#   Room      Walls minus DoorHole  <- this is what gets exported to Godot

import os
import FreeCAD as App
import Part
import Sketcher

OUT = os.path.abspath("designs/room.FCStd")
if os.path.exists(OUT):
    raise SystemExit(f"{OUT} already exists; open it in FreeCAD instead.")

doc = App.newDocument("room")

# --- Params: the numbers you'll want to change ---------------------------------
# A VarSet: named values with units. Click "Params" in FreeCAD and edit them in the
# Property panel; you can type 8 m, 800 cm or 8000 mm, FreeCAD converts.
params = doc.addObject("App::VarSet", "Params")
values = [  # name,    value,     what it is
    ("length", "8 m",     "Outside length of the room (left to right)"),
    ("width",  "6 m",     "Outside width of the room (front to back)"),
    ("wall",   "20 cm",   "Wall thickness"),
    ("height", "2.7 m",   "Wall height"),
    ("door_w", "90 cm",   "Door width"),
    ("door_h", "2.1 m",   "Door height"),
    ("x",      "7 m",     "How far right of the pavilion the room sits"),
]
for name, value, tip in values:
    params.addProperty("App::PropertyLength", name, "Room", tip)   # "Room" = group in the panel
    setattr(params, name, value)
doc.recompute()

# --- FloorPlan: two rectangles in a sketch -------------------------------------
sk = doc.addObject("Sketcher::SketchObject", "FloorPlan")


def rectangle(w, h):
    """Add 4 joined lines, kept straight by constraints. Returns the first line's number."""
    first = sk.GeometryCount
    c = [App.Vector(0, 0, 0), App.Vector(w, 0, 0), App.Vector(w, h, 0), App.Vector(0, h, 0)]
    for i in range(4):
        sk.addGeometry(Part.LineSegment(c[i], c[(i + 1) % 4]))
    for i in range(4):   # end of each line touches the start of the next (1 = start, 2 = end)
        sk.addConstraint(Sketcher.Constraint("Coincident", first + i, 2, first + (i + 1) % 4, 1))
    sk.addConstraint(Sketcher.Constraint("Horizontal", first))
    sk.addConstraint(Sketcher.Constraint("Horizontal", first + 2))
    sk.addConstraint(Sketcher.Constraint("Vertical", first + 1))
    sk.addConstraint(Sketcher.Constraint("Vertical", first + 3))
    return first


def dimension(kind, *refs, formula):
    """Add a size constraint and let a formula on Params drive it."""
    n = sk.addConstraint(Sketcher.Constraint(kind, *refs, 1.0))
    sk.setExpression(f"Constraints[{n}]", formula)


outer = rectangle(8000, 6000)
sk.addConstraint(Sketcher.Constraint("Coincident", outer, 1, -1, 1))   # corner on the sketch origin
dimension("DistanceX", outer, 1, outer, 2, formula="Params.length")
dimension("DistanceY", outer + 1, 1, outer + 1, 2, formula="Params.width")

inner = rectangle(7600, 5600)
dimension("DistanceX", -1, 1, inner, 1, formula="Params.wall")        # inner corner, wall away from origin
dimension("DistanceY", -1, 1, inner, 1, formula="Params.wall")
dimension("DistanceX", inner, 1, inner, 2, formula="Params.length - 2 * Params.wall")
dimension("DistanceY", inner + 1, 1, inner + 1, 2, formula="Params.width - 2 * Params.wall")

# Place the whole plan: x from Params, centred front to back.
sk.setExpression("Placement.Base.x", "Params.x")
sk.setExpression("Placement.Base.y", "-Params.width / 2")

# --- Walls: push the sketch up ---------------------------------------------------
walls = doc.addObject("Part::Extrusion", "Walls")
walls.Base = sk
walls.DirMode = "Custom"
walls.Dir = App.Vector(0, 0, 1)
walls.Solid = True
walls.setExpression("LengthFwd", "Params.height")

# --- Door: a box through the front wall (the side facing where you start) --------
door = doc.addObject("Part::Box", "DoorHole")
door.setExpression("Length", "Params.door_w")
door.setExpression("Width", "Params.wall + 20 mm")   # a bit thicker than the wall, so it cuts clean through
door.setExpression("Height", "Params.door_h")
door.setExpression("Placement.Base.x", "Params.x + Params.length / 2 - Params.door_w / 2")
door.setExpression("Placement.Base.y", "-Params.width / 2 - 10 mm")

room = doc.addObject("Part::Cut", "Room")
room.Base = walls
room.Tool = door

doc.recompute()
bad = [o.Name for o in doc.Objects if not o.isValid()]
if bad:
    raise SystemExit(f"these didn't build: {bad}")
doc.saveAs(OUT)
print(f"saved {OUT}: room volume {room.Shape.Volume / 1e9:.2f} m3")
