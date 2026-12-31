> **2026-12-31: the newest work is on branch `v0.7-before-realism`. Start with [HANDOFF.md there](https://github.com/ajay34230/truck-simulation-game/blob/v0.7-before-realism/HANDOFF.md).** This branch (main) still holds the v0.5 game with early v0.6 steps, and the owner's art in `docs/source_art`. The text below describes that older state.

# v0.6 work-in-progress: start with PHASE_QUEUE.md
The phase-tracking supervisor updates PHASE_QUEUE.md and issues the next bounded task after test evidence. Follow docs/DEVELOPMENT_WORKFLOW.md. Do not rebuild APK per task; retain v0.5 public test package until v0.6 A16 release gate.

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
