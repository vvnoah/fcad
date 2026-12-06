# Birdhouse — decisions

**Current direction:** a local-first place to braindump and brainstorm. You are the bird, each
thought is a twig, twigs that belong together make a nest. Smallest screen first.

## 2026-12-05 — dev gets its own address: /dev/
dev is for me (work in progress), stage for clients and investors, main is live and usable.
Each address keeps its own saved data. test stays a branch without its own address for now.

## 2026-12-05 — Stage preview at /birdhouse/stage/, with its own data
One Pages site built by .github/workflows/pages.yml: main at /, stage at /stage/. Both share
the vvnoah.github.io address, so stage stores under "birdhouse-stage." and never touches real twigs.

## 2026-12-05 — Twigs and nests
A thought is a twig (you, the user, are the bird). Organising = putting twigs in a nest.
A twig is in one nest or loose; no tags yet, simplest thing that works. Old "birds" become loose twigs.

## 2026-12-05 — Keep stays on the write screen
For a braindump the next thought should follow straight away. Done goes back to the house.

## 2026-12-05 — Tests click through the real page in headless Firefox
tests/run.sh serves the folder and screenshots tests/test.html. No Node or packages needed.
