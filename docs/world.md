# Mountain world implementation (v0.1)

`MountainWorld` is the sole source of both road visuals and road coordinates used by the simplified truck controller. The 10 km route is deterministic and asset-free. It is generated as a 2,001-entry path lookup; each entry is approximately 5 m apart in 3D. Heading transitions are smoothed. The grade ranges below the target 9.5% maximum, while the asphalt width varies between 6.45 m and 9.5 m at endpoint pads. The road travels primarily north with alternating climbs, descents, sharp curving hairpins and steep hillsides.

## Public API

- `total_length`: 10,000 m
- `pose(s)`: clamps distance along route and returns `position` (road center/top), `forward` (normalized 3D tangent), `right` (horizontal right normal), `slope` (signed road grade), and `width` (full asphalt width)
- `update_stream(s)`: update the loaded road corridor at a route distance, retaining at most six 250 m chunks (current, two behind, three ahead)
- `active_chunk_count()`: inspect currently loaded chunk count for profiling
- `set_quality(index)`: adjusts visible tree/trunk/rock counts on existing and newly loaded chunks

## Route landmarks

| Distance | Landmark |
| --- | --- |
| 0–160 m | Starting cargo depot / broad road |
| 1,000–2,640 m | Alternating broad mountain hairpins |
| 3,320–3,420 m | Elevated mountain bridge |
| 4,190–5,370 m | Mountain switchbacks |
| 6,020–6,140 m | Polygonal tunnel |
| 7,710–7,810 m | Second elevated bridge |
| 8,200–9,060 m | Further switchbacks and descent |
| 9,895–10,000 m | Destination cargo depot / broad road |

Road, markings, shoulder, tunnel and local terrain are built together in a vertex-colored mesh per chunk. Trees, rocks, mountain silhouettes and guard posts share primitive meshes and use MultiMesh instancing. All scenery shadows are disabled. No terrain collider is created: route-relative vehicle simulation owns the trial-version vehicle ground contact model. Far peaks are screened against the cached path to avoid obstructing neighbouring hairpins. The corridor supports future asset replacements through its path API. Chunk creation is presently synchronous and is limited to chunk boundary changes rather than per-frame generation. Stalls, RAM and frame-rate need to be measured on actual Android devices before claiming compliance with mobile targets.

## Headless smoke test (Godot 4.8)

- Actual sampled 3D route length: 10,000.0002 m
- Minimum asphalt width: 6.45 m
- Maximum absolute grade: 9.5%
- Maximum sampled segment length: 5.00024 m
- Active chunks tested at start, two bridges, tunnel and finish: 3–6, never more than 6
- Route endpoints: `(0, 145, 0)` to approximately `(842.98, 371.31, -7080.93)`
- Runtime world-building smoke test completed without GDScript errors.

This is not a real-device benchmark, nor proof that every route segment is completable by a loaded truck; the separate integrated driving tests in BENCHMARK.md provide headless logic validation.
