# Performance report

**No number here comes from a phone.** Target: 30 pictures a second on a phone with 4 GB. All values were measured on a build computer with 4 cores.

## Tunnels between regions, 2026-12-31 (branch v0.8-region-tunnels, tools/measure_tunnels.gd)

20 crossings in a row, twice round the ring, four with a turn inside. Headless; a crossing is measured in the open, deep inside and in the open again.

| What | Measured |
|---|---|
| Whole game's memory before a crossing | 142 MB at the first, 147 to 152 MB from the third to the last: level |
| Inside, old region gone | 2 to 5 MB less; 325 to 407 nodes instead of 450 to 500 |
| After, next region there | 141 MB after the first, then 147 to 151 MB |
| Making the next region, on the second core | 160 to 350 ms, the game drives on meanwhile |
| The one step that changes the region | 0.6 to 1.5 ms (loading a region in one go took about 300 ms) |
| Longest single frame while the region changes | 11.3 ms; 99 of 100 under 7.1 ms (one frame may take 33 ms) |
| Longest single frame in plain driving | 7.0 ms |
| Video memory, software renderer, three crossings | 46 to 56 MB, no steady growth seen in so few |

The old region gives back little because the low-poly land is small. Realism's pictures and skies are where freeing it will count.
With the software renderer a frame takes 40 ms and more at any time, so it says nothing about smoothness on a phone.

## v0.7 before realism, 2026-12-31

| What | Measured | Tool |
|---|---|---|
| Game step, most traffic, 20 trips through all regions | 0.76 ms on average, 5.1 ms at most (one step may take 33 ms) | tests/test_stress.gd |
| Truck step | 0.2 ms | tools/benchmark_driving.gd |
| Traffic step | 0.42 ms with 12 vehicles, 0.12 ms with 4 | tests/test_traffic.gd |
| Building the next 250 m of road, longest single frame | 5.5 to 10.5 ms by region; it is spread over frames | tools/measure_crossing.gd |
| Game data over two rounds of all regions | at most 105 MB, 4 MB more in the second round, nothing left behind | tests/test_stress.gd |
| Four trips in the busy city, whole program | 139 to 152 MB, level | tools/play_city.gd |
| Drawing at Low | about 230 draw calls and 45,000 triangles; city up to 70,000 and villages up to 103,000 triangles, about 270 draw calls | tools/measure_drawing.gd |
| Drawing at High | 260 draw calls, 56,000 triangles, 37 MB video memory | tools/measure_drawing.gd |
| Road pieces alive | 6 at most | tests/test_stress.gd |

**When the frame rate drops** (`scripts/smooth_play.gd`, 3 seconds of frame times against the player's limit): first shadows and small plants, then far detail and sharpness, then closer fog in two steps, then fewer vehicles in two steps. It goes back up after 20 good seconds. In the city run it went through all steps from 0 to 6.

No part is slow enough on the computer to move to Rust; measure on a phone first.

---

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


# v0.3 and v0.4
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
