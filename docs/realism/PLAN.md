# The realism plan

**The start.** On 31 December 2026 the owner asked for a test app of everything done so far and wrote about it: "After this start with the realism part". The app (v0.7) was delivered the same day, so this plan may start. His earlier rule was that realism waits for his own word; this is that word.

It turns his directive ([../FINAL_REALISM_DIRECTIVE.md](../FINAL_REALISM_DIRECTIVE.md), 508 steps) and his 18 answers ([ANSWERS.md](ANSWERS.md)) into **26 phases and 246 small steps**, 17 of them stops that belong to him. Where each of the 508 went is in [DIRECTIVE_MAP.md](DIRECTIVE_MAP.md): 203 are in the game already, 299 have a step here, 6 are left out with the reason. None is lost. The working list with the state of each phase is [PHASE_QUEUE.md](../../PHASE_QUEUE.md), group I.

## How to work through it

1. **One step is one short session:** take the first ready step, do only that, prove it with its check, commit, tick it in PHASE_QUEUE.md, stop.
2. **Order:** the "After" column. "P05.3 to .8" means all of them. Phases that can run beside each other say so.
3. **Side by side** only when the files differ. These files belong to one step at a time: `scripts/main.gd`, `scripts/truck.gd`, `scripts/weather_manager.gd`, `scripts/settings_manager.gd`, `scripts/settings_ui.gd`, `scripts/hindi_text.gd`, `scripts/realism_kit.gd`, `scripts/fleet.gd`, `scripts/front_menu.gd`, `scripts/traffic.gd`, `PHASE_QUEUE.md`. A second step that needs one of them waits or hands its lines over.
4. **The tester did not build it.** Steps with the role tester go to another session than the one that made the thing.
5. **A step that fails** says why, stays open, and is not repeated without a new idea.

### Roles

| Role here | Role file in `.claude/agents/` |
|---|---|
| graphics | realistic-graphics.md |
| truck and cabin | mechanical-engineer.md for numbers, designer.md for looks |
| roads and nature | designer.md |
| mechanical engineer | mechanical-engineer.md, parts-upgrades.md |
| researcher | researcher.md, deep-researcher.md |
| tester | coordinator.md gives it to a fresh session |

### Token rules for every step

- Read the step's row, then `docs/knowledge_graph.json` for its files, then only those files and only the functions needed.
- Do not read the directive, this whole plan or old chats again. The row holds what is needed.
- Tests of the touched groups for each step (`bash tools/test_focus.sh <group>`), all groups at the end of a phase.
- Report in this form: step, state, files, test result, cost in speed, what blocks, next step. No retelling.
- HANDOFF.md, PROJECT_STATUS.md, KNOWN_ISSUES.md and the numbers are brought up to date at the end of each phase, PHASE_QUEUE.md after each step. `python3 tools/update_graph.py` when scripts changed.
- Pictures for the owner: real game pictures, at most six, only at a stop or when he asks.

## The owner's stops

Work goes on beside a stop only where nothing depends on it.

| Stop | What waits for him |
|---|---|
| P05.2 (The cabin) | The owner sees the model choice. If no good free truck or cabin exists, he decides what is built. |
| P05.15 (The cabin) | The owner sees the cabin in game pictures and says go on or what to change. |
| P06.13 (The highway truck with trailer) | The owner sees the truck and trailer in game pictures and says go on or what to change. |
| P07.17 (Desert, the pattern region) | The owner sees the desert in game pictures and approves it. Offer him a test app here; build one only on his yes. |
| P08.13 (Rural Villages, with rain and the wet road) | The owner sees the region in game pictures and approves it. |
| P09.10 (Rocky Canyon) | The owner sees the region in game pictures and approves it. |
| P10.11 (Coastal Region) | The owner sees the region in game pictures and approves it. |
| P11.11 (Tropical Hills) | The owner sees the region in game pictures and approves it. |
| P12.11 (Dense Forest) | The owner sees the region in game pictures and approves it. |
| P13.10 (Himalayan Mountains) | The owner sees the region in game pictures and approves it. |
| P14.11 (Snow-covered Mountains) | The owner sees the region in game pictures and approves it. |
| P15.12 (Metropolitan City) | The owner sees the region in game pictures and approves it. |
| P16.11 (Industrial Region) | The owner sees the region in game pictures and approves it. |
| P17.2 (The other trucks and the vehicles around you) | The owner sees the choice; without a good free model he decides. |
| P17.5 (The other trucks and the vehicles around you) | The owner sees these two trucks. He wanted two or three first, so nothing goes on without his words. |
| P25.8 (Final checks) | Test app for the owner, only on his yes: 20 minutes on his phone, heat, speed, touch. |
| P25.9 (Final checks) | Public release: only on his own yes. Test money and pretend adverts off. |

Three more things always wait for him, whenever they come up: anything that costs money, a test app, a public release.

## Room for the future

He is thinking of diggers, ground that can be changed and buildings that can be knocked down ([../FUTURE_WORK.md](../FUTURE_WORK.md)). Nothing of that is built now. These choices keep the door open and cost nothing:

| Keep it like this | Where | Step |
|---|---|---|
| Each region's map can name work sites; the list is empty now | `tools/maps/map_data.py`, `scripts/road_map.gd` | P07.1 |
| A surface is data (grip, softness, picture), never only a picture | `scripts/roadside.gd`, `scripts/road_surface.gd` | P07.2 |
| A building keeps the id of its place, also when many are drawn together | `scripts/scene_kit.gd`, `scripts/places.gd` | P07.3 |
| The ground is made of small pieces, and one can be rebuilt alone | `scripts/land_view.gd` | P07.6 |
| A vehicle can carry named moving parts | `scripts/truck_model.gd` | P06.11 |

## Where the directive and his answers differ

His answers are newer, so they win.

| The directive says | He answered or chose | So |
|---|---|---|
| Wait for the words START FINAL REALISM PHASE | "After this start with the realism part" (31 December 2026) | Started with his own words. |
| Go on from step to step without asking | He approves each region before the next | Stops only at the points above. |
| Work by system: all roads, all terrain, all materials | One region at a time; cabin first, then truck, road, roadside, weather | This plan's order. |
| High level at 60 pictures a second, Ultra as strong as possible | A steady 30 comes first, on phones with 4 GB | 30 everywhere; 60 stays a choice of the player. No Ultra level until High is proven on a phone. |
| Volumetric clouds and fog, screen reflections, tessellation, depth blur | 30 first. The renderer the game uses does not offer them as far as we know; step P01.5 checks it | Cheap versions; see "Left out" in the map. |
| The 3D agent may create models | "No need to make any 3d model, first search on internet for free libraries" | Search, then ask him (P05.2, P17.2). |
| Regions open up one after the other | All ten open from the start | Good driving brings better offers instead (P22.4). |
| Fines for late delivery | Only fast jobs have a time limit | As it is now. |
| Its own set of record files (PROJECT_STATE.md, TASK_QUEUE.json and others) | One set of progress files that any AI can use | HANDOFF.md, PROJECT_STATUS.md and PHASE_QUEUE.md stay the only truth. |
| An app at each milestone | "I don't want test apk for now", then one on request | Each app waits for his yes. |

## The phases

**State, 31 December 2026, 21:45** (the running state is in PHASE_QUEUE.md, group I): P01 to P03 done but for the phone numbers; P04.1 done; P05 (cabin) and P07 (desert) approved by the owner; P06 (highway truck with trailer) built, his word on its look is open; the other trucks (P17) already have real bodies; his own pictures are in all ten regions. Next: city footpaths, look-around joystick, then P08.

| Phase | Name | Steps | Stops | Can run beside |
|---|---|---|---|---|
| P01 | Start and measuring | 6 | 0 | nothing |
| P02 | Picture pipeline and library | 8 | 0 | P03 after step 3 |
| P03 | Light, sky and quality levels | 10 | 0 | P02 from step 4, P05 |
| P04 | A different look for every mission, kept in the save | 5 | 0 | P05, P06 |
| P05 | The cabin | 20 | 2 | P03, P04, P20 to P23 |
| P06 | The highway truck with trailer | 13 | 1 | P03, P04, P07 from step 1 |
| P07 | Desert, the pattern region | 17 | 1 | P05, P06, P20 to P23 |
| P08 | Rural Villages, with rain and the wet road | 13 | 1 | P09 step 1, P17, P20 to P23 |
| P09 | Rocky Canyon | 10 | 1 | P17 to P23 |
| P10 | Coastal Region | 11 | 1 | P17 to P23 |
| P11 | Tropical Hills | 11 | 1 | P17 to P23 |
| P12 | Dense Forest | 11 | 1 | P17 to P23 |
| P13 | Himalayan Mountains | 10 | 1 | P17 to P23 |
| P14 | Snow-covered Mountains | 11 | 1 | P17 to P23 |
| P15 | Metropolitan City | 12 | 1 | P17 to P23 |
| P16 | Industrial Region | 11 | 1 | P17 to P23 |
| P17 | The other trucks and the vehicles around you | 9 | 2 | P08 to P16 |
| P17B | Service centres in the realistic look | 5 | 1 | P18 to P23 |
| P18 | People, animals and life at the road | 5 | 0 | P09 to P17 |
| P19 | Traffic that thinks a little more | 5 | 0 | any phase but P17 steps 8 and 9 |
| P20 | Roads that are still missing | 5 | 0 | any phase but the region being dressed |
| P21 | Driving details that are still missing | 5 | 0 | any phase but P06 steps 3 to 7 |
| P22 | Goods, career and menus that are still missing | 11 | 0 | any phase |
| P23 | Sound (done elsewhere: branch v0.8-sounds) | 6 | 0 | any phase |
| P24 | Polish and speed over all regions | 8 | 0 | P25 step 1 |
| P25 | Final checks | 9 | 2 | nothing |

