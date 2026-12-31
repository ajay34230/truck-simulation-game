> **Older page (v0.3 to v0.6), kept for its details.** The present state is in [PROJECT_STATUS.md](PROJECT_STATUS.md), the starting point is [HANDOFF.md](HANDOFF.md).

# Truck Delivery Simulator – Beyond Roads
## Current developer handoff: v0.6 A01–A07 physics source checkpoint

**Current checkpoint:** [PHASE_QUEUE.md](PHASE_QUEUE.md) · [DEVELOPMENT_WORKFLOW.md](docs/DEVELOPMENT_WORKFLOW.md) · [PROJECT_STATUS.md](PROJECT_STATUS.md) · [RESEARCH_NOTES.md](RESEARCH_NOTES.md) · [PHYSICS_SPEC.md](PHYSICS_SPEC.md) · [ASSET_REGISTRY.md](ASSET_REGISTRY.md) · [PERFORMANCE_REPORT.md](PERFORMANCE_REPORT.md) · [TEST_RESULTS.md](TEST_RESULTS.md) · [KNOWN_ISSUES.md](KNOWN_ISSUES.md) · [HANDOFF.md](HANDOFF.md). The v0.3 baseline below remains historical and useful for regression.

The user confirmed the v0.2 Android game worked and approved expanding all ten regions, improved truck controls, physically motivated handling/collisions, traffic and bridge rules, swipable cameras and first-person cockpit. Remain very low poly and fully offline; realistic graphics require separate approval.

### Read first (strict token saving)
1. This file and [status](docs/STATUS.md).
2. [AGENTS.md](AGENTS.md) and the incremental [knowledge graph](docs/knowledge_graph.json).
3. [v0.3 milestone scope](docs/V03_PLAN.md), [handoff](docs/HANDOFF.md), [known limitations](docs/KNOWN_ISSUES.md) and [benchmarks](docs/BENCHMARK.md).
4. Relevant subsystem file only. Do not rescan the entire repository.

### Completed and remaining
| Area | Current work |
|---|---|
| World | Ten 5–10 km procedural corridors, 73 km main roads, 11 separate bridge bypasses, river/gorge geometry, region-themed scenery, surface friction and bounded streaming. Headless geometry and one loaded pickup per region tested. |
| Physics | Mass-based longitudinal dynamics, speed-dependent steering/slip, suspension approximations, contact impulse/separation, cargo/damage/fuel, bridge weight and speed restrictions. Road-coordinate model; not arbitrary rigid-body physics. |
| Traffic | Four densities: none/easy/medium/hard (0/2/4/6 pooled traffic vehicles), following/yield, single-lane bridge direction reservation. |
| Camera and controls | Steering wheel or buttons, pedals, simultaneous camera drag; cabin with actual three mirrors and reverse camera using shared world, reduced auxiliary rendering. |
| Game systems | 13 contracts, all ten region selections, career/garage/Quick Drive, 48 settings, existing progress format and three validated journey slots (region and branch added). |
| Android | v0.3 APK built, signature-verified and published ([APK](https://github.com/ajay34230/truck-simulation-game/releases/download/v0.3-beyond-roads/Truck_Simulation_Game_Beyond_Roads_v0.3.apk)); prior v0.2 APK user confirmed working. Test new APK on real device, collect memory/FPS/thermals and touch feedback. |
| Next | Iterate handling and bridge queue fairness, richer intersections and routes, physical-device profiling. Realistic art, full free-roam chassis physics, advanced AI, weather, trailers, connected worlds and multiplayer are later features. |

### Code map
| Work area | Files |
|---|---|
| Main lifecycle, camera, HUD and integration | scripts/main.gd |
| Region catalog/world/road split | scripts/region_catalog.gd, scripts/mountain_world.gd |
| Vehicle and traffic | scripts/truck.gd, scripts/traffic.gd |
| Cockpit / touch wheel | scripts/cockpit_view.gd, scripts/game_ui.gd |
| Menus and settings | scripts/front_menu.gd, scripts/settings_manager.gd, scripts/settings_ui.gd |
| Career, save validation | scripts/economy.gd, scripts/journey_store.gd |
| Build & tests | tools/test.sh, tools/build_android.sh, tests/, .github/workflows/android-trial.yml |

### Workflow
Incremental graph: `python3 tools/update_graph.py`. Run headless tests before meaningful milestone builds. Record APK size, measured FPS, RAM and signatures separately. No paid tools, assets or unnecessary dependency downloads. Do not overwrite existing v0.2 release. v0.3 uses an independent package ID to preserve installed v0.2 alongside it (app-private saves are not shared); never commit keys. Keep documented known issues accurate.
