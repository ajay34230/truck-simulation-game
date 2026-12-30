# Truck Delivery Simulator – Beyond Roads
## Project snapshot and AI continuation index

**Checkpoint:** Mountain Edition v0.2 (2026-12-30). This is a lightweight trial, not the final product. Godot 4.8 stable, Compatibility renderer, Android landscape, offline, default 30 FPS and fixed 30 Hz physics. Original source checkpoint: local commit `84ddc0b` (v0.1: `27e0332`).

### Start here (read in this order)
1. This file — scope, completed work, blockers and roadmap.
2. [AGENTS.md](AGENTS.md) — development and token-saving rules.
3. [Incremental symbol graph](docs/knowledge_graph.json) — select the minimum relevant scripts.
4. [Handoff](docs/HANDOFF.md), [known limitations](docs/KNOWN_ISSUES.md) and [validation report](docs/BENCHMARK.md).
5. Only the subsystem reference and tests for your task.

### Completed and remaining
| Area | State | Next action |
|---|---|---|
| One 10 km Himalayan-inspired region | Implemented; simulated traversal tested | Verify all sections on Android |
| 40 deterministic 250 m chunks, terrain corridor, tunnel, bridges, roadside meshes, MultiMesh | Implemented | Measure streaming frame spikes and memory |
| Three trucks, cargo-dependent drive model, gears, brakes, recovery, surface/grade effects, fuel/damage | Lightweight assisted simulation; not full rigid-body off-road physics | Real touch/handling and cargo tests |
| Four delivery contracts, pickup/parking, results, earned coins, XP and upgrades | Implemented; regression tested | Tune balance after device play |
| Garage, professional home/career/profile/achievements/map/help and pause screens | Implemented | Android visual and touch QA |
| Settings categories, 47 validated preferences, recovery rollback | Implemented for supported features | Device graphics and accessibility QA |
| Quick Drive, three journey slots, offline persistence, import/export | Implemented | Android save lifecycle, background/resume QA |
| English localization | English implemented; future translation scaffolding | Add languages only after translation is complete |
| Audio | Original engine/horn loops | Further audio only as needed; no expensive assets |
| Headless automated tests | 18 driving + 98 menu/settings assertions passed previously | Run on fresh checkout and prior to builds |
| Android APK | Built and signature-verified (~54 MiB, ARM64 + ARMv7) | Install and test on a real Android phone |
| Real phone benchmarks | Not measured | Record device, package size, peak RAM, frame time, thermals, 20+ min stability |
| Remaining nine regions | Not started | Explicit user approval after Mountain test |
| Realistic graphics | Not started | Explicit user approval after trial is functional |

### Architecture: find the right file
| Work area | Primary file(s) | Reference |
|---|---|---|
| Lifecycle, dispatch, camera, runtime settings | `scripts/main.gd`, `scenes/main.tscn` | [Handoff](docs/HANDOFF.md) |
| Route pose and chunk streaming | `scripts/mountain_world.gd`, `scripts/traffic.gd` | [world](docs/world.md) |
| Vehicle simulation and procedural mesh | `scripts/truck.gd` | [truck](docs/truck.md) |
| Cargo, economy, ownership, reward/XP | `scripts/economy.gd` | [career](docs/career.md) |
| Journey files, validation and slot management | `scripts/journey_store.gd` | [career](docs/career.md) |
| Home/pause/career/garage navigation | `scripts/front_menu.gd`, `scripts/game_ui.gd` | [menu](docs/menu_ui.md), [HUD](docs/ui.md) |
| Live preference schema and settings UI | `scripts/settings_manager.gd`, `scripts/settings_ui.gd` | [settings](docs/settings.md) |
| Mobile safe area | `scripts/safe_area.gd` | [menu](docs/menu_ui.md) |
| Automated regression | `tests/test_mountain.gd`, `tests/test_menu_settings.gd` | [results](docs/BENCHMARK.md) |
| Build tooling and licenses | `tools/build_android.sh`, `export_presets.cfg` | [build](docs/ANDROID_BUILD.md), [licenses](docs/ASSET_LICENSES.md) |

### Release gates
**Next milestone: phone testing of the signed debug APK.** GitHub Actions built and signature/manifest/ABI-verified the Mountain trial without changing gameplay. [Successful build run](https://github.com/ajay34230/truck-simulation-game/actions/runs/52708896412). Test installation and playability on phone. Do not report the 30 FPS, 30–80 MB or 400–600 MB RAM targets as achieved without measurements.

After trial approval: add remaining 9 regions, totaling approximately 73 km across all ten. Preserve the streaming route API. Planned regions: Himalayan mountain 10 km (current), desert 8, city 5, forest 7, snow mountains 8, villages 6, coast 8, rocky canyon 7, industrial 5, tropical hills 9. Only subsequently introduce optional realistic exterior/interior models, materials, lighting, optimized weather, LOD, atlas and billboard layers. Keep the low-poly mode available.

### Handoff maintenance
Update `docs/STATUS.md`, this project checklist, `docs/KNOWN_ISSUES.md` and benchmark evidence when their state changes. Run `python3 tools/update_graph.py` following script changes; it regenerates only changed symbol entries. Document new interfaces and test results. Preserve user saves and meaningful Git commit checkpoints. Never silently enable unsupported settings or add unapproved paid tools.
