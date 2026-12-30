# Truck Simulation Game — Beyond Roads
## v0.3 Ten Regions Trial | Android / Godot 4.8

Original low-poly offline truck-delivery simulator. Ten distinct environments (73 km main roads), 11 bridge bypasses, 3 trucks, 13 career contracts, garage, Quick Drive, persistent settings and local journey slots. Existing v0.2 Mountain APK was confirmed working by the user; v0.3 is the next test milestone.

### Download Android trial
[Direct APK](https://github.com/ajay34230/truck-simulation-game/releases/download/v0.3-beyond-roads/Truck_Simulation_Game_Beyond_Roads_v0.3.apk) · [Release](https://github.com/ajay34230/truck-simulation-game/releases/tag/v0.3-beyond-roads) · [Successful CI run](https://github.com/ajay34230/truck-simulation-game/actions/runs/52716171821). Size approximately 54 MiB; Android 7.0+; debug-signed; physical device performance pending.

### Run
Open project.godot in Godot 4.8 stable (Compatibility renderer), press F5. Landscape phones: select a region in Quick Drive or choose a contract. Steering wheel or classic buttons in Settings > Controls. Accelerator, brake/reverse, handbrake, horn and camera. Swipe the free screen area to look around. In cabin mode, the left/central/right cameras show live world feeds; the reverse dashboard appears in reverse. Follow road signs, give way on occupied single-lane bridges, obey speed/weight restrictions and take the bypass before the fork.

Desktop: W/up accelerate, S/down brake/reverse, A/D/left/right steer, Space handbrake, E action/bypass, C camera, L headlights, R recover, H horn, Esc pause. Right mouse drag to look.

### Build
Use the Android Trial export preset and `bash tools/build_android.sh` (official matching Android templates, Java/SDK required). CI workflow builds and signature-verifies milestone APKs. v0.3 uses a separate application ID to coexist with the existing v0.2 trial. The source is designed for 30 FPS; actual phone performance needs measurement.

### AI handoff
Read [PROJECT.md](PROJECT.md), [AGENTS.md](AGENTS.md), [STATUS](docs/STATUS.md), [knowledge graph](docs/knowledge_graph.json), [handoff](docs/HANDOFF.md), [tests/benchmarks](docs/BENCHMARK.md), [Android guide](docs/ANDROID_BUILD.md), [known issues](docs/KNOWN_ISSUES.md) and [licenses](docs/ASSET_LICENSES.md). `bash tools/test.sh` runs headless regression; `python3 tools/update_graph.py` updates only changed symbol entries. No realistic graphics until approved.
