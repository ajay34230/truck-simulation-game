> **2026-12-31: the newest work is on branch `v0.7-before-realism`. Start with [HANDOFF.md there](https://github.com/ajay34230/truck-simulation-game/blob/v0.7-before-realism/HANDOFF.md).** This branch (main) still holds the v0.5 game with early v0.6 steps, and the owner's art in `docs/source_art`. The text below describes that older state.

# Truck Simulation Game — Beyond Roads
## v0.5 Driving & Camera Update | Android / Godot 4.8

**Current development source:** v0.6 A01–A07 checkpoints, [phase queue](PHASE_QUEUE.md) and [status](PROJECT_STATUS.md). Latest playable verified release remains v0.5 until complete v0.6 test gate.

Original low-poly offline truck-delivery simulator. Ten distinct environments (73 km main roads), 11 bridge bypasses, 3 trucks, 13 career contracts, garage, Quick Drive, persistent settings and local journey slots. Existing v0.2 Mountain APK was confirmed working by the user; v0.3 is the verified prior milestone. v0.5 adds manual-by-default handling, 61 turning bays, camera clipping protection and original premium low-poly controls without high-detail art.

### v0.5 APK
[Direct APK](https://github.com/ajay34230/truck-simulation-game/releases/download/v0.5-beyond-roads/Truck_Simulation_Game_Beyond_Roads_v0.5.apk) · [Release](https://github.com/ajay34230/truck-simulation-game/releases/tag/v0.5-beyond-roads) · [Successful CI run](https://github.com/ajay34230/truck-simulation-game/actions/runs/52869769879). 56.19 MB; Android 7.0+, ARM64/ARMv7; APK signature verified; phone performance pending.

### Previous verified v0.4 APK
[Direct APK](https://github.com/ajay34230/truck-simulation-game/releases/download/v0.4-beyond-roads/Truck_Simulation_Game_Beyond_Roads_v0.4.apk) · [Release](https://github.com/ajay34230/truck-simulation-game/releases/tag/v0.4-beyond-roads) · [Verified CI run](https://github.com/ajay34230/truck-simulation-game/actions/runs/52767629645). 56.18 MB (53.58 MiB), Android 7.0+, ARM64 and ARMv7. All 269 automated assertions and geometry suite passed in CI. Device FPS and RAM remain unmeasured.

### Previous verified Android trial (v0.3)
[Direct APK](https://github.com/ajay34230/truck-simulation-game/releases/download/v0.3-beyond-roads/Truck_Simulation_Game_Beyond_Roads_v0.3.apk) · [Release](https://github.com/ajay34230/truck-simulation-game/releases/tag/v0.3-beyond-roads) · [Successful CI run](https://github.com/ajay34230/truck-simulation-game/actions/runs/52716171821). Size approximately 54 MiB; Android 7.0+; debug-signed; physical device performance pending.

### Run
Open project.godot in Godot 4.8 stable (Compatibility renderer), press F5. Landscape phones: select a region in Quick Drive or choose a contract. Steering wheel or classic buttons in Settings > Controls. Accelerator, brake/reverse, handbrake, horn and camera. Swipe the free screen area to look around. In cabin mode, the left/central/right cameras show live world feeds; the reverse dashboard appears in reverse. Follow road signs, give way on occupied single-lane bridges, obey speed/weight restrictions and take the bypass before the fork.

Desktop: W/up accelerate, S/down brake/reverse, A/D/left/right steer, Space handbrake, E action/bypass, C camera, L headlights, R recover, H horn, Esc pause. Right mouse drag to look.

### Build
Use the Android Trial export preset and `bash tools/build_android.sh` (official matching Android templates, Java/SDK required). CI workflow builds and signature-verifies milestone APKs. v0.4 uses a separate application ID to coexist with the existing v0.2/v0.3 trials; app-private progress is not automatically shared. The source is designed for 30 FPS; actual phone performance needs measurement.

### v0.4 gameplay
- Brake before marked potholes and speed breakers; inappropriate speeds can damage cargo and suspension.
- Stop in the loading zone, press action, use pause > Delivery details to change the restraint before departure. Stop near any fallen cargo and use the recovery action. Payment includes accepted quantities, condition deductions and a transport fee.
- In Quick Drive select weather and daylight/sunrise/sunset/night. Career weather uses deterministic regional profiles. Graphics weather particles and clouds can be lowered independently of driving physics.
- Garage component condition and individual repairs are available.

### AI handoff
Read [PROJECT_STATUS.md](PROJECT_STATUS.md), [HANDOFF.md](HANDOFF.md), [TEST_RESULTS.md](TEST_RESULTS.md), [ASSET_REGISTRY.md](ASSET_REGISTRY.md), [PROJECT.md](PROJECT.md), [AGENTS.md](AGENTS.md), [STATUS](docs/STATUS.md), [knowledge graph](docs/knowledge_graph.json), [handoff](docs/HANDOFF.md), [tests/benchmarks](docs/BENCHMARK.md), [Android guide](docs/ANDROID_BUILD.md), [known issues](docs/KNOWN_ISSUES.md) and [licenses](docs/ASSET_LICENSES.md). `bash tools/test.sh` runs headless regression; `python3 tools/update_graph.py` updates only changed symbol entries. No realistic graphics until approved.
