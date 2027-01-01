# Bridges 196 to 200

Approved by Ajay on 31 December 2026, 18:45 ("All 5 bridges"). All CC0. Not in the game yet. Made by `tools/bridges.py`; test scenes `br_river`, `br_steel`, `br_cable`, `br_ontop`, `br_timber`, `br_rope` in `tools/look.gd`.
Metres, length along Z, **road top at y = 0**, middle at 0 (footbridge: lowest point at y = 0).

| No. | File | Use | Free road width | Triangles |
|---|---|---|---|---|
| 196 | river_bridge_20m.glb | Rivers and flyovers, any length: put a piece every 20 m. One pier under the middle, 9 m down. | 8.8 m, two lanes | 922 |
| 197 | steel_bridge_24m.glb | Highways: a piece every 24 m, a pier (from 196) under each joint. Over 5 m clear height. | 7.2 m, two lanes | 7,014 |
| 198 | cable_bridge_180m.glb | One big landmark, 180 m. Towers go 28 m down. | 7.8 m, two lanes | 6,994 |
| 199 | timber_bridge_7m.glb | Jungle and villages: a piece every 7 m. | 3.0 m between the posts, one lane | 8,198 |
| 200 | rope_footbridge_17m.glb | Scenery in the hills, for walkers. One end is about 5.6 m higher. | not for vehicles | 4,500 |

## For the game
- No collision inside: a flat box for the road, boxes for the side walls, 196 to 199.
- Checked with a script: nothing stands in the free road width up to 5 m high.
- 198 and 199 have no side walls. Put guard rail 193 along the road edge of 198, so trucks cannot fall.
- 199 has about 8,000 triangles a piece: use few pieces, or far copies made at import.
- 198: photo concrete now, not plastic-looking; towers moved apart so that two trucks pass.
- Tried in Godot 4.8 on a computer, not on a phone.
