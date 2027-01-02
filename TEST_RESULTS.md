# Test results

## Goods in real materials, 2027-01-02 (branch v0.8-realism)

- All 70 groups pass (one run). A load is drawn with at most about 9,000 triangles: 125 sacks of 52, 18 drums of 500, 3 crates of 1,300, 2 pallets of bricks of 1,200.

## People and animals at the road, 2027-01-02 (branch v0.8-realism)

- All 70 groups pass (one run). `road_life` rewritten (18 checks): among them 36 drives through four regions at 22 to 79 km/h, nobody touched; 315 grazing animals, none on a road; 35 figures take about 0.5 ms a step on this computer.
- Lowest level, people and animals against hardly any: village 87,900 to 71,700 triangles, city 72,100 to 65,700, desert 72,000 to 70,400, tropical hills 76,600 to 65,400; 10 to 12 more draws (up to 310); picture memory up to 2.6 MB more, 85.9 MB at most.

## Cliff roads, 2027-01-02 (branch v0.8-realism)

- Full run: 69 of 70 groups pass. `traffic` failed once on its count of materials (41, allowed 40); alone it gave 38, 39 and 39, and once its time limit failed on this computer: both vary from run to run and have nothing to do with this step. `cliffs` and `roadside` passed again after the last edit.
- New group `cliffs` (20 checks): depth and wall of every part, edge, 44 drives with the pickup and 12 with the heavy trucks, fall, saved wheel, barrier, wall, ice, cost of a fall, stones.
- Lowest level on cliff roads without traffic: 29,800 to 63,800 triangles, 241 to 292 draws.

## Wide race roads, 2027-01-02 (branch v0.8-realism)

- `road_race` 54 of 54: seven regions, 84 to 100 % of the way with two lanes each way, no land above the road, roads back to normal afterwards; three races driven with gas, brake and steering, no hits.
- A steady driver at 45 km/h now passes through places 1 to 6 in every region and ends 3rd or 4th.
- Lowest level in a race: village 65,700, cliff road 81,500, city 61,100, tropical 51,700 triangles, 263 to 325 draws.
- Full run: 69 of 70 groups; `traffic` had 41 picture materials against its limit of 40, which changes from run to run (known), and passed alone before and after.

## Race missions, 2027-01-02 (branch v0.8-realism)

- New group `road_race`: offers, grid, slow, steady and quick driver in four regions, three races driven with gas, brake and steering, save, pay. All 69 groups pass (one run).
- Seven more driven races in the industrial region: all reached the buyer, places 1 to 3. Found and mended on the way: race trucks met oncoming cars nose to nose on a one-lane bridge; now the bridge belongs to the race and everybody waits for whoever is on it.
- Lowest level at the start and in the first seconds of a race, city and industrial region: 68,800 to 84,900 triangles, 285 to 335 draws.

## Tense moments, streak and story, 2027-01-02 (branch v0.8-realism)

- All 68 test groups pass (one run, 2 January, 07:00 to 07:20). New: `trip_drama` (24 checks: each moment won and lost, plan, streak, save, pay).
- Looked at by eye: thieves, rocks, race, ambulance, call, on computer pictures. Nothing of this ran on a phone.

## City footpaths, paintings on the truck, look-around stick, 2026-12-31 (branch v0.8-realism)

- All 64 test groups pass.
- New: `footpaths` (10 checks: 71 km of path in the city region, trucks climb the kerb and stop at the wall). `hud_controls` now checks the stick: a stray finger turns nothing, no overlap in any button size, side or steering, double tap. `own_pictures`: every truck can wear a painting, its first one is free.
- 22 pictures from his ZIP files: all open in the game, every wall and poster hangs in at least one region, app about 24 MB larger. Seen in the mountains, desert, city, villages and on the coast.
- Looked at by eye: city by day and night, eight painted trucks, the stick in the cabin and outside.
- Nothing of this ran on a phone.

## Highway truck with trailer (P06), 2026-12-31 (branch v0.8-realism)