"Region order" follows what can be used again: the desert's rock serves the canyon, the villages bring rain and the wet road for all later ones, the coast's palms serve the tropical hills, forest and hills lead to the Himalaya, that to the snow, and the city's streets to the industrial region.

Sizes, places and traps of every picture: [PICTURES.md](PICTURES.md). Skies: [SKIES.md](SKIES.md). Free files: [FREE_FILES.md](FREE_FILES.md). A picture named in a row is used there, and every other version of its group takes turns with it (phase P04).

### P01 Start and measuring (6 steps)

Everything else builds on these numbers. Can run beside: nothing.

| Step | Goal | Files | Inputs | Check | Role | After |
|---|---|---|---|---|---|---|
| P01.1 | New branch `v0.8-realism` from `v0.7-before-realism`; note the date and the owner's words in HANDOFF.md | `HANDOFF.md` | - | branch on GitHub, 53 groups pass | researcher | - |
| P01.2 | Six fixed camera places per region (two in the cabin, chase, roadside, bridge, stop) and one 3 minute drive, as a tool | `tools/look_check.gd` (new) | the plain game | same six pictures twice | tester | P01.1 |
| P01.3 | The same tool writes draw calls, triangles, picture memory, frame time and load time to a file; keep the plain game's numbers | `tools/look_check.gd`, `PERFORMANCE_REPORT.md` | - | file for all ten regions | tester | P01.2 |
| P01.4 | Budget per level (Ultra Lite, Low, Medium, High): triangles, draw calls, picture memory, for a 4 GB phone | `PERFORMANCE_REPORT.md` | step 3 numbers | table agreed with step 3; every later step is held against it | graphics | P01.3 |
| P01.5 | Small trial: Compatibility against Mobile renderer with one road piece; which effects each really has in Godot 4.8 | `docs/realism/RENDERER.md` (new) | Godot 4.8 documentation | numbers and pictures for both, one chosen, no change to the game yet | graphics | P01.3 |
| P01.6 | Phone numbers from the v0.7 test app, as the owner tells them (start, smoothness, heat) | `PERFORMANCE_REPORT.md` | his answers | written down, budget corrected | tester | P01.4 |

### P02 Picture pipeline and library (8 steps)

Turns his pictures and the free files into small phone copies, always the same way. Can run beside: P03 after step 3.

| Step | Goal | Files | Inputs | Check | Role | After |
|---|---|---|---|---|---|---|
| P02.1 | Get the free files the desert, the cabin and the truck need, from the pages in FREE_FILES.md | assets/realism/ (new), `docs/ASSET_LICENSES.md` | docs/realism/FREE_FILES.md | every file has maker, page, licence | researcher | P01.4 |
| P02.2 | Tool that makes the phone copy of one picture: size, format, mipmaps; masters are only read | `tools/make_phone_copy.py` (new) | one far view | copy under the size in PICTURES.md; master unchanged | graphics | P02.1 |
| P02.3 | Tool that cuts a far view: sky away, edges clean, lower edge faded | `tools/cut_far_view.py` (new) | groups 1 to 6 | land only, no pale rim | graphics | P02.2 |
| P02.4 | Tool that packs trees and plants on one sheet with depth and shade in layers | `tools/pack_plants.py` (new; look at branch v0.7-tree-pictures) | 60 trees, groups 7 and 8 | sheet opens, no halo, size in budget | graphics | P02.2 |
| P02.5 | Brightness to opacity for dust, smoke and rain | `tools/make_phone_copy.py` | groups 20 and 22 | no black box around it | graphics | P02.2 |
| P02.6 | Material library: one file per surface with colour, bumps, roughness; shared by all | assets/realism/materials/, `scripts/realism_kit.gd` (new) | free surfaces | each loads, looks right in sun and shade | roads and nature | P01.5 |
| P02.7 | Model intake: right size, facing, far versions, no hidden parts | `tools/make_vehicle_parts.gd` | one free model | far versions switch without a jump | graphics | P02.1 |
| P02.8 | Check of all realism files: licence listed, size limit, names, no master inside the app | `tests/test_realism_files.gd` (new) | - | fails on a bad file, passes on ours | tester | P02.1 |

### P03 Light, sky and quality levels (10 steps)

One look for all regions, before any region is dressed. Can run beside: P02 from step 4, P05.

| Step | Goal | Files | Inputs | Check | Role | After |
|---|---|---|---|---|---|---|
| P03.1 | Real sky picture as background and soft light; the painted sky stays as fallback | `scripts/weather_manager.gd`, `scripts/main.gd` | TharSunset, one free midday sky | only one sky in memory | graphics | P02.2 |
| P03.2 | One sun that follows the sky picture: direction, colour, strength | `scripts/weather_manager.gd` | SKIES.md | shadow points away from the bright spot | graphics | P03.1 |
| P03.3 | Natural colours: tone curve, exposure, no strong filter | `scripts/main.gd` | mood pictures | white and grey stay neutral in six pictures | graphics | P03.2 |
| P03.4 | Shadows near the truck, soft, by level; contact shade under vehicles | `scripts/main.gd`, `scripts/settings_manager.gd` | - | frame time by level | graphics | P03.2 |
| P03.5 | Reflections: one cheap reflection picture per place or sky, by level | `scripts/realism_kit.gd` | sky pictures | paint and glass reflect the sky; cost in budget | graphics | P03.3 |
| P03.6 | Night: moon, stars, headlight beams on the road, lamps in the cabin and streets | `scripts/weather_manager.gd`, `scripts/truck.gd` | free night skies | road readable at night | graphics | P03.3 |
| P03.7 | Haze and fog in the colour of the sky | `scripts/weather_manager.gd` | - | no hard line at the view limit in any weather | graphics | P03.3 |
| P03.8 | Levels Ultra Lite to High drive all new effects; every one can be set by hand | `scripts/settings_manager.gd`, `scripts/settings_ui.gd`, `scripts/hindi_text.gd` | P01.4 | test: each setting changes something real | graphics | P03.4 |
| P03.9 | Automatic graphics takes the new effects away in the order clouds, weather, roadside, road, truck, cabin last | `scripts/smooth_play.gd` | his answers 5 and 6 | test_smooth_play extended | graphics | P03.8 |
| P03.10 | Moving clouds from a picture layer, no 3D clouds (his words); thunder light. When the frame rate drops the layer is the first thing to go, with a slow fade, and it comes back only after a good while ("If fps drops cloud will not render"); in manual graphics it is the player's own switch | `scripts/weather_manager.gd`, `scripts/smooth_play.gd` | cloud pictures from free files or his | no seam, no blink, lightning switch respected | graphics | P03.3 |

### P04 A different look for every mission, kept in the save (5 steps)

His rule: random, fitting, no repeats, same after loading. Can run beside: P05, P06.

| Step | Goal | Files | Inputs | Check | Role | After |
|---|---|---|---|---|---|---|
| P04.1 | Catalogue of all pictures and skies as data: group, version, regions, weathers, hours, surroundings | `scripts/look_catalogue.gd` (new) | PICTURES.md, SKIES.md | test: every picture has a place; every region has at least one of each it needs | roads and nature | P02.8 |
| P04.2 | Pick one set from the mission's id; skip what the last missions used | `scripts/look_catalogue.gd` | WeatherManager.mission_weather, TripRules.time_of_day | test: same id same set; no repeat while others fit | roads and nature | P04.1 |
| P04.3 | Save the seed and the names with the mission; old saves still open | `scripts/journey_store.gd`, `scripts/main.gd` | a v0.7 save | test: save and load give the same set | roads and nature | P04.2 |
| P04.4 | Load the new set, then free the old one; never in view. One region's set loads and frees by itself, because regions change inside a tunnel (branch v0.8-region-tunnels calls it) | `scripts/main.gd`, `scripts/realism_kit.gd` | - | memory level after 20 missions | roads and nature | P04.3 |
| P04.5 | Long trips: change the sky once, at a stop, in a tunnel or in fog | `scripts/weather_manager.gd` | - | no visible jump | roads and nature | P04.4 |

