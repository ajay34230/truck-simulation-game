# Known issues and limits

## People and animals (2 January 2027)

- Nothing of it ran on a phone.
- Hands of the realistic people are part of their clothes: no waving, no carrying. Loading workers and mechanics are still the simpler figures.
- Hen, crow, monkey, elephant, camel and donkey have no voice yet (real recordings needed). Sheep use the goat's.
- On the lowest level a settlement full of people draws up to about 90,000 triangles; automatic graphics takes people away first.

## Cliff roads of the Himalaya (2 January 2027)

- Never tried on a phone: how easily one falls is judged from computer drives (a careful driver at 30 km/h passes every part both ways).
- Other vehicles never fall; on a broken edge their outer wheels can stand over the gap.
- Where the other valley side meets a neighbouring road the land has a few sharp ridges.
- A fall has the normal crash sounds only.

## Race missions (2 January 2027)

- Wide race roads exist only during a race, so the same road is narrower on an ordinary trip. A junction on the way narrows to its usual shape on the side road that is not part of the race.
- Never tried on a phone: how hard the other five are is judged from computer drives (45 km/h ends 3rd or 4th, a careful 50 km/h driver with overtaking 1st to 3rd).
- The other drivers do not stop at red lights and drive through animals and crossing vehicles.
- At the start in the city the lowest level draws up to 335 things at once (aim: 300); the triangles stay below the limit.

## Tense moments (2 January 2027)

- Never tried on a phone: how hard the thieves, the race and the failing brakes feel is judged from computer runs only.
- The ambulance has no siren; its horn is the bus horn. A real recording is needed (no AI sounds).
- There is no setting to switch the moments off.
- Thieves, rival and ambulance end when the player turns into another road.

## Faults from the owner's phone, cabin test app (31 December 2026)

| Fault | Cause | State |
|---|---|---|
| Help options did nothing | `_call_help` and `_tow` only worked in the phase "drive"; every trip starts in "pickup", the way to the loading place, and there both returned without a word. Afterwards the garage still thought the truck was 100 % broken, so the next trip could not start | Fixed, `tests/test_help_and_crashes.gd` presses every button by touch in both phases, broken down and out of fuel |
| Truck breaks down very soon | A scrape along a railing counted as a new crash every 0.4 s, 1 to 2 % each, with an extra for sliding; pushing a standing vehicle did the same every 0.55 s; no warning about the whole truck. Nothing depended on the frame rate, and the truck did not start worn | Fixed: one scrape is one crash plus 0.6 % per 100 m, a push is one crash, one crash costs 30 % at most, warnings at 50, 75 and 90 % |
| A hit scooter stays standing | Traffic only moved along its lane | Fixed in `scripts/traffic.gd` ("Hit vehicles"): light ones fall and slide, the rider sits down at the roadside and drives on later; heavier ones are shoved and turned. Railings hold them |
| Mirrors lag | Each door mirror was redrawn about twice a second | Fixed in `scripts/cockpit_view.gd`: only the mirror of the side whose indicator is on is live, at game speed; both and the rear screen in reverse; outside views have none |
| The menu lags | The whole 3D world was drawn and worked on 30 times a second behind every page, and the job offers were made at the moment the page opened | Fixed in `scripts/menu_calm.gd`: 3D and world off behind the menu, a still picture, redrawn only on a change; offers are made beforehand on another processor core |
| Text runs out of the sign boards and looks odd | Every board had letters of one fixed size, names of stops floated in the air, and the letters glowed because they took no light | Fixed in `scripts/road_sign.gd`: words are measured, broken into lines or made smaller to stay inside the border; letters take light like the board |
| Warning signs and speed limits are missing | They waited for his pictures | Fixed: signs for curves, steep hills, narrow bridges, cattle, schools, speed breakers and falling rocks stand where the road really has them |
| The load of the Cargo 4×2 is not seen | Its real body is a covered Indian one, so the goods stand inside | By design; the other open trucks show their load |
| Some desert side roads are over the limit of the lowest quality level | Up to 110,000 triangles and about 98 MB of pictures beside the big houses (limit 90,000 and 90 MB); it was 106,000 and 94 MB before the real truck bodies | Triangles fixed on 1 January 2027 (P07.18): at most 80,510 in 426 views, chase view without traffic. It was the dunes, stones and wind turbines more than the houses. Picture memory fixed the same day, see below |

Not true rigid bodies: hit vehicles slide with friction on the road's own coordinates, because the world has no collision shapes and a phone could not afford them.

## Newest parts, open points (31 December 2026, evening)

