# Handoff for the next development agent

## Mandatory workflow
Read `STATUS.md` and `knowledge_graph.json` first, then only the relevant scripts and tests. Do not scan every directory repeatedly. Maintain the graph incrementally with `python3 tools/update_graph.py` and update STATUS after each milestone. Save one commit per meaningful milestone; avoid rebuilding APK after every minor change. Use no paid services or downloaded assets without approval. Do not expand regions/realistic graphics until approved.

## Core contracts
- `mountain_world.gd`: cached shared route and stream lifecycle; `pose(s)` defines position, forward, right, grade and width.
- `truck.gd`: deterministic lightweight road-coordinate simulation, procedural truck visuals. It is intentionally a replaceable implementation with an explicit state interface.
- `traffic.gd`: bounded two-car route proxies, simplified contact damage.
- `economy.gd`: catalog, combined upgrades, rewards, save/load, control configuration.
- `game_ui.gd`: controls, garage, contract setup, dashboard and map. Signals drive scene management.
- `main.gd`: state machine for menu → pickup → drive → complete → garage, camera, adaptive settings, control and sound integration.
- `tests/test_mountain.gd`: system validation. Run from an imported project with isolated user data.

## Next milestone (still lightweight)
1. The signed debug APK has been built and verified via GitHub Actions. Run it on a 3–4 GB Android handset. See [build run](https://github.com/ajay34230/truck-simulation-game/actions/runs/52708896412).
2. Verify real multitouch, pause/resume, UI sizes, audio, phone overheating, charging and battery impact.
3. Play all four contracts, review all road bends and tunnel/bridges at actual FPS; test collisions, parking and return routes manually.
4. Measure frame time percentiles, resident memory after 20+ minutes, Android package size, and peak memory at stream transitions. Tune geometry/streaming and graphics presets; do not lower physics rate for one preset.
5. Fix confirmed issues; only then build the milestone APK.

## Later visual upgrade (requires explicit approval)
Keep route pose, contract logic, saves, quality presets, game state and controls unchanged. Substitute detailed truck meshes, interiors, road/material atlases, silhouette mountain assets, baked AO, LOD meshes, billboards and optimized weather effects behind existing visual modules. Use a low preset that retains trial primitives. Benchmark each upgrade before adding the next. Add route-specific asset packs for other regions only after the first region is approved. Extend solver only when needed for true off-road, trailers, complex parking and collisions; retain tests as regressions.

## Repository
Dedicated repository: https://github.com/ajay34230/truck-simulation-game. Use PROJECT.md as the start page, AGENTS.md for operating rules, and docs/ANDROID_BUILD.md for the next milestone. Preserve the original local checkpoint references in PROJECT.md; do not push into unrelated repositories.

## v0.2 menu/settings additions
`front_menu.gd` owns native navigation and confirmation dialogs; `settings_ui.gd` creates one category at a time from `settings_manager.gd`. `main.gd` binds settings to runtime and separates the locked `run_rules` from live graphics/control/audio/HUD settings. `journey_store.gd` provides validated, checksummed atomic local save slots and uses journey IDs to prevent duplicate rewards through `MountainEconomy`. The actual truck node remains the garage preview; no extra 3D copy. `safe_area.gd` maps mobile display insets into canvas coordinates. Use `tests/test_menu_settings.gd` and `tests/test_mountain.gd` in isolated user-data directories. Do not add a visible option until its actual game-system effect is implemented and tested.
