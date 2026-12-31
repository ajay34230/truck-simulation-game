> Current source checkpoint: [v0.6 A01–A07 PROJECT_STATUS.md](../PROJECT_STATUS.md). This file preserves the v0.3 baseline.

# Status — Beyond Roads v0.3 (ten-region low-poly trial)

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
