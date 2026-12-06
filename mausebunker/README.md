# Mausebunker

Urbex horror in the Mäusebunker, the empty brutalist animal-lab building in Berlin-Lichterfelde.
First person: walk in with a flashlight.

Play on a phone or laptop: https://vvnoah.github.io/fcad/dev/mausebunker/

| File | What it is |
|---|---|
| `map.txt` | the floor plan as text: `#` wall, `.` floor, `,` outside (no ceiling), `L` lamp, `F` flickering lamp, `P` lamp post, `S` start. Edit it, push, the building changes |
| `daynight.gd` | sun, sky and darkness by the hour: a day takes 10 minutes; the sun only reaches the open courtyard |
| `console.gd` | test command line like Minecraft: press `/` or `T`, type `time set day` / `night` / `13` or `time speed 60`. Phone: the TIME button |
| `main.gd` | builds the 3D bunker from map.txt (like peukenneuker's house): walls, floor, ceiling, lamps, fog, your flashlight |
| `player.gd`, `controls.gd` | first-person walking: keys + mouse, two thumbs, or a controller (copied from `design/godot`) |

Run locally: `godot --path mausebunker` · check: `godot --headless --path mausebunker --script tests/walk_test.gd` · the site build exports it on every push.
