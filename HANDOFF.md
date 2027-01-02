# Handoff: carry on from here

Last brought up to date: 2027-01-01. Written so that a person or any AI can carry on with only this repository.

Beyond Roads is an offline Android truck game made with Godot 4.8 (GDScript, Compatibility renderer). The desert, the cabin and all trucks have their realistic look; the other nine regions still have the plain low-poly one. The work is split in two: **how the game works** (finished on a computer) and **how it looks** (the realism phase, in work on this branch, `v0.8-realism`).

> **The realism phase may start.** On 31 December 2026 the owner asked for a test app and wrote about it: "After this start with the realism part". The app was delivered the same day. Work only by [docs/realism/PLAN.md](docs/realism/PLAN.md), one step at a time, in its order, and stop at the points that are his.

## Where it stands, what comes next (31 December 2026)

- **Wide race roads (P17F, 2 January 2027):** only the roads of a race are built with two lanes each way, 12.5 m. `MountainWorld.wide` must be set before `configure_region()`; `main.gd _set_region(id, job)` does both. Rules in docs/MISSIONS.md. Next: P19.
- **Goods (P18.5, 2 January 2027):** `scripts/cargo_body.gd` takes sacks, bricks, drums and crates from `assets/realism/models/` and draws the simpler versions of the import (`light()`), at most about 9,000 triangles a load. P18.4 is left as it was: the realistic people cannot carry, so the loading workers keep the older models. Next: P19, traffic that thinks a little more.
- **People and animals (P18.1 to P18.3, 2 January 2027):** the free still models (Mint, CC0) move through a vertex shader, no bones: `tools/make_figures.py` writes legs, arms and heads into the second UV, `scripts/figures.gd` swings them, `scripts/road_life.gd` tells them what to do. Their hands are grown to the clothes, so they cannot lift or carry; loading workers (`dock_view.gd`) and the mechanics keep the older models with bones. The Quaternius animals and the old goats are no longer used at the road. Next: P18.4 and P18.5.
- **Cliff roads (2 January 2027):** `scripts/cliffs.gd` is the one list for land, edge, drawing and fall; rules in docs/MISSIONS.md. Next: P18.
- **Race missions (2 January 2027):** `scripts/road_race.gd`, `scripts/race_board.gd`, rules in docs/MISSIONS.md. Next: P18, people, animals and life at the road.
- **Suspense (2 January 2027, his wish at 06:57: "it feels a boring game"):** `scripts/trip_drama.gd` (moments and streak), `scripts/drama_card.gd` (card), `scripts/story.gd` (eleven chapters), rules in docs/MISSIONS.md. At 07:22 he also asked for missions against several computer drivers where the first one there earns the most.
- **Done on this branch:** real light and skies, tunnels, service centres and sounds joined, and most of the desert (phase P07): real roads and land, canyon views, clouds, water, dust, and approved houses, pump, palms, bushes and stones.
- **The driver's hands** move in the cabin (scripts/cabin_hands.gd); the cabin round them is the approved closed one (scripts/cockpit_view.gd, `_build_real`).
- **Approved by the owner in game pictures (31 December, 18:43):** the desert and the cabin, "Both look good". The desert is the base for the other nine regions (docs/realism/REGION_PATTERN.md).
- **The highway truck with trailer (P06) is in the game**, truck 9 of the garage, built on 31 December; approved ("A, keep it as it is"). `scripts/trailer.gd` holds the angle (follows, cuts corners, folds when backed), `scripts/truck.gd` the weight and the brakes, `scripts/fleet.gd` the numbers ("trailer" entry), `scripts/truck_paint.gdshader` paint and dirt, `tests/test_highway_truck.gd` the checks. `tools/make_truck_files.py` and then `tools/clean_truck_paint.py` make its files from the approved model. A robot drives it with `tools/play_through.gd -- truck=8`.
- **Done on 31 December, evening:** the faults from his phone (breakdowns, help, crashes, mirrors, menu; causes in KNOWN_ISSUES.md), the sign boards, his 34 pictures, the app icon he chose (orange desert truck).
- **Real bodies for the smaller trucks (21:45):** `scripts/truck_model.gd` REAL holds one line per model (lamps, bed, places for bought parts), `tools/make_truck_files.py` makes the files, `tools/make_vehicle_parts.gd -- trucks` the light far versions for the traffic (`scripts/traffic_fleet.gd`, entries with "real"). No truck is drawn from boxes any more.
- **29 new pictures from `main` (04d5a22)** are in: 11 truck sides and 6 backs (sheets box_truck_small_4 to 14), 2 buses, 10 shop boards. 40 more files there are broken uploads, 21 of 90 are missing: see PROJECT_STATUS.md, 21:19. When new ones come, `tools/make_own_pictures.py FOLDER` takes them by name.
- **The highway truck keeps its American look** (his words, 21:58).
- **City footpaths (22:05):** `Roadside.Strip.walk` in `scripts/roadside.gd` (`_place_walks`, numbers WALK, KERB), drawn by `_add_walk`, `_add_wall`, `_add_walk_things` in `mountain_world.gd` and `_walk_corner` in `side_road.gd`; test `footpaths`.
- **Paintings on the truck itself (22:20):** `scripts/truck_paint.gdshader` lays the owner's picture on roof, front wall and cab (`cab` box per model in `scripts/truck_model.gd` REAL), `truck_parts.gd` `_crown` is the board over the windscreen, `scripts/fleet.gd` FIRST_ART says which painting a truck comes with. Tests: `own_pictures`, `truck_extras`.
- **Look-around stick (22:30):** `LookStick` in `scripts/game_ui.gd` (`look_push`, `look_home`), used in `scripts/main.gd` where `camera_yaw` is set. A finger on the empty screen turns nothing any more. Test: `hud_controls`.
- **22 pictures from his ZIP files (22:45)** lie unchanged as PNG in `assets/realism/pictures`, compressed for the phone on import. `scripts/own_picture.gd` WALLS and POSTERS say which region shows which; a new wall_ or poster_ file that no region names is used everywhere. **Still missing from him:** all 20 hoardings, all 10 road_signs and shop_meghalaya_food.
- **Desert polish P07.18 (1 January 2027, 06:31):** bushes and stones in loose groups beside the side roads (`RealModels.FILL`, `side_road.gd` `_fill_land`, batches named Fill...), new dune shape (`scene_kit.gd` `_dune`), light stones (`*_far`, `*_small` files without pictures wear those of the full model, `RealModels.dress`), the petrol pump lit from dusk to dawn (`scripts/pump_light.gd`, switched by `weather_manager.gd`). Measure with `tools/measure_side_roads.gd`. Test: `desert_land`. Left out because he did not name them: smaller bridge lamps and a dry river bed.
- **Picture check in all ten regions and more traffic (1 January 2027, 08:38):** a separate agent looked at 440 photos made with `tools/shoot_pictures.gd` and found 15 faults; the placing faults are fixed. Walls are lifted until a driver sees them (`mountain_world.gd` `_lift`), buildings keep clear of hoardings (`_near_picture(s, wide)`), houses never stand in each other (`scenery.gd` HOUSES, `SceneKit.taken`), bus sheets have one strip a side (`tools/make_own_pictures.py` `bus_sheet`, `vehicle_paint.gdshader` `bus`). Traffic: `traffic.gd` BUSY, LIGHT, LOWEST, POOL. His rule from that day: "Do not decrease the quality"; so light turbines and stones are only on the lowest level (`RealModels.LEAN`).
- **Picture memory on the lowest level (1 January 2027, 13:56):** painted walls in half size there only (`assets/realism/pictures/small/`, `OwnPicture.set_small`; new wall: `tools/make_own_pictures.py --small-walls`), clouds kept as grey and alpha (`weather_manager.gd` `_cloud_picture`), and models, walls and posters leave memory with their region on every level (`SceneKit.forget`, now also from `configure_region`).
- **Old walls (1 January 2027, 14:14):** his words: "Don't just paste the png... these posters should feel like part of wall and little old too". `scripts/old_wall.gd`: wall, painting and poster share one function of the place in the world for plaster, bricks, stains and damage. His PNG files are unchanged. Posters on city shops use the same paper.
- **Standing order since 1 January 2027, 14:06:** "After this start next phases automatically": go on to the next step without waiting; new assets, main, releases and public builds still need his yes.
- **Service centres in the realistic look (P17B; 2 January 2027):** `scripts/service_look.gd` (floor, hall colours by region in COLOURS, lamps, tools, water, sparks, mist, wheel off and on), Wash and Paint finish as new work. Test group service_centres (103). docs/SERVICE_CENTRES.md holds the details.
- **Quarry Tipper and Off-road 6x6 (P17.3, P17.4; 2 January 2027):** trucks 9 and 10 in `scripts/fleet.gd` (counted from 0; "fixed" = no other bodies). `tools/cut_tipper_bed.py` cuts the approved dump truck into body, bed and gate, lowers the bed and opens it. `truck.gd` `tip(share, left)` moves bed, flap and goods; `main.gd` `_tip_bed()` raises it while a job unloads and lowers it otherwise. "cloth" in REAL keeps the canvas tan (`cloth_colour` in truck_paint.gdshader), "second" is the steel-grey of the bed, "tail" places the tail lamps. Engine and horn sounds are real recordings that were already in the game. Test group: new_trucks.
- **Real traffic and its lamps (P17.6, P17.8, P17.9; 1 January 2027):** 24 kinds in `scripts/traffic_fleet.gd` TYPES, 20 of them with a real model ("real" names a model in `scripts/truck_model.gd` REAL). New: hatchback, family car, two SUVs, old Indian saloon as taxi, small van, motorbike, cargo rickshaw, minibus (carries his four bus paintings in the "band" under the windows), low-floor bus, sleeper coach, concrete mixer, second painted truck. They come from branch `v0.8-free-models` (free-models/approved/vehicles; more are ready there: tractors, ambulance, container truck, bullock cart) by `tools/make_truck_files.py ... traffic` and `tools/make_vehicle_parts.gd -- trucks`; the new .jpg.import files need the compressed settings of the others. `LAMPS` holds the places of the lamps, `shine()` switches them, `scripts/traffic_lamps.gdshader` draws them: head lamps with light on the road, tail and brake lamps, indicators; nothing is drawn by day at rest. `traffic.gd` `_signal_of()` chooses the indicator. On the lowest level the light versions start at 13 m instead of 26 m.
- **Livelier roads (1 January 2027, 14:32):** `scripts/hamlets.gd` puts a settlement every 300 to 560 m beside every road in all ten regions: market, spare parts or tyre shop, homes, dhaba, school or temple, goods yard, with people (`road_life.gd`) and parked vehicles. Only models the game had. Test: `hamlets`. Traffic changes from stretch to stretch (`MOODS` in `traffic.gd`) and some vehicles come in a line.
- **P08.8 to P08.10, rain (1 January 2027, 14:54):** wet roads with puddles in all ten regions (`ground_look.gd`, `PLAIN_ROAD` for painted roads), wet at once and dry in about four minutes with the grip following the same value (`DRIES` in `weather_manager.gd`), drops and working wipers on the cabin's windscreen (`GLASS` in `cockpit_view.gd`, button only in the cabin in rain: by themselves, on, off), spray behind the truck's wheels. No new files. The glass needs Medium or better with reflections on.
- **P08.1 to P08.7, villages (1 January 2027, 15:39):** real ground (`VILLAGES` in `ground_look.gd`), real houses, shops, stalls and poles (`VILLAGES` in `real_models.gd`), the owner's tree pictures as four crossing sheets (`card`), fields in his wheat picture (`field`), half-size tree sheets on the lowest level (`tools/make_field_sheets.py`). Poly Haven cannot be reached from here; the ground comes from ambientCG by way of two open Godot projects, see docs/ASSET_LICENSES.md.
- **Owner, 1 January 2027, 15:16:** "Don't ask for anything from now... do whatever you want for the game". So free files with a clean licence, looks and the order of steps are decided without asking, and his stops for each region no longer hold work up. Main, releases, test apps, money and removing features still need his own yes.
- **Six more regions in the realistic look (1 January 2027, 16:33):** canyon, coast, tropical hills, forest, Himalaya, snow (steps 2 to 5 of P09 to P14): real ground and roads (`*_LAND` and SETS in `ground_look.gd`), trees, houses, stalls, temple, bus stop (`_all()` in `real_models.gd`). Surfaces: `tools/make_region_surfaces.py`. Free models came from branch v0.8-free-models, all CC0. Only the city and the industrial region are still plain.
- **Export list:** `export_presets.cfg` left out the tree and rain pictures; corrected, and `realism_files` checks it now. Whoever uses a new folder must look there.
- **City and industry (1 January 2027, 20:02):** all ten regions now have real ground and models. City blocks are boxes with photographed fronts on all sides, painted in Indian house colours, windows lit after dark (`facade` and `FRONT` in `real_models.gd`, pictures by `tools/make_facades.py`). Plain shapes of scenery.gd wear brick, plaster, steel or stone (`WEAR` in `scene_kit.gd`).
- **Lay-bys:** settlements have open ground in front with a low wall where the road allows it (`market` strips in `roadside.gd`), and lamps under the stall roofs at night.
- **Picture memory:** vehicle, people and prop pictures are compressed now (`tools/compress_model_pictures.py`), 10 to 15 MB less in every region.
- **Nothing is half done.** Stop after each step and wait for his word. No new app without his word.
- **Then:** the villages with rain (P08), a stop with pictures, and so on region by region. Desert polish (P07.18) on the way.
- **Money is short (25 dollars on 31 December, 22:11):** stopped after the joystick. The owner carries on in Claude Code from this file.
- **Bridges 196 to 200 approved** ("All 5 bridges"), light files on `v0.8-free-models`; the cable bridge 198 looks like plastic close up: better surface or keep it far. Place each with the region that needs it.
- **Skills and agents** used for this game: docs/SKILLS_AND_AGENTS.md, files in `.claude/agents/` and `.claude/skills/`.
- **Menu (31 December, evening):** first screen has one big PLAY, then Garage, Map, Settings. Behind pages the 3D world is off (`scripts/menu_calm.gd`); never draw it there again. Own pictures drop into `assets/realism/pictures/` by name, see docs/realism/OWN_PICTURES.md.
- **Signs:** every written board is a `RoadSign` (`scripts/road_sign.gd`); never place a bare Label3D on a board. Test: `road_signs`.
- **Mirrors (his words, 1 January 2027, 20:50: "Rear view only plays when taking rear gear... and side mirror when giving indicators"):** the rear screen is dark and the door mirrors are plain glass until then; nothing is drawn for them at rest. In reverse the screen and both door mirrors are live. With the indicator to the far side the driver turns his head ten degrees so that mirror is in the picture (`GLANCE` in `scripts/main.gd`, off with reduced motion). The seats are hidden only while `sees_seats()` in `scripts/cockpit_view.gd` says they are out of the picture.
- **Newest wishes for the cabin (31 December):** the rear camera on a screen in the dashboard and the left and right views only in the real door mirrors, no floating panels in the cabin view. Done with step P05.11a.
- **Approved by him:** 38 models (docs/realism/ASSET_SHORTLIST.md), 132 more free models, all 455 Grab3D models (trucks, traffic, truck parts, 24 people and animals included, since 31 December, 17:36 his time) and the driver's arms, which are in the game. Light phone versions are ready on two branches: `v0.8-model-textures` at 266f8da (Grab3D, `docs/free_models/models/`, brought in with `tools/bring_model.py`) and `v0.8-free-models` at a3e1089 (the 132). Trucks and cars from Grab3D look best as traffic at a distance, its people away from the camera. The desert uses about 40 of all these so far; `scripts/real_models.gd` lists them.
- He watches usage closely: small steps, only the touched test groups per step, all groups at the end of a phase, few pictures, push after every finished step.