- City footpaths, paintings on roof and cab, and the look-around stick were tested on a computer only, never on a phone.
- A painting covers cab and roof, not the tank of a tanker, the open bed or the front of the cab.
- At a bridge fork in the city (road 0, about 2380 m) the concrete wall stays, because the land drops there.
- Picture memory on the lowest level was fixed on 1 January 2027: at most 89.4 MB in the desert and 79.4 MB in the city in the 3 minute drive (limit 90). The desert is close to the limit. Still stored uncompressed: the cloud strip (5 MB), the desert's far ring (3.5 MB) and the pictures of people, scooter, rickshaw, bus and tipper (about 12 MB); compressing them could show, so ask him first.
- The click of the indicator has no sound.
- **Main road of the desert, lowest level, cabin view with the driving screen:** up to 134,000 triangles in the 3 minute drive without traffic, 91,000 in the middle (limit 90,000). It was 141,000 before P07.18. With the new traffic up to about 139,000; the city reaches 154,000 (149,000 with the old traffic). Not looked into yet.
- The land beside the desert's main road is still emptier than beside its side roads; `RealModels.FILL` is only used by `side_road.gd`.
- **More traffic was never on a phone.** Automatic graphics still takes vehicles away when the game is slow. A slow vehicle ahead holds the truck up more often than before.
- **Pictures, small rests of the check of 1 January 2027:** thin door lines run through the paintings of the box trucks; the painted board over the windscreen is a narrow strip of the side painting and looks blurred; Cargo 4x2 has smeared colours of its own on the cab; goods crates stick through the yard wall at some markets; the carpet stall has no board.
- The pump lamps are only on realistic pumps, so for now only in the desert.

## Highway truck, open points (31 December 2026)

- In a service centre the trailer waits outside and is there again when the truck has driven off; there is no coupling by hand.
- Small vehicles that stand beside the trailer while it cuts a corner are pushed aside.
- Dirt shows only on realistic models, so for now only on this truck. Scratches (P06.10) and painted names (P06.8) are not made.
- The same closed cabin is used in every truck.

## Desert, open points (31 December 2026)

Small polish step P07.18, after the cabin (seen in the six pictures sent to the owner):

1. Done beside the side roads on 1 January 2027 (bushes, stones, dunes). Still open: the sand stripes repeat, no more huts or standing people.
2. Done on 1 January 2027: the petrol pump is lit from dusk to dawn.
3. The lamps of the bridge are far too big beside the truck, and there is no river or dry bed under it.

Also open:

- Still plain there: solar panels, the farm's red barn, the clinic's cross, the round huts. The palms' leaves look thin from near by.
- Still the simple models in traffic: auto-rickshaw, scooter, tipper, tractor with trailer. The quarry tipper's model could replace the traffic tipper.
- Never run on a phone: speed, heat and loading time of the new desert are unknown until the owner's test.

## Cabin, open points (31 December 2026)

- The windscreen has dirt but no reflection; the side windows have no glass; rain on the glass and wipers come with P08.9.
- The indicators have no click sound: only recordings the owner approved go in.
- All eight trucks share this one cabin; the off-road truck gets its own with P17.4.
- Three live pictures cost speed: one is drawn at a time, smaller on lower levels. Not measured on a phone.

## Not known from a phone yet (the owner has v0.7.0)

- Speed, heat, memory, battery, touch, sound, controller. Every number in this repository comes from a computer.
- **Tilt driving** was tried on a pretend phone only. Whether a given phone hands over the gravity sensor and the gyroscope, and how it feels, is unknown. The settings and the Centre button are there to correct it.
- **Own songs:** the phone's file window, and whether its music app keeps playing beside the game.
- **The app:** v0.7.0 was built on 31 December 2026 (45 MB, arm64 only, Android 7 or newer, no permissions, signature checked). The packed game was run on a computer, not on a phone. A real public package was still never built: that test money and pretend adverts go out of it was checked with a stand-in for Godot.
- v0.7.0 has its own app id (`trial07`), so it installs beside v0.6.1 and starts with new progress.
- Hindi was not read by a native reader.

## Faults and gaps we know

- **Tunnels (v0.8-region-tunnels):** never tried on a phone. A very slow phone may show a shut steel gate at the far end for a moment. The tunnel is a plain shape made by code.
- On a long link road a slow tractor can hold the truck at about 22 km/h for kilometres if the player does not overtake. In one 18.8 km robot trip, a loaded Summit Hauler that never overtook and never filled up ran dry. Pumps lie at most 17 km apart on the ways we checked, mostly under 11 km.
- Service centres: no wash (no truck gets dirty yet), no gloss, metallic or matte paint and no chrome mirrors yet; guard bars, side rails and mud flaps are plain shapes. docs/SERVICE_CENTRES.md lists what each needs.
- Service centres stand at fixed metres of the roads. When a road moves, `tools/maps/find_service_spots.gd` has to run again.
- After a hard push two traffic vehicles can stand inside each other until they drive on. Recover clears them away.
- The three open trucks (Trail Pickup, Cargo 4x2, Summit Hauler) and the cabin are still simple shapes made by code. The owner agreed that they wait for realism.
- A few goods, houses, trees and rocks are plain shapes made by code, for the same reason.
- The city has crossings and signals but no flyovers.
- Realistic light (v0.8, computer only): the inside of the cabin is nearly black at night until its lamp comes (P05.10); how much the colour step over the whole picture costs on a phone is not measured; land, trucks and trees still have plain surfaces.
- Overweight and give-way stops at bridges are a brake and a message, not a drawn gate.
- No animals cross the road in a copy of the public repository: their files are kept out (HANDOFF.md, part 6).
- Each app build is signed with a temporary key, so a new test app starts without the old progress.
- Hills away from the road are rough: the land between roads is drawn in 20 m steps.

