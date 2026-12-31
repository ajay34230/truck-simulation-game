> **2026-12-31: the newest work is on branch `v0.7-before-realism`. Start with [HANDOFF.md there](https://github.com/ajay34230/truck-simulation-game/blob/v0.7-before-realism/HANDOFF.md).** This branch (main) still holds the v0.5 game with early v0.6 steps, and the owner's art in `docs/source_art`. The text below describes that older state.

# v0.6 physics foundation — A01–A07 source checkpoint (not APK release)
The phase-tracking supervisor owns [PHASE_QUEUE.md](PHASE_QUEUE.md) (93 tracked rows including baseline, gates and future work). A01–A07 are complete and regression-tested; A08 (powertrain integration) is READY. Follow [zero-cost development workflow](docs/DEVELOPMENT_WORKFLOW.md).
- Pure four-contact load model plus live mass-weighted CG and axle load telemetry on all three trucks. Per-model wheelbase, center-to-center track, cargo CG and driven-wheel layout are estimated.
- Engine traction is capped by actual driven-group contact load; improved load-sensitive lateral capacity, bounded slip, idealized front/rear service brake allocation and shared longitudinal/lateral force budget.
- Pure gearbox/torque helper with 3 provisional profiles, hysteresis and minimum shift interval. A07 does not yet affect truck gear, RPM or force in gameplay; A08 integrates it.
- Full local Godot 4.8 regression: 344 PASS lines, zero failing suites, plus all 61 bay checks, ten-route geometry and 12 HUD layouts. All ten route traversals pass; six-chunk limit maintained.
- No new assets/dependencies, no APK built for this interim checkpoint. Latest verified playable APK remains v0.5 (below). A16 is the next release gate. 30 FPS and physical-device memory still unverified.
- Next: A08 integrates tested gearbox/torque, then A09 isolated suspension and A10 integration, with the queue supervisor unlocking tasks individually.


# v0.5 — driving, camera and control update
Focused response to the v0.4 phone test: steering autonomy, camera penetration, turning space and visual quality of the driving controls. Continues existing repository and preserves all ten regions, cargo/weather, menus, economy and save formats.
- Manual steering is default; previously saved v1 settings migrate to manual. Optional road-following assistance is explicitly labelled. True 360° heading, including U-turn, with positive gear able to travel toward the route origin; manual edge impacts no longer force steering alignment. New journey and reload use current assist choice.
- 61 deterministic turning bays across all ten regions (24 m wide, 60 m flat core, 25 m tapered approaches); marked signs, no bridge/tunnel or bypass conflicts. Difficult narrow roads retained elsewhere.
- Chase, cinematic and parked orbit cameras use five near-plane clearance rays against dedicated streamed terrain/road and nearby prop colliders, with smoothing rechecked. Camera-only collision layer does not alter vehicle physics.
- Original vector dashboard wheel, pedals and buttons with amber focus state, independent touch pointers and cancellation/focus reset, left-handed mode, size and opacity retained.
- Opposing-direction traffic and bridge gates account for vehicle heading; reverse-direction bypass selection enabled. Save restore preserves turning heading and lateral position within current road.
- No high-detail graphics or external assets. Headless automated checks passed; physical Android input feel, visual appearance and sustained performance still require device testing.
- Android build milestone v0.5.0, separate trial05 package; earlier installations and their app-private saves are not overwritten. CI export, regression, signature, packaging and publish succeeded. [Direct APK](https://github.com/ajay34230/truck-simulation-game/releases/download/v0.5-beyond-roads/Truck_Simulation_Game_Beyond_Roads_v0.5.apk) · [Release](https://github.com/ajay34230/truck-simulation-game/releases/tag/v0.5-beyond-roads) · [CI](https://github.com/ajay34230/truck-simulation-game/actions/runs/52869769879). 56,189,368 bytes, Android API 24+, ARM64 + ARMv7, SHA256 c9e202fc344f90b1cf3ae7b4feb2d63f7802c5f07fff32256b19539711f8c2f9.

## Previous verified milestone

# v0.4 realism foundation — working checkpoint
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

## Verified Android build
[Direct APK](https://github.com/ajay34230/truck-simulation-game/releases/download/v0.4-beyond-roads/Truck_Simulation_Game_Beyond_Roads_v0.4.apk) · [Release](https://github.com/ajay34230/truck-simulation-game/releases/tag/v0.4-beyond-roads) · [CI run](https://github.com/ajay34230/truck-simulation-game/actions/runs/52767629645). 56,181,176 bytes (53.58 MiB), ARM64 + ARMv7, API 24+, v2/v3 signature verified. App ID com.beyondroads.trucksimulation.trial04. Physical-device tests pending.