## 1. Which branch

**Realism work: `v0.8-realism`**, started on 31 December 2026 from `v0.7-before-realism` (6df1844) after the owner's words "After this start with the realism part". The plain game and its phone fixes stay on `v0.7-before-realism`; join those fixes into `v0.8-realism` at the end of a phase.

| Branch | What it is |
|---|---|
| `v0.8-realism` | **The realism phase. Work here.** Contains all of v0.7. |
| `v0.8-service-centres` | **Joined into this branch.** 34 workshops to drive into, and upgrades that show on the truck: docs/SERVICE_CENTRES.md. Draft pull request 7. Its realistic look is phase P17B. |
| `v0.8-region-tunnels` | **Joined into this branch.** Tunnels between the ten regions: the region changes inside, the old one leaves the memory. Draft pull request 8. |
| `v0.8-sounds` | **Joined into this branch.** Real recordings for trucks, horns, people, animals, weather and the workshop, approved by the owner on his listening page: docs/SOUNDS.md. Draft pull request 9. |
| `v0.8-model-textures` | All 455 Grab3D models with photo surfaces and light copies, his trailer and gear selector, five construction models kept for docs/FUTURE_WORK.md. At 266f8da. |
| `v0.8-free-models` | The 132 other approved models as light phone copies. People and animals there stand still. With the five bridges, at 1052e3a. |
| `v0.7-before-realism` | The finished plain game. Contains v0.6, off-road, cargo, routes and missions. Draft pull request 4. |
| `main` | The v0.5 game with early v0.6 steps, and the owner's art in `docs/source_art`. He answered "Not yet" when asked to make v0.6 the main version, so merge no code into it. |
| `v0.6-driving-and-menu` | v0.6 and v0.6.1: new driving, simple menu. Draft pull request 1. Already contained in v0.7. |
| `v0.7-off-road`, `v0.7-cargo`, `v0.7-routes-and-missions` | Finished parts, all joined (the last is draft pull request 5). Nothing left to take. |
| `v0.7-tree-pictures` | An untested tool that packs tree pictures. Waits for realism. |
| `v0.7-join-test` | A throwaway trial of the join. Ignore it. |