### P05 The cabin (20 steps)

He looks from here most, so it gets the most detail. Can run beside: P03, P04, P20 to P23.

| Step | Goal | Files | Inputs | Check | Role | After |
|---|---|---|---|---|---|---|
| P05.1 | Search free cabin and truck models that may be used in a paid game; compare with sheets 12, 15 | `docs/realism/TRUCK_MODELS.md` (new) | groups 12, 15, A sheets | list with page, licence, triangles, picture | researcher | P01.1 |
| P05.2 | STOP: **The owner sees the model choice. If no good free truck or cabin exists, he decides what is built.** | - | step 1 | his words written down | **owner** | P05.1 |
| P05.3 | Bring the cabin in: size, driver's eye, wheel on the right | `scripts/cockpit_view.gd`, assets/realism/cabin/ | chosen model | nothing cuts into the view in six pictures | truck and cabin | P05.2, P02.7 |
| P05.4 | The same cabin with the wheel on the left; choice in the settings, saved, in Hindi too | `scripts/cockpit_view.gd`, `scripts/settings_manager.gd`, `scripts/settings_ui.gd` | B sheets of 15 | test: both sides, saved; letters not mirrored | truck and cabin | P05.3 |
| P05.5 | Materials: plastic, leather, cloth, metal, rubber | assets/realism/cabin/ | brown_leather, SurfaceImperfections015 | at most 3 materials | truck and cabin | P05.3, P02.6 |
| P05.6 | Glass: windscreen and side windows with a light reflection and dust | `scripts/cockpit_view.gd` | group 19 | road stays readable | truck and cabin | P05.5, P03.5 |
| P05.7 | Dials: speed, revs, fuel, heat, air, gear, live | `scripts/cockpit_view.gd` | group 16, gauge_faces_A | test: needles agree with truck values | truck and cabin | P05.3 |
| P05.8 | Wheel, pedals and gear lever move with the driving | `scripts/cockpit_view.gd` | - | test: wheel angle follows steering | truck and cabin | P05.3 |
| P05.8a | Hands: free CC0 pair (Godot XR Tools, by Miodrag Sejic, 26 bones, about 1,000 triangles each); natural skin, a sleeve and forearm that run out of the picture | assets/realism/cabin/, `scripts/cabin_hands.gd` (new), `docs/ASSET_LICENSES.md` | TRUCK_MODELS.md | no cut wrist in any of the six pictures | truck and cabin | P05.3 |
| P05.8b | Both hands on the rim, fingers visibly round it, following the turn; they change grip on a big turn like a real driver | `scripts/cabin_hands.gd` | - | test: hand stays on the rim at every wheel angle | truck and cabin | P05.8, P05.8a |
| P05.8c | One hand goes to the gear lever when the gear changes (automatic too), horn, lights, wipers, handbrake, then back; the other hand steers. Wheel on the right: left hand shifts; wheel on the left: right hand | `scripts/cabin_hands.gd` | truck gear and switches | test: each action moves the right hand and ends on the wheel; never late for the next gear | truck and cabin | P05.8b |
| P05.8d | Hands off in the lowest level and when the frame rate drops for long; own switch | `scripts/settings_manager.gd`, `scripts/smooth_play.gd` | - | frame cost by level | truck and cabin | P05.8c, P03.9 |
| P05.9 | Indicators, hazard lights, brake lamps, engine start and stop, with buttons that hide when not needed | `scripts/truck.gd`, `scripts/game_ui.gd` | - | test: state, saved, traffic sees the indicator | mechanical engineer | P05.1 |
| P05.10 | Warning lamps and lit dials at night | `scripts/cockpit_view.gd` | - | test: lamp on for low fuel, heat, damage | truck and cabin | P05.7, P05.9 |
| P05.11a | **Rear camera on a screen in the dashboard, side views in the real door mirrors** (owner, 31 December: "Rear camera should be on the dashboard as real vehicals"; "Also fit left and right mirror at there real places only"). Both mirrors can be seen from the driver's seat, or with a small look to the side. The three floating panels go away in the cabin view; other views keep theirs. Readable on a small phone; small picture, fewer updates, less with a lower level | `scripts/cockpit_view.gd`, `scripts/main.gd`, `scripts/settings_manager.gd` | cabin's own dashboard and mirrors | test: no floating panel in the cabin view; frame time by level | truck and cabin | P05.3 |
| P05.11 | Mirrors for both cabin sides with their own quality setting | `scripts/cockpit_view.gd` | - | frame time by level | truck and cabin | P05.4 |
| P05.12 | Cabin sways with the springs; head follows gently; less with Reduced motion | `scripts/cockpit_view.gd`, `scripts/main.gd` | - | no shake above the limit in a test drive | truck and cabin | P05.3 |
| P05.13 | View: seat height and distance can be set | `scripts/settings_manager.gd`, `scripts/cockpit_view.gd` | - | saved, cannot leave the cabin | truck and cabin | P05.3 |
| P05.14 | Cabin check from six places in day, dusk, night; speed on all levels; **closed all round** (roof, pillars, doors, side windows) wherever the player can look, and matching the truck's outside | `tools/look_check.gd` | P01.4 | inside budget | tester | P05.4 to .13 |
| P05.15 | STOP: **The owner sees the cabin in game pictures and says go on or what to change.** | - | step 14 | his words written down | **owner** | P05.14 |

### P06 The highway truck with trailer (13 steps)

First realistic truck. Its driving values stay. Can run beside: P03, P04, P07 from step 1.

| Step | Goal | Files | Inputs | Check | Role | After |
|---|---|---|---|---|---|---|
| P06.1 | Bring the truck in: body, wheels, frame; old collision box and physics values stay | `scripts/truck_model.gd`, assets/realism/trucks/ | chosen model, sheet 12 A | all driving groups pass unchanged | truck and cabin | P05.2, P02.7 |
| P06.2 | Paint in layers, chrome, glass, tyres | assets/realism/trucks/, `scripts/vehicle_paint.gd` | P02.6 | reflects the sky; 4 materials at most | truck and cabin | P06.1, P03.5 |
| P06.3 | Trial: a trailer that bends at the coupling, in a test scene | tests/, tools/ | docs/A11_SOLVER_COMPARISON.md | numbers for turning, reversing, cost; decision written down | mechanical engineer | P01.1 |
| P06.4 | The trailer in the game: angle, cut-in in bends, reversing, jack-knife limit | `scripts/truck.gd`, `scripts/trailer.gd` (new) | step 3 | tests on bends, turning bays, reversing | mechanical engineer | P06.3 |
| P06.5 | Weight moves between truck and trailer; roll-over | `scripts/vehicle_loads.gd`, `scripts/trailer.gd` | - | tests against the one-piece truck | mechanical engineer | P06.4 |
| P06.6 | Every road, junction, stop and turning bay checked with the long truck; jobs avoid places it cannot reach | `tools/play_through.gd`, `scripts/missions.gd` | all ten maps | robot drives one trailer mission per region | roads and nature | P06.4 |
| P06.7 | Coupling at stops, trailer in the garage and in the save | `scripts/dock.gd`, `scripts/fleet.gd`, `scripts/journey_store.gd` | - | test: coupled, saved, sold | truck and cabin | P06.4 |
| P06.8 | Trailer sides as a choice; painted names, invented and Indian, different on each vehicle | `scripts/vehicle_paint.gd`, `scripts/fleet.gd` | group 18, his painting pictures when they come | art not mirrored, no real brand | truck and cabin | P06.1 |
| P06.9 | Mud, dust and snow build up by road and weather, kept in the save; washing at a stop for coins | `scripts/truck.gd`, `scripts/vehicle_paint.gd`, `scripts/economy.gd` | group 19 | test: grows, saved, gone after washing | truck and cabin | P06.2 |
| P06.10 | Scratches and small dents where the truck was hit; repair removes them | `scripts/truck.gd`, `scripts/vehicle_paint.gd` | - | test: place of the hit, gone after repair | truck and cabin | P06.2 |
| P06.11 | Attachment slot: the model may carry named moving parts (tipper bed, later an arm) and the named points for visible upgrades (wheels, lamps, exhaust, bumper) that branch v0.8-service-centres uses; upgrades get the realistic materials too | `scripts/truck_model.gd` | - | test: a named part turns; no cost without parts | truck and cabin | P06.1 |
| P06.12 | Truck check: six pictures, all levels, chase and cabin | `tools/look_check.gd` | - | inside budget | tester | P06.1 to .11 |
| P06.13 | STOP: **The owner sees the truck and trailer in game pictures and says go on or what to change.** | - | step 12 | his words written down | **owner** | P06.12 |

