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
mkdir -p "$TEMP_DATA/realism" "$TEMP_DATA/weather"
XDG_DATA_HOME="$TEMP_DATA/realism" "$GODOT_BIN" --headless --path . --script res://tests/test_realism_foundation.gd
XDG_DATA_HOME="$TEMP_DATA/weather" "$GODOT_BIN" --headless --path . --script res://tests/test_weather.gd
mkdir -p "$TEMP_DATA/realism_integration"
XDG_DATA_HOME="$TEMP_DATA/realism_integration" "$GODOT_BIN" --headless --path . --script res://tests/test_realism_integration.gd
mkdir -p "$TEMP_DATA/careful"
XDG_DATA_HOME="$TEMP_DATA/careful" "$GODOT_BIN" --headless --path . --script res://tests/test_careful_mountain.gd
mkdir -p "$TEMP_DATA/manual"
XDG_DATA_HOME="$TEMP_DATA/manual" "$GODOT_BIN" --headless --path . --script res://tests/test_manual_driving.gd
mkdir -p "$TEMP_DATA/hud"
XDG_DATA_HOME="$TEMP_DATA/hud" "$GODOT_BIN" --headless --path . --script res://tests/test_hud_controls.gd
mkdir -p "$TEMP_DATA/bays"
XDG_DATA_HOME="$TEMP_DATA/bays" "$GODOT_BIN" --headless --path . --script res://tests/test_turning_bays.gd

mkdir -p "$TEMP_DATA/load" "$TEMP_DATA/traction"
XDG_DATA_HOME="$TEMP_DATA/load" "$GODOT_BIN" --headless --path . --script res://tests/test_vehicle_loads.gd
XDG_DATA_HOME="$TEMP_DATA/traction" "$GODOT_BIN" --headless --path . --script res://tests/test_driven_traction.gd
mkdir -p "$TEMP_DATA/lateral" "$TEMP_DATA/brake"
XDG_DATA_HOME="$TEMP_DATA/lateral" "$GODOT_BIN" --headless --path . --script res://tests/test_lateral_grip.gd
XDG_DATA_HOME="$TEMP_DATA/brake" "$GODOT_BIN" --headless --path . --script res://tests/test_brake_balance.gd
mkdir -p "$TEMP_DATA/powertrain"
XDG_DATA_HOME="$TEMP_DATA/powertrain" "$GODOT_BIN" --headless --path . --script res://tests/test_powertrain.gd
mkdir -p "$TEMP_DATA/simple_menu"
XDG_DATA_HOME="$TEMP_DATA/simple_menu" "$GODOT_BIN" --headless --path . --script res://tests/test_simple_menu.gd
for suite in service_centres gearbox_driving v06_matrix upgrades_service suspension ride_impact_rollover rigid_body_poc turn_and_graphics cargo_care surfaces_and_heat weather_driving road_hazards delivery delivery_stops roadside off_road off_road_trip truck_heat_weather chunk_pieces smooth_play money_and_saves trip_rules traffic stress gear_shown turn_round tilt; do
	mkdir -p "$TEMP_DATA/$suite"
	XDG_DATA_HOME="$TEMP_DATA/$suite" "$GODOT_BIN" --headless --path . --script "res://tests/test_$suite.gd"
done

for name in company extra_coins gates junctions missions road_events road_life truck_extras sounds; do
	mkdir -p "$TEMP_DATA/$name"
	XDG_DATA_HOME="$TEMP_DATA/$name" "$GODOT_BIN" --headless --path . --script "res://tests/test_$name.gd"
done
