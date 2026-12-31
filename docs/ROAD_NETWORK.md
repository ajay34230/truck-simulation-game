# Road network

Every region is one map: the old main road (road 0, unchanged, so old saves and jobs still
fit), ten new roads that start and end at junctions on each other, and two link roads (11 and
12) that lead through a tunnel to the next and the last region (`roads[].gate` names the region, -1 on all others;
`roads[].portal` is the metre where the tunnel begins, -1 on all others). Read this before you
touch roads, junctions, traffic on side roads, stops or saves.

## Files

| File | What it does |
| --- | --- |
| `tools/maps/map_data.py` | Names, surroundings, surface and places of the 100 roads. Edit here. |
| `tools/maps/dump_trunks.gd`, `build_maps.py`, `build_land.py` | Make `scripts/maps/map_N.gd` and `land_N.gd` offline. Deterministic. |
| `scripts/road_map.gd` (`RoadMap`) | The network as data: roads, joins, places, `way()`. No nodes; safe in menus and tests. |
| `scripts/region_land.gd`, `land_view.gd` | Heights between the roads, and their drawing. |
| `scripts/mountain_world.gd` | Road 0 and owner of the map: `road(id)`, `follow(id, s)`. |
| `scripts/side_road.gd` (`SideRoad`) | Roads 1 to 10. Extends the main road's class, so every function is the same. |
| `scripts/tunnel_shape.gd`, `tunnel_portal.gd`, `tunnel_tube.gd` | The tunnel: its one line and width, its hill and mouth, its inside. |
| `scripts/region_swap.gd` (`RegionSwap`, node `main.tunnels`) | Changes the region while the truck is inside. |
| `scripts/places.gd`, `scripts/scenery.gd` | Buildings at stops, surroundings of each road. |

## Rules

- **Where the truck is:** `truck.road_id`, `truck.distance_m` (metres on that road),
  `truck.lateral_m`, `truck.heading_error`, and `truck.branch_id` (bypass of road 0, as before).
  Driving a road backwards is heading near PI. `truck.road_world()` is the road object.
- **Changing road:** `world.change_road()` decides from the wheels only. A side road's metres
  start on the middle line of the road it joins. The truck is on the side road once its centre
  passes the other road's paved edge, and back on the other road 1.6 m inside that edge. World
  position and heading never jump (`tests/test_junctions.gd`, 644 turns).
- **Junctions** lie on flat 24 m wide pads, 16 to 20 m of the edge open on each side of the
  middle. The round corners belong to the side road (`wings()`) and are solid.
- **Edges:** `roadside.gd` stays the only source of edges and strips. `is_mouth()` marks the
  open part, `yard_spans()` the yards in front of stops.
- **Drawing:** main.gd calls `world.follow(truck.road_id, truck.distance_m)` each frame. At most
  one road chunk and one land tile are built per call.
- **Speed breakers and potholes:** ask the road, `hazard_at(s)`, not `RoadSurface.hazard()`.

## Tunnels between regions

The ten regions stand in a ring. Road 11 of region r leads to r+1, road 12 to r-1.

- **One shape for all:** 900 m, two bends, a wide bay to turn in the middle. It looks the same from both
  ends, so metre u from one mouth is metre 900-u from the other. Both regions hold the whole tunnel. The
  change moves the truck, cars, camera and tube together by the same amount, so nothing on the screen moves.
- **Out of sight:** a mouth can be seen from 166 m inside at most. Nothing changes before 210 m (`HIDDEN`).
- **Order:** old land and side roads are taken away, a few pieces a step; the next region is made on a
  second core (`WorkerThreadPool`); one step swaps them; small leftovers follow, one a step.
- **Turning round** uses the same way back. A truck that turns before the next region is there gets the old one again.
- **Slow phone:** a steel gate at the far end stays shut until the land outside stands, and the truck slows before it.
- **On the second core** make no `Label3D`, no collision faces and touch nothing in the tree. Put such work
  off with `MountainWorld._put_off()`; `take_late()` does it later on the main one.
