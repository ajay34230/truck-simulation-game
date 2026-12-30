# Validation report — Mountain Edition v0.2

Linux Godot 4.8 headless; Compatibility project; 30 Hz driving logic. No rendered Android/physical-device measurements. Source archive is deliberately small. APK size was subsequently measured on GitHub Actions; phone memory/FPS remain unverified.

- `test-output.txt`: full 10 km route for all three loaded trucks, route/chunk checks, gear/recovery, parking, deliveries, rewards, saving and garage regression.
- `menu-test-output.txt`: categories and defaults, home navigation, graphics confirmation/rollback, persistent settings, functional bindings, journey slots, continue, paused state, delivery completion, XP, duplicate ID rejection, independent upgrades and Quick Drive.
- `settings.md`, `menu_ui.md` and `career.md`: subsystem checks and documented interfaces.

The configured 20/30/45/60 FPS render caps do not change fixed driving tick rate. Performance claims require real-device render frame times, thermals, peak RAM, Android package size and touch tests. Next milestone is device installation and profiling; do not begin realistic graphics before approval.

Final v0.2 run: 18 driving regression assertions and 98 menu/settings assertions passed (116 total, zero failures). These include 47 settings defaults, ten category navigation checks, runtime previews and actual save/economy integration. Subsystem smoke tests are documented separately and are not added to this total.

## GitHub Actions export (2026-12-30)

- [Successful build #2](https://github.com/ajay34230/truck-simulation-game/actions/runs/52708896412). Both regression suites reported zero failures.
- Signed debug APK: runner reported 54 MiB; application ID com.beyondroads.trucksimulation, version 0.2.0-mountain (2).
- Minimum SDK 24, target SDK 36, ARM64 and ARMv7 native libraries present. Signature v2/v3 verified successfully.
- Android installation, real-world driving, FPS, RAM, thermals, battery and touch response remain untested.

## v0.3 headless regression
- Mountain loaded trucks: 500 / 2200 / 4800 kg each completed 10 km; heavy selected actual bypasses. 18 regression assertions passed including collision, recovery, parking, rewards and garage.
- 99 menu/settings checks passed (48 settings), 63 region routing/save/restore checks passed, and ten loaded 500 kg pickup traversals completed all regional routes with no simulated damage, positive fuel, maximum 6 loaded chunks.
- Geometry suite confirmed 73,000 m main corridors, 11 diverging/rejoining bypass paths and bounded streaming. See docs/world.md.
- Cockpit/input headless smoke passed; GPU camera feed render and phone touch are not measured.
- 14 focused vehicle/traffic dynamics checks passed, including load-dependent acceleration and braking, a 22.01 km/h bridge peak for a 22 km/h limit, overweight blocking, valid bypass rejoin, 0/2/4/6 traffic slots, closing-contact damage and opposing-vehicle yield/stop/resume. Total 204 counted checks plus geometry suite and cockpit smoke. See docs/truck.md and v0.3 test logs. No actual v0.3 device FPS, RAM, thermals, or battery data yet.
