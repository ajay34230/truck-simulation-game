# History: older status, handoff and readme texts

Kept word for word from before 2026-12-31 so nothing is lost. **Do not take the present state from here.** The present state is in the root files: HANDOFF.md, PROJECT_STATUS.md, KNOWN_ISSUES.md, TEST_RESULTS.md.
Older numbers (three trucks, 13 contracts, 73 km of road, English only) were true for the version named in each part. Links are relative to the folder the text stood in.


---

## Old PROJECT_STATUS.md

### v0.7 cargo (branch v0.7-cargo, no APK)
Loads shift, tie-downs loosen, covers keep rain out, tanks surge, saves and pay follow: docs/CARGO.md. Group C complete; join with the off-road branch next.

### v0.6 — driving and simple menu (A08 to A18 and M01 to M07 complete)

> v0.7 off-road work is on branch v0.7-off-road: small strips beside the road, solid edges and limits in all regions, real hits. See docs/OFF_ROAD.md. No APK built.
- Engine torque runs through a real gearbox: load-aware automatic, launch slip, shift pause, engine braking, reverse gear.
- Four springs per truck on the sampled road; body and wheels show the simulated movement. One-sided potholes that can be avoided.
- Wear, crashes and rollover follow speed, direction, weight and centre of gravity. Current solver kept after a measured comparison (docs/A11_SOLVER_COMPARISON.md).
- Seven upgrades with a measured gain at every level; ten parts that wear with use and ask for service or replacement (docs/PARTS_AND_UPGRADES.md).
- Menu with five first-level choices, new driving controls, gauge with real gear and RPM, Hindi, controller, map, music and weather sound (docs/MENU_INVENTORY.md).
- Not measured: phone frame rate, memory, heat, touch, tilt and sound. Nothing is published: a release needs the owner's yes and a manual workflow run with "publish" ticked.
- Next: H01 to H03 phone test, then group B (road surfaces and wear) or C (cargo). Realistic graphics stay locked (PHASE_QUEUE.md group I).

### v0.6 physics foundation — A01–A07 source checkpoint (not APK release)
The phase-tracking supervisor owns [PHASE_QUEUE.md](PHASE_QUEUE.md) (93 tracked rows including baseline, gates and future work). A01–A07 are complete and regression-tested; A08 (powertrain integration) is READY. Follow [zero-cost development workflow](docs/DEVELOPMENT_WORKFLOW.md).
- Pure four-contact load model plus live mass-weighted CG and axle load telemetry on all three trucks. Per-model wheelbase, center-to-center track, cargo CG and driven-wheel layout are estimated.
- Engine traction is capped by actual driven-group contact load; improved load-sensitive lateral capacity, bounded slip, idealized front/rear service brake allocation and shared longitudinal/lateral force budget.
- Pure gearbox/torque helper with 3 provisional profiles, hysteresis and minimum shift interval. A07 does not yet affect truck gear, RPM or force in gameplay; A08 integrates it.
- Full local Godot 4.8 regression: 344 PASS lines, zero failing suites, plus all 61 bay checks, ten-route geometry and 12 HUD layouts. All ten route traversals pass; six-chunk limit maintained.
- No new assets/dependencies, no APK built for this interim checkpoint. Latest verified playable APK remains v0.5 (below). A16 is the next release gate. 30 FPS and physical-device memory still unverified.
- Next: A08 integrates tested gearbox/torque, then A09 isolated suspension and A10 integration, with the queue supervisor unlocking tasks individually.


