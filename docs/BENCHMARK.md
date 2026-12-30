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
