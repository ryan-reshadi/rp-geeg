#!/usr/bin/env bash
# Verification gate: parse/import sweep, headless smoke run, then the test scene.
# Each step's log is kept; failures are reported from the log, not swallowed.

set -uo pipefail

GODOT="${GODOT:-/c/Users/ryanr/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe}"
PROJECT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -W 2>/dev/null)"
if [ -z "$PROJECT" ]; then
  PROJECT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fi
LOGS="${TMPDIR:-/tmp}/rpgeeg-verify"
mkdir -p "$LOGS"
STATUS=0
STEP_TIMEOUT="${STEP_TIMEOUT:-240}"

echo "== engine =="
"$GODOT" --version || STATUS=1

echo "== 1/3 parse and import sweep =="
timeout "$STEP_TIMEOUT" "$GODOT" --headless --path "$PROJECT" --editor --quit >"$LOGS/import.log" 2>&1
IMPORT_CODE=$?
ERRORS=$(grep -cE "SCRIPT ERROR|Parse Error|Failed to load script" "$LOGS/import.log" 2>/dev/null || true)
echo "exit=$IMPORT_CODE script_errors=$ERRORS log=$LOGS/import.log"
if [ "$ERRORS" != "0" ]; then
  grep -E "SCRIPT ERROR|Parse Error|Failed to load script" "$LOGS/import.log" | head -30
  STATUS=1
fi

echo "== 2/3 headless smoke run =="
timeout "$STEP_TIMEOUT" "$GODOT" --headless --path "$PROJECT" --quit-after 300 >"$LOGS/smoke.log" 2>&1
SMOKE_CODE=$?
SMOKE_ERRORS=$(grep -cE "SCRIPT ERROR|Parse Error|Failed to load" "$LOGS/smoke.log" 2>/dev/null || true)
echo "exit=$SMOKE_CODE script_errors=$SMOKE_ERRORS log=$LOGS/smoke.log"
if [ "$SMOKE_ERRORS" != "0" ] || [ "$SMOKE_CODE" != "0" ]; then
  grep -E "SCRIPT ERROR|Parse Error|Failed to load|ERROR" "$LOGS/smoke.log" | head -30
  STATUS=1
fi

echo "== 3/3 headless tests =="
timeout "$STEP_TIMEOUT" "$GODOT" --headless --path "$PROJECT" tests/test_runner.tscn >"$LOGS/tests.log" 2>&1
TEST_CODE=$?
echo "exit=$TEST_CODE log=$LOGS/tests.log"
grep -E "TESTS:|FAIL:" "$LOGS/tests.log" | head -40
if [ "$TEST_CODE" != "0" ]; then
  grep -E "SCRIPT ERROR|FAIL:|ERROR" "$LOGS/tests.log" | head -40
  STATUS=1
fi

if [ "$STATUS" = "0" ]; then
  echo "VERIFY: PASS"
else
  echo "VERIFY: FAIL"
fi
exit "$STATUS"
