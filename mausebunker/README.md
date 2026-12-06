# Mausebunker

Urbex horror in the Mäusebunker, the empty brutalist animal-lab building in Berlin-Lichterfelde.
First person. Your flashlight runs on a battery you charge with a **hand crank, and cranking is loud**.
Something lives in the bunker: it wanders, it **hears** you crank (and walk), and when it **sees** you it hunts.
You need light to see, but making light gives you away.

Controls: walk W A S D + mouse · **hold C to crank** · **F light on/off** · phone: CRANK and LIGHT buttons ·
controller: X / Square crank, Y / Triangle light.

Play on a phone or laptop: https://vvnoah.github.io/fcad/dev/mausebunker/

| File | What it is |
|---|---|
| `map.txt` | the floor plan as text: `#` wall, `.` floor, `,` outside (no ceiling), `L` lamp, `F` flickering lamp, `P` lamp post, `S` start, `M` monster. Edit it, push, the building changes |
| `daynight.gd` | sun, sky and darkness by the hour: a day takes 10 minutes; the sun only reaches the open courtyard |
| `console.gd` | test command line like Minecraft: press `/` or `T`, type `time set day` / `night` / `13` or `time speed 60`. Phone: the TIME button |
| `crank.gd` | the hand-crank lamp: battery drains while lit, cranking charges it, makes noise and slows you; the two meters top-left |
| `monster.gd` | wanders, hears noise, sees you (further when your light is on), hunts; finds its way over the map grid |
| `main.gd` | builds the 3D bunker from map.txt (like peukenneuker's house): walls, floor, ceiling, lamps, fog, your flashlight |
| `player.gd`, `controls.gd` | first-person walking: keys + mouse, two thumbs, or a controller (copied from `design/godot`) |

Run locally: `godot --path mausebunker` · check: `godot --headless --path mausebunker --script tests/walk_test.gd` and `tests/monster_test.gd` · the site build exports it on every push.
