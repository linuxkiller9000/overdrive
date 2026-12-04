#!/usr/bin/env bash
# OVERDRIVE test gate: parse check, unit tests, static budgets, headless race.
# One command, one exit code. Run this before any build you hand to anyone.
#
#   tools/test_all.sh
#
# GODOT_HEADLESS overrides the engine path. Exit 0 = all four stages passed.
set -uo pipefail
cd "$(dirname "$0")/.."
HEADLESS="${GODOT_HEADLESS:-$HOME/tools/Godot_v3.6.3-stable_linux_server.64}"
LOG="${TEST_LOG_DIR:-/tmp/overdrive-tests}"
mkdir -p "$LOG"

if [ ! -x "$HEADLESS" ]; then
  echo "[tests] no headless Godot at $HEADLESS"; exit 3
fi

FAIL=0
FAILED_STAGES=""

stage_fail() {
  FAIL=1
  FAILED_STAGES="$FAILED_STAGES $1"
}

echo "=== [1/4] script parse check ==="
"$HEADLESS" --path . -s tests/check_scripts.gd >"$LOG/parse.log" 2>&1
RC=$?
grep -E '\[CheckScripts\]' "$LOG/parse.log" | tail -3
[ $RC -ne 0 ] && stage_fail parse

echo "=== [2/4] unit tests (GUT) ==="
if [ -f .gutconfig.json ]; then
  GUT_ARGS=(-gconfig=res://.gutconfig.json)
else
  GUT_ARGS=(-gdir=res://tests/unit -gexit)
fi
"$HEADLESS" --path . -s addons/gut/gut_cmdln.gd "${GUT_ARGS[@]}" >"$LOG/unit.log" 2>&1
RC=$?
grep -E '^(Scripts|Passing tests|Failing tests|Asserts)|passed [0-9]+ failed' "$LOG/unit.log" | tail -6
[ $RC -ne 0 ] && stage_fail unit

echo "=== [3/4] static budgets (GLES2, lights, roster, routes) ==="
python3 tools/audit_budgets.py >"$LOG/audit.log" 2>&1
RC=$?
tail -2 "$LOG/audit.log"
[ $RC -ne 0 ] && stage_fail audit

echo "=== [4/4] headless race, bot driving (45s cap) ==="
timeout 45 "$HEADLESS" --path . --auto-race-test >"$LOG/race.log" 2>&1
RC=$?
ERRORS=$(grep -c 'SCRIPT ERROR' "$LOG/race.log")
if [ "$RC" -ne 0 ] && [ "$RC" -ne 124 ]; then
  echo "race exited $RC"
  stage_fail race
fi
if [ "$ERRORS" != "0" ]; then
  echo "script errors during the race: $ERRORS"
  grep -m 5 'SCRIPT ERROR' "$LOG/race.log"
  stage_fail race
fi
echo "race: exit $RC (124 = timeout, expected), script errors: $ERRORS"

echo "=== [5/5] floor gate: road collision under the racing line of every career track ==="
# one event per distinct track, so a converter or builder change cannot hide a hole in any of them
declare -A SEEN
for EVF in data/events/*.tres; do
  EV=$(basename "$EVF" .tres)
  TP=$(grep -m1 'track_resource_path' "$EVF" | sed 's/.*= *"\(.*\)".*/\1/')
  [ -z "$TP" ] && TP="$EV"
  [ -n "${SEEN[$TP]:-}" ] && continue
  SEEN[$TP]=1
  OUT=$(timeout 60 "$HEADLESS" --path . tools/floor_gate.tscn -- --event=$EV 2>&1 | grep '\[FloorGate\] res:' | tail -1)
  echo "${OUT:-[FloorGate] $EV no result -> FAIL}"
  case "$OUT" in *PASS) ;; *) stage_fail floor ;; esac
done

echo "=== summary ==="
if [ $FAIL -eq 0 ]; then
  echo "ALL STAGES PASSED (logs in $LOG)"
  exit 0
fi
echo "FAILED STAGES:$FAILED_STAGES (logs in $LOG)"
exit 1
