# Asset and dependency provenance

All project-specific meshes/materials, icon SVG, game code and engine/horn waveform samples were created for this project. Vehicles, people, animals, goods, buildings and roadside things are free models, listed below. There are no imported music or font files. The interface uses the Godot engine's built-in default font and theme system. Godot Engine itself is MIT-licensed; see the license included with your Godot installation and distribute Godot's required notices when exporting. No paid assets or third-party libraries are embedded. The project-specific code and art are delivered for the user's project; no external asset license claim is required.

Music (`music_road.wav`), wind and rain loops are original: `tools/generate_audio.py` builds them from math, with no samples or downloads. The hit, scrape, crate, pouring and horn sounds come from the same script. Menu icons are original line drawings written as SVG text in `scripts/menu_kit.gd`.

## Free models

| Folder | From | Licence |
| --- | --- | --- |
| `assets/vehicles/` | Kayque Rotondo; Kay Lousberg (cars, taxi) | CC0, see `assets/vehicles/LICENCES.md` |
| `assets/models/people`, `buildings`, `cargo`, `nature`, `roadside` | Kayque Rotondo | CC0 |
| `assets/models/herd/`, `assets/vehicles/forklift.glb`, `hindu_temple_*`, `indian_*` | Mint (mint.gg) | CC0 |
| `assets/models/workshop/` | Mint (mint.gg), pages `https://mint.gg/free-3d-models/` + metal-prefab-garage, rolling-shutter-door, stacked-tire-pile, engine-hoist-crane, wooden-workbench, red-oil-drum, industrial-gas-cylinder, blank-shop-signboard. Cut down for phones. | CC0 |
| `assets/truck_parts/` | Mint (mint.gg), same address + off-road-mud-tire (tyre_mud), low-poly-car-wheel (tyre_road, rim_star), alloy-wheel-rim (rim_spoke), brake-disc-and-caliper, coilover-shock-absorber (coil_spring), trumpet (air_horn), rugged-camping-flashlight (spot_lamp), cartoon-semi-truck (exhaust, visor), semi-truck-tractor (bumper), industrial-gas-cylinder (side_tank). Single parts, cut down, new materials. | CC0 |
| `assets/models/animals/` (not in this repository) | Quaternius | Free to use in games. Not published here as separate files, so Git ignores the folder. Copy them in with `tools/get_private_models.sh` before a build. Without them no animals cross. |

## Realistic look (branch v0.8-realism)

Every file in `assets/realism/` has its own line with maker, page and licence in [docs/realism/PHONE_COPIES.csv](realism/PHONE_COPIES.csv); `tests/test_realism_files.gd` fails when a line or a licence is missing.

| Folder | From | Licence |
| --- | --- | --- |
| `assets/realism/surfaces/` | Poly Haven (Dario Barresi, Charlotte Baglioni, Dimitrios Savva, Rob Tuytel, Amal Kumar, Rico Cilliers), ambientCG | CC0 |
| `assets/realism/skies/`, ten named after places | the owner's own skies | his own |
| `assets/realism/skies/`, the others | Poly Haven, makers in the list | CC0 |
| `assets/realism/far/`, `fx/`, `trees/` | the owner's own pictures | his own |
