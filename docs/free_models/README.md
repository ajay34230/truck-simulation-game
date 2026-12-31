# Free models with realistic surfaces

State 31 December 2026. Not in the game yet, and not part of the app (`.gdignore`).

| Done | |
|---|---|
| 455 free models collected from Grab3D, all CC0 1.0 | list with page, licence and triangles: `INDEX.md` |
| 290 models approved by the owner (houses, shops, fuel places, farm, industry, road, goods, plants) | light phone copies in `models/`, one for near and one `_far` for far |
| Shared material: one shader, 27 CC0 photo surfaces | `surface_kit/`, read its README first |
| Toy-looking round bushes and trees taken off houses and yards | places for real plants are in each `NAME.json` under `plants` |

**Next**
1. The owner looks at trucks, traffic, truck parts, people and animals (165 models, light copies ready, kept in the project folder until he approves).
2. The realism work puts approved models into the game: import `models/`, set up the material as in `surface_kit/README.md`, switch near and far by distance, plant real bushes and trees at the listed places, then measure on a phone with 4 GB.

**Desert first.** These are extra light (under 6,000 triangles near and about 800 far, except general-store with 8,361 near): mudbrick-house, mudbrick-courtyard-wall, desert-nomad-tent, gas-station, gas-station-canopy, warehouse, wind-turbine, power-line-tower, market-stall, farm-stand, general-store, date-palm-tree, highway-guardrail. All use the same material and the same two picture stacks in `surface_kit/` (`surfaces_albedo_512.png`, `surfaces_normal_rough_512.png`), plus their own `NAME_shade.png`.

**Use with care:** nothing was measured on a phone yet. chain-link-fence, barbed-wire-fence, stop-sign and brick-wall are still heavy. The 1024 picture stacks for strong phones are not here because of their size; `surface_kit/make/mklib.py` builds them from the CC0 photos named in the README.