### P07 Desert, the pattern region (17 steps)

Everything the other nine regions copy is made here once. Can run beside: P05, P06, P20 to P23.

| Step | Goal | Files | Inputs | Check | Role | After |
|---|---|---|---|---|---|---|
| P07.1 | Work-site marks: each region's map may name areas for later digging and building work; empty now | `tools/maps/map_data.py`, `scripts/road_map.gd` | docs/FUTURE_WORK.md | test: loads with and without marks | roads and nature | P01.1 |
| P07.2 | Surface kinds stay data: one table gives grip and the picture; the picture never decides the grip | `scripts/roadside.gd`, `scripts/road_surface.gd` | - | test: every kind has both | roads and nature | P02.6 |
| P07.3 | Buildings keep their place id, also when drawn together, so that one can be changed or removed later | `scripts/scene_kit.gd`, `scripts/places.gd` | RoadMap.places | test: one place rebuilt alone | roads and nature | P01.1 |
| P07.4 | Asphalt: cracks, worn lines, sand at the edges, no visible repeat | `scripts/mountain_world.gd`, `scripts/side_road.gd`, assets/realism/materials/ | asphalt_01, road_damaged, AsphaltDamageSet001 | no repeat within 100 m from the cabin; grip unchanged | roads and nature | P07.2 |
| P07.5 | Sand and gravel roads, potholes and speed breakers in the new look | `scripts/mountain_world.gd` | gravel_road, sandy_gravel_02 | holes drawn where they are felt (test_road_hazards) | roads and nature | P07.4 |
| P07.6 | Ground beside the road: sand to stones to hard soil, blended, one 200 m tile rebuilt alone | `scripts/land_view.gd` | coast_sand_01, mud_cracked_dry_03 | no hard border; one tile rebuilds in budget | roads and nature | P07.2 |
| P07.7 | Rock faces and stones: slopes get rock by steepness | `scripts/roadside.gd`, `scripts/scene_kit.gd` | rock_face_03, aerial_rocks_02, rocky_terrain_02 | barriers stay solid where they were | roads and nature | P07.6 |
| P07.8 | Real shapes near the road: shrubs, dry grass, few trees; far versions; sway in wind | `scripts/scenery.gd` | quiver_tree_01, searsia_lucida, wild_rooibos_bush | draw calls in budget | roads and nature | P07.6, P02.7 |
| P07.9 | Middle and far: layered pictures with shade, ground shadow, solid trunk, never seen turning | `scripts/scenery.gd`, `scripts/realism_kit.gd` | P02.4 | check from all six places and a full turn of the camera | roads and nature | P07.8 |
| P07.10 | Horizon: dunes and red cliffs behind the land, tinted to the hour | `scripts/land_view.gd` | far_rocky_canyon A and B, group 4 | no edge visible | roads and nature | P02.3, P03.7 |
| P07.11 | Stops: pump, shops, houses, camp with real walls and Indian signs, names as live text | `scripts/places.gd` | groups 10, 21; roof and wall surfaces | yard and paving stay where the truck needs them | roads and nature | P07.3, P02.6 |
| P07.12 | Boards, poles, barriers, road signs | `scripts/roadside.gd`, `scripts/scenery.gd` | group 21, concrete_road_barrier, free signs | no neighbour boards alike | roads and nature | P07.7 |
| P07.13 | Dust behind wheels, blown sand, dust storm, heat shimmer | `scripts/weather_manager.gd`, `scripts/truck.gd` | group 22 | Low level inside budget | graphics | P02.5 |
| P07.14 | Desert check: ten robot missions, all levels, memory over two rounds, six places at four hours | `tools/play_through.gd`, `tools/look_check.gd` | - | inside budget, all paid | tester | P07.4 to .13 |
| P07.15 | Speed work on whatever the check found too heavy | the files named by step 14 | - | step 14 passes | graphics | P07.14 |
| P07.16 | Write the pattern down: order, files, sizes, traps | `docs/realism/REGION_PATTERN.md` (new) | - | another AI can follow it without the chat | roads and nature | P07.15 |
| P07.17 | STOP: **The owner sees the desert in game pictures and approves it. Offer him a test app here; build one only on his yes.** | - | step 14 | his words written down | **owner** | P07.16 |

### Rule for bridges in every region (owner, 31 December 2026)

"Use bridges in the game downloaded from the internet...in the game where required". The model carries the look; our road surface, its solid edges and its width stay, so no truck feels a bump and saves and routes do not change. Clear height and width are checked with the highway truck and trailer. Each region's step for its buildings also places its bridges:

| Region | Bridge |
|---|---|
| Desert (P07) | the one ravine bridge of the main road, if a model fits its length |
| Villages (P08), Tropical Hills (P11), Dense Forest (P12) | stone bridge 353 on side roads, bridge 351 on the main road |
| Rocky Canyon (P09), Himalaya (P13), Snow (P14) | steel truss bridge (being searched), stone bridge 353 |
| Coast (P10) | long river bridge (being searched) |
| City (P15) | flyover 194, pedestrian bridge 354 |
| Industrial Region (P16) | railway bridge 352, steel truss bridge |

### P08 Rural Villages, with rain and the wet road (13 steps)

Second region: brings rain; reuses roads, stops, boards. Can run beside: P09 step 1, P17, P20 to P23.

| Step | Goal | Files | Inputs | Check | Role | After |
|---|---|---|---|---|---|---|
| P08.1 | Choose the files for this region and make their phone copies | assets/realism/ | see the next five steps | test_realism_files passes | roads and nature | P07.17 |
| P08.2 | Road surfaces | `scripts/region_catalog.gd`, `scripts/realism_kit.gd` | asphalt_02, brown_mud_03 | no repeat within 100 m from the cabin; grip unchanged | roads and nature | P08.1 |
| P08.3 | Ground and rock beside the road | `scripts/region_land.gd`, `scripts/realism_kit.gd` | brown_mud_03, forrest_ground_03; plants_wheat A and B, group 9 | no hard border; edges solid where they were | roads and nature | P08.1 |
| P08.4 | Plants: real shapes near, his pictures behind | `scripts/scenery.gd` | gulmohar, coconut; grass_medium_01, weed_plant_02 | none turns with the camera; draw calls in budget | roads and nature | P08.3 |
| P08.5 | Stops, houses, boards, with Indian names | `scripts/places.gd`, `scripts/scenery.gd` | village houses, building_shops_A, group 10; clay_roof_tiles, corrugated_iron | yards stay free; every place kind of the region done | roads and nature | P08.3 |
| P08.6 | Far view behind the land | `scripts/land_view.gd` | gentle fields, no far view picture: land and trees | no edge seen in any weather or hour | roads and nature | P08.3 |
| P08.7 | Skies and hours of this region in the catalogue | `scripts/look_catalogue.gd` | AravalliHarvest; free morning and midday skies | test: each weather and hour of the region has a sky | graphics | P08.1 |
| P08.8 | Wet road: darker, shining, puddles where the road is worn; dries slowly | `scripts/mountain_world.gd`, `scripts/weather_manager.gd` | - | grip follows the same value as the shine | graphics | P08.2 |
| P08.9 | Rain drops and runs on the windscreen; wipers with a button and automatic | `scripts/cockpit_view.gd`, `scripts/game_ui.gd` | group 20, fx_rain_on_glass A (light), B (heavy) | clear after each wipe; only in the cabin view | graphics | P05.6 |
| P08.10 | Rain in the air, spray behind wheels, splashes in puddles | `scripts/weather_manager.gd`, `scripts/truck.gd` | group 22 | Low level inside budget | graphics | P08.8 |
| P08.11 | Check: five robot missions, six places at four hours, all levels, memory | `tools/play_through.gd`, `tools/look_check.gd` | - | inside budget, all paid | tester | P08.2 to .10 |
| P08.12 | Speed work on what the check found; note anything new in the pattern | the files the check names, `docs/realism/REGION_PATTERN.md` | - | the check passes on every level | graphics | P08.11 |
| P08.13 | STOP: **The owner sees the region in game pictures and approves it.** | - | - | his words written down | **owner** | P08.12 |

### P09 Rocky Canyon (10 steps)

Reuses the desert's sand, rock and cliffs. Can run beside: P17 to P23.