- All 60 test groups pass. New: `highway_truck` (33 checks: weights, brakes, cut in a bend, folding, walls, service centre, dirt, save).
- **Found by running all groups:** `hud_controls` failed since the indicator buttons came in (52 instead of 64 wide, lying over the steering). They were pushed in 5d77b42 without that result being read, so the cabin test app on his phone has the small buttons. Fixed.
- Robot missions with the highway truck: 8 of 8 paid, in regions 0, 1, 2, 4, 6, 7 and 9, loads of 6.6 to 11 t, one through three tunnels with a turn, one with leaving and loading on the way.
- Service centres: tools and tests need their own fresh `XDG_DATA_HOME`; a used one gave five false failures.
- Nothing of this ran on a phone.

## Desert complete (P07.8 to P07.16), 2026-12-31 (branch v0.8-realism)

- All 58 test groups pass: 1659 checks, 0 failures, no script error.
- Robot missions in the desert (`tools/play_through.gd`, offer to pay, easy driving): supply, two stops, fuel round, milk round, milk supply, feed round, water round, fast, fragile, there and back, long haul (21.6 km). All eleven were paid, no fault. The desert has no hill jobs. Events met: breakdown, closed road, check post. Longest single game step 31 ms with four games side by side on one computer.
- **False alarm worth knowing:** the first robot runs got stuck at the yards. The tools share one save folder on a computer, and an earlier test had left "invert steering" on there. The robot now sets the steering itself; run tools with their own `XDG_DATA_HOME`.
- Looked at by eye at noon, sunset, night: pump, hotel, market, camp, factory, power plant, bridge.
- Nothing of this ran on a phone.

## Desert land, roads and horizon (P07.1 to P07.7, P07.10), 2026-12-31

`bash tools/test_focus.sh all` after the land and the roads: **57 of 57 groups passed, 0 failures**. After the horizon the touched groups again: realism_files, weather, region_tunnels, smooth_play, room_for_later, all passed. Only on a computer.

## v0.8 joined: light, tunnels, service centres, sounds, 2026-12-31 (branch v0.8-realism)

`bash tools/test_focus.sh all`: **56 of 56 groups passed, 1641 PASS lines, 0 failures**, after each join. Only on a computer.

## v0.8 realism, light and skies, 2026-12-31 (branch v0.8-realism)

`bash tools/test_focus.sh all`: **54 of 54 groups passed, 1455 PASS lines, 0 failures.** New group: realism_files. The menu test now waits one frame between pages, because 81 settings on so many pages in one frame overfilled the engine's message queue; a player never opens pages that fast. Only on a computer.

## Tunnels between regions, 2026-12-31 (branch v0.8-region-tunnels)

Godot 4.8, headless, on a computer with 4 cores. **Not tried on a phone.**

- `bash tools/test_focus.sh all`: 53 groups. 52 passed at once. `region_tunnels` (new, in place of `gates`) had one
  failure: the robot left the tunnel at 17 km/h behind a slow vehicle and the check asked for 18. The check now
  accepts a slow pace only with a vehicle right ahead; the group then passed three times in a row, 37 checks each.
  Together 1441 PASS lines. Only this test and tools changed after the full run.
- The new group covers: one tunnel shape for all 20 mouths, nothing seen from the place of change, all ten changes
  round the ring with no jump of truck, car or camera, turning round before and after the change, saving inside, an old v0.7 save,
  a very slow phone, offers, pay and a way through three tunnels.
- A fault it found: in narrow regions the road pinched between lay-by and mouth and scraped the truck. Fixed.
- Robot missions (`tools/play_through.gd over=1`), offer to pay: eleven different ones through tunnels were delivered and
  paid: supply 7, 1, 6 and 8, fast 3, there and back 0 and 5, long haul 4 and 2, fuel round 9, milk supply 0 (the number is the region
  it starts in; fast 3 once with and once without saving). Six of them turned round inside and drove back to the old region first; four saved half way.
