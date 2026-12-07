#!/usr/bin/env bash
# Runs tests/test.html (Home: capture, Continue, pin, Ask Fern) in headless Firefox.
# Usage: tests/run.sh   → screenshot in tests/out/test.png (green "ok" lines = good, red WRONG = broken)
cd "$(dirname "$0")/.." || exit 1               # the fcad folder
mkdir -p tests/out
port=8766
python3 -m http.server "$port" --bind 127.0.0.1 >/dev/null 2>&1 &   # only reachable from this laptop
server=$!
trap 'kill $server' EXIT
sleep 1
profile=$(mktemp -d)                             # throwaway Firefox profile: your own Firefox is untouched
firefox --headless --profile "$profile" --window-size=1000,700 --screenshot "$PWD/tests/out/test.png" \
  "http://127.0.0.1:$port/tests/test.html" >/dev/null 2>&1
echo "screenshot: tests/out/test.png"