Do not merge the pull requests; that is the owner's step.

## 2. Install and test (Linux)

```bash
git clone https://github.com/ajay34230/truck-simulation-game.git && cd truck-simulation-game
git checkout v0.8-realism
curl -L -o /tmp/godot.zip https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip
echo "df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893  /tmp/godot.zip" | sha256sum -c -
mkdir -p ~/.local/bin && unzip -p /tmp/godot.zip Godot_v4.8-stable_linux.x86_64 > ~/.local/bin/godot && chmod +x ~/.local/bin/godot
export PATH="$HOME/.local/bin:$PATH"
bash tools/test_focus.sh traffic missions   # some groups
bash tools/test_focus.sh all                # all groups, 2 to 5 minutes on 4 cores
```

- One line per group: `ok` or `BAD`. Full logs are in `/tmp/beyond-roads-tests/`.
- Play it: open `project.godot` in Godot 4.8 and press F5. Keys are in README.md.
- Pictures without a screen (needs `xvfb`): `xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tools/shoot_mission.gd -- /tmp/pictures`. Other cameras: `tools/shoot_*.gd`; each says at its top what it takes.
- Robot players that drive real missions to the pay: `tools/play_through.gd`, `play_career.gd`, `play_city.gd` (docs/MISSIONS.md).
- An Android package needs the export templates and the Android SDK: docs/ANDROID_BUILD.md. The last one is v0.8.0 cabin test (version code 10, 31 December 2026, for the owner only, package name ending in trial08 so that it installs beside v0.7 and over the desert test). Build the next one only when he asks.

