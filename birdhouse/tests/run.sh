#!/usr/bin/env bash
# Runs tests/test.html in headless Firefox and prints the results.
# Usage: tests/run.sh            → results in the terminal, screenshot in tests/out/
#        tests/run.sh look       → also screenshots of the screens at phone size
cd "$(dirname "$0")/.." || exit 1
mkdir -p tests/out
port=8765
python3 -m http.server "$port" --bind 127.0.0.1 --directory .. >/dev/null 2>&1 &   # serve the fcad folder (for ../look.css), only to this laptop
server=$!
trap 'kill $server' EXIT
sleep 1
profile=$(mktemp -d)   # a throwaway Firefox profile, so your own Firefox is untouched
shot() { firefox --headless --profile "$profile" --window-size="$2" --screenshot "$PWD/tests/out/$1.png" "http://127.0.0.1:$port/birdhouse/$3" >/dev/null 2>&1; }
shot test 900,700 tests/test.html
echo "screenshot: tests/out/test.png"