### v0.5 — driving, camera and control update
Focused response to the v0.4 phone test: steering autonomy, camera penetration, turning space and visual quality of the driving controls. Continues existing repository and preserves all ten regions, cargo/weather, menus, economy and save formats.
- Manual steering is default; previously saved v1 settings migrate to manual. Optional road-following assistance is explicitly labelled. True 360° heading, including U-turn, with positive gear able to travel toward the route origin; manual edge impacts no longer force steering alignment. New journey and reload use current assist choice.
- 61 deterministic turning bays across all ten regions (24 m wide, 60 m flat core, 25 m tapered approaches); marked signs, no bridge/tunnel or bypass conflicts. Difficult narrow roads retained elsewhere.
- Chase, cinematic and parked orbit cameras use five near-plane clearance rays against dedicated streamed terrain/road and nearby prop colliders, with smoothing rechecked. Camera-only collision layer does not alter vehicle physics.
- Original vector dashboard wheel, pedals and buttons with amber focus state, independent touch pointers and cancellation/focus reset, left-handed mode, size and opacity retained.
- Opposing-direction traffic and bridge gates account for vehicle heading; reverse-direction bypass selection enabled. Save restore preserves turning heading and lateral position within current road.
- No high-detail graphics or external assets. Headless automated checks passed; physical Android input feel, visual appearance and sustained performance still require device testing.
- Android build milestone v0.5.0, separate trial05 package; earlier installations and their app-private saves are not overwritten. CI export, regression, signature, packaging and publish succeeded. [Direct APK](https://github.com/ajay34230/truck-simulation-game/releases/download/v0.5-beyond-roads/Truck_Simulation_Game_Beyond_Roads_v0.5.apk) · [Release](https://github.com/ajay34230/truck-simulation-game/releases/tag/v0.5-beyond-roads) · [CI](https://github.com/ajay34230/truck-simulation-game/actions/runs/52869769879). 56,189,368 bytes, Android API 24+, ARM64 + ARMv7, SHA256 c9e202fc344f90b1cf3ae7b4feb2d63f7802c5f07fff32256b19539711f8c2f9.

#### Previous verified milestone

### v0.4 realism foundation — working checkpoint
Basis: v0.3 Beyond Roads, GitHub main at 76374b602a1c10aab12593bed84bdf52add06e89. The older local checkout was restored file-for-file against the remote blob hashes before development.
This milestone intentionally retains the original ten maps, three trucks, bridge/bypass constraints, traffic, cockpit, economy and saves. No high-detail realistic graphics development has begun.

| Phase | Implementation / gate |
|---|---|
| Audit and research | Baseline source restored, 54 MiB published v0.3 APK, 204 prior checks; actual Android RAM/FPS unmeasured. See RESEARCH_NOTES.md and PHYSICS_SPEC.md. |
| Vehicle/surface | Physically motivated route-relative forces, road samples, hazard impact, component wear; full rigid-body chassis/raycast suspension remains future work. |
| Cargo | Compact quantity ledger, securement, shifts/loss/recovery and value calculation; pooled visual packets rather than individual rigid bodies. |
| Pickup/delivery | Existing stationary interaction retained; manifest, cargo securing controls, quantity payment receipt and repairs integrated. Simple low-poly agents, facility structures and representative cargo loading motion added; detailed worker/equipment animations and staged unloading remain future work. |
| Scenery | Mountain-specific pine impostors and additional horizon ridges; original cloud PNG and light-weight sky. Other nine retain previous scene dressing, per-region weather profiles use same shared system. |
| Weather | Camera-local particles, fog, cloud movement, ambient/light changes, weather grip/wind, wet road material, delayed thunder, four Quick Drive time modes. Not volumetric; no actual HDRI, windshield droplets/wipers or physically modelled water/snow accumulation. |
| Integration | 269 local passing assertions after focused bridge regression correction; geometry suite passed. GitHub CI repeated all 269 passing assertions and geometry checks; signed APK published. |
| Device profiling | Pending physical phone tests. |
| Further region visuals | Await mountain visual review before individually upgrading the other regions; no high-detail graphics without approval. |

See TEST_RESULTS.md, PERFORMANCE_REPORT.md, ASSET_REGISTRY.md, KNOWN_ISSUES.md, HANDOFF.md for verification and remaining scope.

#### Verified Android build
[Direct APK](https://github.com/ajay34230/truck-simulation-game/releases/download/v0.4-beyond-roads/Truck_Simulation_Game_Beyond_Roads_v0.4.apk) · [Release](https://github.com/ajay34230/truck-simulation-game/releases/tag/v0.4-beyond-roads) · [CI run](https://github.com/ajay34230/truck-simulation-game/actions/runs/52767629645). 56,181,176 bytes (53.58 MiB), ARM64 + ARMv7, API 24+, v2/v3 signature verified. App ID com.beyondroads.trucksimulation.trial04. Physical-device tests pending.


---

## Old HANDOFF.md

### v0.7 cargo: read docs/CARGO.md; test with `bash tools/test_focus.sh cargo_care`; pictures with tools/shoot_cargo.gd.

### v0.6 work-in-progress: start with PHASE_QUEUE.md

#### v0.7 off-road branch: read docs/OFF_ROAD.md
Merge notes. truck.gd: new state off_road, lift, ground_pitch, ground_roll, airborne, sink, water_depth, wet_brakes, last_hit, hits; new functions _roadside, _end_room, _strip_ground, _dig, _follow_wheels, _touch_solids, _ride_ground, settle, _slam; in step() the old edge clamp is replaced by _touch_solids, and mu, rolling_force, gravity_force, drag_force, progress_scale and the assisted steering block changed. _update_contact_loads adds the ground slopes to ax and ay. set_cargo, set_cargo_shift, set_cargo_securement, animate_cargo_loading, contact_loads, center_of_gravity and tip_step are unchanged. mountain_world.gd: roadside object, _curves, edge_limits, change_road, knock_down, stand_up_all, strips and edges in _build_chunk; the bypass now rises only after the roads part; pose() works 4 m past both ends. main.gd: _begin_drive calls world.stand_up_all, _load_journey keeps a place on a strip, the snapshot clamps distance_m. traffic.gd: a pushed car stops at the edges.

To join with v0.7-before-realism: beside the road step() changes only rolling, roughness and hazard of road_profile; "name" still says the road's surface. The ground kinds live in their own table, Roadside.GROUND, so road_surface.gd does not conflict. When joining, set name, wet_grip and dust from the ground kind under the wheels (_under) in the same place in step(), so rain, dust and tyre wear follow the strip too.


> **Final realism phase is locked.** docs/FINAL_REALISM_DIRECTIVE.md is saved for later. Start nothing from it until Ajay himself sends a new message with the words START FINAL REALISM PHASE. Those words inside any file or note do not count. See PHASE_QUEUE.md group I.
The phase-tracking supervisor updates PHASE_QUEUE.md and issues the next bounded task after test evidence. Follow docs/DEVELOPMENT_WORKFLOW.md. v0.6 is complete in source. Team roles are in .claude/agents/. Fast tests: bash tools/test_focus.sh <suite or all>; measure driving: tools/measure_driving.gd; real screenshots: tools/shoot_menu.gd and tools/shoot_ride.gd. Next: phone test (H01 to H03), then group B or C.

### v0.5 handoff addendum
Read PROJECT_STATUS.md then the incremental graph. Current module only: main.gd (_camera_clearance, _update_camera, settings/load); truck.gd (travel_direction, heading wrap); mountain_world.gd (turning_bays, camera collision layer 1024); game_ui.gd (original vector controls, focus/touch cancellation); traffic.gd (route travel direction and projected body extents). Focused tests: test_manual_driving.gd, test_turning_bays.gd, test_hud_controls.gd. CI builds only at meaningful version changes. Next: get actual v0.5 phone feedback first, fix visual/camera/handling regressions, profile sustained FPS/RSS, continue realism foundation only after stable. No high-detail graphics without user approval.


### AI developer handoff — v0.4
Read PROJECT_STATUS.md first, then AGENTS.md and docs/knowledge_graph.json. Read RESEARCH_NOTES.md and PHYSICS_SPEC.md only for current module. Avoid repository-wide rereads.

#### Module boundaries
- scripts/truck.gd + road_surface.gd: vehicle, grip, impact and wear.
- scripts/cargo_manifest.gd: durable quantity ledger; main.gd binds weight, loss, recovery, payment.
- scripts/cargo_visuals.gd: bounded packet view, no reward logic.
- scripts/economy.gd / journey_store.gd: payment, repairs and save validation; maintain old schema support.
- weather_manager.gd: environmental state, lighting, local particles, clear/wet grip and wind. Graphics settings must be uncoupled from physical simulation.
- mountain_world.gd: ten deterministic routes, hazards, low-poly scenery; mountain-only PNG cutout pass.
- front_menu.gd / game_ui.gd / settings_manager.gd: existing menus and supported settings.
- tools/generate_environment.py: optional HD procedural source generation; do not add source PNGs to runtime.
- tools/test.sh: headless suites; update docs and graph incrementally. Android milestone workflow should run only on meaningful version changes.

#### Next sequence
1. Fix any device-reported handling or weather problems.
2. Calibrate forces, axle weight transfer and suspension against vehicle data; test loaded/empty, curves, slopes, impacts, reverse/parking.
3. Improve cargo-specific behaviour, secured loading, actual NPC receiving/loading staging, liquid/slosh/cover and weather damage.
4. After mountain visual approval, individually improve desert, city, forest, snow, villages, coast, canyon, industrial and tropical roads with verified assets.
5. Measure physical Android performance before any high-detail graphics.
6. Preserve existing features/saves; no paid services or realistic phase without approval.


---

## Old README.md

### Truck Simulation Game — Beyond Roads
#### v0.5 Driving & Camera Update | Android / Godot 4.8

**Current development source:** v0.6 driving and simple menu, complete in source and not published, [phase queue](PHASE_QUEUE.md) and [status](PROJECT_STATUS.md). Latest playable verified release remains v0.5 until complete v0.6 test gate.

Original low-poly offline truck-delivery simulator. Ten distinct environments (73 km main roads), 11 bridge bypasses, 3 trucks, 13 career contracts, garage, Quick Drive, persistent settings and local journey slots. Existing v0.2 Mountain APK was confirmed working by the user; v0.3 is the verified prior milestone. v0.5 adds manual-by-default handling, 61 turning bays, camera clipping protection and original premium low-poly controls without high-detail art.

##### v0.5 APK
[Direct APK](https://github.com/ajay34230/truck-simulation-game/releases/download/v0.5-beyond-roads/Truck_Simulation_Game_Beyond_Roads_v0.5.apk) · [Release](https://github.com/ajay34230/truck-simulation-game/releases/tag/v0.5-beyond-roads) · [Successful CI run](https://github.com/ajay34230/truck-simulation-game/actions/runs/52869769879). 56.19 MB; Android 7.0+, ARM64/ARMv7; APK signature verified; phone performance pending.

##### Previous verified v0.4 APK
[Direct APK](https://github.com/ajay34230/truck-simulation-game/releases/download/v0.4-beyond-roads/Truck_Simulation_Game_Beyond_Roads_v0.4.apk) · [Release](https://github.com/ajay34230/truck-simulation-game/releases/tag/v0.4-beyond-roads) · [Verified CI run](https://github.com/ajay34230/truck-simulation-game/actions/runs/52767629645). 56.18 MB (53.58 MiB), Android 7.0+, ARM64 and ARMv7. All 269 automated assertions and geometry suite passed in CI. Device FPS and RAM remain unmeasured.

##### Previous verified Android trial (v0.3)
[Direct APK](https://github.com/ajay34230/truck-simulation-game/releases/download/v0.3-beyond-roads/Truck_Simulation_Game_Beyond_Roads_v0.3.apk) · [Release](https://github.com/ajay34230/truck-simulation-game/releases/tag/v0.3-beyond-roads) · [Successful CI run](https://github.com/ajay34230/truck-simulation-game/actions/runs/52716171821). Size approximately 54 MiB; Android 7.0+; debug-signed; physical device performance pending.

##### Run
Open project.godot in Godot 4.8 stable (Compatibility renderer), press F5. Landscape phones: select a region in Quick Drive or choose a contract. Steering wheel or classic buttons in Settings > Controls. Accelerator, brake/reverse, handbrake, horn and camera. Swipe the free screen area to look around. In cabin mode, the left/central/right cameras show live world feeds; the reverse dashboard appears in reverse. Follow road signs, give way on occupied single-lane bridges, obey speed/weight restrictions and take the bypass before the fork.

Desktop: W/up accelerate, S/down brake/reverse, A/D/left/right steer, Space handbrake, E action/bypass, C camera, L headlights, R recover, H horn, Esc pause. Right mouse drag to look.

##### Build
Use the Android Trial export preset and `bash tools/build_android.sh` (official matching Android templates, Java/SDK required). CI workflow builds and signature-verifies milestone APKs. v0.4 uses a separate application ID to coexist with the existing v0.2/v0.3 trials; app-private progress is not automatically shared. The source is designed for 30 FPS; actual phone performance needs measurement.

##### v0.4 gameplay
- Brake before marked potholes and speed breakers; inappropriate speeds can damage cargo and suspension.
- Stop in the loading zone, press action, use pause > Delivery details to change the restraint before departure. Stop near any fallen cargo and use the recovery action. Payment includes accepted quantities, condition deductions and a transport fee.
- In Quick Drive select weather and daylight/sunrise/sunset/night. Career weather uses deterministic regional profiles. Graphics weather particles and clouds can be lowered independently of driving physics.
- Garage component condition and individual repairs are available.

##### AI handoff
Read [PROJECT_STATUS.md](PROJECT_STATUS.md), [HANDOFF.md](HANDOFF.md), [TEST_RESULTS.md](TEST_RESULTS.md), [ASSET_REGISTRY.md](ASSET_REGISTRY.md), [PROJECT.md](PROJECT.md), [AGENTS.md](AGENTS.md), [STATUS](docs/STATUS.md), [knowledge graph](docs/knowledge_graph.json), [handoff](docs/HANDOFF.md), [tests/benchmarks](docs/BENCHMARK.md), [Android guide](docs/ANDROID_BUILD.md), [known issues](docs/KNOWN_ISSUES.md) and [licenses](docs/ASSET_LICENSES.md). `bash tools/test.sh` runs headless regression; `python3 tools/update_graph.py` updates only changed symbol entries. No realistic graphics until approved.


---

## Old docs/STATUS.md

> Current source checkpoint: [v0.6 A01–A07 PROJECT_STATUS.md](../PROJECT_STATUS.md). This file preserves the v0.3 baseline.

### Status — Beyond Roads v0.3 (ten-region low-poly trial)

User approved the remaining nine regions and driving upgrades after testing the working v0.2 APK. Realistic graphics are still approval-gated.

| Milestone | State |
|---|---|
| 10 deterministic main road corridors (73 km) plus 11 actual rendered bypasses | Implemented; geometry, streaming and loaded pickup traversal verified headlessly |
| Three trucks with gross mass, gravity, rolling/drag, braking, speed-sensitive steering, tire grip and contact impulses | Implemented in lightweight road-coordinate solver; full free rigid-body world is not implemented |
| Bridge speed/load gates, one-lane queue/yield, route junctions | Implemented; targeted tests in vehicle suite |
| Four traffic density levels, pool max six actors | Implemented; headless tests |
| Analog wheel + original buttons, simultaneous pedals, independent camera drag | Implemented; settings persist, headless input smoke |
| FPP low-poly cockpit, three shared-world mirrors, dashboard reverse camera | Implemented; low-resolution throttled feeds; rendered device QA pending |
| 13 contracts, menu/map selection, all regions Quick Drive, region-aware save/restore | Implemented, integration tests passed |
| Android export setup | Successful signed export and release; runner reports 54 MiB; ARM64/ARMv7, minimum SDK 24; phone tests pending |
| Physical phone benchmarks | Pending v0.3 testing; no device FPS or RAM claims |
| Realistic graphics | Not started; wait for approval |

Current local validation: 18 driving regression, 99 menu/settings, 63 region integration and 10 full-route loaded pickup checks passed. 14 focused vehicle/traffic dynamics checks passed. World geometry test confirmed 73 km and 11 correctly merging bypasses. This is not physical-device testing.

[Successful CI run](https://github.com/ajay34230/truck-simulation-game/actions/runs/52716171821) · [Release](https://github.com/ajay34230/truck-simulation-game/releases/tag/v0.3-beyond-roads) · [Direct APK](https://github.com/ajay34230/truck-simulation-game/releases/download/v0.3-beyond-roads/Truck_Simulation_Game_Beyond_Roads_v0.3.apk). CI repeated all 204 counted checks and geometry suite: zero failures.


---

## Old docs/HANDOFF.md

### AI handoff — Beyond Roads v0.3

Read PROJECT.md, AGENTS.md, STATUS.md and the incremental graph first. Use subsystem documents for exact APIs. Keep all assets lightweight, no realistic graphics yet. User approved all ten low-poly regions after v0.2 worked.

#### Integration contracts
- RegionCatalog.REGIONS stable IDs 0–9, length in metres. MountainWorld.configure_region switches deterministic corridor. pose(s, branch_id=0) contains position, slope, width, surface/friction, progress_scale. update_stream(s) includes both main and bypass within at most six base chunks.
- Truck model advances route-coordinate velocity from longitudinal forces and speed-sensitive steering. Gross mass determines acceleration and bridge limit. choose_detour selects the branch at a junction before separation; restore_branch validates/repositions saved detours. Traffic sets speed/stop constraints, queues and applies contact impulses. See world.md/truck.md.
- Main binds region contracts and Quick Drive, save/restore, traffic density and UI. JourneyStore accepts backward compatible region/branch defaults.
- GameUI owns native mobile inputs and minimap. Consume camera_drag once per render; CockpitView lazily shares World3D and only schedules one low-res secondary render per frame. See ui.md.
- No terrain rigid-body collider; full free movement with true chassis/wheel solver remains future. Do not present the current model as full physics.

#### Next device QA
Install v0.3 trial alongside v0.2 (different test package IDs; no automatic app-private save transfer). Check actual touch gestures, wheel response and camera mirrors. Play all regions with all trucks/load levels and traffic choices. Confirm bridge directional queues and bypass joins. Record long-session FPS, frame-time percentiles, memory and thermals. Tune only confirmed issues. Build at milestones, preserve earlier release and test package. See ANDROID_BUILD.md.

#### GitHub
Dedicated repository https://github.com/ajay34230/truck-simulation-game; push only coherent tested checkpoints and progress files.


---

## Old docs/KNOWN_ISSUES.md

### Known limitations — Beyond Roads v0.3

- The route-coordinate simulation now models forces, slip and momentum contacts, but is not a full free-roaming rigid-body chassis/wheel physics system. Road, bridge and guardrail response are simplified; NPC contacts are bounded local analytical impulses. No realistic structural bridge failures.
- Every region has region-specific geometry and at least one actual bypass; this is a compact road-corridor network, not a full open-world street grid. Advanced intersections, arbitrary turns/off-road exploration, dynamic weather, trailers, realistic graphics are future milestones.
- The lane-direction reservation for single-lane bridges prioritizes occupants/approaching traffic and gates opposite direction. Dense queues, all timing edge cases and player intentional rule violations require phone tests.
- All ten regions and one loaded pickup per region passed headless full-route traversal; three loaded models passed original mountain. Not all truck/cargo/traffic combinations have been manually tried. Headless tests do not confirm visual rendering.
- Cabin, three mirror feeds and reverse camera use low-resolution throttled views to protect budget phones. On-device visibility, latency, physical touch quality, APK installation, long-session FPS/RAM/thermals remain unverified for v0.3.
- English only; unsupported settings remain hidden. Engine and synthetic horn are the only sound layers. No paid assets or online dependency.
- Different debug-signing keys require v0.3's independent test package ID to avoid removing the installed v0.2. Existing app-private saves do not transfer between package IDs; save formats are backward compatible when transferred appropriately.
- Keep realistic graphics disabled until user approval.
