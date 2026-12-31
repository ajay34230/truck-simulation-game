#!/usr/bin/env bash
# Token-saving test runner: independent suites side by side, short output.
#   bash tools/test_focus.sh powertrain driven_traction   # named suites
#   bash tools/test_focus.sh all                          # every tests/test_*.gd
# Prints one line per suite plus any FAIL / script-error line. Full logs: $LOGS.
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT_BIN="${GODOT_BIN:-godot}"
JOBS="${JOBS:-$(nproc)}"
LOGS="${LOGS:-/tmp/beyond-roads-tests}"
mkdir -p "$LOGS"
if [ "${1:-all}" = all ]; then set -- $(ls tests/test_*.gd | sed 's#tests/test_##;s#\.gd$##'); fi
"$GODOT_BIN" --headless --editor --import --path . --quit >"$LOGS/import.txt" 2>&1 || { echo "IMPORT FAILED"; tail -5 "$LOGS/import.txt"; exit 1; }
# A script that does not parse would leave suites hanging until their time is up.
"$GODOT_BIN" --headless --path . --check-only --script res://scripts/main.gd >"$LOGS/parse.txt" 2>&1
if grep -qE 'Parse Error|Compile Error' "$LOGS/parse.txt"; then echo "SCRIPTS DO NOT PARSE"; grep -A1 'Parse Error' "$LOGS/parse.txt" | head -8; exit 1; fi
run_one() {
	local name="$1" data log start code
	log="$LOGS/$name.txt"; data=$(mktemp -d); start=$(date +%s)
	XDG_DATA_HOME="$data" timeout "${SUITE_TIMEOUT:-240}" "$GODOT_BIN" --headless --path . --script "res://tests/test_$name.gd" >"$log" 2>&1
	code=$?
	rm -rf -- "$data"
	# A script error means assertions may have been skipped, so it counts as a failure.
	if [ $code -eq 0 ] && grep -qE '^(FAIL|SCRIPT ERROR)|Parse Error' "$log"; then code=99; fi
	echo "$([ $code -eq 0 ] && echo ok || echo BAD) $name: $(grep -c '^PASS' "$log") pass, $(grep -c '^FAIL' "$log") fail, exit $code, $(( $(date +%s)-start ))s"
	[ $code -eq 0 ] || grep -nE '^FAIL|SCRIPT ERROR|Parse Error' "$log" | head -12
	return $code
}
export -f run_one; export GODOT_BIN LOGS
printf '%s\n' "$@" | xargs -P "$JOBS" -I{} bash -c 'run_one {}'
