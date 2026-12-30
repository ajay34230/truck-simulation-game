#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT_BIN="${GODOT_BIN:-godot}"
command -v "$GODOT_BIN" >/dev/null || { echo 'Install Godot and set GODOT_BIN.' >&2; exit 1; }
mkdir -p build
"$GODOT_BIN" --headless --editor --import --path . --quit
"$GODOT_BIN" --headless --path . --export-debug 'Android Trial' build/TruckSimulationGame-Mountain.apk
test -s build/TruckSimulationGame-Mountain.apk
ls -lh build/TruckSimulationGame-Mountain.apk
