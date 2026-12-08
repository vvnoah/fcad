# Mausebunker — decisions

**Current direction:** survival horror. Your light runs on a hand crank that makes noise, and something in the bunker hunts you by sound and sight. My own idea, from before I knew Amnesia: The Bunker.

## 2026-12-08 — Switch modes in ⚙ settings or by command; the ☀ left the top bar
⚙ now on phones too: ☀ peaceful / 👻 normal at the top (the one you're in glows), keys below on a keyboard only.
Commands `peaceful`, `normal`, `mode` (and `peace` still switches). The choice is remembered on the web;
`?peace` / `?normal` in the address still win. One place for settings instead of a button that's easy to hit by accident.

## 2026-12-08 — The peaceful night is lovely, not just dark
Moonlit blue instead of grey, a deep-blue sky with stars and a moon, fireflies in the garden, crickets when the birds
sleep, lamps turn amber, and small amber night-lights low on the walls make a warm trail through dark rooms.
All glowing shapes without real light, in MultiMeshes (a handful of draws): cheap on a phone.

## 2026-12-08 — Peace: a whitewashed bunker with a mint band, terracotta floor, bright lamps
The corridors were grey and gloomy even on a sunny morning: the sun never reaches inside. Now walls and ceiling are
smooth white, the bottom 1.2 m mint green with a yellow stripe (like an old school), lamps twice as bright, ambient
light warm white, the haze golden and thin. Horror keeps its grey concrete: nothing changed there.

## 2026-12-08 — One UI style (ui.gd): round icons instead of words, buttons in an arc around jump
Five word buttons covered the middle of the phone screen and overlapped the hints. Now: icons drawn in code, an arc
bottom-right where the thumb already is, ≥ 44 pt each. Noise and breath meters only show when they change something.
Peace drops FLASH and the noise meter (nothing to blind, nothing listens); hint texts became a faint ↔ until first touch.

## 2026-12-07 — Furniture as letters in map.txt: T lab table, R cage rack, C locker (furniture.gd)
Letters, so I can move furniture by editing the map like everything else; each piece backs onto the nearest wall.
Routes (yours, the monster's) go around it, sound goes over it; a rack blocks the monster's sight: somewhere to hide.
All steel in the building is one stretched box in one MultiMesh (same for cages, bottles): 4 draws, fine on a phone.

## 2026-12-07 — The bunker looks used: concrete, water streaks, stains, room signs (grime.gd)
Made in code like the sounds; a fixed seed (1975) keeps every stain in its place. Flat planes, not Decals, because the
phone/web renderer (compatibility) only gets decals in Godot 4.8: when 4.8 is stable, switch them over (they wrap corners).
Signs only light up in your torch: a number is a landmark, so finding your way becomes part of the game. Peace: signs, no grime.

## 2026-12-07 — Peace has days and nights: by night the tree becomes a camera pole
The clock runs again in peace (start 9:30). Day: the garden and the tree. Night: soft blue moonlight, the birds sleep,
and where the tree stood a security camera on a pole slowly looks around with a blinking red light.
Night stays peaceful on purpose (my choice): no monster, no sickness, the camera only watches.

## 2026-12-07 — Birdsong in peace (birds.gd), and no sickness
Four birds (the tree + hedges) sing in 3D, made in code: short whistles that glide in pitch, some with a trill; a fixed seed = the same four songs.
In peace you don't get sick (no meter, no cough), and the first line says "Een rustige ochtend."
Later maybe: my own recorded sounds (singing, beatbox, bass guitar) as WAV/OGG files next to the code-made ones.

## 2026-12-07 — Peace grows a garden, and the monster stays away
In peaceful mode the courtyard is grass (you walk through it), hedges stand against its walls (they stop you),
and ~600 flowers on stems are scattered by a fixed seed, so they grow in the same places every visit (one MultiMesh: cheap on a phone).
No monster in peace: nothing hunts you. Sickness and the crank still work for now.

## 2026-12-07 — Peaceful mode (☀): a sunny morning, and the lamp post becomes a tree
The bunker felt sad; I want it lovely too. ☀ button, typing `peace`, or `?peace` in the address switches it.
A first step: still 9:30 morning, warm steady lamps, a tree in the courtyard. Next: grass, flowers, hedges, birds; the monster is still there for now.

## 2026-12-07 — Flash (G): a full battery dumped at once blinds the monster (my own idea, caught on the phone)
Only with ≥ 90 % battery, within 8 m, in front of you (35°), no wall between: it freezes 3.5 s, screeches, then flees
to a far spot by a route that never passes you. The price: dark afterwards, the cranking was loud, and a miss wastes it all.
Later maybe: the bulb can burn out, and you search the rooms for a new one.

## 2026-12-07 — Sprint (Shift), sneak (Ctrl), and a keys menu (Esc / ⚙)
The hunting monster (3.6 m/s) was too fast to escape. Sprint 6.5 m/s outruns it but is loud (12 m) and costs breath
(5 s, back in 8 s); sneaking is 1.8 m/s, silent and harder to spot. Keys can be changed and are kept (by key position,
so the menu shows ZQSD on AZERTY). Phone: RUN (hold) and SNEAK (on/off) buttons.

## 2026-12-07 — Sound travels through the corridors, not through walls (sound.gd); your heart and breath (fear.gd)
Not real raytraced audio (too heavy, no web build): the grid answers "open line?" and "how long is the way around?".
Blocked = muffled, heard from the last corner you see, as loud as the way around is long; echo indoors, dry in the courtyard.
The monster hears you the same way: cranking behind a wall is safe when the way around is long. Your heart (60–150 bpm)
and breathing follow how close it is; the monster can't hear them.

## 2026-12-07 — You hear the monster: footsteps, breathing, a screech
In 3D (direction, distance, muffled far away), made in code like the crank. A step per metre: slow wandering, fast hunting.
Its hearing and yours now mirror each other: standing still in the dark and listening becomes a real choice.

## 2026-12-06 — Goal: escape before the bunker makes you too sick
The monster blocked the entrance; the exit is in the far bottom-left room (59 steps), behind a new doorway.
Sickness: 5 minutes to collapse; slower, swaying view, green haze, and coughing is noise (12 m) the monster hears.
Five medicine boxes each take half away. Light, noise and time now pull against each other. The top-left sealed room stays a mystery for later.

## 2026-12-06 — Hand-crank lamp and a monster that hears and sees
Light drains in 90 s, 8 s of cranking fills it; cranking is heard 22 m away, walking 5 m, standing still not at all.
The monster wanders, goes to noise, hunts when it sees you (16 m with your light on, 5 m in the dark), and finds its
way by a breadth-first search over map.txt. M in the map is where it starts; caught = start again.
Found on the way: 4 corner rooms in map.txt have no door (sealed); the monster now starts in a reachable room.

## 2026-12-06 — Open courtyard, day–night cycle, and a test console
The middle is outside (`,` in map.txt): the sun with shadows only reaches there. A day is 10 minutes;
`time set day` (/ or T) and a TIME button let me test day and night without waiting.

## 2026-12-06 — The building is a text map, like peukenneuker
No modelling yet: map.txt (one character = one 1.5 m block) is drawn by hand and built in 3D.
Shape inspired by a real ring-corridor building, simplified on purpose: the site is public.

## 2026-12-06 — Start from the design walk-through: first person, built in code
player.gd and controls.gd are copied from design/godot (two thumbs, keys, controller), so walking
works on day one. The corridor is a placeholder until the real plan comes from FreeCAD.