## 3. Where things are

`docs/knowledge_graph.json` is the code map: for each script its class, functions, signals, public state and the classes it uses. Update it with `python3 tools/update_graph.py`.

| Part | Scripts | Page |
|---|---|---|
| Trip, camera, saves, everything joined together | `main.gd`, `journey_store.gd` | docs/MERGE_NOTES.md |
| Truck: engine, gears, tyres, springs, wear, heat | `truck.gd`, `truck_powertrain.gd`, `truck_suspension.gd`, `vehicle_loads.gd`, `part_service.gd`, `part_heat.gd` | docs/PARTS_AND_UPGRADES.md, docs/ROADS_AND_HEAT.md, PHYSICS_SPEC.md |
| Roads, junctions, land between them | `road_map.gd`, `mountain_world.gd`, `side_road.gd`, `region_land.gd`, `scripts/maps/` | docs/ROAD_NETWORK.md |
| Tunnels, changing the region | `region_swap.gd`, `tunnel_shape.gd`, `tunnel_portal.gd`, `tunnel_tube.gd` | docs/ROAD_NETWORK.md, "Tunnels between regions" |
| Beside the road, barriers, hits | `roadside.gd`, `solid_contact.gd` | docs/OFF_ROAD.md |
| Missions, trucks, money, events, drivers | `missions.gd`, `fleet.gd`, `trip_guide.gd`, `dock.gd`, `road_events.gd`, `company.gd`, `economy.gd`, `trip_rules.gd` | docs/MISSIONS.md |
| Sounds | `game_audio.gd`, `truck_voice.gd`, `sound_bank.gd`, `road_sounds.gd` | docs/SOUNDS.md |
| Service centres, parts that show on trucks | `service_centre.gd`, `service_hall.gd`, `service_orders.gd`, `service_page.gd`, `truck_parts.gd`, `maps/service_spots.gd` | docs/SERVICE_CENTRES.md |
| Goods | `cargo_manifest.gd`, `cargo_body.gd`, `cargo_visuals.gd` | docs/CARGO.md |
| Traffic, signals, fines, colours | `traffic.gd`, `traffic_fleet.gd`, `traffic_rules.gd`, `vehicle_paint.gd` | docs/TRAFFIC.md |
| Weather, hour | `weather_manager.gd` | docs/MISSIONS.md |
| Driving screen, tilt, menus, settings, Hindi | `game_ui.gd`, `tilt_drive.gd`, `front_menu.gd`, `settings_manager.gd`, `settings_ui.gd`, `hindi_text.gd` | docs/ui.md, docs/settings.md, docs/MENU_INVENTORY.md |
| Realistic look: skies and light, what fits where, surfaces, phone copies | `real_sky.gd`, `look_catalogue.gd`, `realism_kit.gd`, `tools/make_phone_copy.py` (see part 4, item 1) | docs/realism/PLAN.md |
| Automatic graphics | `smooth_play.gd` | PERFORMANCE_REPORT.md |