- Old saves: the old end of roads 11 and 12 is now the tunnel mouth, so old metres still fit.

**The one place for sky and look per region:** connect to these and change nothing else.

| On `main.tunnels` | When |
| --- | --- |
| `region_left(region)` | The old land is gone. Free what only that region needs: sky picture, textures. |
| `region_changed(region, weather, hour)` | The truck now belongs to the next region, still deep inside. Load its sky here. |
| `cover` | 0 in the open, 1 deep inside. Fade sky light, rain and wind with it. |
| `outside` | False while there is no land outside. |

`main.arrived_in(to, from)` picks the weather and sets fog, light, traffic, people and saving for the new region.
Checks: `tests/test_region_tunnels.gd`. Memory and times: `tools/measure_tunnels.gd`. Pictures: `tools/shoot_tunnel.gd`.

## For traffic

A car needs `road` beside its metres. Use `world.road(road).pose(s)`, `.edge_limits(s)`,
`.total_length`, `.in_junction(s)` and `.mouths` (`{"s","side","other","tail"}`: road `other`
joins here with its start, or with its end if `tail`). To turn off, continue on road `other` at
metres 13 (or length - 13). Bridges with a weight limit exist only on road 0.
`traffic.gd` gives every vehicle its road in `roads[i]` (docs/TRAFFIC.md). Two-lane bridges are driven in
two lanes; on a one-lane bridge whoever is on it goes first.

## For stops and saves

- A stop is `{"road","s","side","kind","name","action","items"}`. `RoadMap.places` lists all.
- The truck may stand on the paving on that side or in the yard: `DeliveryDock.blocked()` gets
  the allowed lateral range from the stop.
- A save holds `road_id`; a save without it is on road 0.

## Size of the maps (tools/measure_crossing.gd, usual speeds, truck without upgrades)

| Region | Across | All roads |
| --- | --- | --- |
| Himalayan Mountains | 17.8 km, 24 min | 49 km, 75 min |
| Desert | 16.6 km, 27 min | 40 km, 70 min |
| Metropolitan City | 16.5 km, 23 min | 38 km, 52 min |
| Dense Forest | 18.9 km, 36 min | 45 km, 89 min |
| Snow-covered Mountains | 16.6 km, 34 min | 40 km, 81 min |
| Rural Villages | 17.1 km, 26 min | 36 km, 57 min |
| Coastal Region | 18.1 km, 25 min | 42 km, 59 min |
| Rocky Canyon | 18.0 km, 26 min | 44 km, 76 min |
| Industrial Region | 17.3 km, 24 min | 39 km, 53 min |
| Tropical Hills | 16.9 km, 27 min | 40 km, 67 min |

"Across" is the shortest way between the two road ends that lie furthest apart.

Building one 250 m chunk took 15 to 21 ms (median by region, slowest 30 ms) on the build computer;
split over frames the longest single frame was 5.5 to 10.5 ms. Not measured on a phone.

Low graphics, twelve views a region: Metropolitan City 48,000 triangles in the middle and 70,000 at
most, Rural Villages 49,000 and 103,000, both about 270 draw calls. Houses of more than 2,000
triangles end after 140 to 230 m (`SceneKit.flush()`).

## Limits

Heights and hills are game estimates. A region's land grid is 20 m, so nothing finer than that
exists away from the roads. Not measured on a phone yet; see PERFORMANCE_REPORT.md for times.

## Service centres (v0.8)

Kind `service`, added after all other places from `scripts/maps/service_spots.gd`, so the numbers of older places stay the same in saves. The yard beside the road is wider there (`yard_of()` in `mountain_world.gd` and `side_road.gd`), walls and shut doors are solid (`roadside.gd`). Missions never use them as stops. Run `tools/maps/find_service_spots.gd` again when roads move. More: [SERVICE_CENTRES.md](SERVICE_CENTRES.md).