---

# Older notes, still true

## Cargo limits
- Holding, loosening, soaking and liquid values are game estimates, not measured on a truck. The load moves as one block; bed rails do not add holding force.
- A crash damages cargo but does not slide it. Liquid does not push the truck forward or back, it only moves weight.
- Phone feel, button timing and Hindi wording are untested.

## v0.6 limits

- v0.7 off-road: not tried on a phone. The stops for overweight trucks and for giving way at one-lane bridges are a brake and a message, not a drawn gate. Tree crowns do not block the camera. A fallen tree is no longer solid. On-screen gas is on or off, so in soft ground the driver taps it.
- All vehicle values are game estimates, not a real truck. Rear pairs and tandems count as one wheel; no anti-roll bar.
- Phone frame rate, memory, touch feel, tilt, controller and sound are untested. Hindi needs a native reader. 3D road signs stay English.
- Potholes at the posted 18 km/h can shake the suspension as much as slightly faster crossings, because of its natural rhythm; damage still falls with speed.
- Turning the phone is tested with stand-in sensor and cutout values only; a real phone must confirm the flip, the tilt direction after it and the camera hole side. The game does not turn upright. Android's own Auto-rotate must be on: the packed app asks for userLandscape, which obeys the phone's rotation lock.
- How fast each graphics level runs on a phone is not measured.
- Each build is signed with a temporary key and has its own app ID, so v0.6 installs beside v0.5 and starts with new progress.

## The way the truck is simulated

- The truck moves along road coordinates with measured forces. It is not a free rigid body, there is no articulated trailer, and no value is calibrated against a real truck (docs/A11_SOLVER_COMPARISON.md says why this was kept).
- The camera keeps clear of the ground with five rays; a tiny edge can still clip.
- Weather is drawn cheaply: no reflections, wipers, drops on the glass or lying water and snow. These belong to realism.

## Livelier roads, 1 January 2027

- Desert, lowest level, busiest traffic: 90.7 MB of pictures (limit 90). It has no parked vehicles, hoist or workbench for that reason. Compressing the vehicle pictures would solve it; ask the owner first.
- Main roads on the lowest level are still over 90,000 triangles with full traffic: desert 101,000, city 97,000 in the middle of a drive, villages 88,000. Not tried on a phone.

## Rain, 1 January 2027

- No splash when a wheel goes through a puddle yet, and other vehicles throw up no spray (rest of P08.10).
- On the lowest level the windscreen has no drops and no wipers, to save a see-through surface over the whole picture.
- The wipers make no sound: a real recording is needed.

## Villages, 1 January 2027

- Lowest level, full traffic: 93,000 to 97,000 triangles in the middle of a drive (limit 90,000), 89.9 MB of pictures. Medium: 146,000 triangles, 129 MB. Not tried on a phone.
- School, temples, bus shelter and the distant white blocks keep their plain models: no realistic free one is in the repository yet.

## Six realistic regions, 1 January 2027

- Lowest level, full traffic: 96,000 to 101,000 triangles in the middle of a drive (limit 90,000), pictures 80 to 90 MB (limit 90). Not tried on a phone.
- From the village check, still open: no gates in the walls at settlements, no lit windows at night, brick kilns are plain boxes, white speckle on the wet road.
- Still plain beside real ground: fishing boats, cliffs and mesas of the canyon, school, some stops.
- The app grows by about 30 MB of pictures; not measured, no test app was built.

## All ten regions, 1 January 2027, 20:30

- Triangles on the lowest level, cabin view, full traffic (`tools/measure_drive_parts.gd`, middle / most of a drive): city 72,000 / 102,000 and Himalaya 67,000 / 97,000 with the mirrors at rest; with one mirror live 92,000 / 131,000 and 80,000 / 109,000. The limit is 90,000, so the busiest places and live mirrors are still above it. The other eight regions are not measured since the speed step.
- Picture memory is inside the limit everywhere it was measured: 73 to 80 MB (Himalaya, desert, city, villages, canyon, industry).
- From the look check, still open: containers, gantries and wagons are plain blocks; the coast's horizon is not level in one picture; city towers of the sky picture appear only at night; windows of village houses stay dark.
- Lay-bys end at a low wall, so the player can stop at a market but not drive in.
- The Left button on the screen covers part of the rear screen in the dashboard while reversing.
- Traffic lamps follow the time of day and dark weather, not the inside of a tunnel. The long sleeper coach and low-floor bus turn as one stiff body.
- Quarry Tipper: a small hole in the side wall of the bed shows in one place; the workers still walk with crates while the bed tips; no sound of its own for the tipping (needs a real recording). The Off-road 6x6 has the same cabin as the others.
- Service centre: no hose sound for the wash (needs a real recording); the mechanics have no kneeling or spanner movement; the paint finish does not show on the trailer. The close looks of the hall appear 170 m before it.