- With the tank emptied on purpose, two of them needed one more help call than planned; both arrived. A loaded Summit Hauler that never filled
  up ran dry on 18.8 km; with one stop at a pump it arrived with 97 % of the goods.

## v0.8 service centres, 2026-12-31 (branch v0.8-service-centres)

`bash tools/test_focus.sh all`: **54 of 54 groups passed, 1520 PASS lines, 0 failures.** Godot 4.8, headless, on a computer. No phone, no app built.

New group service_centres, 95 checks: every truck in and out by a robot driver, doors, prices equal the menu garage, one coin short, paid once, killed after paying, tow, way to the nearest centre, every upgrade and style item visible on eight trucks. With `-- all` (not part of the full run) it makes 80 visits: 8 trucks in 10 regions, from both sides, no scratch. simple_menu now also reads the pages of the service centre in English and Hindi (91 checks).

## v0.7 before realism, 2026-12-31 (branch v0.7-before-realism)

`bash tools/test_focus.sh all`: **53 of 53 groups passed, 1428 PASS lines, 0 failures** (with the private animal files in place). Godot 4.8, headless, on a computer.

**The app v0.7.0** (31 December 2026): signature schemes 2 and 3 valid, only `lib/arm64-v8a`, no permissions, turns sideways both ways (userLandscape), gravity sensor, accelerometer and gyroscope switched on, no source file of the game missing, no docs, tests, tools or picture masters inside. The packed game itself, unpacked on a computer, passed the groups stress (all ten regions), regions, simple_menu (Hindi) and extra_coins, and the robot drove a 6.2 km fuel round in it to the pay.

| Group | Checks |
|---|---:|
| brake_balance | 14 |
| careful_mountain | 1 |
| cargo_care | 63 |
| chunk_pieces | 24 |
| company | 13 |
| delivery | 56 |
| delivery_stops | 26 |
| driven_traction | 6 |
| extra_coins | 26 |
| gates | 20 |
| gear_shown | 4 |
| gearbox_driving | 33 |
| hud_controls | asserts only, prints no lines |
| junctions | 15 |
| lateral_grip | 6 |
| manual_driving | 10 |
| menu_settings | 138 |
| missions | 42 |
| money_and_saves | 26 |
| mountain | 18 |
| off_road | 43 |
| off_road_trip | 5 |
| powertrain | 21 |
| realism_foundation | 14 |
| realism_integration | 11 |
| region_driving | 10 |
| regions | 63 |
| ride_impact_rollover | 49 |
| rigid_body_poc | 6 |
| road_events | 15 |
| road_hazards | 10 |
| road_life | 5 |
| roadside | 42 |
| simple_menu | 91 |
| smooth_play | 33 |
| stress | 8 |
| surfaces_and_heat | 38 |
| suspension | 53 |
| tilt | 34 |
| traffic | 54 |
| trip_rules | 29 |
| truck_extras | 18 |
| truck_heat_weather | 26 |
| turn_and_graphics | 38 |
| turn_round | 12 |
| turning_bays | asserts only, prints no lines |
| upgrades_service | 42 |
| v06_matrix | 15 |
| vehicle_dynamics | 14 |
| vehicle_loads | 18 |
| weather | 45 |
| weather_driving | 22 |
| world_geometry | asserts only, prints no lines |

**Played by robot drivers** (real game, gas, brake, steering and the action button):

| Run | Result |
|---|---|
| `tools/play_through.gd` | all 12 kinds of mission reach the pay across all ten regions, easy and real driving, with saving and loading half way, a change of region, a closed road, a breakdown, a check post, and quick play |
| `tools/play_career.gd` | new career without a fault: hard job refused, engine upgraded, job done, truck and body bought, driver hired, help for an empty tank and a broken truck |
| `tools/play_city.gd` | four trips in the busy city paid, memory level |

After the weather change one snowy hill trip failed at first (Recover put the truck nose to nose with a bus). Fixed, then paid.

**Not tested:** anything on a phone, and a public package.

---

# Older results