## 4. Done and open

Done, with tests: see [PROJECT_STATUS.md](PROJECT_STATUS.md). Known faults: [KNOWN_ISSUES.md](KNOWN_ISSUES.md).

Open, in this order:

1. **The realism phase.** [docs/realism/PLAN.md](docs/realism/PLAN.md) holds 26 phases in 246 small steps, with files, inputs, check, role and what each waits for; PHASE_QUEUE.md, group I, holds the state.
   - **Done:** P01 but for the phone numbers (P01.6), P02 but for P02.7, all of P03 (real skies, light, night, reflections, four levels). 
   - **Also done:** the desert (P07 with P07.18), the cabin (P05), the highway truck and all small trucks (P06), his 34 + 29 pictures, the city footpaths, paintings on roof and cab, the look-around stick.
   - **Next, in this order:** livelier roads (his words, 14:08: "Add houses, parts and all other things and markets so that driving don't feel boring... add traffic too... random traffic and all"), then P08 (he wants no lower quality; only the painted walls may be smaller, his words: "Okay wall paints can be of lower quality"), the villages with rain, a stop with pictures for him, then region by region.
   - **Waits for him:** a phone test of the newest state (needs his word for a new app) and 31 pictures that are still missing (20 hoardings, 10 road_signs, shop_meghalaya_food; the files on `main` are cut at 600 KB, ZIP files work). `tools/make_own_pictures.py FOLDER` takes them by name.
   - **Models:** he approved 38, listed with licence and credit in [docs/realism/ASSET_SHORTLIST.md](docs/realism/ASSET_SHORTLIST.md). Anything else is shown to him before it goes in. On the same day he approved 132 more, all CC0; they are being made light enough for a phone.
   - Also there: his answers [ANSWERS.md](docs/realism/ANSWERS.md), pictures, skies, free files, [RENDERER.md](docs/realism/RENDERER.md). Numbers and limits: PERFORMANCE_REPORT.md.
