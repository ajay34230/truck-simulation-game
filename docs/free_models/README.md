# Free models with realistic surfaces

State 31 December 2026. Not in the game yet, and not part of the app (`.gdignore`).

| Done | |
|---|---|
| 455 free models collected from Grab3D, all CC0 1.0 | list with page, licence and triangles: `INDEX.md` |
| All 455 approved by the owner | light phone copies in `models/`, one for near and one `_far` for far |
| Shared material: one shader, 27 CC0 photo surfaces | `surface_kit/`, read its README first |
| Toy-looking round bushes and trees taken off houses and yards | places for real plants are in each `NAME.json` under `plants` |

**Next:** the realism work puts them into the game. Import `models/`, set up the material as in `surface_kit/README.md`, switch near and far by distance, plant real bushes and trees at the listed places, then measure on a phone with 4 GB.

**Where they fit best.** Trucks and cars have rounded, toy-like shapes: use them as traffic at a distance. People have cartoon-like faces: keep them small in the picture, for example beside the road. People have the movements run and walk; camel, labrador, wild boar and snow leopard move too; the other animals stand still. The 11 foreign-looking houses (3, 5, 13, 23, 28, 29, 30, 33, 35, 68, 72) suit the hill and snow regions. The shop and vehicle paint colour is in the mesh, so copies can differ.

**Gear selector.** `models/00-cabin-parts/automatic-gear-selector.glb` (5,140 triangles, https://grab3d.com/models/vehicles/automatic-gear-selector/, CC0) has the same material and is for the closed cabin.

**Desert first.** These are extra light (under 6,000 triangles near and about 800 far, except general-store with 8,361 near): mudbrick-house, mudbrick-courtyard-wall, desert-nomad-tent, gas-station, gas-station-canopy, warehouse, wind-turbine, power-line-tower, market-stall, farm-stand, general-store, date-palm-tree, highway-guardrail. All use the same material and the same two picture stacks in `surface_kit/` (`surfaces_albedo_512.png`, `surfaces_normal_rough_512.png`), plus their own `NAME_shade.png`.

**Use with care:** nothing was measured on a phone yet. chain-link-fence, barbed-wire-fence, stop-sign and brick-wall are still heavy. The 1024 picture stacks for strong phones are not here because of their size; `surface_kit/make/mklib.py` builds them from the CC0 photos named in the README.