| Step | Goal | Files | Inputs | Check | Role | After |
|---|---|---|---|---|---|---|
| P09.1 | Choose the files for this region and make their phone copies | assets/realism/ | see the next five steps | test_realism_files passes | roads and nature | P08.13 |
| P09.2 | Road surfaces | `scripts/region_catalog.gd`, `scripts/realism_kit.gd` | asphalt_01, sandy_gravel_02 | no repeat within 100 m from the cabin; grip unchanged | roads and nature | P09.1 |
| P09.3 | Ground and rock beside the road | `scripts/region_land.gd`, `scripts/realism_kit.gd` | red_laterite_soil_stones, cliff_side, rock_face | no hard border; edges solid where they were | roads and nature | P09.1 |
| P09.4 | Plants: real shapes near, his pictures behind | `scripts/scenery.gd` | quiver_tree_02, cheiridopsis_succulent, few plants | none turns with the camera; draw calls in budget | roads and nature | P09.3 |
| P09.5 | Stops, houses, boards, with Indian names | `scripts/places.gd`, `scripts/scenery.gd` | mine, camp, pump; corrugated steel | yards stay free; every place kind of the region done | roads and nature | P09.3 |
| P09.6 | Far view behind the land | `scripts/land_view.gd` | far_rocky_canyon A and B, group 4 | no edge seen in any weather or hour | roads and nature | P09.3 |
| P09.7 | Skies and hours of this region in the catalogue | `scripts/look_catalogue.gd` | AmberCanyon; free clear skies | test: each weather and hour of the region has a sky | graphics | P09.1 |
| P09.8 | Check: five robot missions, six places at four hours, all levels, memory | `tools/play_through.gd`, `tools/look_check.gd` | - | inside budget, all paid | tester | P09.2 to .7 |
| P09.9 | Speed work on what the check found; note anything new in the pattern | the files the check names, `docs/realism/REGION_PATTERN.md` | - | the check passes on every level | graphics | P09.8 |
| P09.10 | STOP: **The owner sees the region in game pictures and approves it.** | - | - | his words written down | **owner** | P09.9 |

### P10 Coastal Region (11 steps)

Reuses the wet road; brings the sea and palms. Can run beside: P17 to P23.

| Step | Goal | Files | Inputs | Check | Role | After |
|---|---|---|---|---|---|---|
| P10.1 | Choose the files for this region and make their phone copies | assets/realism/ | see the next five steps | test_realism_files passes | roads and nature | P09.10 |
| P10.2 | Road surfaces | `scripts/region_catalog.gd`, `scripts/realism_kit.gd` | asphalt_02, coast_sand_01 | no repeat within 100 m from the cabin; grip unchanged | roads and nature | P10.1 |
| P10.3 | Ground and rock beside the road | `scripts/region_land.gd`, `scripts/realism_kit.gd` | coast_sand_01, seaside_rock, coast_rocks_01 | no hard border; edges solid where they were | roads and nature | P10.1 |
| P10.4 | Plants: real shapes near, his pictures behind | `scripts/scenery.gd` | coconut palms, plants_tropical_trees A and B, group 8 | none turns with the camera; draw calls in budget | roads and nature | P10.3 |
| P10.5 | Stops, houses, boards, with Indian names | `scripts/places.gd`, `scripts/scenery.gd` | harbour store, hotel, shops; bamboo_wall | yards stay free; every place kind of the region done | roads and nature | P10.3 |
| P10.6 | Far view behind the land | `scripts/land_view.gd` | sea to the horizon, no picture needed | no edge seen in any weather or hour | roads and nature | P10.3 |
| P10.7 | Skies and hours of this region in the catalogue | `scripts/look_catalogue.gd` | KonkanCove (turn its join line away from the road); free midday skies | test: each weather and hour of the region has a sky | graphics | P10.1 |
| P10.8 | Sea: cheap moving water with foam at the shore, by level | `scripts/land_view.gd` | - | flat colour at Ultra Lite | roads and nature | P10.3 |
| P10.9 | Check: five robot missions, six places at four hours, all levels, memory | `tools/play_through.gd`, `tools/look_check.gd` | - | inside budget, all paid | tester | P10.2 to .8 |
| P10.10 | Speed work on what the check found; note anything new in the pattern | the files the check names, `docs/realism/REGION_PATTERN.md` | - | the check passes on every level | graphics | P10.9 |
| P10.11 | STOP: **The owner sees the region in game pictures and approves it.** | - | - | his words written down | **owner** | P10.10 |

### P11 Tropical Hills (11 steps)

Reuses palms, wet road and rain. Can run beside: P17 to P23.

| Step | Goal | Files | Inputs | Check | Role | After |
|---|---|---|---|---|---|---|
| P11.1 | Choose the files for this region and make their phone copies | assets/realism/ | see the next five steps | test_realism_files passes | roads and nature | P10.11 |
| P11.2 | Road surfaces | `scripts/region_catalog.gd`, `scripts/realism_kit.gd` | asphalt_02, red_laterite_soil_stones | no repeat within 100 m from the cabin; grip unchanged | roads and nature | P11.1 |
| P11.3 | Ground and rock beside the road | `scripts/region_land.gd`, `scripts/realism_kit.gd` | forrest_ground_03, forest_leaves_02, ganges_river_pebbles | no hard border; edges solid where they were | roads and nature | P11.1 |
| P11.4 | Plants: real shapes near, his pictures behind | `scripts/scenery.gd` | banyan and jungle tree from plants_tropical_trees; pachira, calathea, fern_02 | none turns with the camera; draw calls in budget | roads and nature | P11.3 |
| P11.5 | Stops, houses, boards, with Indian names | `scripts/places.gd`, `scripts/scenery.gd` | hill houses, tea stops; thatch_roof_angled | yards stay free; every place kind of the region done | roads and nature | P11.3 |
| P11.6 | Far view behind the land | `scripts/land_view.gd` | far_tropical_hills A and B, group 6 | no edge seen in any weather or hour | roads and nature | P11.3 |
| P11.7 | Skies and hours of this region in the catalogue | `scripts/look_catalogue.gd` | MonsoonGhats; free storm and mist skies | test: each weather and hour of the region has a sky | graphics | P11.1 |
| P11.8 | Water beside the road: ditches, streams under bridges, waterfalls | `scripts/mountain_world.gd`, `scripts/side_road.gd` | P10.8 | solid edges unchanged | roads and nature | P11.3 |
| P11.9 | Check: five robot missions, six places at four hours, all levels, memory | `tools/play_through.gd`, `tools/look_check.gd` | - | inside budget, all paid | tester | P11.2 to .8 |
| P11.10 | Speed work on what the check found; note anything new in the pattern | the files the check names, `docs/realism/REGION_PATTERN.md` | - | the check passes on every level | graphics | P11.9 |
| P11.11 | STOP: **The owner sees the region in game pictures and approves it.** | - | - | his words written down | **owner** | P11.10 |

### P12 Dense Forest (11 steps)

Reuses jungle ground, mist and rain. Can run beside: P17 to P23.

| Step | Goal | Files | Inputs | Check | Role | After |
|---|---|---|---|---|---|---|
| P12.1 | Choose the files for this region and make their phone copies | assets/realism/ | see the next five steps | test_realism_files passes | roads and nature | P11.11 |
| P12.2 | Road surfaces | `scripts/region_catalog.gd`, `scripts/realism_kit.gd` | asphalt_01, brown_mud_03 | no repeat within 100 m from the cabin; grip unchanged | roads and nature | P12.1 |
| P12.3 | Ground and rock beside the road | `scripts/region_land.gd`, `scripts/realism_kit.gd` | forest_leaves_02, forrest_ground_03, aerial_mud_1 | no hard border; edges solid where they were | roads and nature | P12.1 |
| P12.4 | Plants: real shapes near, his pictures behind | `scripts/scenery.gd` | tree_small_02, island_tree_02, Japanese maple in autumn; nettle_plant, fern_02 | none turns with the camera; draw calls in budget | roads and nature | P12.3 |
| P12.5 | Stops, houses, boards, with Indian names | `scripts/places.gd`, `scripts/scenery.gd` | sawmill, jungle store, camp; brown_planks_03 | yards stay free; every place kind of the region done | roads and nature | P12.3 |
| P12.6 | Far view behind the land | `scripts/land_view.gd` | tree wall, no far view picture | no edge seen in any weather or hour | roads and nature | P12.3 |
| P12.7 | Skies and hours of this region in the catalogue | `scripts/look_catalogue.gd` | CedarMist; free rain and mist skies | test: each weather and hour of the region has a sky | graphics | P12.1 |
| P12.8 | Mud: tracks in soft ground, mud on wheels and body | `scripts/mountain_world.gd`, `scripts/truck.gd` | group 19 | tracks fade, count limited | roads and nature | P06.9 |
| P12.9 | Check: five robot missions, six places at four hours, all levels, memory | `tools/play_through.gd`, `tools/look_check.gd` | - | inside budget, all paid | tester | P12.2 to .8 |
| P12.10 | Speed work on what the check found; note anything new in the pattern | the files the check names, `docs/realism/REGION_PATTERN.md` | - | the check passes on every level | graphics | P12.9 |
| P12.11 | STOP: **The owner sees the region in game pictures and approves it.** | - | - | his words written down | **owner** | P12.10 |

