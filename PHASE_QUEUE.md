# Beyond Roads — sequential micro-task queue
Owner: phase-tracker/supervisor agent. Start here after reading HANDOFF.md, PROJECT_STATUS.md and AGENTS.md. This file is the durable queue, not a claim that planned features exist.

## Operating contract
- One active implementation micro-task at a time; research may prepare only the immediately following task. Avoid repo-wide scans: query docs/knowledge_graph.json then read the target function/test only. Preserve current save formats, public APIs, controls, six-chunk cap, 30 Hz simulation, offline mode and all working features.
- Use existing tools/update_graph.py (incremental hash/symbol graph), focused headless Godot tests and existing reusable components. Skills must be free, license/maintainer reviewed, non-duplicative, and approved before any unknown executable is run. Do not install a tool merely because it exists.
- Status vocabulary: READY (next executable), ACTIVE (assigned), DONE (tested evidence attached), BLOCKED (needs dependency/approval), PENDING (not started), REALISM (belongs to group I). Rows PENDING depend upon preceding relevant task and release gates; do not silently mark done.
- The supervisor issues one bounded task, receives changed files, commands, result counts and limitations, checks acceptance, records evidence, then releases the next task. A failed gate remains ACTIVE until corrected or explicitly blocked. Use git checkpoints and update graph only when scripts change. Record actual device measurements separately from headless results.
- After each milestone: full regression via `bash tools/test.sh`, update PROJECT_STATUS.md, TEST_RESULTS.md, PERFORMANCE_REPORT.md, KNOWN_ISSUES.md and HANDOFF.md, then one Android CI signed export/publish (not after every task). Stop before any high-detail realistic art unless user explicitly approves.
- No automatic promises of ongoing work when no active session; resume queue from first READY/ACTIVE row in a new session.

## Verified baseline
| ID | Status | Evidence |
|---|---|---|
| B00 | DONE | v0.5 release, 56,189,368 B APK; GitHub run 52869769879 succeeded. Existing 3 trucks, 10 routes (73 km), 61 turning bays, manual steering, camera clearance, HUD, cargo/weather/save/economy retained. Android real-device FPS/RAM/handling remain unverified. |
| Q00 | DONE | Queue established; current task A01 issued to implementation lead. |

## A — v0.6 physics foundation (low-poly only)
Goal: physically informed, stable handling, not a claim of exact truck dynamics. Compare route-constrained solver vs free rigid-body/raycast prototype before changing architecture; preserve deterministic road sampler and low-end performance.
| ID | State | Task / acceptance gate |
|---|---|---|
| A01 | DONE | Pure axle/wheel-load model: weight conservation, acceleration/braking and cornering transfer, nonnegative loads; test loaded/empty. |
| A02 | DONE | Integrate load model into existing truck step; expose internal axle load telemetry, no UI or save break; neutral control and hill/straight tests unchanged. |
| A03 | DONE | Separate static vehicle properties per model (mass, wheelbase, track, CG, driven axle); verify all three values plausible and cargo raises mass/CG within bounds. |
| A04 | DONE | Longitudinal tyre force limited by loaded driven-axle grip; isolated wet/ice/dry and uphill tests. |
| A05 | DONE | Lateral tyre grip/slip using wheel loads; low-speed turning radius and high-speed steering stability tests; no self-steer. |
| A06 | DONE | Brake balance and combined slip/lock limits; loaded vs unloaded stopping distance, wet vs dry. |
| A07 | DONE | Gear and engine torque curve data + pure selector; demonstrate sensible shifts and avoid hunting/reverse overlap. |
| A08 | DONE | Integrate torque/gear selector, engine braking and hill-climb; compare measured acceleration/speed to baseline. |
| A09 | DONE | Per-wheel road contact sampling and compression/rebound pure model; bounded independent wheel displacement, no added vehicle bodies. |
| A10 | DONE | Bind suspension to physics on existing road sampler; bumps, different wheel heights, low/high speed checks; visual LOD cannot affect forces. |
| A11 | DONE | Evaluate free rigid-body/raycast proof-of-concept in isolated test only; compare stability, speed, streaming complexity. Document why retain or adopt, do not replace working solver without measured gain. |
| A12 | DONE | Component coupling: tyre grip, brake strength and suspension wear with monotonic bounds; no damage under benign driving. |
| A13 | DONE | Collision energy and directional contact refinement; invariant checks, low vs high speed impact, parked truck. |
| A14 | DONE | Rollover threshold and recovery; safe turn, abrupt turn, slope, restore. |
| A15 | DONE | Regression matrix: unloaded/loaded acceleration, emergency brake, slopes, U-turn, reverse, all 10 route traversals; explicit automatic assist tests only. |
| A17 | DONE | Owner's request 2026-12-31: every upgrade changes the driving, measured at each level; numbers in the garage come from the simulation. |
| A18 | DONE | Owner's request 2026-12-31: every part wears with use, asks for service, then replacement; parts-upgrades agent and docs/PARTS_AND_UPGRADES.md. |
| A16 | DONE | Benchmark headless time, peak active chunks/bodies; save/restore and menu/input regression. Final v0.6 signed APK only after full suite passes. |

