# Streamed procedural world and route graph

`MountainWorld` retains its original class name for save and code compatibility, but now hosts the ten low-poly regional corridors in `RegionCatalog.REGIONS`. Region IDs are stable (0–9) and catalog length is the driveable main-route distance in metres. Each region uses a deterministic cached route with a 5 m 3D sample interval and 250 m streamed chunks. Only the current chunk, two behind and three ahead are loaded at once; no entire landscape is loaded. The world uses no external packages or licensed asset downloads.

## Regions

| ID | Region | Main route | Visual and surface distinctions |
| --- | --- | ---: | --- |
| 0 | Himalayan Mountains | 10 km | Original switchbacks, cliffs, two restricted bridges, tunnel and mountain silhouettes |
| 1 | Desert | 8 km | Sand-colored terrain, rolling dunes, sandstone rocks, sandy road sections |
| 2 | Metropolitan City | 5 km | Wide paved lanes, geometric midrise buildings, urban lane mouths and crosswalks |
| 3 | Dense Forest | 7 km | Denser conifer batches, muddy road color/friction variations, timber-colored bridge |
| 4 | Snow-covered Mountains | 8 km | Pale terrain and snow peaks, slippery ice/snow sections, tunnel |
| 5 | Rural Villages | 6 km | Field color strips, roadside houses, narrow rural dirt lanes |
| 6 | Coastal Region | 8 km | Roadside cliffs, blue sea strip, green hills and ocean-side scenery |
| 7 | Rocky Canyon | 7 km | Red-brown rock formations, deep gorge crossing, winding road, tunnel |
| 8 | Industrial Region | 5 km | Freight lanes, warehouse blocks, muted industrial materials and road markings |
| 9 | Tropical Hills | 9 km | Dense green canopy, wet road patches, strong grades and tunnel |
| | **Total** | **73 km** | Main corridors, plus 11 optional detours |

The non-Himalayan corridors are generated from deterministic heading controls with smoothed transitions and region-specific grade, turn-radius and width targets. The first and last road sections broaden into loading/delivery depot areas. Grade, direction and surface properties derive from the same route lookup used to draw the roads; the truck controller owns motion and ground contact rather than a costly full terrain collider. Decorative urban lane mouths, field strips and distant terrain are visual context only, not additional driveable routes. Advanced realistic weather, buildings and physically simulated water are intentionally not included.

## Public API

- `region_id`: current stable catalog ID; defaults to 0 (Himalayan Mountains).
- `total_length`: current main-route length in metres. `TOTAL_LENGTH` and `CHUNK_COUNT` constants still identify the legacy mountain default.
- `configure_region(id: int)`: clamps ID to the valid catalog range, removes old chunks, rebuilds the deterministic route and associated visual resources. Call `update_stream(s)` to load the playing area.
- `get_region_info()`: returns a copied current catalog dictionary.
- `pose(s: float, branch_id: int = 0)`: clamps distance along the main-route progress coordinate; returns `position` (road center/top), `forward` (normalized 3D tangent), `right` (horizontal right normal), `slope` (signed road grade), `width` (full road width), `surface`, `friction`, and `progress_scale` (actual distance metres per metre of main-route progress). Existing callers using `pose(s)` retain main-route behavior.
- `update_stream(s)`: loads both the primary road and any alternate road belonging to the same nearby progress chunks; no branch argument required.
- `active_chunk_count()`, `set_quality(index)`, `set_vegetation_density(index)`: inspect or adjust bounded streaming and decorative vegetation visibility.
- `bridges()`: copied array of all restricted bridge descriptors for the current region.
- `bridge_info(s)` / `branch_info(s)`: copied bridge descriptor when `branch_start - 100 <= s <= branch_end`, otherwise empty. Metadata includes `id`, `start`, `end`, `speed_kmh`, `max_mass_kg`, `single_lane`, `width`, `branch_id`, `branch_start`, `branch_end`, `detour_side`, `branch_speed_kmh`, `branch_length`, and `branch_offset`. Bridge limits and traffic decisions are consumed by the truck and traffic controllers.

## Restricted crossings and bypasses

Every region contains at least one restricted bridge spanning a low-poly river/channel or gorge. The original Himalayan crossings are preserved at 3,320–3,420 m and 7,710–7,810 m. Himalayan limits are 8,000 kg and 12,000 kg with 22 and 30 km/h advisory speeds, respectively. Other regions have an 80 or 100 m crossing near 43% of route progress and their own bridge width, limits and traffic metadata. Single-lane bridges narrow gradually; truck positioning remains constrained by road width.

Each crossing has a **second, physically distinct rendered road** beginning 220 m before the bridge, diverging smoothly around the crossing before merging 220 m after it. The bypass is intentionally longer than the corresponding main-road section. Junctions widen to 14 m and have signs indicating detour direction, bridge speed and mass; bypass terrain/embankments are built separately. `branch_id = 0` means main road, and a positive matching bridge ID chooses its associated bypass. Both centerlines meet exactly at the branch start/end. The controller can choose a bypass before the fork and progress on a separate centerline; `progress_scale` allows physical speed/distance to reflect its longer geometry. The branch is intended to be selected before `branch_start + 12` metres rather than switching between separated roads. The controller resets branch ID at the merge.

The river is a lightweight visual water mesh, not a hydrodynamic simulation. Bridge foundations, graded bypass embankments and simplified road-relative movement support the prototype concept. (v0.7: strips, solid edges and limits come from scripts/roadside.gd, see OFF_ROAD.md.) There are no real 3D terrain collision bodies; this architecture keeps gameplay and meshes aligned while minimizing CPU cost. Avoid claiming real-world structural engineering or free-roaming off-road physics.

## Roofs, road and terrain rendering

Road, shoulders, markings, tunnel, water colors, alternate road and terrain strips are grouped into one vertex-colored geometry mesh per loaded chunk. Shared primitive meshes and MultiMesh batches render trees, trunks, rocks, structures and peaks. Scenery shadows are disabled, and vegetation density is independently adjustable. Shape and palette changes distinguish regions without importing assets. Far peaks are checked against both the main and alternate paths before placement. The world still creates a newly required chunk synchronously; actual Android profiling is needed to judge streaming hitches, RAM and sustained FPS. No mobile performance target is asserted by this module's logic test.

## Geometry verification (Godot 4.8 headless)

`godot --headless --path . --script res://tests/test_world_geometry.gd` samples every main and alternate path, checks grade/curvature/width, branch separation and merge, and builds chunks at start, bridges and finish for each region. Region switching is included.

- 10 main corridors: sampled 73,000 m total (error below 0.5 m per region), max grade 9.5%, max main curvature approximately 0.023 rad/m (Himalaya).
- 11 bypasses: sampled lengths approximately 541–606 m versus 520–540 m corresponding main sections; 68–76 m centerline separation at crossing midpoint; exact start/end convergence; sampled progress-scale range 1.00–1.37; max bypass grade 7.9%; max bypass curvature approximately 0.008 rad/m.
- All ten streamed worlds generated successfully at start, crossing(s), and finish, with a maximum of six loaded chunks.
- Final regression reported `PROBLEMS []`.

Integrated loaded-truck route completion, branch selection, traffic yielding, saves and actual Android frame rate belong to full-game or physical-device tests rather than this geometry-only test.
