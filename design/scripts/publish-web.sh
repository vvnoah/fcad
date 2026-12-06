#!/usr/bin/env bash
# publish-web.sh — build the Godot project for the browser and put it online.
#
# Usage:  scripts/publish-web.sh dev      (or stage, or main)
#
# fcad-0 is private, and GitHub's free plan won't serve Pages from a private repo.
# So only the *built game* goes to the public repo vvnoah/fcad-play:
#   main  -> https://vvnoah.github.io/fcad-play/
#   stage -> https://vvnoah.github.io/fcad-play/stage/
#   dev   -> https://vvnoah.github.io/fcad-play/dev/
# Source code, designs and notes stay private here.

set -euo pipefail
cd "$(dirname "$0")/.."

branch="${1:?say which: dev, stage or main}"
case "$branch" in
  main) folder="." ;;
  dev|stage) folder="$branch" ;;
  *) echo "unknown branch: $branch"; exit 1 ;;
esac

# 1. Build. "thread_support=false" in export_presets.cfg means no special server
#    headers are needed, which GitHub Pages can't send anyway, and iPhone Safari is happy.
rm -rf build/web && mkdir -p build/web
godot --headless --path godot --export-release "Web" ../build/web/index.html
ls -la build/web

# 2. Get (or update) a local copy of the public repo, next to this one.
play=../fcad-play
if [ ! -d "$play/.git" ]; then gh repo clone vvnoah/fcad-play "$play"; fi
git -C "$play" pull --quiet

# 3. Swap in the new build. For main, keep the stage/ and dev/ folders.
mkdir -p "$play/$folder"
if [ "$folder" = "." ]; then
  find "$play" -maxdepth 1 -type f ! -name README.md -delete
else
  rm -rf "${play:?}/$folder"/*
fi
cp build/web/* "$play/$folder/"
touch "$play/.nojekyll"   # serve files as they are, no Jekyll processing

# 4. Commit with the source commit in the message, so you can tell which version is online.
src=$(git rev-parse --short HEAD)
git -C "$play" add -A
git -C "$play" commit --quiet -m "$branch: build of fcad-0@$src" || echo "nothing changed"
git -C "$play" push --quiet
url="https://vvnoah.github.io/fcad-play/"; [ "$folder" != "." ] && url+="$folder/"
echo "online in a minute: $url"
