# How a region gets its real look

Written while the desert (region 1) is made, so that the other nine follow the same way. Done parts so far; the rest is added with its step.

| Step | File | What to do for a new region |
|---|---|---|
| Surfaces | `tools/make_ground_set.py` | Add a line to SETS: up to eight surfaces from `assets/realism/surfaces`, one picture per map comes out in `assets/realism/ground`. It prints the mean colours. |
| Land and roads | `scripts/ground_look.gd` | Copy the desert's layer list with the printed means; add a line to SETS: land (most of it, between, dry patches, steep), colour of earth and rock in light, loose sand. ROADS says how each driving surface looks. Regions without a line keep their plain colours. |
| Horizon | `tools/make_far_ring.py`, `scripts/far_ring.gd` | Add the views and their tone to RINGS, run the tool, add the strip, how often it goes round and how much air lies before it. |
| Heaps and dunes | `scripts/scene_kit.gd` `mound(..., true)` | Made of the region's own ground. |
| Dust, yards, water | `scripts/wheel_dust.gd`, `GroundLook.yard`, `scripts/water_look.gd` | Nothing to do: dust takes the region's earth colour, yards use the gravel layer. |
| List | `docs/realism/PHONE_COPIES.csv` | One line per file with maker, page and licence; `tests/test_realism_files.gd` fails without it. |

Traps found:

- Stacked pictures (`sampler2DArray`) are not turned into light by the Compatibility renderer, whatever the hint says: the shader does it itself (`to_light`).
- Depth in that renderer goes from 1 near to -1 far when a shader sets POSITION.
- The meshes only mark land, by alpha 0 in the vertex colour (`GroundLook.land`); lines, barriers and yards stay painted.
- Grip never comes from a picture. Broken asphalt is drawn where `RoadSurface.sample` says "damaged_asphalt".
- Edges of the road gather sand, except within 34 m of a crossing (`_road_edges`), or a crossing shows stripes.
- Look at a place with `tools/look_check.gd`: `places=at:ROAD:METRE`, `over:ROAD:METRE`, `side:ROAD:METRE`.
