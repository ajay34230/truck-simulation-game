# Service centres and visible upgrades

Owner's request, 2026-12-31: "add some service centers too fr pain, and epairs and all.. like changing tires, upgrading engine and all... Like that of GTA Vicecity go into garage get closes and when vehicle gets out everything user asked get repaired... and the upgrades should be visible on the vehicle in a realistic and very very beautiful way". Branch `v0.8-service-centres`, from `v0.7-before-realism`.

## For the player

1. Every region has two to five centres beside its roads, 34 in all. They are on the big map (Service centres) and in Pause, **Find service centre** draws the way on the small map.
2. Drive in slowly. In the hall the truck stops by itself, the door comes down and the list opens: Repair, Upgrade, Paint, Style, each with its price. **Repair everything** is one button. What is ticked is shown on the truck at once, before paying.
3. **Start work** takes the coins once. Two mechanics work, **Skip** ends the scene. The far door opens and the player drives out.
4. The trip clock, the load and the fuel stay as they are. The menu garage still does the same work for the same prices.
5. A truck that cannot drive on can be towed to the nearest centre from the roadside help page. The tow costs coins and four minutes. A truck with bald tyres still crawls there: on soft ground grip never falls below 45 %.
6. In free driving repairs are free and stay on that trip, as before. Upgrades and looks are bought for real.

## The scripts

| Script | Does |
|---|---|
| `scripts/maps/service_spots.gd` | Where the centres stand: road, metre, side. Made by `tools/maps/find_service_spots.gd`, which looks for straight, level, free ground. **Run it again when roads or places move.** |
| `scripts/service_hall.gd` | Size of the building, its walls and doors for the physics, and what stands in it |
| `scripts/service_centre.gd` | The visit, step by step: `in`, `closing`, `choose`, `work`, `opening`, `out`. Doors, mechanics, camera, way there, tow |
| `scripts/service_look.gd` | The look from near: concrete floor and yard, hall in the colours of the region, lamps, tools, water, sparks, paint mist, the wheel that comes off. Exists only within 170 m of a centre |
| `scripts/service_orders.gd` | What an order holds, its price, and doing it once |
| `scripts/service_page.gd` | The list and the strip shown during the work |
| `scripts/truck_parts.gd` | Shows upgrades and style items on every truck |

`main.gd` only asks `service` what to do in each step. Pictures: `tools/shoot_service.gd` (a whole visit), `tools/shoot_parts.gd` (parts on trucks). Test: `bash tools/test_focus.sh service_centres`; with every truck in every region: `godot --headless --path . --script res://tests/test_service_centres.gd -- all`.

**Paid once.** `ServiceOrders.run` writes coins, repairs, upgrades and a stamp (trip, number of the order) in one save. A trip saved earlier than its last order sees the stamp when it is opened and takes the finished work over, without paying again.

**For sounds.** `service.stage` says where the visit is. During the work `service.current_kind()` gives `weld`, `wheel`, `tool` or `paint`, and `current_job()` the name of the work. Only the old crate sound is used now, once, when the parts change.

## What shows on the truck

| Bought | Level 1 | From level 3 |
|---|---|---|
| Engine | chrome exhaust, right | second exhaust, left |
| Brakes | discs with red calipers | same |
| Tyres | road tyres with tread | mud tyres |
| Suspension | blue springs in front | also behind |
| Fuel capacity | chrome tank, left | second tank, right |
| Durability | steel bumper | guard bars |
| Cargo capacity | side rails | second rails |

Style: four kinds of wheels, two or four roof lamps, chrome or dark sun visor, black or red mud flaps, air horns with the horns that existed, stripe, nine paints. Levels 2, 4 and 5 change the driving, not the look.

## Attachment points

`TruckParts.points()` measures each truck: `roof`, `front_top`, `cab_half`, `cab_back`, `nose`, `bumper`, `chassis`, `tank`, `stack_x`. Metres in the truck's own drawing, front is -z, ground is 0. Wheels hang on the pivots of the truck. For a new model, look at it with `tools/shoot_parts.gd`, and write any point that is measured wrong into `TruckParts.POINTS` under the truck's number. Nothing else has to change.

## What realism still has to do

| Part | Now | Needed |
|---|---|---|
| Paint | DONE 2 January 2027: "finish" in `Fleet.EXTRAS` (gloss, matte 400, metallic 800 coins), `TruckModel.finish()` | only trucks with a real body show it |
| Chrome, steel, rubber | plain values in `TruckParts.PAINT` | real reflections from the sky picture, one place to change |
| Guard bars, side rails | plain tubes | a free model, or one from the owner |
| Mud flaps | plain sheets | a free model with a rubber picture |
| Mirrors | belong to the cab, no style item | chrome mirrors as separate free models |
| Wash | DONE 2 January 2027: first line of the Repair page while the truck is dirty, 15, 25 or 40 coins, free in free driving | sound of a hose |
| Hall | DONE 2 January 2027: shader in `service_look.gd`, real concrete, generator, barrels, cans, tyres, crate | free tool cart, tool chest, air compressor, overhead crane at Poly Haven (CC0; cannot be reached from the work computer) |
| Mechanics | two people of the game who walk and push | kneeling, spanner and spray gun movements |
| Work | DONE 2 January 2027: wheel off and on, water, foam, sparks, mist; each kind of work is seen about three seconds (`_weights()`), 15 s at most | - |

Files: the hall and its things 1.2 MB, truck parts 0.4 MB. A part has 200 to 1,150 triangles.
