# Future work: digging, building and knocking down

**Saved for later. Nothing here is being built now.** The owner's words, 31 December 2026: "keep spaces for the future development... as I'm thinking of adding JCB and other vehicles for constructions and other related works... and the environment of the game should be editable like jcb dig can remove the sands and the hard surface or the surface as it is... destroy mission house and buildings and other things, etc... we will be having lots of missions like these in the future... you can save thus in remaining work files on github...nothing to work on for now..."

## What he wants

- A digger (JCB type) and other construction vehicles.
- Ground that can be changed: dig away sand, hard ground, or the surface as it is.
- Missions that knock down houses, buildings and other things.
- Many missions of this kind.

Use our own names and shapes: JCB is a company's name and its machines are its designs.

## What the game has today (checked in the code, 31 December 2026)

| Part | Today | What digging or knocking down needs |
|---|---|---|
| Land between roads | `region_land.gd` holds one height every 20 m; `land_view.gd` draws it in tiles of 200 m, built one at a time. | Much finer height, about 0.25 to 0.5 m, but only inside marked work sites of about 40 x 40 m. Small pieces of about 8 m that are rebuilt one at a time. |
| Road and strips | `mountain_world.gd` builds road in pieces of 250 m; `roadside.gd` holds edges and strips as rules. | Work sites lie beside the road, never on it, so that traffic, saves and jobs keep working. |
| Wheels on the ground | `truck.gd` asks the road and strip rules for height, slope and grip (`_ride_ground`). There is no free driving on the land. | Inside a site the wheels ask the site's own heights. That is a second way of driving, used only there. |
| Digging in | Spinning wheels sink into soft strips (`_dig`). The ground itself does not change. | Height really goes down, the bucket fills, the heap goes up, loose slopes slide. |
| Surfaces | `Roadside.GROUND` and `road_surface.gd` hold grip and softness as data. | One more value per surface: how hard it is to dig, and what lies under it (sand, soil, rock). |
| Buildings | `places.gd` and `scenery.gd` build them from parts, `scene_kit.gd` draws equal parts of a whole road piece together. A place has an id in `RoadMap.places`, a drawn wall has none. | Buildings for these missions stand alone, made of parts that can break off, with a simple version for far away and a heap of rubble for afterwards. |
| Places | Kind `site` (building site) exists and takes bricks, cement, sand, steel, wood and stone. | The natural spot for a marked work site. |
| Vehicles | `fleet.gd` and `truck_model.gd`: body and wheels, no arm. | Named moving parts (boom, arm, bucket, turntable), each with limits and speed. Tracks as well as wheels. |
| Controls | Wheel, pedals, tilt, controller. | A second set for the arm: two sticks, or simple buttons "dig" and "empty". |
| Missions and saves | A save holds the job, truck, goods and place. | Changed ground and broken parts saved with the mission: only the differences, packed small, thrown away after the pay. |

## Limits for a phone with 4 GB (estimates, to be measured first)

- One open work site at a time. 40 x 40 m at 0.5 m is 6,400 heights, about 25 KB, and as small as that in the save.
- Rebuild at most one small piece per frame.
- At most about 40 loose pieces moving at once; the rest lies still and is drawn together.
- Loose earth is a height and a few flying bits, not thousands of grains.

## An order that would make sense

1. Test scene: one site, one bucket, height goes down and up. Measure on a phone.
2. Wheels and tracks drive on the changed ground.
3. A digger with arm and simple controls.
4. First mission: load a truck with sand at a site, drive it away with the trucks that exist.
5. One house made of parts; knock it down; load the rubble.
6. More vehicles (loader, roller, crane) and kinds of missions.

## Room kept for it now

The realism plan ([realism/PLAN.md](realism/PLAN.md)) keeps five things open at no cost: marked work sites in the map data (step P07.1), surface kinds as data (P07.2), buildings that keep their id (P07.3), ground in small pieces that can be rebuilt alone (P07.6), and a slot for moving parts on vehicles (P06.11).

## Models kept for it

Branch `v0.8-model-textures` holds five free models from Grab3D (CC0) in `docs/future_models`, outside the app: bulldozer, concrete mixer truck, air compressor, concrete pipe, oil pump. The owner on 31 December 2026: keep them with the remaining work, don't work on them now. Surfaces and use come later.

# Later: regions downloaded inside the game

The owner, 31 December 2026: "after we complete the game we will add option to download large number of models and building and 7 regions to download after downloading the APK like that of BGMI qnd other games directly from github into the game". For after the game is complete. Nothing of it is built now.

- The app holds the game and a few regions. The other seven, with their models and buildings, are fetched inside the game from GitHub, one resource pack for each region (Godot: `ProjectSettings.load_resource_pack` from the game's own storage). Then everything plays offline.
- The page shows size and progress, goes on after a break, checks every file against its checksum, checks free space first, and can delete a region and fetch it again.
- Packs hold models, maps, pictures and sounds, never scripts: the Play Store does not allow code from outside. A file of a GitHub release must stay under 2 GiB. Publishing the packs needs the owner's own yes.
- **Room kept for it from today:** files only one region uses go into that region's own folder (`assets/realism/regions/<number>/`) as regions are finished, shared ones stay apart; tables such as `RealModels.REGIONS` name files as text and load them only when the region opens, never with `preload`; a region without its files keeps its plain look instead of an error.