2. **Phone test of v0.7.0** (rows G04, O07, H01 to H05). The owner has the app. What he reports about start, smoothness, heat, touch, tilt, a fuel trip and saving goes into KNOWN_ISSUES.md and PERFORMANCE_REPORT.md. Fix what he finds before looks are built on top of it.

Later, not now: diggers and ground that can be changed, [docs/FUTURE_WORK.md](docs/FUTURE_WORK.md).

## 5. The owner's rules, in his own words

He writes short messages, often from a phone; the spelling is his. All are from 31 December 2026.

| About | His words | What it means here |
|---|---|---|
| Realism | "It's the last realistic phase work so keep it for that save it in realistic phase" and "Start realism integration only after my explicit command." | It waited until his later words of the same day: "After this start with the realism part". |
| Test app | "I don't want test apk for now", later "First give me test apk of all the work done yet..." | One app for each time he asks. v0.7.0 was sent; for the next one wait until he asks. |
| Future | "keep spaces for the future development... JCB and other vehicles for constructions... the environment of the game should be editable... nothing to work on for now" | docs/FUTURE_WORK.md; nothing is built, five choices keep room for it. |
| Dividing | "Divide everything in small small phases and give that to the duty agent" | docs/realism/PLAN.md |
| Phones | "We don't need 32 bit for now" | arm64-v8a only. |
| 3D models | "No need to make any 3d model, first search on internet for free libraries if not then tell me I will tell you what to make or noy" | Free models only, with a licence that allows a paid game. |
| Colours | "you can change colour of the current vehicles you downloaded to make variations so that it not like to be same vehicles... use different different paintings, etc... I will send the pngs for the paintings" | Colours are in; paintings wait for his files. |
| New models | "All 38" (to the shortlist), "STOP AND WAIT FOR MY APPROVAL" | A picture and his yes come before any new model goes in. |
| Cabin | "Don't make it like truck have closed cabin and in cabin view game should not show the open one" | The view from inside is closed on every side: roof, pillars, doors, windows. |
| Hands | "I want full hands to be visible.. but the hands you show are perfect so make them complete" | Hands with full sleeves; docs/realism/ASSET_SHORTLIST.md no. 4. |
| Clouds | "we can use pngs for that", "If fps drops cloud will not render" | One picture layer, the first thing to go when the game is slow. |
| Paintings, posters, signs | "write promot for that and give me on the last... I'll create and send that to you" | Make none. Plain stand-in, and one entry in the list of prompts that he gets at the end. |
| Sound | "No AI sound please" | Real recordings only. |
| Service centres | "Like that of GTA Vicecity go into garage get closes...", "Later make everything realistic" | Built plain on their branch; real look in P17B. |
| Pictures | "Download HDR images if available free don't make any image using codes..." | No pictures drawn by code in the realism phase. |
| Realism pictures | "Use them according to their intended purpose, optimize for Android, preserve image quality and maintain 30 FPS." | docs/realism/PICTURES.md |
| Everything he sends | "Use everything I send wherever possible" | Every picture and sky gets a place; docs/realism/PICTURES.md names it, or says why one cannot fit. |
| 44 HD pictures | "Randomly select compatible variations for each mission according to region, weather and surroundings. Avoid repetition and preserve selections across saves... Preserve original files and existing features." and "Continue current work until my explicit approval for integration." | Registered, not in the game. They stay in their own repository, https://github.com/ajay34230/beyond-roads-hd-assets (commit 3eb7318). |
| Realism, 18 answers | One region at a time (ticked), "Whatever is easy" for the first, so desert, "Most to cabin, truck", "user should have option to select graphics and other settings to auto or manual" | docs/realism/ANSWERS.md, all of them |
| Realism trucks | "first only create 2 or three trucks" | Show him those before any others. First is the highway truck with trailer. |
| Order of work | "Yes, go with the split" | How it works comes before realism, how it looks inside it. |
| Way of working | "all work divided into very small small phase" and "Use token-saving techniques throughout." | One small step at a time, short output. |
| Menu | "make the menu very simple and controlling like that of real popular games... don't remove any feature..." | Simple on top, everything still reachable. |
| Upgrades | (retold) An upgrade must really change the truck, and every part asks for service or replacement with time. | Tested at every level. |
| Service centres | "add some service centers too fr pain, and epairs and all.. like changing tires, upgrading engine and all... Like that of GTA Vicecity go into garage get closes and when vehicle gets out everything user asked get repaired... upgrades should be visible on the vehicle in a realistic and very very beautiful way" | Built on this branch; finishes and sharper looks belong to realism, the list is in docs/SERVICE_CENTRES.md. |
| Beside the road | "don't make it compulsory to drive on road only" and "Dp not give much area to freely move and in jungle put road side edges in most of the area same in other regions too" | Narrow strips, solid edges. |
| Routes | "in every realm add 10 new routes and environment each that opens in different different missions... pay according to weight and distance or time" | Done. |
| Regions | "when we cross tunnel and get outs from other end we should have hdr environment of other region and everything before entering the tunnel have in RAM should get out of RAM, only comes if we take U-Turn to move back" | Tunnels are in; the skies come with realism, through `main.tunnels.region_changed`. |
| Coins | "ads and money are the faster way but user can reach to that point very slowly too" | Adverts and coin packs are pretend and hidden from players for now. |
| Slow phones | "Make the traffic according to fps if low fps then traffic drops and fog comes use these type of tricks" | `smooth_play.gd`. |
| Tilt | "best possible gyro controls too.. like tilting left right turns and tilting towards front speed, tilting towards player breaks ... should be very smooth with sentivity controll settings" | `tilt_drive.gd`; feel not tried on a phone. |
| Saving on GitHub | "you should push everything you thing is worth it to github without my approval" | Finished, tested steps go to the working branch without asking. `main`, releases and test apps still wait for him. |
| Handoff | "ensure to update every progress files and handoff files too... so that we can use other AIs too" | AGENTS.md, rule 1. |