# v0.7 cargo: local regression, 2026-12-31
`bash tools/test_focus.sh all`: 27 of 27 suites passed, 747 PASS lines, 0 failures (cargo_care 63). Desktop only, no APK.

# v0.6 — local regression, 2026-12-31

- v0.7-off-road, 2026-12-31: tools/test_focus.sh all: 29 of 29 suites, 774 PASS lines, 0 failures. New: roadside 42, off_road 43, off_road_trip 5.
`bash tools/test_focus.sh all`: see the last line of the evidence log in PHASE_QUEUE.md for the final count. New suites: gearbox_driving 33, ride_impact_rollover 49, suspension 53, rigid_body_poc 6, v06_matrix 15, upgrades_service 42, simple_menu 88. hud_controls, turning_bays and world_geometry use asserts and print no PASS lines. Desktop only.

# v0.6 A01–A07 checkpoint — full local regression
Godot 4.8 native `bash tools/test.sh` passed with exit code 0: **344 PASS lines**, plus separate world geometry, 61 turning bays and 12 HUD configurations. 65 new focused assertions: 18 load/geometry, 6 driven traction, 6 lateral grip, 14 brake balance, 21 pure powertrain. No failed suite in final run. Raw log: [docs/v06-checkpoint-test.txt](docs/v06-checkpoint-test.txt).

Controlled measurements:
- 10 t static contact sum 98,100 N; forward-acceleration/static/braking front load 43,716.7 / 49,050 / 59,716.7 N.
- Cargo 4×2 equal throttle dry/slick: 6.72 / 2.10 m/s after 3s; grip force cap 35,657.8 / 5,304.4 N. 9.5% uphill grade loaded acceleration to 5.36 m/s.
- Lateral test dry/slick: 4.31 / 0.63 m/s² and slip 0 / ~0.21 m/s.
- Stop from 10 m/s: empty dry 7.09 m; loaded dry 10.95 m; loaded wet-grip .40 13.49 m; ice-grip .20 26.20 m. Wet .55 initially remained hardware-limited at dry distance, so test selects a lower grip where traction limits the braking. No real-world calibration claimed.
- All ten route traversal, full mountain, bridge weight and queue, manual U-turn, save/economy, weather and HUD tests passed. Powertrain helper not yet integrated. Physical device latency/FPS/RAM and graphical QA still pending; no APK export in this source checkpoint.


