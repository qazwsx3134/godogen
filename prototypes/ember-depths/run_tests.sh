#!/usr/bin/env bash
# Unit (L1): ./run_tests.sh logic    Battle smoke (L2): ./run_tests.sh battle    All: ./run_tests.sh
cd "$(dirname "$0")"
GODOT="${GODOT_BIN:-godot}"
suites=("${@:-logic battle}")
status=0
for s in ${suites[@]}; do
  log=$(timeout 240 "$GODOT" --headless --fixed-fps 60 --path . --script "res://tests/test_$s.gd" 2>&1)
  echo "$log" | grep -E "PASSED|FAILED|FAIL:|SCRIPT ERROR|Parse Error|timed out" || { echo "$log" | tail -20; status=1; }
  echo "$log" | grep -q "PASSED" || status=1
done
exit $status
