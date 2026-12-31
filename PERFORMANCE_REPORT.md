# v0.6 desktop benchmark (tools/benchmark_driving.gd)
| | v0.5 code | v0.6 |
|---|---|---|
| Truck step, median / p99 | 134 / 466 us | 213 / 589 us |
| Active road chunks, peak | 6 | 6 |
| Physics bodies | 0 | 0 |
| Static memory after each 10 km of 60 km | not measured | 62.4 MB every time |
One 30 Hz tick has 33,000 us. Phone speed, memory, heat and battery are still unmeasured.

# v0.6 interim source checkpoint
No new graphical assets or runtime dependencies. Vehicle contact loads use Vector4, bounded scalar arithmetic and no additional physics bodies, network, raycasts or per-wheel nodes. Existing fixed physics rate 30 Hz unchanged; all ten loaded routes retained <=6 streamed chunks. Full headless regression passed (see TEST_RESULTS.md); no physical Android CPU/GPU/FPS/RAM or APK size claim for v0.6 until release gate A16.


# v0.5 incremental performance notes
No new texture/audio or library assets. Original vector HUD is drawn only by Godot Control nodes. Nearby streamed chunks contain one camera-only static concave shape each; maximum six chunks preserved. Exterior camera checks five short rays against the dedicated mask (with another five after smoothing), excluded from vehicle dynamics. Distant decorative peaks/billboards are not collision geometry. Actual phone CPU/GPU/memory impact and touch latency remain unmeasured. Android CI verified APK size of 56,189,368 bytes (53.59 MiB), only 8,192 B larger than v0.4. [CI](https://github.com/ajay34230/truck-simulation-game/actions/runs/52869769879); [release](https://github.com/ajay34230/truck-simulation-game/releases/tag/v0.5-beyond-roads); SHA256 c9e202fc344f90b1cf3ae7b4feb2d63f7802c5f07fff32256b19539711f8c2f9.


# Performance report
## Measured baseline
v0.3 GitHub CI reported 54 MiB APK, arm64-v8a + armeabi-v7a, minimum Android API 24. 204 prior checks plus geometry suite passed. This is build/headless evidence; physical phone FPS, frame pacing, thermals and RSS still unmeasured.

## v0.4 asset/CPU budget
- Original procedural cloud and pine artwork runtime imported ETC2 files: 174,852 B and 43,780 B; original synthesized thunder import: 17,247 B. Source HD PNGs are regenerated outside runtime.
- Up to 6 streamed 250 m chunks, same world route geometry. Weather reactive road uses one additional mesh per active chunk.
- Weather particles use one camera-local CPU particle pool, target caps 55/100 or 100/180 depending on intensity and graphics. One cloud plane. Fog/sky updated at 5 Hz, sky tint quantized to limit cubemap regeneration.
- Mountain trees use existing near geometry and crossed alpha-cutout MultiMesh for mid-distance. Pooled falling-cargo packet visualization max 16.
- Fixed driving timestep remains 30 Hz; visual quality does not alter the weather force model. No new external Android dependencies.
- Local stress checks retained at most six streamed chunks and completed all ten roads. Published v0.4 APK is 56,181,176 bytes (53.58 MiB, 56.18 MB). Physical-device RAM, GPU, FPS still to be measured. No claim of 30 FPS on specific devices.

## Device QA procedure
Profile a 20-minute journey on 3–4 GB RAM hardware, both chase and FPP, with default Ultra Lite/Low and storm profiles. Record APK bytes, process RSS (adb dumpsys meminfo), frame pacing / FPS counter, thermal throttling, and stable memory after route chunks unload. Compare clear-vs-storm, far-LOD and mirrors, then adjust visual—not physical—settings.

Verified [Android CI](https://github.com/ajay34230/truck-simulation-game/actions/runs/52767629645) and [release](https://github.com/ajay34230/truck-simulation-game/releases/tag/v0.4-beyond-roads). SHA256: 320acc8ecec010f9bcd67d30a14b2714ebe8e0284b2c4ec9c3bc40628a22540e.