# v0.5 driving update — automated checks
- Existing regression suite plus new manual-driving, camera and HUD checks ran with Godot 4.8: 279 PASS lines plus separate bay, HUD and route geometry checks. Final assist-reward persistence correction passed focused menu, cargo/save and manual reruns.
- Heavy truck with 3,500 kg cargo completed a U-turn: 169.5° heading before final straightening; zero damage. Positive gear subsequently decreased route distance. Neutral steering retained the commanded world heading on the straight test section.
- Camera clearance prevented below-road and solid-box penetration in headless ray tests.
- All 61 bays checked for slope (0), 24 m core, flat approach geometry and separation from bridges. All ten routes retained maximum curvature below 0.04 rad/m; one concave camera shape per streamed chunk and correct layer/mask verified.
- All 12 HUD size/handedness/steering combinations passed no-overlap, simultaneous input, control release, pointer cancel, focus loss and app pause checks.
- Reverse-direction bypass selection and staying selected on approach passed. No physical-device rendering, latency, or FPS verified.
- Raw evidence: docs/v05-local-test.txt. GitHub [CI run](https://github.com/ajay34230/truck-simulation-game/actions/runs/52869769879) passed the complete final regression suite, APK export, signature/package verification and release publication.

## Historical v0.4 evidence

# v0.4 verification — Godot 4.8 headless, 30 Hz fixed-step
## Latest local checks
**269 counted passing assertions**, with ten-route geometry suite separately passing (73,000 m main network and 11 bypasses). No remaining failing checks in the corrected suites. This count includes the rerun of the bridge-specific suite, not duplicated runs.

| Suite | Passed |
|---|---:|
| Mountain driving/economy legacy | 18 |
| Menu/settings/save regression | 107 |
| Regions and contracts | 63 |
| All ten loaded pickup traversals | 10 |
| Vehicle and traffic dynamics | 14 |
| Road/cargo mathematical foundation | 14 |
| Weather + daylight | 31 |
| Manifest/repairs/save integration | 11 |
| Careful full mountain load | 1 |
| Total | 269 |

The first full suite failed one old bridge assertion because it measured additional damage after the truck cleared the bridge and crossed a newly introduced pothole at 3550 m. The test now stops immediately after clearing the bridge (3425 m), preserving the no-collision criterion. The complete dynamics rerun passed: opposing traffic yielded, cleared and the truck resumed at 3425.2 m with 0.00 damage. New tests independently verify pothole damage. See [raw local evidence](docs/v04-local-test.txt).

## Simpler menu, 2026-12-31

simple_menu (new paths, every button pressed, English and Hindi), menu_settings, realism_files, real_cabin (mirrors by indicator), help_and_crashes, smooth_play, money_and_saves, region_tunnels and service_centres pass on a computer. The first run found one button that was only 48 pixels high (the coins); it is 64 now.

## Sign boards, 2026-12-31

`tests/test_road_signs.gd`: 25 checks. All 169 names of roads, regions and stops fit on every kind of board in English and Hindi (longest: "Snow-covered Mountains"); the boards that stand along the roads of all ten regions are inside their borders, upright and have Hindi. Trial pictures under the owner's names were put in once, seen in the game and taken out again. traffic, realism_files, service_centres, smooth_play and region_tunnels pass.

## The owner's pictures, 2026-12-31

31 December, 21:55, after the real truck bodies: all 63 test groups pass on a computer; `test_traffic.gd` now allows 28 materials and 4,000 triangles for a far version, because the trucks have real pictures and shapes.

All 63 test groups pass on a computer. `tests/test_own_pictures.gd`, 36 checks: every board, hoarding, wall and poster is found by its name and used somewhere, every small sign is used, all stand upright and beside the road in all ten regions, painted buses and trucks are in the traffic, the player's box truck and trailer wear a bought painting. road_signs, traffic, realism_files, chunk_pieces, regions, roadside, world_geometry, service_centres, v06_matrix, hud_controls, highway_truck, smooth_play, menu_settings and simple_menu pass.

## Controlled measurements (simulation, not real-world calibration)
| Test | Result |
|---|---|
| Careful loaded medium truck, 2200 kg, full mountain route | 9999.2 m, 876 simulated s, 100% cargo item value, 0/44 lost, 0.00% damage, peak bump 0.47 g, 6 chunks |
| Low-speed vs fast pothole crossing, actual vehicle model | 0.00 vs 6.84 suspension wear |
| Dry vs heavy rain, same 12 m/s starting speed | 8.77 m vs 9.98 m stopping distance |
| 80 good, 10 partially damaged (40% value), 10 lost | 84% accepted cargo value, fee separately applied; no duplicate deduction |
| Lost items, save/reload/recover | reduced mass preserved; recovered items counted as partial damage |
| Baseline fast automated mountain traversals | 3 trucks completed 10 km; raw cargo 0–8%, truck damage roughly 29–34% due to deliberately excessive hazard speeds. Careful traversal above validates that damage can be avoided. |
| Weather | 12 profiles, continuous grip/wind/fog/wetness relaxation, delayed thunder and sunrise/night light checks |

Rendered Android visuals, FPS, RAM and thermals are not yet measured. No claim of exact real truck behavior. GitHub CI repeated all 269 counted assertions and the geometry checks with zero failures; Android export, v2/v3 signature, ARM64/ARMv7 package and release verification succeeded. [Run](https://github.com/ajay34230/truck-simulation-game/actions/runs/52767629645).

2 January 2027: 67 groups, new ones new_trucks (13 checks) and service_centres with wash, finish and wheel (103). Result of the last full run in PHASE_QUEUE.md. Nothing tried on a phone.
