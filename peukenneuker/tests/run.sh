#!/usr/bin/env bash
# Run every tests/*_test.gd headless. Usage: tests/run.sh
# A test prints its results; any "WRONG" or "SCRIPT ERROR" line fails the run.
cd "$(dirname "$0")/.." || exit 1
fail=0
for t in tests/*_test.gd; do
  echo "== $t"
  out=$(timeout 60 godot --headless --path . -s "res://$t" 2>&1 | grep -v '^Godot Engine')
  echo "$out"
  grep -qE 'WRONG|SCRIPT ERROR' <<<"$out" && fail=1
done
exit $fail
