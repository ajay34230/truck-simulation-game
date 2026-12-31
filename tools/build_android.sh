#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT_BIN="${GODOT_BIN:-godot}"
command -v "$GODOT_BIN" >/dev/null || { echo 'Install Godot and set GODOT_BIN.' >&2; exit 1; }
mkdir -p build
# A build for the public must not have test money and pretend adverts. The package is made with
# --export-debug, so the switch in the game decides. PUBLIC_BUILD=true sets it, and so does the
# "publish" tick of the GitHub workflow.
PUBLIC_BUILD="${PUBLIC_BUILD:-$(python3 -c 'import json,sys; print(str(json.load(open(sys.argv[1])).get("inputs",{}).get("publish",False)).lower())' "${GITHUB_EVENT_PATH:-/nowhere}" 2>/dev/null || echo false)}"
if [ "$PUBLIC_BUILD" = true ]; then
	switch=scripts/test_tools.gd; cp "$switch" build/test_tools.gd.before
	trap 'mv build/test_tools.gd.before "$switch"' EXIT
	sed -i 's/^const PUBLIC: bool = false$/const PUBLIC: bool = true/' "$switch"
	grep -q '^const PUBLIC: bool = true$' "$switch" || { echo 'Could not switch the test tools off.' >&2; exit 1; }
	echo 'Public build: test money and pretend adverts are off.'
fi
"$GODOT_BIN" --headless --editor --import --path . --quit
"$GODOT_BIN" --headless --path . --export-debug 'Android Trial' build/TruckSimulationGame-BeyondRoads.apk
test -s build/TruckSimulationGame-BeyondRoads.apk
ls -lh build/TruckSimulationGame-BeyondRoads.apk
