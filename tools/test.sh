#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT_BIN="${GODOT_BIN:-godot}"
TEMP_DATA=$(mktemp -d)
trap 'rm -rf -- "$TEMP_DATA"' EXIT
"$GODOT_BIN" --headless --editor --import --path . --quit
mkdir -p "$TEMP_DATA/driving" "$TEMP_DATA/menu"
XDG_DATA_HOME="$TEMP_DATA/driving" "$GODOT_BIN" --headless --path . --script res://tests/test_mountain.gd
XDG_DATA_HOME="$TEMP_DATA/menu" "$GODOT_BIN" --headless --path . --script res://tests/test_menu_settings.gd
