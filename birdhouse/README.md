# Birdhouse

fcad's first fully local workbench. You are the bird, the app is the birdhouse,
each thought is a twig you bring, and twigs that belong together make a nest.
Smallest screen first: watch, then phone, tablet and laptop.

## Run it

Open `index.html` in a browser (Brave). Nothing to install.
For now the twigs stay in that browser (localStorage); later they go to fcad's `notes/` on your own computer.

## Files

| File | What it is |
|---|---|
| `index.html` | The screens: house, write, loose twigs, place a twig, nests, feedback. One thing per screen |
| `style.css` | The look. Palette from LOGO_VVN.svg at the top, then the roles |
| `app.js` | Keeps your twigs, nests and draft. Nothing happens unless you tap |
| `feedback.js` | Like, Dislike and your words about a screen. You judge; nothing is scored |
| `logo.png` | The logo, 256 px, rendered from LOGO_VVN.svg |
| `tests/` | `tests/run.sh` clicks through the app in headless Firefox; results in `tests/out/test.png` |
| `decisions.md` | Where the project is heading, and why |

## Rules

- The computer is a tool and never decides for a person.
- Loading never blocks the screen or loses what you typed.
- Local and human first.
