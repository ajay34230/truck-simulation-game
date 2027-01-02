# Performance report

**No number here comes from a phone.** Target: 30 pictures a second on a phone with 4 GB. All values were measured on a build computer with 4 cores.

## Highway truck in the desert (P06.12), 2026-12-31

`look_check.gd`, truck=8, noon. Draw calls / thousand triangles; all picture memory in MB. All inside the limits (300/90/90, 380/180/140, 450/280/200, 550/420/280).

| Level | Chase | Cabin | From the front | Pictures |
|---|---|---|---|---|
| Ultra Lite | 60 / 54 | 55 / 77 | 84 / 67 | 88 |
| Low | 80 / 101 | 80 / 132 | 99 / 97 | 95 |
| Medium | 84 / 194 | 83 / 221 | 102 / 142 | 121 |
| High | 85 / 198 | 83 / 221 | 103 / 153 | 122 |

## Realism phase: the plain game before it (P01.3) and the limits (P01.4), 2026-12-31

`tools/look_check.gd`: six fixed places and one 3 minute drive (2.9 km) from the cabin per region, no traffic, clear, midday. Run twice, the pictures are the same to the last dot. "Drive" includes the driving screen, which alone costs about 150 draw calls.

| Region | Draw calls in the drive, middle / most | Thousand triangles, middle / most | Picture memory, MB | All video memory, MB |
|---|---|---|---|---|
| 0 Himalaya | 273 / 334 | 54 / 70 | 39 | 54 |
| 1 Desert | 267 / 322 | 51 / 71 | 44 | 61 |
| 2 City | 256 / 336 | 44 / 89 | 47 | 65 |
| 3 Forest | 290 / 336 | 73 / 154 | 39 | 55 |
| 4 Snow | 281 / 361 | 56 / 87 | 41 | 58 |
| 5 Villages | 260 / 348 | 45 / 119 | 47 | 65 |
| 6 Coast | 259 / 318 | 49 / 77 | 42 | 58 |
| 7 Canyon | 271 / 327 | 53 / 71 | 41 | 58 |
| 8 Industry | 268 / 334 | 46 / 72 | 39 | 52 |
| 9 Tropical | 264 / 321 | 57 / 78 | 39 | 53 |

Level Low, 1280 x 640. One game step 0.36 ms in the middle, 5 ms at 99 %, 89 ms at most (a new road piece; four regions were measured side by side, so times are on the high side). A region opens in 0.4 to 0.9 s. Program memory 126 to 135 MB. Six places without the driving screen: Ultra Lite 67 to 95 draw calls, Low 97 to 118, High 115 to 135; at most 38, 47 and 66 thousand triangles. Frame time is not listed: this computer draws without a graphics card.

