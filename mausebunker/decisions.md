# Mausebunker — decisions

**Current direction:** _(jouw eerste regel)_

## 2026-12-06 — Open courtyard, day–night cycle, and a test console
The middle is outside (`,` in map.txt): the sun with shadows only reaches there. A day is 10 minutes;
`time set day` (/ or T) and a TIME button let me test day and night without waiting.

## 2026-12-06 — The building is a text map, like peukenneuker
No modelling yet: map.txt (one character = one 1.5 m block) is drawn by hand and built in 3D.
Shape inspired by a real ring-corridor building, simplified on purpose: the site is public.

## 2026-12-06 — Start from the design walk-through: first person, built in code
player.gd and controls.gd are copied from design/godot (two thumbs, keys, controller), so walking
works on day one. The corridor is a placeholder until the real plan comes from FreeCAD.
