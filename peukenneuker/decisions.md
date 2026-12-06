# peukenneuker — decisions

**Current direction:** small game about little acts of care, seen in 3D with the 2D map as minimap, playable in the browser via
GitHub Pages. Branches, each with its own address: dev (/dev/, for me) → stage (/stage/, for clients and
investors) → main (/, live and usable).

## 2026-12-06 — Grow like early GTA: 2D top-down, then 3D from above, then third and first person
Each step reuses the one before (same text map, same rules), so the game stays playable at every step.
3D from above is done; third person is next, first person after that.

## 2026-12-06 — 3D view built from the same text map, 2D as minimap
world/house_3d.gd builds the house in 3D from MAP_ROWS: walls, windows, doors and furniture as
blocks, people and butts on top. It only shows; the rules stay in main.gd. Every frame it
rebuilds just the cells that changed, with colours from map_view.color_at(), so the dark kitchen
is dark in 3D too. The camera follows from above, facing north like the map, so the D-pad
still means the same thing. The 2D map is the minimap; M or the 2D/3D button shows it full size.

## 2026-12-06 — A day with a goal: keep the court clean
A clock runs 08:00–23:00 (~5 real minutes); a butt lands in the court every 45 minutes (max 8).
Bed before 20:00 is a nap (full energy, 2 hours gone); after 20:00 it ends the day with a summary
card, and at 23:00 you fall asleep anyway. E or a tap starts the next morning.

## 2026-12-05 — Hallway and bedroom east of the entry
From the start you face a door: a short hallway leads to a bedroom with a bed. The bed restores
all energy; a chair now gives +1, so resting well means going to bed.

## 2026-12-05 — Solid colours instead of ASCII
The map stays text in main.gd (easy to edit), but world/map_view.gd draws each character as a
coloured square; lamps and switches draw themselves (draw_on). Squares grow to fit the screen
(21 px on an iPhone 12 mini in landscape). Measure code with ~/ai/bin/code-stats.

## 2026-12-05 — dev gets its own address: /dev/
dev is for me (work in progress), stage for clients and investors, main is the usable live
game. The Pages workflow builds all three on any push to one of them.

## 2026-12-05 — The map is the house from the floorplan
docs/floorplan.jpg (enclosed outside court, reached only through the entry; main room with bureau, dining table, living area,
kitchen as its own room) scaled to 30x13 so it fits next to the touch controls. Furniture,
windows and people block you. The kitchen is the dark room with the switch. No bed: sitting
on a chair restores energy.

## 2026-12-05 — Components in core/, rooms in world/, wired by signals
Small parts (core/light, core/interaction) know nothing about each other. A room scene
(world/rooms/*.tscn) places them and connects their signals. Folders appear when the code
for them does, never empty ahead of time.

## 2026-12-05 — Installable web app (PWA) instead of plain browser page
Browser gaming on iPhone is cramped (Safari bars, 40 MB reload). Add to Home Screen gives full
screen without Safari's bars and caches the game. Standalone display, landscape, own icon (@ + ^).
Stage is named "peukenneuker (stage)" so both can sit on the home screen. Native iOS needs a Mac +
paid Apple account, so not now.

## 2026-12-05 — Landscape, mobile-game style touch controls
Phone is held sideways: map in the middle, D-pad bottom-left, E bottom-right, floating on top.
TouchScreenButton for multi-touch (walk + E together). iOS Safari can't lock orientation, so
portrait shows "Turn your phone sideways". ^ circles the @ to show facing; @ itself never moves
off its spot. Base size 854x480 (replaces 480x800 portrait).

## 2026-12-05 — Phone controls: on-screen D-pad + E, only on touch devices
Shown when DisplayServer.is_touchscreen_available(). You now face the way you walk, so E works
without separate "look" keys. Base size 480x800 so the map stays readable on a phone held upright.

## 2026-12-05 — Build on GitHub Actions, one Pages site with /stage/
No local installs needed (works from phone). main deploys to the site root, stage to /stage/.
Can move stage to its own subdomain/repo later if I get a custom domain.

## 2026-12-05 — Web export without threads
GitHub Pages can't send the headers that threaded web builds need; single-threaded works anywhere.
