# Off the road: strips, solid edges and hits (v0.7)

Owner's words, 2026-12-31: trucks may leave the road where no barrier stands, "not so inside", limited by
mountains, cities and so on; then "do not give much area to freely move and in jungle put road side edges in
most of the area same in other regions too". So: small strips, solid edges nearly everywhere.

## Why the road solver was widened and not replaced
A11 said to look at a rigid body again for free off-road driving. The free area is now a 6 to 8.5 m strip beside
the road, so the road coordinates stay exact enough: a free-rolling truck on a strip in a bend keeps a straight
line and its true speed within 3.5 % (tests/test_off_road.gd). Nothing had to be converted: saves, traffic, bridge
stops, map, cargo and hazards keep their road distance. Collision roads, background building and larger saves were
not needed. Look again only if the game ever gets large open land.

## One source for drawing and driving: scripts/roadside.gd
- `build()` reads only the route's own arrays (positions, forwards, widths, curves, bridges, bays, tunnel,
  checkpoints) and the region id for the style. **A new route gets edges, strips, limits, forks and end walls by
  itself** when mountain_world.gd fills those arrays. Two routes in one region get the same random seed; give the
  seed in `_place_strips()` a route number if they should differ. The depot yards sit at s 15 to 60 and 75 to 30 m
  before the end, on the right; a warehouse elsewhere needs its own `_try_strip(side, first, last, YARD_DEPTH, true)`.
- Limit of this design: one main road with a bypass that leaves and rejoins it. Side roads and junctions of a bigger
  map need their own opening in the edge (as `is_joined()` does for a bypass) and a rule for which road the truck is on
  (as `change_road()` does). Keep `roadside.gd` the only source of edges, or drawn and solid will drift apart.
- `STYLE` holds per region: edge look, ground, limit look, limit height, strip width, share with a strip, water, things.
- `solids(i)` gives the flat walls and posts of one 5 m interval; `ground(s, lat)` gives height, kind and water depth;
  `limits(s)` gives both outer limits.
- A strip is refused at bridges, bypasses, tunnels, turning bays, checkpoints, sharp bends, and near other roads.

| Region | Edge | Strip ground | Limit | Road with a strip on one side |
|---|---|---|---|---:|
| Himalayan Mountains | steel rail | grass | rock face or ridge | 24 % |
| Desert | steel rail | soft sand | sandstone | 30 % |
| City | concrete | paving | wall and buildings | 25 % |
| Dense Forest | logs | forest floor, streams | earth bank | 21 % |
| Snow | steel rail | deep snow | rock | 23 % |
| Rural Villages | stone wall | field, streams | stone wall | 31 % |
| Coast | steel rail | beach, sea water | rocks | 27 % |
| Rocky Canyon | steel rail | rocky ground | red rock wall | 25 % |
| Industrial | concrete | paving | wall and warehouses | 28 % |
| Tropical Hills | stone wall | wet grass, streams | green bank | 21 % |

85 to 90 % of all road edges are closed.

## Physics (scripts/truck.gd, scripts/solid_contact.gd)
- Hits: the truck is a box; walls and posts push back with an impulse along their own surface, with friction 0.36 and
  5 % bounce. The impulse also turns the truck. Damage grows with the energy that reaches the truck. One crash counts
  once, at its worst moment. A side hit can tip the truck.
- Breakable things: tree 60 kJ x size^3, crate 2.5 kJ, rock never. They fall in the push direction and stay down until the next drive.
- Each wheel has its own ground: grip, rolling drag and roughness are the mean of the four wheels.
- Nose and side slope follow the four wheel heights. A side slope pulls the truck down when grip runs out. Taken too
  fast, the truck leaves the ground, falls with 9.81 m/s2 and lands on its springs.
- Soft ground: wheel spin digs in (`sink`), more when loaded and in rain. Off the gas or back frees it; Recover always works.
- Water up to 0.5 m: drag 0.5 x 1000 x width x depth x v2, wet brakes for 12 s.
- At a fork the truck takes the road it is driven onto. The TAKE BYPASS button still works.
- All values are game estimates, not measurements of real trucks.

## Tests
tests/test_roadside.gd (drawn = solid, measured with rays on the drawn meshes), tests/test_off_road.gd (hits, ground,
water, forks, ends), tests/test_off_road_trip.gd (save, load, recover, cars at the edge). Pictures: tools/shoot_off_road.gd.

## Cost on the build computer, old to new
Road piece build median 26 to 28 ms, longest 49 to 43 ms. Truck step median 0.18 to 0.23 ms. Triangles per road piece
3,190 to 4,370. No phone was measured.

## City footpaths (31 December 2026)

In the city region, and on city roads of other regions (`Roadside.WALK_ROADS`), the road has no barriers. Both sides have a footpath 2.6 m wide and 15 cm high with a yellow and black kerb. A truck can climb it; the compound wall behind it is the solid limit. At junctions the kerb is let down and the path goes round the corner (`side_road.gd` `_walk_corner`). A barrier stays on bridges and where the land drops more than 2.2 m (`STEEP`). Checks: `tests/test_footpaths.gd`, `test_roadside.gd`.
