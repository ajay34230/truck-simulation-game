# Truck Simulation Game
## Truck Delivery Simulator – Beyond Roads | Mountain Edition v0.2

An original, lightweight, fully offline truck-driving simulator for Godot 4.x. Mountain Edition contains one 10 km Himalayan-inspired region. No other regions or realistic graphics were made.

### Start here for AI handoff
Read [PROJECT.md](PROJECT.md) for completed/remaining tasks, file map, approval gates and next milestone. See [AGENTS.md](AGENTS.md) for the token-saving workflow and [Android build guide](docs/ANDROID_BUILD.md).

### Run
Extract the ZIP, import `project.godot` into Godot 4.8 (tested version), then press F5. The professional menu includes Continue Journey, New Game, Quick Drive, Career, Contracts, World Map, Garage, Achievements, Profile, Settings, Help, Credits and Exit. Continue is enabled only for a valid active saved journey. New Game requires confirmation before deleting career and save slots.

### What is new in v0.2
- Dark automotive menu system, real gameplay-model garage preview, independent upgrades, truck purchase/sale, paint and repair.
- XP/levels, delivery history, achievements, difficulty, career stats, success/failure results with reward/penalty breakdown.
- Quick Drive with owned truck, cargo, start station, traffic, fuel and damage options; no career reward.
- Centralized validated settings with ten categories, 47 live preferences, previews, reset/category cancellation and timed rollback for risky graphics settings. English only; unsupported options are hidden or marked future.
- Three local journey slots, current journey autosave/manual save, validated resume, corruption checks, local export/import and duplicate-reward protection.
- Pause screen with resume, restart, save, map/details/status, settings, recover, abandon and main menu.
- Adjustable HUD/control layout and appearance; phone safe-area insets supported in code, physical-device layout unverified.
- Existing procedural route, three truck models, four career contracts, low-poly art, engine/horn effects, and 250 m streamed chunks retained.

### Controls
W/up accelerator; S/down brake/reverse; A/D or arrows steer; Space handbrake; E collect/deliver; C camera; L headlights; H horn; R recover; Esc pause/back. Mobile uses dedicated hold buttons; simultaneous touch is supported. Brake becomes reverse when held after stopping; use handbrake to hold position.

### Android export
Matching Godot Android templates, Java/Android SDK and debug keystore must be configured in Godot. The `Android Trial` ARM64+ARMv7 landscape export preset and `tools/build_android.sh` are included. GitHub Actions supplied the missing toolchain and successfully built a signed test APK (~54 MiB, ARM64+ARMv7). [Successful Android build](https://github.com/ajay34230/truck-simulation-game/actions/runs/52708896412). 30 FPS default/30 Hz fixed physics is configured, not a measured phone result.

### Tests and handoff
`tools/test.sh` first imports, then runs the driving regression and menu/settings integration tests using separate temporary save directories. See `docs/test-output.txt`, `docs/menu-test-output.txt`, `docs/BENCHMARK.md`, and the subsystem documentation. `python3 tools/update_graph.py` incrementally updates the project knowledge graph. A local Git history is maintained; the repository is intended for the dedicated GitHub project, with status and handoff documents maintained alongside code.