He also chose, in a form: about 20 minutes or more to cross a map; all ten regions open from the start; pick one of three random offers; short and long trips mixed; a time limit only on fast jobs; roadside help for coins; fuel tanker first among the special trucks; special trucks bought whole or as a body for a truck he owns; about eight trucks before realism; loading is watched, with a skip button; about ten trips to the first new truck without adverts; busy city, light traffic elsewhere; small fines; a random hour for each mission; the player picks easy or real driving; the driver stays in the truck; a mostly Indian look; budget phones with 4 GB; no more languages than English and Hindi.

A public release waits for his yes. Later he wants adverts after a delivery, in the garage and when fuel runs out, and real money for removing adverts, coin packs and paints. None of that is connected to any service.

## 6. Files that are not in the repository

| What | Where it comes from |
|---|---|
| Animals (cow, bull, donkey, horse, two dogs, deer) | "Ultimate Animated Animals" by Quaternius, https://quaternius.com/packs/ultimateanimatedanimals.html, CC0. The owner's side keeps changed copies; `tools/get_private_models.sh` copies them in and says how to name them. Without them the game runs and no animals cross. |
| Free skies, surfaces and models for realism | Poly Haven, ambientCG and others, all CC0; every name and page is in docs/realism/ |
| 44 HD pictures for realism | https://github.com/ajay34230/beyond-roads-hd-assets, commit 3eb7318, from the owner. Master place; do not copy it here. |
| Mood pictures, 40 tree pictures, painting pictures | Only the owner has them. Ask him. |
| Signing key of the test apps | The two v0.8 test apps share one debug key that lies only in the owner's project folder (truck-game/test-signing), never here. An app built elsewhere gets another key, so the old test app must be removed first and its progress is lost. |
| Full-size originals of the approved models, skies and sounds, his own models and pictures, screenshots, test apps | Only in the owner's project folder (truck-game/). The game does not need them: its light copies are here. |

The old handoff texts (v0.3 to v0.6) are in [docs/HISTORY.md](docs/HISTORY.md).
