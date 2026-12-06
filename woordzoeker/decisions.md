# decisions — woordzoeker

## Current direction
One-file HTML word search like in the newspaper, for phone and PC. 10x10, all 8 directions.
After finding a word you write its meaning for you; meanings are kept per word in the browser and can be copied out.

## 2026-12-06 — Meanings live in Birdhouse: a twig "WOORD: tekst" in the nest Woordzoeker
Same site, same browser storage, so no server or account: Birdhouse is the one place for my thoughts and meanings.
Same keys as Birdhouse (live / stage / dev each their own). Old meanings move over once. Tested in headless Firefox.

## 2026-12-06 — The grid grows with the words (10x10 up to 18x18)
Long words like GELIJKMOEDIGHEID (16) must fit; size = longest word, or enough room for all letters. Words over 18 are named, not silently dropped.

## 2026-12-06 — Any letters you see can become your word
Select any line of letters; if it is not on the list you can keep it (either reading direction) and give it a meaning.
The puzzle is a prompt for your own associations, not only a list to tick off.

## 2026-12-06 — Meanings in localStorage + copy button first
Smallest thing that works; syncing to Birdhouse twigs comes later, when needed.