### P13 Himalayan Mountains (10 steps)

Reuses rock and forest; brings height. Can run beside: P17 to P23.

| Step | Goal | Files | Inputs | Check | Role | After |
|---|---|---|---|---|---|---|
| P13.1 | Choose the files for this region and make their phone copies | assets/realism/ | see the next five steps | test_realism_files passes | roads and nature | P12.11 |
| P13.2 | Road surfaces | `scripts/region_catalog.gd`, `scripts/realism_kit.gd` | asphalt_01, road_damaged | no repeat within 100 m from the cabin; grip unchanged | roads and nature | P13.1 |
| P13.3 | Ground and rock beside the road | `scripts/region_land.gd`, `scripts/realism_kit.gd` | rock_face, aerial_rocks_02, grass_bermuda_01 | no hard border; edges solid where they were | roads and nature | P13.1 |
| P13.4 | Plants: real shapes near, his pictures behind | `scripts/scenery.gd` | pine_sapling_small, plants_snowy_conifers high up, sakura in spring, spruce | none turns with the camera; draw calls in budget | roads and nature | P13.3 |
| P13.5 | Stops, houses, boards, with Indian names | `scripts/places.gd`, `scripts/scenery.gd` | building_himalayan_house A and B, group 11 | yards stay free; every place kind of the region done | roads and nature | P13.3 |
| P13.6 | Far view behind the land | `scripts/land_view.gd` | far_himalayan_mountains A and B, group 1 | no edge seen in any weather or hour | roads and nature | P13.3 |
| P13.7 | Skies and hours of this region in the catalogue | `scripts/look_catalogue.gd` | HimalayanDawn; free clear, dusk and mist skies | test: each weather and hour of the region has a sky | graphics | P13.1 |
| P13.8 | Check: five robot missions, six places at four hours, all levels, memory | `tools/play_through.gd`, `tools/look_check.gd` | - | inside budget, all paid | tester | P13.2 to .7 |
| P13.9 | Speed work on what the check found; note anything new in the pattern | the files the check names, `docs/realism/REGION_PATTERN.md` | - | the check passes on every level | graphics | P13.8 |
| P13.10 | STOP: **The owner sees the region in game pictures and approves it.** | - | - | his words written down | **owner** | P13.9 |

### P14 Snow-covered Mountains (11 steps)

Reuses the Himalaya with snow on top. Can run beside: P17 to P23.

| Step | Goal | Files | Inputs | Check | Role | After |
|---|---|---|---|---|---|---|
| P14.1 | Choose the files for this region and make their phone copies | assets/realism/ | see the next five steps | test_realism_files passes | roads and nature | P13.10 |
| P14.2 | Road surfaces | `scripts/region_catalog.gd`, `scripts/realism_kit.gd` | asphalt_snow, snow_02 | no repeat within 100 m from the cabin; grip unchanged | roads and nature | P14.1 |
| P14.3 | Ground and rock beside the road | `scripts/region_land.gd`, `scripts/realism_kit.gd` | snow_02, snow_05, rock_face_03 | no hard border; edges solid where they were | roads and nature | P14.1 |
| P14.4 | Plants: real shapes near, his pictures behind | `scripts/scenery.gd` | plants_snowy_conifers A and B, group 7, snow spruce, fir_sapling_medium | none turns with the camera; draw calls in budget | roads and nature | P14.3 |
| P14.5 | Stops, houses, boards, with Indian names | `scripts/places.gd`, `scripts/scenery.gd` | snow store, camp, clinic; snow on roofs | yards stay free; every place kind of the region done | roads and nature | P14.3 |
| P14.6 | Far view behind the land | `scripts/land_view.gd` | far_snow_mountains A and B, group 3 | no edge seen in any weather or hour | roads and nature | P14.3 |
| P14.7 | Skies and hours of this region in the catalogue | `scripts/look_catalogue.gd` | GlacierPass; free snow sky | test: each weather and hour of the region has a sky | graphics | P14.1 |
| P14.8 | Snow cover grows on road, roofs and truck, wheel tracks in it; follows the grip value | `scripts/mountain_world.gd`, `scripts/weather_manager.gd` | snow_05 | grip and look agree | graphics | P14.2 |
| P14.9 | Check: five robot missions, six places at four hours, all levels, memory | `tools/play_through.gd`, `tools/look_check.gd` | - | inside budget, all paid | tester | P14.2 to .8 |
| P14.10 | Speed work on what the check found; note anything new in the pattern | the files the check names, `docs/realism/REGION_PATTERN.md` | - | the check passes on every level | graphics | P14.9 |
| P14.11 | STOP: **The owner sees the region in game pictures and approves it.** | - | - | his words written down | **owner** | P14.10 |

### P15 Metropolitan City (12 steps)

Reuses shops, wet road and night light. Can run beside: P17 to P23.

| Step | Goal | Files | Inputs | Check | Role | After |
|---|---|---|---|---|---|---|
| P15.1 | Choose the files for this region and make their phone copies | assets/realism/ | see the next five steps | test_realism_files passes | roads and nature | P14.11 |
| P15.2 | Road surfaces | `scripts/region_catalog.gd`, `scripts/realism_kit.gd` | asphalt_02, concrete_pavement_02 | no repeat within 100 m from the cabin; grip unchanged | roads and nature | P15.1 |
| P15.3 | Ground and rock beside the road | `scripts/region_land.gd`, `scripts/realism_kit.gd` | concrete_pavement_02; parks with ginkgo | no hard border; edges solid where they were | roads and nature | P15.1 |
| P15.4 | Plants: real shapes near, his pictures behind | `scripts/scenery.gd` | ginkgo avenue in autumn, grass_bermuda_01 | none turns with the camera; draw calls in budget | roads and nature | P15.3 |
| P15.5 | Stops, houses, boards, with Indian names | `scripts/places.gd`, `scripts/scenery.gd` | building_shops A and B, group 10; modular_urban_apartments_facade, Facade001 to Facade023A, roller shutters | yards stay free; every place kind of the region done | roads and nature | P15.3 |
| P15.6 | Far view behind the land | `scripts/land_view.gd` | far_metropolitan_city A and B, group 2 | no edge seen in any weather or hour | roads and nature | P15.3 |
| P15.7 | Skies and hours of this region in the catalogue | `scripts/look_catalogue.gd` | MetroBlue; free city sunset, night and rain skies | test: each weather and hour of the region has a sky | graphics | P15.1 |
| P15.8 | House fronts with depth near the road, joined far blocks, lit windows at night | `scripts/scene_kit.gd`, `scripts/places.gd` | facades | draw calls in budget in the busiest street | roads and nature | P15.5 |
| P15.9 | Streets: lamps, zebra crossings, kerbs, wires, parked vehicles beside the road | `scripts/scenery.gd`, `scripts/roadside.gd` | modular_electricity_poles, covered_car | parked vehicles never in the lane | roads and nature | P15.8 |
| P15.10 | Check: five robot missions, six places at four hours, all levels, memory | `tools/play_through.gd`, `tools/look_check.gd` | - | inside budget, all paid | tester | P15.2 to .9 |
| P15.11 | Speed work on what the check found; note anything new in the pattern | the files the check names, `docs/realism/REGION_PATTERN.md` | - | the check passes on every level | graphics | P15.10 |
| P15.12 | STOP: **The owner sees the region in game pictures and approves it.** | - | - | his words written down | **owner** | P15.11 |

### P16 Industrial Region (11 steps)

Reuses city streets and the sea. Can run beside: P17 to P23.

