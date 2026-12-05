# peukenneuker — decisions

**Current direction:** small ASCII game about little acts of care, playable in the browser via
GitHub Pages. Branches: dev (work) → stage (preview) → main (live).

## 2026-12-05 — Build on GitHub Actions, one Pages site with /stage/
No local installs needed (works from phone). main deploys to the site root, stage to /stage/.
Can move stage to its own subdomain/repo later if I get a custom domain.

## 2026-12-05 — Web export without threads
GitHub Pages can't send the headers that threaded web builds need; single-threaded works anywhere.
