# decisions — design (was fcad-0)

## Current direction
FCAD: collect thoughts without AI (brain dumps, handovers), sort them, move projects forward.
Designs are drawn in FreeCAD (parametric floor plans) or written in OpenSCAD, then walked through in Godot.
Fern, the AI helper, is always optional. Data stays on the device.

## 2026-12-06 — Part of the fcad repo as design/; the root workflow publishes it
fcad-0 merged into one public fcad repo, so builds go to GitHub Pages directly and
publish-web.sh / fcad-play are no longer needed.

## 2026-12-06 — Each thumb owns half the screen: left walks, right looks
Moving and looking at once made the view jump. A finger now keeps its job until lifted, and look
moves are measured per finger (oversized steps skipped), since browsers can mix two fingers up.

## 2026-12-06 — one controls.gd for keys, touch and controller
Noah couldn't tell how to move on the phone: the joystick only appeared under a thumb. Now it's
always drawn bottom-left with first-run hints. Keys and controller go through input actions,
touch adds its own stick, so the player asks one place for move / look / jump. Portrait keeps
the field of view across the narrow side so it doesn't look zoomed in.

## 2026-12-06 — Params is a VarSet, not a spreadsheet
VarSet values have units (type 8 m, 20 cm or 8000 mm), are edited in the normal Property panel,
and need no Spreadsheet workbench. A spreadsheet only pays off for tables of options; not needed yet.

## 2026-12-06 — FreeCAD floor plans are the main way to design
Noah would rather draw than code. designs/room.FCStd: a Params spreadsheet drives a Sketcher
floor plan (outer + inner rectangle), extruded into walls with a door cut out. freecad_export.py
recomputes it headless and reuses stl2obj's writer. OpenSCAD stays for designs that suit code.

## 2026-12-06 — web builds go to a separate public repo
fcad-0 is private and the free GitHub plan has no Pages for private repos, so only the built
game goes to vvnoah/fcad-play (main = /, stage = /stage/, dev = /dev/). Source stays private.

## 2026-12-06 — smooth camera, touch controls, Compatibility renderer
Turning ran per screen frame but moving ran per physics step, so circling an object jittered.
Physics interpolation is on, and the camera follows the smoothed body and turns straight away.
Touch: left thumb joystick, right thumb look, JUMP button. Compatibility renderer, because
browsers (WebGL 2) and older phones only run that one.

## 2026-12-06 — "SAS AI safety compliant" means three things
1. Meet a named AI safety standard (which one is still open).
2. Follow SAS-style trustworthy-AI principles (human oversight, transparency, privacy).
3. Fern is optional, data stays local, nothing goes to an AI without an OK.

## 2026-12-06 — first test: OpenSCAD -> STL -> OBJ -> Godot
OpenSCAD is plain text, so people and Fern can both read and change designs.
OpenSCAD 2021 exports STL and Godot loads OBJ, so a small no-dependency Python script converts
between them (mm -> m, Z-up -> Y-up). Godot builds the world in code and loads every OBJ in
godot/models/, so new designs show up without editing scenes.

## 2026-12-06 — Godot 4.7, phone first
Phone first: it must run on iPhone and in the browser.