**Limits for every later step** (driving, with the driving screen, traffic at the level's own number). These are our own choice for a phone with 4 GB, held against the table above; the phone numbers of P01.6 correct them.

| Level | Draw calls | Thousand triangles | Picture memory | All video memory | Whole program |
|---|---|---|---|---|---|
| Ultra Lite | 300 | 90 | 90 MB | 130 MB | 450 MB |
| Low | 380 | 180 | 140 MB | 190 MB | 550 MB |
| Medium | 450 | 280 | 200 MB | 270 MB | 700 MB |
| High | 550 | 420 | 280 MB | 370 MB | 900 MB |

Of that, the cabin may take 25 draw calls, 25 thousand triangles and 30 MB, the player's truck with trailer 30, 45 thousand and 25 MB, one sky 12 MB.

**After the light and sky steps (P03), desert, same drive:**

| Level | Draw calls, middle / most | Thousand triangles, middle / most | Picture memory, MB | All video memory, MB |
|---|---|---|---|---|
| Ultra Lite | 243 / 292 | 45 / 66 | 42 | 59 |
| Low | 281 / 317 | 57 / 71 | 47 | 63 |
| Medium (now with shadows) | 301 / 330 | 61 / 76 | 61 | 80 |
| High | 310 / 348 | 63 / 77 | 59 | 77 |

All four are far inside the limits above, so there is room for the real surfaces, trees and trucks. The real sky costs 4 to 14 MB. A colour step over the whole picture is now drawn at every level; its cost on a phone is not measured yet.

## The finished desert, 2026-12-31 (computer, software renderer, one still view each)

| Level | Draw calls, bridge / market | Thousand triangles | Picture memory, MB | All video memory, MB |
|---|---|---|---|---|
| Ultra Lite | 72 / 112 | 45 / 66 | 77 | 93 |
| Low | 99 / 125 | 90 / 93 | 83 | 101 |
| Medium | 104 / 129 | 133 / 122 | 108 | 128 |
| High | 108 / not measured | 133 | 109 | 129 |

All inside the limits above, the triangles at Low come closest (93 of 180 thousand, without traffic). Pictures of new models are compressed for phones since this step, which saved about 25 MB. No number from a phone yet.

## Desert after P07.18, 2027-01-01 (computer, software renderer, lowest level)

| What | Before | After |
|---|---|---|
| Side roads, chase view without traffic, heaviest view | 94,826 triangles (220 views) | 80,510 triangles, 98 draws (426 views) |
| Same place, road 1 at 960 m | 92,630 triangles, 89 draws | 65,648 triangles, 89 draws |
| Main road, 3 minute cabin drive with driving screen, middle / most | 90,111 / 140,913 triangles, 246 / 288 draws | 90,007 / 125,257 triangles, 251 / 292 draws |
| Picture memory in that drive | 98.6 MB | 100.0 MB |

`tools/measure_side_roads.gd` makes the first line for any region. No phone numbers.

## Picture memory on the lowest level, 2027-01-01 (computer)

| What | Before | After |
|---|---|---|
| Desert, 3 minute cabin drive, most traffic | 98.7 MB | 88.1 to 89.4 MB (3 drives) |
| City, the same | 87.1 MB | 79.4 MB |
| City straight after the desert | 92.5 MB | 67.9 MB |
| Main menu | 63.5 MB | 56.9 MB |

## More traffic, 2027-01-01 (computer, 3 minute cabin drive, most traffic)

| Place and level | Draws, middle / most | Triangles, middle / most | One game step |
|---|---|---|---|
| City, lowest, old traffic (12) | 255 / 312 | 92,524 / 148,555 | 0.92 ms |
| City, lowest, new (14) | 253 / 313 | 93,857 / 153,566 | 1.01 ms |
| City, Medium, old (12) | 282 / 328 | 131,803 / 173,466 | 0.92 ms |
| City, Medium, new (20) | 285 / 346 | 136,471 / 190,303 | 1.26 ms |
| Desert, lowest, old (4) | 253 / 297 | 92,443 / 141,097 | 0.59 ms |
| Desert, lowest, new (7) | 253 / 300 | 95,734 / 139,279 | 0.72 ms |

Drives in the tables above this one had no traffic (`tools/look_check.gd`, `traffic=3` adds it).

## The owner's 34 pictures, 2026-12-31 (computer, lowest level, chase view at 2 places on every second road)

| Region | Draws more because of the pictures | Most draws | Picture memory at most |
|---|---|---|---|
| 1 desert with the real truck bodies (21:55) | 2 on average, 5 at worst | 109 | about 98 MB, up to 110,000 triangles |
| 1 desert | 2 on average, 4 at worst | 133 | 94 MB (91 before) |
| 2 city | 4 on average, 13 at worst | 122 | 75 MB |
| 5 villages | 2 on average, 4 at worst | 125 | 82 MB before the pictures were made smaller |
| 6 coast | 2 on average, 7 at worst | 140 | - |

The 34 originals are 97 MB; the phone copies are 4.2 MB. Same boards in one piece of road are one draw. The big menu and garage pictures leave memory while driving.

## Menu and door mirrors, 2026-12-31 (computer without a graphics card, 960x540; not a phone)

| What | Before | After |
|---|---|---|
| First screen | 30 pictures a second, 82 draws, 18,000 triangles each | 0 to 1 a second, 20 draws, 1,500 triangles |
| Pause | 10 a second, 121 draws, 88,000 triangles each | 0 a second, 31 draws, the last road picture stays |
| Settings | 30 a second with the world behind | 1 a second, no world |
| Garage | 30 a second with the whole world | only on a change, the truck alone, 93 draws |
| Opening the job list | 67 ms, then 617 ms | 148 ms, then 38 ms |
| Opening the short jobs | 471 ms | 54 ms, then 42 ms |
| One door mirror picture | 27 to 48 draws, 36,000 to 68,000 triangles, 2 a second | 14 to 23 draws, 20,000 to 32,000 triangles, up to game speed, only with the indicator |

## The closed cabin in the desert, 2026-12-31 (computer, one still view, one mirror picture included)

| Level | Draw calls | Thousand triangles | Picture memory, MB | All video memory, MB |
|---|---|---|---|---|
| Ultra Lite | 56 | 66 | 83 | 103 |
| Low | 80 | 121 | 90 | 108 |
| Medium | 83 | 199 | 116 | 136 |
| High | 83 | 199 | 117 | 137 |

Inside the limits; cabin and hands themselves take about 34 thousand triangles and 9 MB.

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

**v0.8 service centres, same computer:** game step in the stress run 0.55 ms on average, 6.6 ms at most; game data at most 163 MB in that run (with all regions visited). A hall with everything in it has about 9,000 triangles and stands alone beside the road; a truck with every part adds about 200 to 1,150 triangles for each part. Drawing on a phone is not measured.

**When the frame rate drops** (`scripts/smooth_play.gd`, 3 seconds of frame times against the player's limit), in the owner's order: 1 the moving clouds fade out, 2 half the rain, snow or dust, 3 shadows and small plants, 4 far detail, sharpness and smooth edges, 5 and 6 closer fog, 7 and 8 fewer vehicles. The cabin stays. It goes back up one step after 20 good seconds, and waits twice as long after a raise that was too much.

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

## Livelier roads, 1 January 2027

Lowest level, three minutes of driving, traffic at its highest setting. Draw calls and triangles: middle / most.

| Region | Draw calls | Triangles | Pictures | One game step |
|---|---|---|---|---|
| Desert | 261 / 301 | 100,751 / 147,896 | 90.7 MB | 0.54 ms |
| City | 260 / 329 | 96,750 / 153,402 | 83.5 MB | 0.85 ms |
| Villages | 260 / 294 | 87,853 / 143,426 | 79.9 MB | 0.60 ms |

Before: desert 97,357 / 148,220 and 89.9 MB; city 94,449 / 149,104 and 80.1 MB.

## Realistic regions, lowest level, full traffic, 1 January 2027

| Region | Draw calls middle / most | Triangles middle / most | Pictures |
|---|---|---|---|
| Himalaya | 258 / 319 | 101,102 / 149,808 | 86.1 MB |
| Forest | 265 / 315 | 100,619 / 163,903 | 84.2 MB |
| Snow | 266 / 328 | 100,633 / 160,183 | 80.3 MB |
| Villages | 271 / 316 | 95,864 / 152,846 | 89.6 MB |
| Coast | 254 / 310 | 96,298 / 149,458 | 85.2 MB |
| Canyon | 264 / 317 | 99,850 / 144,075 | 82.7 MB |
| Tropical hills | 247 / 328 | 97,290 / 139,167 | 85.7 MB |

## After city, industry and compressed pictures, lowest level, full traffic, 1 January 2027

| Region | Draw calls middle / most | Triangles middle / most | Pictures |
|---|---|---|---|
| City | 267 / 344 | 96,207 / 162,780 | 78.8 MB (93.4 before compression) |
| Desert | 259 / 301 | 96,647 / 147,384 | 79.8 MB (89.4) |
| Villages | 270 / 317 | 96,777 / 171,936 | 77.5 MB (90.3) |
| Industry | 266 / 336 | 96,765 / 150,928 | 88.8 MB before compression, not measured since |

Service centre, 2 January 2027, on a computer: its near look is built once in 8 ms after its files were loaded in the background (39 ms before). Never measured on a phone.