| Step | Goal | Files | Inputs | Check | Role | After |
|---|---|---|---|---|---|---|
| P16.1 | Choose the files for this region and make their phone copies | assets/realism/ | see the next five steps | test_realism_files passes | roads and nature | P15.12 |
| P16.2 | Road surfaces | `scripts/region_catalog.gd`, `scripts/realism_kit.gd` | concrete_pavement_02, asphalt_01 | no repeat within 100 m from the cabin; grip unchanged | roads and nature | P16.1 |
| P16.3 | Ground and rock beside the road | `scripts/region_land.gd`, `scripts/realism_kit.gd` | sandy_gravel_02, concrete | no hard border; edges solid where they were | roads and nature | P16.1 |
| P16.4 | Plants: real shapes near, his pictures behind | `scripts/scenery.gd` | few plants, weed_plant_02 | none turns with the camera; draw calls in budget | roads and nature | P16.3 |
| P16.5 | Stops, houses, boards, with Indian names | `scripts/places.gd`, `scripts/scenery.gd` | modular_factory_facade, factory_wall, modular_industrial_pipes_01, CorrugatedSteel005, building_shops_B | yards stay free; every place kind of the region done | roads and nature | P16.3 |
| P16.6 | Far view behind the land | `scripts/land_view.gd` | far_industrial_region A and B, group 5 | no edge seen in any weather or hour | roads and nature | P16.3 |
| P16.7 | Skies and hours of this region in the catalogue | `scripts/look_catalogue.gd` | HarbourLights; free sunset and rain skies | test: each weather and hour of the region has a sky | graphics | P16.1 |
| P16.8 | Harbour: cranes, containers, tanks, chimney smoke | `scripts/places.gd`, `scripts/scenery.gd` | group 22, barrels, pipes | smoke count by level | roads and nature | P16.5 |
| P16.9 | Check: five robot missions, six places at four hours, all levels, memory | `tools/play_through.gd`, `tools/look_check.gd` | - | inside budget, all paid | tester | P16.2 to .8 |
| P16.10 | Speed work on what the check found; note anything new in the pattern | the files the check names, `docs/realism/REGION_PATTERN.md` | - | the check passes on every level | graphics | P16.9 |
| P16.11 | STOP: **The owner sees the region in game pictures and approves it.** | - | - | his words written down | **owner** | P16.10 |

### P17 The other trucks and the vehicles around you (9 steps)

After the first truck is approved. Side by side with the regions. Can run beside: P08 to P16.

| Step | Goal | Files | Inputs | Check | Role | After |
|---|---|---|---|---|---|---|
| P17.1 | Free models for the tipper and the off-road truck; compare with sheets 13 and 14 | `docs/realism/TRUCK_MODELS.md` | sheets A, B, v1 to v5 | list as in P05.1 | researcher | P06.13 |
| P17.2 | STOP: **The owner sees the choice; without a good free model he decides.** | - | step 1 | his words written down | **owner** | P17.1 |
| P17.3 | The orange tipper: body, tipping bed in the attachment slot, its own cabin colours | `scripts/truck_model.gd`, assets/realism/trucks/ | sheet 13 | driving groups pass | truck and cabin | P17.2 |
| P17.4 | The off-road truck in civil paint, canvas cover, old cabin with brass dials, both wheel sides | `scripts/truck_model.gd`, `scripts/cockpit_view.gd` | sheet 14, group 17, gauge_faces_B | as P05.3, P05.4 | truck and cabin | P17.2 |
| P17.5 | STOP: **The owner sees these two trucks. He wanted two or three first, so nothing goes on without his words.** | - | step 4 | his words written down | **owner** | P17.4 |
| P17.6 | The five body trucks (fuel, milk, food, water, mini) with the new materials | `scripts/truck_model.gd`, `scripts/vehicle_paint.gd` | free models in the game | four materials at most | truck and cabin | P17.5 |
| P17.7 | Other truck sheets as garage cards | `scripts/front_menu.gd` | v2 to v5, B sheets, 512 x 256 | each sheet is used once | truck and cabin | P17.5 |
| P17.8 | Traffic: same light and materials, painted differently, light far versions | `scripts/traffic_fleet.gd`, `scripts/vehicle_paint.gd` | vehicles in the game, his painting pictures | 12 vehicles in budget | truck and cabin | P17.5 |
| P17.9 | Dirt, lamps, indicators and brake lights on traffic | `scripts/traffic.gd`, `scripts/traffic_fleet.gd` | P05.9 | test: lamps match what the vehicle does | truck and cabin | P17.8 |

### P17B Service centres in the realistic look (5 steps)

After the truck (P06) and the desert (P07) are approved. Ajay, 31 December 2026: "Later make everything realistic". The centres themselves are made on branch v0.8-service-centres; docs/PARTS_AND_UPGRADES.md there names the attachment points.

| Step | Goal | Files | Inputs | Check | Role | After |
|---|---|---|---|---|---|---|
| P17B.1 | Join branch v0.8-service-centres | - | its handoff notes | all groups pass, old saves open | tester | P07.17 |
| P17B.2 | Garage building and door in real materials, one per region with other colours and signs | `scripts/places.gd` | shortlist no. 15, his sign pictures | inside the level's budget | roads and nature | P17B.1 |
| P17B.3 | Mechanics, tools, tyres and parts in the garage; washing with water and foam | the branch's scripts | shortlist no. 6 | no cost outside the garage | roads and nature | P17B.2 |
| P17B.4 | Upgrades seen on the truck: wheels, lamps, exhaust, guard bar, mirrors; shiny and matte paint | `scripts/truck_model.gd`, `scripts/vehicle_paint.gd` | shortlist nos. 36 to 38, P06.11 | test: each part shows, sold or removed it is gone | truck and cabin | P17B.1 |
| P17B.5 | STOP: **The owner sees a visit to the garage in game pictures and says go on or what to change.** | - | step 4 | his words written down | **owner** | P17B.4 |

### P18 People, animals and life at the road (5 steps)

Needs the village or city look. Can run beside: P09 to P17.

| Step | Goal | Files | Inputs | Check | Role | After |
|---|---|---|---|---|---|---|
| P18.1 | Free people with walking and working movements | `docs/ASSET_LICENSES.md` | people in the game, free libraries | licence for a paid game | researcher | P08.10 |
| P18.2 | People: better clothes and faces near, simple far, walk, talk, sit, carry | `scripts/road_life.gd` | step 1 | movement slower far away | roads and nature | P18.1 |
| P18.3 | Walking paths and zebra crossings; people wait and react to horn and vehicles | `scripts/road_life.gd`, `scripts/traffic.gd` | - | test: nobody walks into the truck | roads and nature | P18.2, P15.9 |
| P18.4 | Loading workers and forklift with better movement, different places for different goods | `scripts/dock_view.gd` | forklift, hand_truck, shelves | skip button and rules unchanged | roads and nature | P18.2 |
| P18.5 | Goods in real materials: boxes, sacks, barrels, pipes, bricks, sand | `scripts/cargo_visuals.gd` | cement_bag, wooden_crate_02, barrels | loss and damage tests pass | roads and nature | P02.6 |

### P19 Traffic that thinks a little more (5 steps)

Rules only, no looks. Can run beside: any phase but P17 steps 8 and 9.

| Step | Goal | Files | Inputs | Check | Role | After |
|---|---|---|---|---|---|---|
| P19.1 | Drivers differ: careful, normal, hurried, slow lorry | `scripts/traffic.gd` | - | test: gaps and speeds differ, no crashes in 10 minutes | mechanical engineer | P01.1 |
| P19.2 | Changing lanes and joining on wide roads | `scripts/traffic.gd` | P20.2 | test | mechanical engineer | P19.1 |
| P19.3 | Hours and weather change how many drive and how | `scripts/traffic.gd`, `scripts/traffic_rules.gd` | - | test: day, evening, rain | mechanical engineer | P19.1 |
| P19.4 | Parked vehicles, bus stops, an ambulance that wants to pass | `scripts/traffic.gd`, `scripts/places.gd` | bus, ambulance | test: truck never blocked for good | mechanical engineer | P19.1 |
| P19.5 | Stop signs, and a way round when the road is blocked | `scripts/traffic_rules.gd`, `scripts/traffic.gd` | - | test | mechanical engineer | P19.1 |

### P20 Roads that are still missing (5 steps)

Maps only. Can run beside: any phase but the region being dressed.

| Step | Goal | Files | Inputs | Check | Role | After |
|---|---|---|---|---|---|---|
| P20.1 | Roundabout, one in the city, one in the villages | `tools/maps/`, `scripts/side_road.gd` | - | test_junctions; robot drives through | roads and nature | P01.1 |
| P20.2 | One road with two lanes each way and its joining lanes, city to industrial region | `tools/maps/`, `scripts/side_road.gd` | - | test; traffic keeps its lane | roads and nature | P20.1 |
| P20.3 | Rest places with parking, one per region | `tools/maps/map_data.py`, `scripts/places.gd` | - | long truck fits | roads and nature | P06.6 |
| P20.4 | Ditches and drains beside roads | `scripts/roadside.gd` | - | solid edges unchanged | roads and nature | P01.1 |
| P20.5 | Way finding offers short, easy or cheap; blocked and too heavy roads are left out | `scripts/road_map.gd`, `scripts/trip_guide.gd` | - | test: three choices where they exist | roads and nature | P20.1 |

### P21 Driving details that are still missing (5 steps)

