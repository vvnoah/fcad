# fcad-0

FCAD = Fern + Computer-Aided Design. Turn ideas into designs you can walk around in.

## Walk-around test

```
designs/room.FCStd      a FreeCAD floor plan: draw it in Sketcher, sizes in Params (a VarSet)
designs/pavilion.scad   a design in OpenSCAD (millimetres, Z up)
scripts/export.sh       design -> godot/models/NAME.obj
scripts/stl2obj.py      the STL -> OBJ converter (mm -> m, Z up -> Y up)
scripts/freecad_export.py  FreeCAD file -> OBJ (used by export.sh)
scripts/new_floorplan.py   makes a fresh room.FCStd to start from
godot/                  the Godot 4.7 project that loads every model
tests/run.sh            checks the pipeline without OpenSCAD
scripts/publish-web.sh  builds for the browser and puts it online (dev, stage or main)
```

Try it:

```
freecad designs/room.FCStd   # draw: change Params or double-click FloorPlan
scripts/export.sh            # all designs -> godot/models/ (needs FreeCAD and OpenSCAD)
godot --path godot           # walk: WASD, look: mouse, jump: Space, Esc frees the mouse
tests/run.sh                 # PASS = converter and Godot scene are fine
```

## On your phone

`scripts/publish-web.sh dev` puts the game at https://vvnoah.github.io/fcad-play/dev/
(only the built game is public; this repo stays private).
Joystick bottom-left, drag the right half to look, JUMP bottom-right.
A game controller works too: left stick walk, right stick look, A / Cross jump.

See `decisions.md` for why things are the way they are.
