# Mausebunker

Urbex horror in the Mäusebunker, the empty brutalist animal-lab building in Berlin-Lichterfelde.
First person: walk in with a flashlight.

Play on a phone or laptop: https://vvnoah.github.io/fcad/dev/mausebunker/

| File | What it is |
|---|---|
| `main.gd` | builds the world: for now one dark concrete corridor, fog, a flickering lamp, your flashlight |
| `player.gd`, `controls.gd` | first-person walking: keys + mouse, two thumbs, or a controller (copied from `design/godot`) |

Run locally: `godot --path mausebunker` · the site build exports it on every push.
