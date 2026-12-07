#!/usr/bin/env bash
# Runs tests/test.html (Home: capture, Continue, pin, Ask Fern) and tests/schrijf.html in headless Firefox.
# Usage: tests/run.sh   → screenshot in tests/out/test.png (green "ok" lines = good, red WRONG = broken)
cd "$(dirname "$0")/.." || exit 1               # the fcad folder
mkdir -p tests/out
port=8799                                        # not 8766: that is schrijf.py's port
python3 -m http.server "$port" --bind 127.0.0.1 >/dev/null 2>&1 &   # only reachable from this laptop
server=$!
trap 'kill $server' EXIT
sleep 1
profile=$(mktemp -d)                             # throwaway Firefox profile: your own Firefox is untouched
firefox --headless --profile "$profile" --window-size=1000,700 --screenshot "$PWD/tests/out/test.png" \
  "http://127.0.0.1:$port/tests/test.html" >/dev/null 2>&1
echo "screenshot: tests/out/test.png"
# Schrijf: writing offline, sending to the laptop (faked), the conflict copy
firefox --headless --profile "$profile" --window-size=1000,700 --screenshot "$PWD/tests/out/schrijf.png" \
  "http://127.0.0.1:$port/tests/schrijf.html" >/dev/null 2>&1
echo "screenshot: tests/out/schrijf.png"
# Home with example notes in both looks: calm (paper + green) and newspaper
for look in calm krant; do
  firefox --headless --profile "$profile" --window-size=375,760 --screenshot "$PWD/tests/out/$look.png" \
    "http://127.0.0.1:$port/tests/krant.html?look=${look/calm/}" >/dev/null 2>&1
done
echo "screenshots: tests/out/calm.png and krant.png"
