# fcad

Fern Computer Aided Design & Development: a local-first workbench. Capture a thought anywhere, pick it up again later.
The human directs, the computer removes friction, the helper (Fern) only suggests.

| Path | What it is |
|---|---|
| `index.html` + `app.js` | Home: Continue, pinned + recent notes, capture bar; a note opens with Ask Fern |
| `sw.js` | Keeps Home available offline |
| `look.css`, `nav.js` | Shared look; the folded menu inside games |
| `manual/` | The manual on the phone: one section per screen (☰ → Manual). Change it with the screen |
| `mausebunker/` | Urbex horror game in the Berlin Mäusebunker (Godot, first person) |
| `tests/run.sh` | Home tests in headless Firefox → `tests/out/test.png` |

Ask Fern talks to `~/dev/tree/fern-web.sh` (Ollama on the laptop); paste the address it prints under ⌄ My PC · Fern.
Birdhouse, design, peukenneuker, the word games and Werkplaats were retired on `dev` on 2026-12-07
(still on live/stage and in git history: `git log -- birdhouse/`).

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
