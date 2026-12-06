# fcad-0

FCAD = Fern + Computer-Aided Design. Turn ideas into designs you can walk around in.

## Walk-around test

```
designs/pavilion.scad   a design in OpenSCAD (millimetres, Z up)
scripts/export.sh       design -> godot/models/NAME.obj
scripts/stl2obj.py      the STL -> OBJ converter (mm -> m, Z up -> Y up)
godot/                  the Godot 4.7 project that loads every model
tests/run.sh            checks the pipeline without OpenSCAD
```

Try it:

```
scripts/export.sh            # needs OpenSCAD installed (or OPENSCAD=/path/to/openscad)
godot --path godot           # walk: WASD, look: mouse, jump: Space, Esc frees the mouse
tests/run.sh                 # PASS = converter and Godot scene are fine
```

See `decisions.md` for why things are the way they are.
