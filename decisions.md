# decisions — fcad

## Current direction
Redesign from the "Fern Tree" brief: Home is a short, stable page: Continue, pinned + recent, a capture bar at the bottom.
Notes are saved offline and never changed; Ask Fern drafts a title + handover you edit and keep next to the original.
The top bar shows where Fern runs (this iPhone · My PC via Tailscale · external later); nothing is sent before you see where and what.

## 2026-12-07 — A manual page (☰ → Manual), and `ai-help` for the laptop tools
The manual felt unclear. The screens stay quiet (few words), so the explanation lives on one page: per screen, the thing
you see → what a tap does → why, in grey. Offline like Home. A screen change updates its section in the same commit.

## 2026-12-07 — Schrijf: books written on phone + laptop, kept on the laptop (not Obsidian)
Chapters are Markdown in ~/boeken/<book>/ (git, local only: every save a commit); server/schrijf.py serves them over
Tailscale like Fern. The page keeps everything offline and syncs; if both sides changed, the laptop keeps both (a "kopie").

## 2026-12-07 — Counting serves me, not the app: no badges, streaks or nudges
From the Bible app: badges and a ⚡ streak reward what the app wants (share, subscribe, come back). Roots count visits only to
show me where I return; no rewards, no notifications, nothing to chase. Prediker 5:1–2 ("zeg alleen het hoognodige"): Fern
gives one fitting suggestion, not a long explanation. The trail found its way back too: Galaten 2:20 "in dit lichaam".

