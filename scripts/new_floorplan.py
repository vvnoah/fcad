# new_floorplan.py — makes a starting floor plan in FreeCAD: designs/room.FCStd
#
# Run once (it won't overwrite an existing file):
#   freecadcmd -c "exec(open('scripts/new_floorplan.py').read())"
#
# After that you *draw*: open designs/room.FCStd in FreeCAD and
#   - change sizes in the "Params" spreadsheet (length, width, wall, height, door), or
#   - double-click "FloorPlan" to edit the sketch in Sketcher.
# Everything is parametric: walls and door follow the spreadsheet and the sketch.
#
# What's inside:
#   Params    spreadsheet with named cells (aliases), in millimetres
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
params = doc.addObject("Spreadsheet::Sheet", "Params")
rows = [("length", 8000), ("width", 6000), ("wall", 200),
        ("height", 2700), ("door_w", 900), ("door_h", 2100),
        ("x", 7000)]   # x = where the room sits: 7 m to the right of the pavilion
for i, (name, value) in enumerate(rows, start=1):
    params.set(f"A{i}", name)          # label, for you to read
    params.set(f"B{i}", str(value))    # the value
    params.setAlias(f"B{i}", name)     # so formulas can say Params.length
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
    """Add a size constraint and let a spreadsheet formula drive it."""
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
door.setExpression("Width", "Params.wall + 20")
door.setExpression("Height", "Params.door_h")
door.setExpression("Placement.Base.x", "Params.x + Params.length / 2 - Params.door_w / 2")
door.setExpression("Placement.Base.y", "-Params.width / 2 - 10")

room = doc.addObject("Part::Cut", "Room")
room.Base = walls
room.Tool = door

doc.recompute()
bad = [o.Name for o in doc.Objects if not o.isValid()]
if bad:
    raise SystemExit(f"these didn't build: {bad}")
doc.saveAs(OUT)
print(f"saved {OUT}: room volume {room.Shape.Volume / 1e9:.2f} m3")
