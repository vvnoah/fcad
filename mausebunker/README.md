# Mausebunker

Urbex horror in the Mäusebunker, the empty brutalist animal-lab building in Berlin-Lichterfelde.
First person. Your flashlight runs on a battery you charge with a **hand crank, and cranking is loud**.
Something lives in the bunker: it wanders, it **hears** you crank (and walk), and when it **sees** you it hunts.
You need light to see, but making light gives you away.

**The goal:** the monster blocked the entrance behind you. Find the other way out (the green EXIT sign).
Meanwhile the bunker makes you **sick**: you get slower, the view sways, and you **cough** (noise!).
Medicine boxes (white, green cross) make you better. Fully sick, you collapse.

Controls: walk W A S D + mouse · **hold C to crank** · **F light on/off** · phone: round icon buttons in an arc around jump (bottom-right) ·
controller: X / Square crank, Y / Triangle light.
**☀ peaceful mode**: choose ☀ or 👻 (normal) in the **⚙ settings** (also Esc), or type `peaceful` / `normal` (`peace` switches), or add `?peace` / `?normal` to the address; the choice is remembered. Peaceful is a sunny morning, a whitewashed bunker with a mint-green painted band and a terracotta floor, bright warm lamps, a garden in the courtyard (grass, flowers, hedges, a tree), birdsong, no monster and no sickness. At night: moonlight, stars and a moon over the courtyard, fireflies in the garden, crickets instead of birds, amber night-lights, and the tree becomes a camera pole.

Play on a phone or laptop: https://vvnoah.github.io/fcad/dev/mausebunker/

| File | What it is |
|---|---|
| `map.txt` | the floor plan as text: `#` wall, `.` floor, `,` outside (no ceiling), `L` lamp, `F` flickering lamp, `P` lamp post, `S` start, `M` monster, `+` medicine, `E` exit, `T` lab table, `R` rack of animal cages, `C` locker. Edit it, push, the building changes |
| `daynight.gd` | sun, sky and darkness by the hour: a day takes 10 minutes; the sun only reaches the open courtyard |
| `console.gd` | test command line like Minecraft: press `/` or `T`, type `time set day` / `night` / `13` or `time speed 60`; `peaceful` / `normal` / `mode` switch or tell the mode. Phone: the clock button |
| `crank.gd` | the hand-crank lamp: battery drains while lit, cranking charges it, makes noise and slows you; the two meters top-left |
| `health.gd` | getting sick over time (5 min to collapse), coughing, medicine, the exit, the messages on screen |
| `grime.gd` | the abandoned look, made in code: concrete texture, water streaks, floor stains (not in peace), enamel room signs by every doorway (`1.07`, some with a word: LABOR, TIERHALTUNG…) |
| `furniture.gd` | T R C from map.txt: lab tables with old bottles, racks of yellowed animal cages (you can hide behind them), lockers; drawn as 4 MultiMeshes |
| `birds.gd` | peaceful mode: four birds in the garden singing songs made in code; at night crickets chirp |
| `night.gd` | the peaceful night: stars and a moon, fireflies, little amber night-lights low on the walls, lamps turn amber |
| `keys.gd` | the ⚙ settings menu: ☀ peaceful / 👻 normal, and your own keys (keyboard only) |
| `monster.gd` | wanders, hears noise, sees you (further when your light is on), hunts; finds its way over the map grid |
| `ui.gd` | how the screen looks: one style (warm in peace, cold in horror), round icon buttons drawn in code (no words), thin meters with an icon; buttons in an arc around jump, thumb-sized (≥ 44 pt on a phone) |
| `main.gd` | builds the 3D bunker from map.txt (like peukenneuker's house): walls, floor, ceiling, lamps, fog, your flashlight |
| `player.gd`, `controls.gd` | first-person walking: keys + mouse, two thumbs, or a controller (copied from `design/godot`) |

Run locally: `godot --path mausebunker` · check: `godot --headless --path mausebunker --script tests/walk_test.gd` `tests/monster_test.gd` and `tests/health_test.gd` `tests/grime_test.gd` `tests/furniture_test.gd` `tests/peace_test.gd` `tests/mode_test.gd` · screenshots (needs a screen): `godot --path mausebunker --script tests/shot.gd` (add `-- peace`, and `night` for midnight) → `tests/out/shot-*.png`; the phone screen: `tests/ui_shot.gd` (add `-- horror`, `-- laptop`, and/or `menu`) → `tests/out/ui-*.png` · the site build exports it on every push.
