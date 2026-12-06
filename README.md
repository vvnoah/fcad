# fcad

Fern Computer Aided Design: one place to think, draw and walk through things.
The human directs, the computer removes friction, the helper (Fern) only suggests.

| Folder | What it is | Online (main) |
|---|---|---|
| `birdhouse/` | Braindump: thoughts are twigs, twigs make nests (plain HTML/JS) | https://vvnoah.github.io/fcad/birdhouse/ |
| `woordbord/` | Your own word game: where a word lies is its meaning (plain HTML/JS) | https://vvnoah.github.io/fcad/dev/woordbord/ |
| `mausebunker/` | Urbex horror game in the Berlin Mäusebunker (Godot, first person) | https://vvnoah.github.io/fcad/dev/mausebunker/ |
| `design/` | Draw in FreeCAD/OpenSCAD, walk through it in Godot | https://vvnoah.github.io/fcad/design/ |
| `peukenneuker/` | The house as a game, 2D map and 3D (Godot) | https://vvnoah.github.io/fcad/peukenneuker/ |
| `index.html` | The start page linking the three | https://vvnoah.github.io/fcad/ |

Each folder keeps its own README/decisions and tests; this root `decisions.md` is for choices about fcad as a whole.

## Branches and addresses

- `main` → https://vvnoah.github.io/fcad/ (live)
- `stage` → https://vvnoah.github.io/fcad/stage/ (clients and investors)
- `dev` → https://vvnoah.github.io/fcad/dev/ (work in progress)

`.github/workflows/pages.yml` builds all three on every push. Work goes to `dev`;
`dev → stage → main` only when Noah says so.

## History

Merged on 2026-12-06 from the repos birdhouse, fcad-0 (now `design/`) and peukenneuker,
with their full history (`git log -- peukenneuker/` shows it).
