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
mkdir -p "$TEMP_DATA/regions"
XDG_DATA_HOME="$TEMP_DATA/regions" "$GODOT_BIN" --headless --path . --script res://tests/test_regions.gd
mkdir -p "$TEMP_DATA/region_driving"
XDG_DATA_HOME="$TEMP_DATA/region_driving" "$GODOT_BIN" --headless --path . --script res://tests/test_region_driving.gd
mkdir -p "$TEMP_DATA/world_geometry"
XDG_DATA_HOME="$TEMP_DATA/world_geometry" "$GODOT_BIN" --headless --path . --script res://tests/test_world_geometry.gd
mkdir -p "$TEMP_DATA/vehicle_dynamics"
XDG_DATA_HOME="$TEMP_DATA/vehicle_dynamics" "$GODOT_BIN" --headless --path . --script res://tests/test_vehicle_dynamics.gd
