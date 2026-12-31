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

## Models that are already here

The owner sent five free models for this work on 31 December 2026 and said to keep them with the remaining work, not to work on them now. They lie in [future_models/](future_models/README.md), outside the app. Licence CC0.

| Model | For | Parts that can move | Triangles |
|---|---|---|---|
| Bulldozer | Pushing sand and rubble, clearing a knocked-down house | Blade (own part, turns at its arms). The tracks are part of the body and do not run. | 28,610 |
| Concrete mixer truck | Bringing concrete to a building site; it could join the normal trucks first | Drum, six wheels | 29,998 |
| Air compressor | Standing at a site, power for a breaker hammer | None | 15,012 |
| Concrete pipe | Goods for a flat bed, laid in a trench that was dug | None (one group of pipes) | 5,912 |
| Oil pump | A working oil field in the desert or industrial region | Beam, crank, connecting rod | 14,744 |

Still to do before any of them goes into the game:

1. **Realistic surfaces.** They look like toys now, with pastel colours painted into their pictures. The owner wants "natural and realistic textures": worn yellow paint, bare steel at the edges, dust, mud, real concrete, rubber.
2. Fewer triangles for a phone, and a simple version for far away. Grab3D also has a lighter file of the bulldozer and of the mixer truck.
3. Tracks that seem to run on the bulldozer.
4. Still missing: a digger with boom, arm and bucket. Grab3D offers an excavator (CC0, https://grab3d.com/models/vehicles/excavator/); it was not downloaded and nobody has checked whether its arm is in separate parts.