## M — simple menu, controls and placeholders (part of v0.6, runs beside A)
Owner's words: "make the menu very simple and controlling like that of real popular games... don't remove any feature... only placeholder that means we have to make that too".
| ID | State | Task / acceptance gate |
|---|---|---|
| M01 | DONE | Inventory of every page, action and setting: docs/MENU_INVENTORY.md. |
| M02 | DONE | Sourced research (docs/MENU_RESEARCH.md) and plan: five first-level choices, one big DRIVE. |
| M03 | DONE | Home screen, navigation, Android back, focus. |
| M04 | DONE | Jobs, Garage, Profile and Settings simplified; setting ids and save keys unchanged. |
| M05 | DONE | Wheel left, pedals right, R/N/D, gauge with the truck's own gear, RPM and speed. |
| M06 | DONE | Placeholders built: map, controller, Hindi, music and weather sound, contrast, trip codes. Remaining: Realistic graphics (I01), further languages (need full text and a speaker's review). |
| M07 | DONE | Turn on the tilt sensor in project.godot; Hindi entries for new truck warnings; fix the hard vertical cloud edge in the sky. |
| M08 | DONE | Owner's request 2026-12-31: the screen turns when the phone is flipped, sideways both ways; tilt, camera hole side and held controls follow. |
| M09 | DONE | Owner's request 2026-12-31: change graphics in the middle of a trip from Pause > Graphics, shown at once, trip untouched. |

## Before realism or inside it (owner's choice, 2026-12-31)
Ajay: "Yes, go with the split", then "Also split other phase too like this which can be done before and which are better to done after". How the game drives and works comes first, with plain shapes. How it looks waits for the realism phase (group I), so nothing is drawn twice.

| Group | Before realism | Inside realism (marked REALISM below) |
|---|---|---|
| B roads and wear | B01 to B07 | none |
| C cargo | C01 to C10 (own branch v0.7-cargo) | none |
| D deliveries | D01, D02, D05, D06, D07 (rules and plain stand-ins), D08 | D03 workers, D04 forklift animation, D09 different loading places |
| E roads and traffic | E01 to E18 with plain shapes | only the look of signals, bridges and buildings |
| F weather | F04 to F09 | F01, F02, F03, F10, F11 to F20 |
| G settings and speed | G01 to G06, G08, G09 (G04 on a phone waits for group H) | G07 texture and audio packaging |
| H phone test | waits for Ajay | |

Order: B, D, E, F, G. Work branch: v0.7-before-realism. Off-road driving (v0.7-offroad-and-barriers) and cargo (v0.7-cargo) are joined into it before D and E start.

Owner's rules of the same day that bind these groups:
- No test APK for now: do not export one, here or on GitHub. A push starts the build only on main or v0.6-* when project.godot or the workflow file changes, so v0.7 branches are safe. Merging into those branches is not.
- 64-bit phones only ("We don't need 32 bit for now"): the export is arm64-v8a alone and the build check fails if a 32-bit engine is inside. Takes effect with the next build he asks for.
- More before realism (Ajay, 2026-12-31): the research report's features, ten new routes with their own surroundings in every region, random missions, warehouses inside the regions, pay by weight and distance or time. Built on branch v0.7-routes-and-missions, which owns job creation, pay, fuel and routes. main.gd reads a job only through `_job()`. Group E junctions must work on any route from the route data. Vehicles move over for the horn (E04).
- No Rust now. G06 records the time to build one 250 m chunk and one physics step on a computer; only a proven slow part may move later.

## O — off the road (owner's request 2026-12-31, branch v0.7-off-road)
| ID | State | Task / acceptance gate |
|---|---|---|
| O01 | DONE | Decide rigid body or wider road solver: docs/OFF_ROAD.md. |
| O02 | DONE | Drivable strips with height, slope, grip, drag, soft ground and water. |
| O03 | DONE | Solid edges along 85 to 90 % of all road edges in all ten regions; drawn = solid, measured with rays. |
| O04 | DONE | Limits per region, no hole from start to end, end walls, bypass forks. |
| O05 | DONE | Hits by speed, weight and angle; trees and crates fall, rocks stand; parts, cargo and tipping react. |
| O06 | DONE | Save, load, recover, cars at the edge, assisted steering, Hindi warnings. |
| O07 | PENDING | Phone test: feel of hits, frame rate, touch gas in soft ground. |
| O08 | DONE | Crash and scrape sounds are in. Still true: overweight and give-way stops at bridges are still a brake plus a message, not a drawn gate. |
| O09 | BLOCKED | Realistic look of edges, ground and rocks: group I. |

## B — advanced road surfaces and vehicle wear
| ID | State | Task / acceptance gate |
|---|---|---|
| B01 | DONE | Audit existing surface definitions; list only missing physical parameters/shared data. |
| B02 | DONE | Extend surface profiles for rolling resistance and roughness; test dry/gravel/mud/sand/snow/ice/wood. |
| B03 | DONE | Per-wheel sampled pothole and breaker severity; slow crossing near-zero damage, high speed measurable impact. |
| B04 | DONE | Road hazard visual and physical locations agree; all 10 region seed determinism. |
| B05 | DONE | (Started by A18: wear, service and repair exist; do only what is missing.) Separate brake heat and tyre condition simulation, bounded values; sustained downhill and recovery test. |
| B06 | DONE | (Started by A18: wear, service and repair exist; do only what is missing.) Engine load/temperature and drivetrain wear; overloading and hill stress tests. |
| B07 | DONE | (Started by A18: wear, service and repair exist; do only what is missing.) Component repair, persistent conditions, safe old-save defaults, honest warning integration. Milestone regression. |

## C — cargo simulation
| ID | State | Task / acceptance gate |
|---|---|---|
| C01 | DONE | Audit existing cargo ledger; define missing per-category mass/fragility/friction/packaging/CG/weather sensitivity data. |
| C02 | DONE | Quantities and loaded mass conservation after load/loss/recovery; contract capacity checks. |
| C03 | DONE | Securing strength by rope/straps/chains/net/racks/container, menu interactions only if functional. |
| C04 | DONE | Cargo shift model based on acceleration, load, securing and slope; secured vs loose and braking/turning scenarios. |
| C05 | DONE | Couple cargo CG shift to vehicle load model; greater risk during shift, no arbitrary randomness. |
| C06 | DONE | Detached cargo pool triggers from actual force; max objects maintained and recovery ledger correct. |
| C07 | DONE | Liquid/tanker simplified slosh model; bounded response, compare empty/full/partial tank. |
| C08 | DONE | Rain-sensitive cargo and cover effectiveness; clear-vs-wet exposure checks. |
| C09 | DONE | Save/load cargo states and recovery identity; lost quantity persists without duplication. |
| C10 | DONE | Quantity payment test for good/partial/lost, no double deductions, fixed fee + actual accepted item value; clear receipt. |

## D — delivery experience
| ID | State | Task / acceptance gate |
|---|---|---|
| D01 | DONE | Pickup zone entry and parked/stop eligibility; reject moving/off-zone pickup. |
| D02 | DONE | Manifest and weight preview; route begins after explicit loading. |
| D03 | REALISM | Low-poly worker/pickup agent scripted interaction (no expensive NPC AI). |
| D04 | REALISM | Bounded representative forklift/loading animation with cancellable state, no duplicate cargo. |
| D05 | DONE | Secure cargo and departure confirmation; update actual loaded mass. |
| D06 | DONE | Receiving zone stop/parking, inspection and exact manifested quantities. |
| D07 | DONE | Unloading sequence with receiver dialogue; prevent repeat payout or skip. |
| D08 | DONE | Valid result receipt + XP/coins/save, next contract and garage actions; test perfect/damaged/missing deliveries. |
| D09 | REALISM | Distinct loading arrangements for existing destination types; reuse simple models. Milestone regression. |

## E — road graph and traffic
| ID | State | Task / acceptance gate |
|---|---|---|
| E01 | DONE | Data-model route junction IDs and directional edges; preserve current main route and bypass compatibility. Evidence: docs/ROAD_NETWORK.md; `scripts/road_map.gd`. |
| E02 | DONE | One additional mountain junction and short branch, physically traversable both ways; no teleport or broken mesh. Evidence: Junctions in all ten regions, 644 turns without a jump (tests/test_junctions.gd). |
| E03 | DONE | Route choice, minimap guidance, save/reload branch direction, U-turn room. Evidence: Way arrows, map, saved road, TURN ROUND button (tests/test_turn_round.gd). |
| E04 | DONE | Bounded traffic lane obligations (following, queues, return direction); density presets remain functional. |
| E05 | DONE | Safe overtaking/passing decision on wide roads; no passing in tight bridge/tunnel zones. |
| E06 | DONE | Single-lane bridge queue fairness for both directions, speed and load gates; heavy detours. |
| E07 | DONE | Optional traffic signals and junction priority in city, only after route graph proven. |
| E08 | DONE | Mountain road challenge pass (hairpins, bridges, turnout access, gradient) with controlled heavy truck traversal. Evidence: Ten new roads and two link roads in this region. |
| E09 | DONE | Desert branching and sand paths; geometry/traversal test. Evidence: Ten new roads and two link roads in this region. |
| E10 | DONE | Metropolitan intersections and flyovers; geometry/traversal test. Evidence: Ten new roads and two link roads in this region. No flyovers. |
| E11 | DONE | Forest muddy paths and wooden crossings; geometry/traversal test. Evidence: Ten new roads and two link roads in this region. |
| E12 | DONE | Snow mountain branching and icy hairpins; geometry/traversal test. Evidence: Ten new roads and two link roads in this region. |
| E13 | DONE | Rural lanes and farm routes; geometry/traversal test. Evidence: Ten new roads and two link roads in this region. |
| E14 | DONE | Coastal roads/cliffside junctions; geometry/traversal test. Evidence: Ten new roads and two link roads in this region. |
| E15 | DONE | Rocky canyon tight passages and detours; geometry/traversal test. Evidence: Ten new roads and two link roads in this region. |
| E16 | DONE | Industrial warehouses/construction network; geometry/traversal test. Evidence: Ten new roads and two link roads in this region. |
| E17 | DONE | Tropical winding wet slopes; geometry/traversal test. Evidence: Ten new roads and two link roads in this region. |
| E18 | DONE | Bounded traffic/chunk stress and all-route simulation; preserve offline mode. Milestone regression. |

## F — environment and weather foundation (still low-poly)
| ID | State | Task / acceptance gate |
|---|---|---|
| F01 | REALISM | Audit original/free commercially usable texture sources; verify each license and registry, download only needed source. |
| F02 | REALISM | Mountain-only low-cost sky/cloud quality and gradual transitions; no volumetric effects. |
| F03 | REALISM | Mountain near geometry/mid impostors/far horizons; measure draw count and memory proxies. |
| F04 | DONE | Rain visibility, grip, local particles and wet surface consistency. |
| F05 | DONE | Thunder delay and lightning reduced-motion/no-flash support, bounded audio and particles. |
| F06 | DONE | Mist/fog and driving warnings; reduced visibility + tyre grip tested. |
| F07 | DONE | Wind variation depending on truck/cargo profile, quality-independent simulation. |
| F08 | DONE | Dust/sandstorm visibility and traction, desert compatibility. |
| F09 | DONE | Snow/snowstorm visibility and ice traction, snow region compatibility. |
| F10 | REALISM | Low-cost windshield droplet/wiper support and optional weather quality if functional; no costly extra viewports. |
| F11 | REALISM | Mountain visual/performance review approval before further individual regional imagery upgrade. |
| F12–F20 | REALISM | One per region in order: desert, city, forest, snow, rural, coastal, canyon, industrial, tropical. Each requires approval of previous pass, verified licenses, measured cost and full traversal. |

## G — UI, options and optimization
| ID | State | Task / acceptance gate |
|---|---|---|
| G01 | DONE | Add only supported physics/road/wear toggles with saved defaults and reward rules, no fake options. |
| G02 | DONE | Cargo securement/inspection assists and warning feedback; test disabled vs enabled. |
| G03 | DONE | Weather selection/intensity and implemented quality settings; automatic persistence/reset. |
| G04 | WAIT (phone) | Camera/controls/refined FPP and mirrors on-device; regression of all 12 HUD layouts, manual steering and camera safety. |
| G05 | DONE | Automatic visual quality adjustment bounded by safe parameters; unchanged simulation quality. |
| G06 | DONE | Profile chunk allocations, geometry/instance memory, traffic/cargo pools; no continuous growth in long journeys. |
| G07 | REALISM | Texture/audio and packaging audit; original HD source excluded from runtime, preserve offline play. |
| G08 | DONE | Menu/save/import/export/confirmation/rollback tests and economy exploit checks. |
| G09 | DONE | Full headless end-to-end stress suite; no unverified performance claims. |

## S — service centres (owner's request 2026-12-31, branch v0.8-service-centres)
| ID | State | Task / acceptance gate |
|---|---|---|
| S01 | DONE | Places on straight, level, free ground in every region, on the map, walls solid. |
| S02 | DONE | Upgrades and style items show on every truck through named attachment points; free models only. |
| S03 | DONE | Drive in, door, list, work scene with skip, drive out; loaded truck and running job too. |
| S04 | DONE | One order = one payment = one save; closing the app inside is safe. |
| S05 | DONE | Way to the nearest centre, tow truck, Hindi. |
| S06 | READY | Join into `v0.8-realism`; then finishes, mirrors, wash and sharper models as listed in docs/SERVICE_CENTRES.md. |

## H — physical Android acceptance
| ID | State | Task / acceptance gate |
|---|---|---|
| H01 | WAIT (owner) | He has the v0.7.0 test app since 2026-12-31 and six things to check. Obtain physical supported Android device / user QA context. Document make, RAM, OS, settings; do not invent metrics. |
| H02 | BLOCKED | 20–30 minute representative routes: sample FPS/pacing, RAM, thermals, battery and input responsiveness. |
| H03 | BLOCKED | FPP/mirrors/chase/turning bays, weather and traffic, saves, delivery reward, rollover recovery tested on-device. |
| H04 | BLOCKED | Fix measured bottlenecks; rerun on same device; compare actual package/RAM/FPS with 30 FPS and 400–600 MB targets. |
| H05 | BLOCKED | Deliver signed low-poly milestone APK and source, evidence and known limitations; request explicit realistic-graphics approval. |

## I — realism, step by step
**STARTED by the owner:** on 2026-12-31 he wrote about the v0.7 test app "After this start with the realism part"; the app was delivered the same day. The plan is [docs/realism/PLAN.md](docs/realism/PLAN.md) (26 phases, 246 steps, 18 of them his stops); where each of the 508 steps of his directive went is in [docs/realism/DIRECTIVE_MAP.md](docs/realism/DIRECTIVE_MAP.md). This table is the working list: take the first ready step, tick it here with its commit, name the next.

| Phase | Name | Steps | State | Done | Ready now |
|---|---|---|---|---|---|
| P01 | Start and measuring | 6 | ACTIVE | P01.1 to P01.5 | P01.6 waits for the owner's phone |
| P02 | Picture pipeline and library | 8 | ACTIVE | P02.1 to P02.6, P02.8 | P02.7 with the first approved model |
| P03 | Light, sky and quality levels | 10 | DONE on the computer | P03.1 to P03.10 | cabin lamp and street lamps come with P05 and P15 |
| P04 | A different look for every mission, kept in the save | 5 | ACTIVE | P04.1 | P04.2 |
| P05 | The cabin | 20 | APPROVED 2026-12-31 | P05.1 to P05.15 | left: a real recorded click for the indicators (needs his approval), rain on the glass comes with P08.9 |
| P06 | The highway truck with trailer | 13 | APPROVED 2026-12-31 | P06.1 to P06.9, P06.12 (31 December); 21:45: real bodies for the eight smaller trucks and the traffic trucks | P06.10 scratches, P06.11 attachment slot; dust only shows on realistic models |
| P07 | Desert, the pattern region | 17 | APPROVED 2026-12-31 | P07.1 to P07.18 | - |
| P08 | Rural Villages, with rain and the wet road | 13 | WAITS | - | - |
| P09 | Rocky Canyon | 10 | WAITS | - | - |
| P10 | Coastal Region | 11 | WAITS | - | - |
| P11 | Tropical Hills | 11 | WAITS | - | - |
| P12 | Dense Forest | 11 | WAITS | - | - |
| P13 | Himalayan Mountains | 10 | WAITS | - | - |
| P14 | Snow-covered Mountains | 11 | WAITS | - | - |
| P15 | Metropolitan City | 12 | WAITS | - | - |
| P16 | Industrial Region | 11 | WAITS | - | - |
| P17 | The other trucks and the vehicles around you | 9 | DONE (step 7 left out, see below) | - | - |
| P17B | Service centres in the realistic look | 5 | DONE, he has not seen it on a phone | - | after P07.17 |
| P17C | Suspense: tense moments, streak, story | 1 | DONE 2027-01-02, all 68 groups, not seen on a phone | - | his wish, 06:57 |
| P17D | Race missions against several computer drivers, pay by place | 1 | DONE 2027-01-02, not seen on a phone | - | his wish, 07:22 |
| P17F | Two lanes each way on the roads of a race | 1 | DONE 2027-01-02, not seen on a phone | - | his wish, 18:06 |
| P17E | Himalaya: cliff roads with a deadly drop | 1 | DONE 2027-01-02, not seen on a phone | - | his wish, 13:23 |
| P18 | People, animals and life at the road | 5 | DONE 2027-01-02 (step 4, workers with better movement, needs people models with bones), not seen on a phone | - | - |
| P19 | Traffic that thinks a little more | 5 | WAITS | - | - |
| P20 | Roads that are still missing | 5 | WAITS | - | - |
| P21 | Driving details that are still missing | 5 | WAITS | - | - |
| P22 | Goods, career and menus that are still missing | 11 | WAITS | - | - |
| P23 | Sound | 6 | DONE on the computer | joined from v0.8-sounds | a listen on a phone |
| P24 | Polish and speed over all regions | 8 | WAITS | - | - |
| P25 | Final checks | 9 | WAITS | - | - |

After P01.1 these may start beside P01: P05.1 (search for free truck and cabin models), P19.1, P20.1, P21.1, P22.1, P23.1. The rows marked REALISM in groups D, F and G and the rows I01 to I11 are covered by this plan; do not work from them.
Work for later, not now: [docs/FUTURE_WORK.md](docs/FUTURE_WORK.md) (diggers, ground that changes, knocking down).

**His answers to 18 questions are in [docs/realism/ANSWERS.md](docs/realism/ANSWERS.md); they win over older notes here.**

Owner's added rule (2026-12-31): when the phase starts, make only two or three trucks first and show him those before any others. He sent ten reference pictures, one per region; they are only with the owner, not in this repository. They show the wanted mood only: make original designs with no real makers' names or logos.

More of his rules for that phase (2026-12-31), kept here so they are not lost:
- Quality target: twelve more pictures in the same folder. That quality is wanted beside the road, not a whole visible city.
- Weather in several quality levels.
- If the frame rate drops, bring fog in at about 100 m so the phone draws less. Free the road behind from memory and draw only what the camera sees. He leaves the final choice to us.
- Use free downloaded HDR images with checked licences. Make no image with code. He will provide a list of pictures himself; the skies and that list are collected outside this repository.
- Starting numbers from v0.6: at most 6 road chunks alive, 62.4 MB static memory after every 10 km of a 60 km run on a desktop, so freed road really leaves memory. Never measured on a phone.

What the plan shares with this queue, so nothing is built twice. When the phase starts, check the finished rows first and only add what is missing.
| Plan phase | Already covered or planned here |
|---|---|
| R00, R01 readiness and audit | A15, A16, G08, G09; docs/MENU_INVENTORY.md |
| R02 free asset pipeline | F01, ASSET_REGISTRY.md |
| R03 road networks | E01 to E17 |
| R04 terrain, R05 materials, R08 vegetation | F03, F12 to F20, I06 to I09 |
| R06 lighting and reflections | I06 to I10 |
| R07 atmosphere, sky and weather | F02, F04 to F10 |
| R09 billboards and impostors | F03 |
| R10 truck exteriors and interiors | G04, I02 to I05 |
| R11 vehicle physics | A01 to A16, B02 to B06 |
| R12 traffic and pedestrians | E04 to E07, E18 |
| R13 cargo and delivery | C01 to C10, D01 to D09 |
| R14 career, R15 economy, R16 upgrades | B07, C10, D08, existing economy |
| R17 menus and settings | M01 to M07, G01 to G03, G08 |
| R18 controls | M05, M07, G04 |
| R19 audio | M06, F05, G07 |
| R20 graphical polish | I10 |
| R21 mobile optimization, R22 presets | G05 to G07, H02, H04 |
| R23 final quality check | G09, H01 to H05 |
| ID | State | Task / acceptance gate |
|---|---|---|
| I01 | DONE | User explicitly approves high-detail realistic graphics (2026-12-31). Do not start merely because other tasks finished. |
| I02–I05 | BLOCKED | Separate visual vehicle pipeline, one truck exterior, one cabin, then other trucks only after measured Android benefit. |
| I06–I09 | BLOCKED | Texture/lighting/vegetation in the desert first (his answer, phase P07), then the other regions one by one, each after his approval; preserve lightweight visual tiers. |
| I10 | BLOCKED | Realistic visual enhancements (wipers, splashes, tyre tracks, mud/dirt, day/night) one at a time, profile each. |
| I11 | BLOCKED | Future expansions (trailers/container/tankers/logging vehicles, company, AI drivers, convoy/multiplayer, stations/workshops) separately approved and scoped; not trial requirements. |

## Evidence log (append only)
- Baseline: v0.5 CI verified as recorded in PROJECT_STATUS.md. No new task marked complete without test evidence.
- A01 DONE: scripts/vehicle_loads.gd and tests/test_vehicle_loads.gd; implementation lead reported 7 passing checks. 10 t load = 98,100 N; front acceleration/static/braking loads 43,716.7 / 49,050 / 59,716.7 N. Symmetric lateral transfer, nonnegative extreme and slope/inner unload passed; empty/loaded CG .530/1.10 m vs .411/1.369 m. No APK.
- A02 ACTIVE: bind telemetry to existing fixed-step solver and test actual loads; no changed steering, traction, visuals or saves.

- A02 DONE: fixed-step live FL/FR/rear-group L/R normal-load telemetry, recovery/setup/cargo refresh, slope-aware projection; legacy force and rollover unchanged. Implementation lead reports 11 load checks, 14 vehicle dynamics checks and 10 manual driving checks passing.
- A03 ACTIVE: per-truck mechanical geometry data; validate all three models and loaded/unloaded conservation, no claimed real-world calibration.
- A03 DONE: existing SPECS extended with estimated per-model CG/bed, tyre width, front-driven layout and wheel-center track; pickup and Summit AWD, cargo rear-driven. 18 passing load/geometry checks reported. Solver forces unchanged (estimates, not calibrated).
- A04 ACTIVE: driven-wheel normal-load traction cap on demanded engine force only; focus dry/low-grip/grade/layout tests and regional route regression.
- A04 DONE: 6 focused driven-axle traction tests reported passing. Equal-demand 3 s dry/slick cargo truck 6.72/2.10 m/s, caps 35,657.8/5,304.4 N, 4x2/AWD grip per kg 4.15/8.83 N/kg; uphill front support 28,321.5/26,340 N at 9.5% grade, loaded climb 5.36 m/s. Legacy 14 vehicle, 10 manual and 10 region traversals passed.
- A05 ACTIVE: load-aware lateral capacity, retain manual steering and low-speed U-turn; high-speed dry/slick and unchanged steering regression.
- A05 focused gate passed (6 checks, lateral capacity monotonicity and unloaded zero, dry/slick lateral accel 4.31/0.63 m/s²; capacity 55,734.8/9,176.7 N, outward slip 0.000/0.213 m/s; parking no artificial skid; 10 manual and 14 vehicle checks). Regional run pending; do not mark DONE before result. A06 conditional task issued: load-aware brake split, wet/dry and bridge queue regression; start only after region gate.
- A05 DONE: all 10 loaded regional traversals passed, no failures, six-chunk cap maintained. A06 ACTIVE.
- A06 DONE: 14 brake checks, 10 manual, 14 dynamics, 6 lateral, 6 traction and 10 loaded region traversals passed. Stop from 10 m/s: empty dry 7.09 m, loaded dry 10.95 m, loaded wet grip .4 13.49 m, ice grip .2 26.20 m. Front/rear allocation capped, friction ellipse uses tyre (not external) force, zero/pedal-release no reverse drift, stable in-turn braking. Grip saturation telemetry only, not physical wheel lock. Wet .55 test initially tied dry due hardware cap; deliberately tested lower grip with effect.
- A07 ACTIVE: pure torque/ratio data and shift selector/hysteresis + tests; no integration until A08. If session must end, preserve checkpoint and resume first active task.
- A07 DONE: scripts/truck_powertrain.gd + tests/test_powertrain.gd, 21 passing pure helper checks across all 3 models: descending ratios, RPM vs speed, finite bounded torque, unknown gear guard, neutral/forward/reverse exclusive, loaded lower gear, 0.6 s minimum shift interval and hysteresis. No engine/UI integration.
- NEXT: A08 READY after source checkpoint. Integrate torque/gear helper with engine demand and accurate RPM display using actual wheel speed, retaining traction caps, neutral/reverse and bridge stops; acceptance is measured acceleration/gear changes/grade performance and full relevant regressions. A16 remains the eventual v0.6 APK gate; no APK at A07.

- Checkpoint full integrated regression: tools/test.sh exit 0, 344 PASS lines plus separate geometry/HUD/bay suites, zero failures. A08 READY; no APK exported. Evidence: docs/v06-checkpoint-test.txt.
- v0.6 session 2026-12-31: baseline before new work: 18 of 18 suites pass, 344 PASS lines (tools/test_focus.sh all, 34 s with 4 cores).
- A09 DONE (model only): scripts/truck_suspension.gd, 53 checks. A11 DONE: docs/A11_SOLVER_COMPARISON.md, 6 checks, keep the current solver.
- M01 to M06 DONE: simple_menu 88 checks, menu_settings 121 checks.
- A08 DONE: engine torque x gear x final drive / wheel radius now drives the truck; load-aware automatic, shift pause, launch slip, engine brake, reverse gear. 33 driving checks (tests/test_gearbox_driving.gd), all 19 older suites pass. Old to new, 0-50 km/h empty/loaded s: pickup 4.3/5.8 to 4.5/5.9, cargo 4.9/7.7 to 7.4/11.1, Summit 5.1/8.5 to 8.3/13.1. Loaded climb at 9.5 % km/h: 87 to 72, 76 to 42, 72 to 35. Foot off on an 8 % descent: 58 to 66 before, 23 to 40 now.
- A10, A12, A13, A14 DONE: 49 checks in tests/test_ride_impact_rollover.gd, all older suites pass. Wheels move one by one and the body follows them; the old body lean pointed INTO the turn and is fixed. Potholes sit on one side of the road, where they are drawn, and can be avoided. Worn brakes and tyres lengthen a 50 km/h stop step by step (Summit 22, 32, 54, 82 m at 0, 40, 80, 100 % wear). Rail: only speed into the rail does damage (scrape about 1, steep hit about 13). Rollover: tipping limit from centre of gravity and track; loaded Summit at full lock and 60 km/h goes over after 3.8 s, can be saved by straightening, slides when empty. Full 10 km at full throttle now costs 11 to 13 % damage (was 29 to 34 %).
- M07 DONE: cloud texture repeats without an edge (tools/make_tileable.py), accelerometer switched on for tilt (needs a phone), Hindi for the new messages.
- A17, A18 DONE: 42 checks in tests/test_upgrades_service.gd. Level 0 to 5, loaded: Summit 0-50 km/h 13.4 to 8.4 s, Cargo stop from 54 km/h 23.5 to 16.9 m, wet grip 40 to 50 % g. First service in normal use: tyres about 70 km, suspension and brakes about 200, engine about 340.
- Full run: 25 of 25 suites, 644 PASS lines, 0 failures (tools/test_focus.sh all, 80 s).
- A15 DONE: 15 checks in tests/test_v06_matrix.gd plus ten region traversals in tests/test_region_driving.gd.
- A16 benchmark (desktop, 4 cores): truck step median 213 us, p99 589 us (v0.5: 134 and 466); 6 chunks peak, 0 physics bodies; memory flat over 60 km.
- A16 DONE: GitHub run 52894336480 on commit 0034c27 passed tools/test.sh, export, signature and package checks; test APK version 0.6.0, code 6, com.beyondroads.trucksimulation.trial06. Not published, not tried on a phone. NEXT: phone test H01 to H03; suggested next group C (cargo).
- M08, M09 DONE (v0.6.1): 38 checks in tests/test_turn_and_graphics.gd. Full run: 26 of 26 suites, 684 PASS lines, 0 failures. Found and fixed on the way: a graphics change during a paused night trip lit the road like day, and shadows made the picture brighter.
- v0.6.1 build: GitHub run 52899111459 on commit c9a091e passed the suite, export and package checks; not published. Test APK version 0.6.1, code 7, same app ID and signing key as the 0.6.0 test APK built here, so it updates over it.
- v0.7 session 2026-12-31, branch v0.7-before-realism. B01, B02 DONE: docs/ROADS_AND_HEAT.md, scripts/road_surface.gd. B04 DONE: tests/test_road_hazards.gd, 60 drawn hazards in ten regions within 0.45 m of the felt place, 174 hazards agree on bridges.
- B03, B05, B06, B07 ACTIVE: rules and tests finished (road_surface.gd wheel_hits and wheel_impact, part_heat.gd, part_service.gd; 38 checks in tests/test_surfaces_and_heat.gd). Not yet connected: truck.gd waits for the off-road branch.
- F04 to F09 ACTIVE: 22 checks in tests/test_weather_driving.gd, connected to the game except extra drag, headwind and dust on the engine, which need truck.gd.
- G06 first numbers, desktop with 4 cores: one 250 m chunk takes 16 ms (median), 31 ms (95 %), 54 ms (slowest, snow region), all in one frame; a truck step 0.2 ms. The chunk is the part to spread over frames first. tools/benchmark_chunks.gd.
- C01 to C10 DONE (branch v0.7-cargo): tests/test_cargo_care.gd. The old model slid goods to the inside of a turn, and braking pushed them sideways; both are fixed. Measured: straps 0.68 tension after 3 km of good road, rope 0.47; the heavy truck tips at 0.46 g with its load 40 cm aside instead of 0.56 g; medicine open in heavy rain for 5 minutes is worth 47%, covered 100%. A review found six more faults (goods lost for good after a rollover, Recover message hidden, warning that never ended, container under a cover, free container, pick-up while on the side); all fixed with tests. No APK built, at the owner's request. NEXT: join with the off-road branch.
- Cargo branch v0.7-cargo (3173beb) joined into v0.7-before-realism: 31 suites, 818 PASS lines, 0 failures.
- D01, D02, D05, D06, D07, D08 DONE: scripts/dock.gd and 45 checks in tests/test_delivery.gd. Plan card before loading (items, weight, bridges too weak), 4 to 14 s of loading item by item, TIE DOWN before leaving, inspection, unloading, one payment. Driving off stops the work and nothing is lost, paid or doubled; a save during the work keeps the finished state only. Perfect, 4 damaged, 5 missing of 14 pay 464, 366, 303 coins on the first job. Boxes stand in for people and forklifts (D03, D04, D09 in realism).
- G01, G02, G03 DONE: every rule switch acts on a real system and lowers the pay as before; new Lightning flashes and Tie down by itself; warnings on and off, tie-down on and off and saved weather tested in tests/test_delivery.gd (51 checks). No separate switch for heat: it follows Part wear, to keep the settings short.
- Several stops in one trip DONE (Ajay's fuel, feed and milk trucks, rules only): 26 checks in tests/test_delivery_stops.gd. The trucks, their jobs, the road network, junctions, side roads and the loading and unloading animations (D03, D04, E01 to E03, E08 to E17) moved to branch v0.7-routes-and-missions, before realism. E04 to E07 and E18 stay here and wait for its road network.
- O01 to O06 DONE (branch v0.7-off-road from ebd1998): 29 of 29 suites, 774 PASS lines, 0 failures. A mechanical-engineer review found 5 faults (open edge at bypass ends, repeat hit after a car touch, digging ignored the pedal, assisted steering on the way back, saving behind the start line); all fixed and covered by tests. No APK was built, as the owner asked.
- Off-road branch v0.7-off-road (7e907a6) joined: 35 suites, 987 PASS lines, 0 failures (commit 5733126).
- B03, B05, B06, B07 and F04 to F09 DONE: connected in truck.gd, 26 checks in tests/test_truck_heat_weather.gd. Fully loaded, 5 minutes on the brakes down 9 %: 304, 373, 405 C and a stop from 50 km/h in 19, 33, 44 m instead of 17, 20, 22 m; slowly with the engine holding the brakes stay cold. An overheated engine still climbs our steepest 9.5 % at 23 km/h or more. Normal driving in the hottest regions stays below every warning (93 C, 178 C). Pothole and breaker act wheel by wheel. Headwind, tailwind, deep snow and dust act on speed and engine wear. Temperatures are saved with the trip and shown in Pause, Truck. No phone was used.
- G06 first half: the next 250 m chunk is built in pieces of about 2 ms per frame. Longest single frame, 252 chunks over all regions on a desktop: median 4.2 ms, 95 % under 6.0 ms, slowest 7.7 ms; built at once it was 16.8, 21.4 and 23.9 ms. Same chunk either way (tests/test_chunk_pieces.gd). Truck step about 0.2 ms. Not measured on a phone; no Rust needed so far. Open: memory over a long drive.
- G05 DONE (moved before realism on Ajay's words of 2026-12-31): scripts/smooth_play.gd judges 3 seconds of frame times against the player's FPS limit. Steps: shadows and small plants; far detail and sharpness; view closes in twice; fewer vehicles twice. Raises after 20 good seconds, and waits twice as long after a raise that failed. View at the last step: about 200 m at 80 km/h, further on slippery ground, 110 m when slow. Vehicles leave only out of view. Weather sight, grip, warnings and pay are untouched. Switch "Automatic" in Settings and in Pause, Graphics. tests/test_smooth_play.gd uses made-up frame times; real phone speed is not measured.
- G08 DONE: tests/test_money_and_saves.gd (26 checks). Closed: selling a worn truck and buying it again was cheaper than repairing it; deleting or replacing a saved trip removed the damage; jobs and garage could change a running trip.
- Form answers DONE: scripts/trip_rules.gd, tests/test_trip_rules.gd (29 checks): time limit only on fast jobs, roadside help for coins, random hour, easy or real driving.
- E04 to E07 and the horn DONE: docs/TRAFFIC.md, tests/test_traffic.gd (34 checks). Traffic step on a desktop: about 0.42 ms with 12 vehicles, 0.12 ms with 4.
- G06 second half, G09 and E18 DONE: tests/test_stress.gd drives 20 trips through all ten regions with the most traffic, twice round. Desktop: the game's data at most 105 MB, 4 MB more in the second round, no node left behind, game step 0.76 ms on average and 5.1 ms at most (61.8 ms before side roads were opened while loading). Drawing: about 230 draw calls and 45,000 triangles at Low, 260 and 56,000 at High, 37 MB video memory (tools/measure_drawing.gd). Phone speed is not measured.
- Traffic colours DONE: repainted versions of 11 kinds, no twins on the road, a place for painting PNGs on bus and box truck (assets/paintings). G04 on a computer: HUD layouts, steering, camera and mirrors checked by test and picture; the phone part waits for group H.
- Routes and missions DONE (branch v0.7-routes-and-missions, docs/ROAD_NETWORK.md and docs/MISSIONS.md): ten regions with ten new roads each and link roads between them, twelve kinds of random missions, quick missions, eight trucks with bodies, truck needs from real driving numbers, loading animations with a skip button, fuel stops, road events, people and animals at the road, side mirrors, own songs, truck style items, hit and scrape sounds, hired drivers, pretend extra coins and test money for test builds only. Open: free models for the three open trucks, everything on a phone.
- FINAL JOIN before realism DONE on the computer (branch v0.7-before-realism): routes and missions joined; a robot player (`tools/play_through.gd`, `play_career.gd`, `play_city.gd`) drove all 12 kinds of mission to the pay in all ten regions, easy and real, with saving half way, a region change, roadside help, a hard job refused and done after upgrades, a bought truck and body, a hired driver. Fixed on the way: jams on the two-lane city bridges, two cars meeting on a narrow bridge, no way to turn round when the next stop is behind (TURN ROUND button), badly damaged trucks that could not climb, free drive with trucks 4 to 8, Recover in front of a bus. New: small gauge in the top row, tilt driving, weather per trip (`WeatherManager.mission_weather`, kept by the trip's id). A real v0.6 save opens and finishes.
- Still open before realism: G04 on a phone (speed, heat, touch, tilt, own songs), and a package when Ajay asks for one.
- Full run after the join and its fixes: 53 of 53 groups, 1421 PASS lines, 0 failures (TEST_RESULTS.md).
- HANDOFF FILES DONE (owner's request 2026-12-31): HANDOFF.md, AGENTS.md, README.md, PROJECT_STATUS.md, KNOWN_ISSUES.md, TEST_RESULTS.md and PERFORMANCE_REPORT.md rewritten so another AI can carry on from the repository alone; older texts in docs/HISTORY.md; docs/STATUS.md, docs/HANDOFF.md and docs/KNOWN_ISSUES.md only point to the root files; pictures, skies and free files for realism listed in docs/realism/ (lists only). From now on every finished piece of work updates these files (AGENTS.md, rule 1).
- Realism list, 2026-12-31: the owner's 44 HD pictures (beyond-roads-hd-assets, 3eb7318) are registered in docs/realism/PICTURES.md with a place for each, the rule for picking a set per mission, and what stays out. Nothing converted or put into the game; the phase stays locked.
- Realism answers, 2026-12-31: the owner's 18 answers are in docs/realism/ANSWERS.md; blocked first steps RD01 to RD24 written. List only, the phase stays locked.
- Test app v0.7.0 DONE, 2026-12-31, on the owner's request, for him only: built here from this branch, version code 8, app id `com.beyondroads.trucksimulation.trial07` (beside v0.6.1), 44,632,151 bytes, SHA256 starts d34aadc5. A packed test app now starts with the test money on (`TestTools.packed`), a public one never has it. 53 groups, 1428 PASS lines; the packed game passed four groups and one whole fuel round on a computer. Phone results open.
- Realism plan DONE, 2026-12-31: docs/realism/PLAN.md, DIRECTIVE_MAP.md (all 508 placed), FUTURE_WORK.md. It replaces the short list RD01 to RD24. No realism step has been worked on yet.
- P01.1 DONE 2026-12-31: branch v0.8-realism made from v0.7-before-realism (6df1844); 53 of 53 groups pass (179 s, 4 cores).
- P01.2, P01.3 DONE: tools/look_check.gd, six places twice the same to the last dot; numbers of all ten regions in PERFORMANCE_REPORT.md. P01.4 DONE: limits per level there. P01.5 DONE: docs/realism/RENDERER.md, Compatibility stays.
- P05.1 DONE: docs/realism/TRUCK_MODELS.md. Free hands found (CC0). No realistic free cabin; the owner was asked on 2026-12-31: his own cabin picture laid over simple shapes, or a free stylised 3D cabin.
- P02.1 to P02.5 DONE 2026-12-31: tools/make_phone_copy.py and tools/pack_plants.py make every copy named in docs/realism/PHONE_COPIES.csv (28 skies, 7 desert cliffs, 13 surfaces, dust, rain on glass, 4 trees: 24 MB). P02.6 DONE: scripts/realism_kit.gd, one shared material per surface, three amounts of detail, leaves the memory when unused; no surface is on the road yet (that is P07). P02.8 DONE: tests/test_realism_files.gd.
- P03 DONE 2026-12-31: scripts/real_sky.gd and look_catalogue.gd. One sky per trip chosen by its id, one in memory; sun, haze and even light follow it; a film curve in one colour step gives real whites at every level (before it, the two low levels showed a flat grey sky, because a scaled picture holds nothing brighter than 1); shadows from Medium up; new settings Sky, Reflections, Smooth edges; automatic graphics in his order, clouds first. The cloud picture is the old one until the approved one (shortlist no. 7) is ready.
- P07.1 to P07.3 DONE 2026-12-31: scripts/work_sites.gd (empty lists, marks are checked), a grip table (road_surface.gd) and a look table (ground_look.gd ROADS) side by side, every stop under its own node `Place_<id>` with `rebuild_place(id)`; tests/test_room_for_later.gd.
- P07.4 to P07.7 DONE 2026-12-31: scripts/ground_look.gd, one shader for land and roads with seven stacked surfaces (tools/make_ground_set.py). Sand gathers at the edges, crossings are joined without a seam, worn asphalt lies where the grip table makes it worn, slopes get red rock, dunes are smooth. Setting "Land and road": plain, bumps, bumps and shine.
- P07.10 DONE 2026-12-31: scripts/far_ring.gd and tools/make_far_ring.py, the owner's seven canyon pictures as one strip round the horizon, coloured by the haze of the hour, hidden by thick weather.
- P05.3, P05.4, P05.8, P05.8a to P05.8d DONE for the simple cabin, 2026-12-31: scripts/cabin_hands.gd, the hands the owner approved ("Use these hands"): two-hand grip that follows the wheel, open palm of the door side on big turns, inner hand to the lever when the gear changes and back, horn hand; arms reach to fixed shoulders. The driver now sits in front of the wheel, on the right as in India or on the left (settings "Steering wheel side", "Driver's hands", in Hindi too). tests/test_cabin_hands.gd, tools/shoot_hands.gd. The real closed cabin comes with truck 1, which waits for his download.
- 2026-12-31, 21:45 DONE: real bodies for all smaller trucks and six kinds of traffic trucks, his 29 new pictures, hoarding lamps, fuel prices, kilometre stones. 22:05 DONE: city footpaths. 22:20 DONE: paintings on roofs and cabs. 22:30 DONE: look-around stick. 22:45 DONE: 22 pictures from his ZIP files. STOPPED here on his word (credit).
- P07.18 NEW, after the cabin: fuller land near the road, lit petrol pump at night, smaller bridge lamps and a dry river bed (KNOWN_ISSUES.md).
- P07.14 to P07.16 DONE on the computer 2026-12-31: eleven kinds of robot missions paid, levels measured (PERFORMANCE_REPORT.md), asphalt made lighter because it was black at night, pattern written in docs/realism/REGION_PATTERN.md. Bridge of the main road: approved stone bridge, twice in a row, under our own road (`RealModels.bridge`). P07.17 STOP: his look, with one test app he asked for.
- P07.12 DONE 2026-12-31: rails with the pressed wave, posts, end blocks and green boards wear photo steel, paint and concrete from the shared stack (`RealModels.blocks`, `sign_board`, `road_stuff`), one drawing step a road piece; names stand on the boards instead of floating. Also real now: power plant, factory, tanks, silos, forts, camels, salt heaps.
- P07.8, P07.11 DONE 2026-12-31, P02.7 with them: scripts/real_models.gd says which approved model stands where a plain one stood, region by region; near and far versions, one shared material for the Grab3D models. In the desert: haveli, mud houses, town house, petrol pump, metal warehouse, dairy shed, tents, market stalls, date palms, dry trees, bushes, boulders, wind turbines, power towers. tools/bring_model.py and tools/compress_model_pictures.py bring a model in.
- P07.13 DONE 2026-12-31: scripts/wheel_dust.gd, the owner's dust and smoke pictures behind the rear wheels (by ground, speed and wet), at the exhaust and in a storm; a dust storm colours sky, haze and land. Water in every region mirrors the sky (scripts/water_look.gd); yards are trodden gravel. Heat shimmer left out: it needs a second picture of the whole screen, too dear for the 4 GB phone.
- Clouds DONE 2026-12-31: the approved five (no. 7) in one strip that turns slowly round the sky (tools/make_cloud_ring.py, weather_manager.gd), one draw call; switched off first when the frame rate drops.
- P05.9 DONE 2026-12-31: `truck.set_signal`, `set_hazard`, lamps at all four corners, go off after the turn, buttons beside the pedals (hazard only while slow), keys , . /; with the right indicator on, slow at a junction, the first one who comes and can still stop lets the truck turn. Window edges: tools/smooth_cabin_edges.py and the SHELL shader. Skin: SKIN shader in cabin_hands.gd.
- Desert edges DONE 2026-12-31 (his words: "make desert edges natural Luke sand"): ground_look.gd (sand on edge and lines, `_bank_quad`, `_yard_quad`), slopes at bridge ends in `_natural_point`.
- P05.15 and P07.17 DONE 2026-12-31, 18:43 his time: "Both look good" (cabin and desert). The desert look is the base for the other nine regions.
- P05.6, P05.10, P05.12, P05.13, P05.14 DONE 2026-12-31: dirt on the windscreen outside the wipers' path (from Medium, more in dusty regions, off with Reflections off), one warning word on the dials (hot brakes, hot engine, low fuel, service), cabin gives a little with the springs (none with Less motion), seat height and distance in the camera settings, looked at from six views by day, sunset and night. Open: P05.9 indicators and hazard lights. P05.15 STOP: his look.
- P05.3, P05.4, P05.5, P05.7, P05.8, P05.11, P05.11a DONE with the real cabin, 2026-12-31: approved closed cabin (172 to 175, Grab3D 264, 270, 274), one file for each side of the wheel with shared pictures; needles and a speed number move; rear camera on the dashboard screen, left and right view in the door mirrors, one small picture drawn at a time; lever placed so that the hand on it is seen; truck lamps no longer light the cabin floor. tests/test_real_cabin.gd, 23 checks.
- P05.11a NEW, owner 2026-12-31: "Rear camera should be on the dashboard as real vehicals". And: "Also fit left and right mirror at there real places only". Rear picture on a screen in the dashboard, side views only in the door mirrors, both seen from the seat or with a small look to the side, no floating panels in the cabin view. Comes with the cabin step, after the desert.
- P05.2 DONE 2026-12-31: he approved all 38 of docs/realism/ASSET_SHORTLIST.md. Not in the game yet.
- Service centres (S01 to S05) joined into this branch, 2026-12-31. Sounds approved by the owner and joined, 2026-12-31: `sounds.tunnel` follows the tunnel, the workshop plays door, tools, air gun, spray and lift. P23 is done but for a listen on a phone.
- RT01 DONE, 2026-12-31, on the owner's request ("Region comes when we cross tunnels"): tunnels between the ten regions, branch v0.8-region-tunnels from v0.7-before-realism (6df1844). Ways, missions, guide, pay, saves, traffic and turning round go through them; the old region leaves memory inside. 53 groups, 1441 PASS lines, 20 crossings with level memory, change 0.6 to 1.5 ms (docs/ROAD_NETWORK.md, TEST_RESULTS.md, PERFORMANCE_REPORT.md). Not tried on a phone.
- RT02 DONE 2026-12-31: joined into `v0.8-realism`; the sky of the next region is loaded inside the tunnel.
- S01 to S05 DONE, 2026-12-31 (branch v0.8-service-centres): tests/test_service_centres.gd, 95 checks; with `-- all` every one of the 8 trucks in all 10 regions, 80 visits from both sides, no scratch. Prices equal the menu garage, one coin short buys nothing, a kill after paying keeps the work and takes the coins once. Worn tyre grip floor on soft ground 0.2 to 0.45. Full run: 1520 PASS lines in 54 groups, 0 failures. Computer only.
- P22 menu part DONE early on the owner's wish, 2026-12-31: scripts/menu_calm.gd, new first screen and PLAY cards in scripts/front_menu.gd, own pictures by name (scripts/own_picture.gd). Next: sign boards, then a report and a stop for his word.
- Sign boards DONE, 2026-12-31: scripts/road_sign.gd for direction, junction, tunnel, bridge, turning place, stop names and kilometre stones. STOP: report with pictures, wait for his word. Then: city footpaths without barriers, the look of the highway truck, the look-around joystick, app icon, desert land near the road and the pump at night, villages with rain.
- The owner's 34 pictures DONE, 2026-12-31: tools/make_own_pictures.py (light copies), scripts/own_picture.gd (found by the start of their names), scene_kit.gd `picture`, mountain_world.gd `_add_pictures` and `_add_small_signs`, paintings by vehicle_paint and truck_paint shaders. 90 more pictures are on the way.
- P07.18 DONE 2027-01-01, 06:31: land filling, dunes, light stones, pump lamps. All groups run at the end of P07: 64 of 65 pass (new: desert_land, 11 checks); `stress` fails as it did before this step, see KNOWN_ISSUES.md. Found on the way and fixed: small plants at the road edge were drawn without leaves; lower levels drew them only in the first part of each 250 m piece; dunes were shaded like cut banks. Left out, because he did not name them: smaller bridge lamps, dry river bed. NEXT, each on his word: the picture check by an agent in all ten regions, picture memory on the lowest level, then P08.
- PICTURE CHECK and MORE TRAFFIC DONE 2027-01-01, 08:38: see HANDOFF.md. Also fixed: the record of a hit vehicle stayed behind when two vehicles changed places in the list. Touched test groups pass; `stress` still fails as before. NEXT, each on his word: picture memory on the lowest level without lower quality, then P08.
- PICTURE MEMORY DONE 2027-01-01, 13:56: see HANDOFF.md. Touched test groups pass, `stress` too. NEXT, on his word: P08, the villages with rain and wet roads.
- OLD WALLS DONE 2027-01-01, 14:14. NEXT without waiting (his word): livelier roads and random traffic, then P08.
- LIVELIER ROADS DONE 2027-01-01, 14:32. NEXT without waiting: P08, villages with rain and wet roads.
- P08.8, P08.9, P08.10 DONE 2027-01-01, 14:54. P08.1 to P08.7 wait for the owner: files and network access. Without them, steps that need no new files can go on.
- P08.1 to P08.7 DONE 2027-01-01, 15:39: realism_files 36, hamlets 20, roadside 42, chunk_pieces 24, stress 8, own_pictures 55 pass. NEXT: P08.11 check by a separate agent, then the other regions.
- P08.11 DONE: a separate agent named 12 faults in the villages; fixed: gas depot, white house, tree and field light, blue ditches, smeared banks, tents, reeds, clouds in rain.
- P09 to P14, steps 2 to 5 DONE 2027-01-01, 16:33. Full run: 63 of 66 groups passed, the other three (realism_files, roadside, room_for_later) were corrected and pass. NEXT: gates in the walls at settlements, lit windows at night, kilns; then P15 city and P16 industry; then a separate check of all regions.
- P15 and P16, steps 2 to 5 and 8 in part, DONE 2027-01-01, 20:02. All groups: 65 of 66, off_road corrected and passes. NEXT: a separate agent checks all ten regions, then speed work on triangles.
- Look check of nine regions by a separate agent DONE 2027-01-01, 20:30: 12 faults, 10 worked on. NEXT: speed step (cabin, truck, mirrors, vehicles), then P17 by docs/realism/PLAN.md.
- Speed step and mirror rule DONE 2027-01-01, 21:03. The rear screen plays only in reverse, a door mirror only with its indicator (and in reverse), nothing is drawn for them at rest. Seats are left out while they cannot be seen, the far land is drawn in pieces. Groups real_cabin 48, cabin_hands 16, smooth_play 35, turn_and_graphics 38, chunk_pieces 24, region_tunnels 37, stress 8 passed. NEXT: P17 by docs/realism/PLAN.md.
- P17 steps 6, 8 and 9 DONE 2027-01-01, 22:01: 13 new real vehicles in the traffic, head, tail and brake lamps and indicators, his bus paintings on the new minibus. All 66 groups passed. Lowest level, full traffic (middle / most of a drive): city 67,500 / 122,900 triangles, 80.9 MB; villages 63,200 / 129,900, 80.0 MB. NEXT: P17.3 tipper and P17.4 off-road truck for the player, P17.7 garage cards, then P17B.
- P17.3 and P17.4 DONE 2027-01-02, 06:00: truck 10 Quarry Tipper (its bed tips at unloading, the flap opens, the goods run out) and truck 11 Off-road 6x6 (canvas cover). All 66 old groups and the new group new_trucks (13) passed. Left out of P17.4: its own old cabin with brass dials, it uses the shared cabin. NEXT: P17.7 garage cards, then P17B.
- P17 CLOSED 2027-01-02, 06:20: tipper (orange cab, steel-grey bed) and off-road truck (tan canvas) now have the colours of his sheets 13 and 14. Step 7, his other truck sheets as garage cards, left out: the sheets show other bodies (four-axle road tipper), so a card would show a truck the buyer does not get; the garage shows the real 3D truck. NEXT: P17B (service centres in the realistic look).
- P17B DONE 2027-01-02, 06:51: service centres in the realistic look, Wash, paint finish, work that can be seen. Full run of 67 groups: 65 passed; realism_files (wrong list row) was corrected and stress (one 79 ms step while pictures were drawn beside it) passed alone. After the last change only service_centres 103, smooth_play 35 and region_tunnels 37 were run again. Lowest level, city, full traffic: 66,200 triangles middle, 122,900 most, 81.3 MB. NEXT: P18 people, animals and life at the road.
