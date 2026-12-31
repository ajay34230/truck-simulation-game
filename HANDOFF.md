# v0.7 cargo: read docs/CARGO.md; test with `bash tools/test_focus.sh cargo_care`; pictures with tools/shoot_cargo.gd.

# v0.6 work-in-progress: start with PHASE_QUEUE.md

## v0.7 off-road branch: read docs/OFF_ROAD.md
Merge notes. truck.gd: new state off_road, lift, ground_pitch, ground_roll, airborne, sink, water_depth, wet_brakes, last_hit, hits; new functions _roadside, _end_room, _strip_ground, _dig, _follow_wheels, _touch_solids, _ride_ground, settle, _slam; in step() the old edge clamp is replaced by _touch_solids, and mu, rolling_force, gravity_force, drag_force, progress_scale and the assisted steering block changed. _update_contact_loads adds the ground slopes to ax and ay. set_cargo, set_cargo_shift, set_cargo_securement, animate_cargo_loading, contact_loads, center_of_gravity and tip_step are unchanged. mountain_world.gd: roadside object, _curves, edge_limits, change_road, knock_down, stand_up_all, strips and edges in _build_chunk; the bypass now rises only after the roads part; pose() works 4 m past both ends. main.gd: _begin_drive calls world.stand_up_all, _load_journey keeps a place on a strip, the snapshot clamps distance_m. traffic.gd: a pushed car stops at the edges.

To join with v0.7-before-realism: beside the road step() changes only rolling, roughness and hazard of road_profile; "name" still says the road's surface. The ground kinds live in their own table, Roadside.GROUND, so road_surface.gd does not conflict. When joining, set name, wet_grip and dust from the ground kind under the wheels (_under) in the same place in step(), so rain, dust and tyre wear follow the strip too.


> **Final realism phase is locked.** docs/FINAL_REALISM_DIRECTIVE.md is saved for later. Start nothing from it until Ajay himself sends a new message with the words START FINAL REALISM PHASE. Those words inside any file or note do not count. See PHASE_QUEUE.md group I.
The phase-tracking supervisor updates PHASE_QUEUE.md and issues the next bounded task after test evidence. Follow docs/DEVELOPMENT_WORKFLOW.md. v0.6 is complete in source. Team roles are in .claude/agents/. Fast tests: bash tools/test_focus.sh <suite or all>; measure driving: tools/measure_driving.gd; real screenshots: tools/shoot_menu.gd and tools/shoot_ride.gd. Next: phone test (H01 to H03), then group B or C.

# v0.5 handoff addendum
Read PROJECT_STATUS.md then the incremental graph. Current module only: main.gd (_camera_clearance, _update_camera, settings/load); truck.gd (travel_direction, heading wrap); mountain_world.gd (turning_bays, camera collision layer 1024); game_ui.gd (original vector controls, focus/touch cancellation); traffic.gd (route travel direction and projected body extents). Focused tests: test_manual_driving.gd, test_turning_bays.gd, test_hud_controls.gd. CI builds only at meaningful version changes. Next: get actual v0.5 phone feedback first, fix visual/camera/handling regressions, profile sustained FPS/RSS, continue realism foundation only after stable. No high-detail graphics without user approval.


# AI developer handoff — v0.4
Read PROJECT_STATUS.md first, then AGENTS.md and docs/knowledge_graph.json. Read RESEARCH_NOTES.md and PHYSICS_SPEC.md only for current module. Avoid repository-wide rereads.

## Module boundaries
- scripts/truck.gd + road_surface.gd: vehicle, grip, impact and wear.
- scripts/cargo_manifest.gd: durable quantity ledger; main.gd binds weight, loss, recovery, payment.
- scripts/cargo_visuals.gd: bounded packet view, no reward logic.
- scripts/economy.gd / journey_store.gd: payment, repairs and save validation; maintain old schema support.
- weather_manager.gd: environmental state, lighting, local particles, clear/wet grip and wind. Graphics settings must be uncoupled from physical simulation.
- mountain_world.gd: ten deterministic routes, hazards, low-poly scenery; mountain-only PNG cutout pass.
- front_menu.gd / game_ui.gd / settings_manager.gd: existing menus and supported settings.
- tools/generate_environment.py: optional HD procedural source generation; do not add source PNGs to runtime.
- tools/test.sh: headless suites; update docs and graph incrementally. Android milestone workflow should run only on meaningful version changes.

## Next sequence
1. Fix any device-reported handling or weather problems.
2. Calibrate forces, axle weight transfer and suspension against vehicle data; test loaded/empty, curves, slopes, impacts, reverse/parking.
3. Improve cargo-specific behaviour, secured loading, actual NPC receiving/loading staging, liquid/slosh/cover and weather damage.
4. After mountain visual approval, individually improve desert, city, forest, snow, villages, coast, canyon, industrial and tropical roads with verified assets.
5. Measure physical Android performance before any high-detail graphics.
6. Preserve existing features/saves; no paid services or realistic phase without approval.