Rules only. All as switches or real upgrades. Can run beside: any phase but P06 steps 3 to 7.

| Step | Goal | Files | Inputs | Check | Role | After |
|---|---|---|---|---|---|---|
| P21.1 | Manual gears with buttons, as a choice | `scripts/truck_powertrain.gd`, `scripts/game_ui.gd` | - | test: every gear, stall help | mechanical engineer | P01.1 |
| P21.2 | Wheels that do not lock and do not spin (ABS, traction control) on trucks that have it | `scripts/truck.gd`, `scripts/fleet.gd` | - | test: stopping distance wet and dry | mechanical engineer | P21.1 |
| P21.3 | Differential lock for off-road trucks; tyres for road or mud | `scripts/truck.gd`, `scripts/economy.gd` | - | test: soft ground | mechanical engineer | P21.1 |
| P21.4 | Gearbox and towing upgrades; before and after shown | `scripts/economy.gd`, `scripts/front_menu.gd` | - | test: each level measured | mechanical engineer | P21.1 |
| P21.5 | Tyre squash and steering angles drawn from the forces | `scripts/truck_model.gd` | - | no change to forces | mechanical engineer | P06.1 |

### P22 Goods, career and menus that are still missing (11 steps)

Rules and menus only. Can run beside: any phase.

| Step | Goal | Files | Inputs | Check | Role | After |
|---|---|---|---|---|---|---|
| P22.1 | Cold goods: a cooled box body, temperature in the trip | `scripts/cargo_manifest.gd`, `scripts/fleet.gd`, `scripts/missions.gd` | - | test: warm goods lose value | mechanical engineer | P01.1 |
| P22.2 | Large and very heavy goods for the trailer, with size limits on roads | `scripts/missions.gd`, `scripts/fleet.gd` | P06.6 | test: refused where it does not fit | mechanical engineer | P06.7 |
| P22.3 | Test drive of a truck before buying it, short and without pay | `scripts/main.gd`, `scripts/front_menu.gd` | - | test: nothing owned, nothing paid; Hindi | mechanical engineer | P01.1 |
| P22.4 | Driver's good name: grows with clean trips, brings better offers, closes nothing | `scripts/economy.gd`, `scripts/missions.gd` | - | test: all regions stay open | mechanical engineer | P01.1 |
| P22.5 | Goals for the day and the week, offline, counted by driving and not by the phone's clock | `scripts/economy.gd`, `scripts/front_menu.gd` | - | test: clock change gives nothing | mechanical engineer | P22.4 |
| P22.6 | Garage: compare two trucks, turn the truck around with the finger, which truck fits this job | `scripts/front_menu.gd`, `scripts/main.gd` | P06 | test; Hindi | mechanical engineer | P06.13 |
| P22.7 | More style: rims, stickers, seat covers, bull bar; only looks | `scripts/fleet.gd`, `scripts/truck_model.gd` | - | test: driving unchanged | mechanical engineer | P06.13 |
| P22.8 | Trip record in the profile shows more of each past trip: goods, time, damage, fines | `scripts/economy.gd`, `scripts/front_menu.gd` | - | test: 50 kept, saves stay small | mechanical engineer | P01.1 |
| P22.9 | Menus: home, garage and loading picture in the new look; short fades | `scripts/front_menu.gd`, `scripts/menu_kit.gd` | pictures of his trucks and regions | all menu groups pass | mechanical engineer | P07.17 |
| P22.10 | Move the buttons where you like; pedals by finger height; wheel springs back or not; vibration on or off; colour-blind marks | `scripts/game_ui.gd`, `scripts/settings_manager.gd`, `scripts/settings_ui.gd` | - | test: saved, reset, no overlap | mechanical engineer | P01.1 |
| P22.11 | More graphics choices by hand: mirrors, reflections, particles, trees, shadows, picture size by itself | `scripts/settings_ui.gd` | P03.8 | test: each does what it says | mechanical engineer | P03.8 |

### P23 Sound (6 steps)

Own files, no other work touches them. Can run beside: any phase.

| Step | Goal | Files | Inputs | Check | Role | After |
|---|---|---|---|---|---|---|
| P23.1 | Free truck, road and place sounds (CC0 or free for a paid game) | `docs/ASSET_LICENSES.md` | freesound, Kenney and others | licence listed for each | researcher | P01.1 |
| P23.2 | Engine by revs and load, start and stop, gear change, air brake | `scripts/game_audio.gd`, `scripts/main.gd` | step 1 | no click in a loop | graphics | P23.1 |
| P23.3 | Tyres by surface, springs, goods, coupling | `scripts/game_audio.gd` | step 1 | follows road_surface kinds | graphics | P23.2 |
| P23.4 | Places: city, forest, village, sea, wind, birds; traffic heard from its side | `scripts/game_audio.gd`, `scripts/traffic.gd` | step 1 | at most 12 sounds at once | graphics | P23.1 |
| P23.5 | Duller inside the cabin, echo in tunnels, rain on the roof | `scripts/game_audio.gd` | - | changes with the view | graphics | P23.2 |
| P23.6 | Volume switches for traffic, cabin and weather | `scripts/settings_manager.gd`, `scripts/settings_ui.gd` | - | test: each does what it says | graphics | P23.4 |

### P24 Polish and speed over all regions (8 steps)

When all regions are approved. Can run beside: P25 step 1.

| Step | Goal | Files | Inputs | Check | Role | After |
|---|---|---|---|---|---|---|
| P24.1 | One look over all ten regions side by side: light, colour, sizes | the files the review names | 100 fixed pictures | list of faults, each fixed or explained | graphics | P16.11 |
| P24.2 | Edges smooth, gentle glow of lamps, brightness adapts slowly; blur only as a switch, off | `scripts/main.gd`, `scripts/settings_manager.gd` | - | frame time by level | graphics | P24.1 |
| P24.3 | Tyre marks, exhaust, mud and water splashes, count by level | `scripts/truck.gd`, `scripts/weather_manager.gd` | group 22, B | inside budget | graphics | P24.1 |
| P24.4 | Loading ahead by speed and way; no jerk when a new piece comes | `scripts/mountain_world.gd`, `scripts/land_view.gd` | - | slowest frame inside budget | graphics | P24.1 |
| P24.5 | Fewer draw calls: shared sheets, joined far groups, hidden things not drawn | `scripts/scene_kit.gd`, `scripts/realism_kit.gd` | - | numbers against P01.3 | graphics | P24.1 |
| P24.6 | Memory and app size: double files out, picture sizes, long drive of an hour | assets/realism/ | - | level memory, size written down | graphics | P24.5 |
| P24.7 | First start picks a level by itself; battery saver; steps down when the phone stays slow | `scripts/smooth_play.gd`, `scripts/settings_manager.gd` | - | test with pretend phones | graphics | P24.5 |
| P24.8 | First-time jerks: prepare the materials while loading | `scripts/realism_kit.gd` | - | no slow first frame in a new region | graphics | P24.5 |

### P25 Final checks (9 steps)

The tester is never the one who built it. Can run beside: nothing.

| Step | Goal | Files | Inputs | Check | Role | After |
|---|---|---|---|---|---|---|
| P25.1 | All menus, settings, ways to steer, by touch, keys, controller, tilt | tests/ | - | every setting has a test | tester | P24.8 |
| P25.2 | Every truck, trailer, body, kind of mission in every region with the robot drivers | `tools/play_through.gd`, `tools/play_career.gd` | - | all paid, all ten regions | tester | P24.8 |
| P25.3 | Money: ten trips to the first new truck, slow way without adverts | `tools/measure_economy.gd` | his form answers | same as docs/MISSIONS.md or explained | tester | P22.4 |
| P25.4 | Saves: v0.6, v0.7 and new ones; stop in the middle, phone call, other app, low memory | `tests/test_money_and_saves.gd` | old saves | open and go on | tester | P24.8 |
| P25.5 | Six pictures per region against the mood pictures and his words | `tools/look_check.gd` | mood pictures from the owner | faults listed and fixed | tester | P24.1 |
| P25.6 | Licences and credits page; no private file, key or master in app or repository | `docs/ASSET_LICENSES.md`, `scripts/front_menu.gd` | - | test_realism_files passes | tester | P24.6 |
| P25.7 | Full test run, final speed report, list of what no phone has seen | `TEST_RESULTS.md`, `PERFORMANCE_REPORT.md` | - | all groups pass | tester | P25.1 to .6 |
| P25.8 | STOP: **Test app for the owner, only on his yes: 20 minutes on his phone, heat, speed, touch.** | - | step 7 | his findings written down and fixed | **owner** | P25.7 |
| P25.9 | STOP: **Public release: only on his own yes. Test money and pretend adverts off.** | - | step 8 | his words | **owner** | P25.8 |
