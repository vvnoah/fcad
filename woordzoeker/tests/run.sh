#!/usr/bin/env bash
# Runs tests/test.html in headless Firefox. Serves the whole fcad folder, so Birdhouse is reachable too.
# Usage: woordzoeker/tests/run.sh   → screenshot in woordzoeker/tests/out/test.png
cd "$(dirname "$0")/../.." || exit 1            # the fcad folder
mkdir -p woordzoeker/tests/out
port=8766
python3 -m http.server "$port" --bind 127.0.0.1 >/dev/null 2>&1 &   # only reachable from this laptop
server=$!
trap 'kill $server' EXIT
sleep 1
profile=$(mktemp -d)                             # throwaway Firefox profile: your own Firefox is untouched
firefox --headless --profile "$profile" --window-size=1200,700 --screenshot "$PWD/woordzoeker/tests/out/test.png" \
  "http://127.0.0.1:$port/woordzoeker/tests/test.html" >/dev/null 2>&1
# step 2, same profile so the same browser storage: what a later visit (and Birdhouse) sees
firefox --headless --profile "$profile" --window-size=1200,700 --screenshot "$PWD/woordzoeker/tests/out/after.png" \
  "http://127.0.0.1:$port/woordzoeker/tests/after.html" >/dev/null 2>&1
echo "screenshots: woordzoeker/tests/out/test.png and after.png"