## 2026-12-07 — Idea: trails with "why this turn", and side paths vs. roots on Home
From Wikipedia's Year in Review (start → end cards) and Gent → gentilis → a mushroom. Each turn can carry a one-tap why
(👂 sound · 🔤 spelling · 💡 meaning · 🖼 image); Fern may suggest, never fills it in. Side paths fade; roots (often revisited) stay.
Roots built on dev (visits = days opened, 3+ = root, shown under pinned); the trail + why is still an idea.
Example trail: bodding (broodpudding) →👂 body (lichaam) →💡 botellus = worstje/darm (pudding's root) →👂 Boddingtons beer
→👂 "beauty is in the eye of the beerholder". Mostly sound turns, one meaning turn: the why is what makes the trail worth keeping.

## 2026-12-07 — The calm look takes my logo's colours too: gold with a gradient instead of green
Like the logo: the gold leaves get a gradient (light top-left → dark bottom-right) to give the colour life.
Gold = what matters most (Continue, Save, Ask Fern), with ink on it; FRN blue = links, headings, focus; red = small dots.
Replaces the one deep green from the Figma "fcad" file (2026-12-06).

## 2026-12-07 — My own logo in the app, and its colours in the newspaper look
The round mark (from Birdhouse) sits top-left and is the home-screen icon. Newspaper: FRN's blue for headlines,
the gold of the leaves instead of newspaper yellow, the red sun only as the dot of a pinned note.

## 2026-12-07 — Trying a newspaper look for Home (☰ → Newspaper), next to the calm one
From a regional paper: newsprint, ONE blue for headlines, yellow only for "now"; rules and space instead of boxes.
Continue = the lead story, the rest a numbered list like "Niet te missen vandaag"; the dateline is the nest or source in CAPS.
A trial: same notes and taps, only the layout differs, so both can be compared on the phone before choosing.

## 2026-12-07 — Complete redesign of Home on dev; only Mausebunker stays
A brief (ChatGPT) gave the shape: Continue first, capture always at hand, Ask Fern as a separate, reviewable step.
The old pages are retired on dev (still on live/stage and in git); old twigs keep working (same storage keys).

## 2026-12-07 — Ask Fern = My PC first; "On this iPhone" and external models later
fern_web.py got /api/handover (gemma3:4b, names the note's language first so Dutch stays Dutch). Local-first, so the PC comes first.
On-iPhone needs WebGPU + a ~700 MB model in Safari (PocketPal's 24–29 tok/s is a target, not a given); Codex/Antigravity/Claude are placeholders.


## 2026-12-07 — Phone reaches Fern through Tailscale (https, tailnet only)
Safari blocks an https page calling http, so `tailscale serve` gives the laptop https://tuf.taile89d2a.ts.net → Fern (:8765).
Only my own devices can reach it (serve, not funnel); the ?k= key still guards each call. Set up once with a #fern= link.

## 2026-12-06 — From twigs to seeds: a garden we build ourselves (no Obsidian)
A thought is a seed; your visits are water (dries up over time), [[links]] from other thoughts are roots (they stay).
Growth = both together; graph view (the garden from above) and tree view (what grew from one idea). Fern only points, never waters.
Built in fcad ourselves: Obsidian is not open source and may not fit how I think. Storage and first step still to decide.

## 2026-12-06 — Start page = quick capture; menu has four places: Inbox, Design, Werkplaats, Play
Too many projects side by side. The start page now does one thing (catch a thought → Inbox); ☰ holds the rest.
All games (Woordzoeker, Woordbord, Roodkapje, Mausebunker, Peukenneuker) live on one Play page. Nothing was deleted.

## 2026-12-06 — Every page shares one look: look.css
Paper, ink, one green, Inter or the system font; pages keep only their own layout. No more Google Fonts: nothing loaded from elsewhere.
Game art keeps its own colours (Roodkapje's forest, the Godot games inside); only the frame around it changes.

## 2026-12-06 — As few words as possible: the layout speaks
Start page is a headline and names, grouped by space; capture uses icons (labels stay for screen readers).
The menu bar (nav.js) takes the same light look, with ⌂ and ▾ instead of words.

## 2026-12-06 — Look from the Figma "fcad" file: calm start page + capture pill (capture.js)
Light paper, one deep green, "Your ideas. Your direction." The pill catches a thought from anywhere; "Inbox" = loose twigs in Birdhouse, saved as typed.
The mic only opens the field for the keyboard's own dictation, so no new audio path. Only on the start page for now; other pages can add capture.js later.

## 2026-12-06 — Focus on building apps; first: Woordzoeker meanings into Birdhouse
Local models are parked (see tree/decisions.md). Apps come first; small pieces may still go through `ai pair`.

## 2026-12-06 — Werkplaats: see new work on the phone, read-only, like a chat
Commits, decisions and pair lessons of fcad (dev), tree and the site, read straight from GitHub; no key, nothing to send.
That is why tree is public now (its twigs and web key stay out of git). Talking to Claude stays in the Claude app.

## 2026-12-06 — Theme: words of the heart (the four immeasurables)
Welwillendheid as love, mededogen as being human together, medevreugde, gelijkmoedigheid as serenity like the sea (via Gerbert Backx).
Words where your own meaning matters more than the dictionary's: a first theme for the woordzoeker and for teaching Fern.

## 2026-12-06 — One menu bar on every page (nav.js), and a start page at vvnoah.github.io
nav.js lives in this repo, one per branch, so the menu only lists what that branch has; it also jumps between live/stage/dev.
Godot games get it folded into a small "menu" tab so they keep the whole screen. The deploy now copies woordzoeker/ and roodkapje/ too.

## 2026-12-06 — Woordzoeker with your own meanings, in woordzoeker/
Find a word, then write what it makes you think of (Fern → ver in German → varen, sailing → varen, the plant).
Those meanings are yours: later twigs for Birdhouse/Woordbord, and clues Fern can quiz you with. Fern learns them, never fills them in.

## 2026-12-06 — Teach Fern by playing puzzles together, step by step
Puzzles (like Roodkapje's forest path) can be generated endlessly and checked automatically, so no personal data is needed.
You play or judge on phone/PC; examples help right away in the prompt, and a nightly LoRA run on the laptop (RTX 3060, 6 GB) makes them stick.
Start small: 0.5–3B model via Ollama, measure 3×3 first, then grow the board only once it succeeds. Everything stays local.

## 2026-12-06 — Roodkapje: first toddler game, in roodkapje/
Drag a path through the forest to grandma; "Vind" (hidden path) and "Maak" (free flower path).
Smart without ML: board grows per level, idle hint after a few seconds. No child data leaves the device.

## 2026-12-06 — Mausebunker: the first real game project, in mausebunker/
Urbex horror based on the real Mäusebunker in Berlin. Same route as design/: draw → Godot walk-through.

## 2026-12-06 — Woordbord: my own meanings by laying words on a board
Where a word lies is its meaning; tree/twigs.py learns nests from it. Reads Birdhouse twigs on the same
site, and its "Bewaar als bestand" is also the first way to get twigs off the phone.

## 2026-12-06 — Merge birdhouse, fcad-0 and peukenneuker into one public repo
They are one product (look, design, walk through), and three repos meant three sites and three setups.
Public so one free GitHub Pages site serves all of it; fcad-play is no longer needed.
