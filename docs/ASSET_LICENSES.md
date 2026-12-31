# Asset and dependency provenance

All project-specific meshes/materials, icon SVG, game code and engine/horn waveform samples were created for this project. Vehicles, people, animals, goods, buildings and roadside things are free models, listed below. There are no imported music or font files. The interface uses the Godot engine's built-in default font and theme system. Godot Engine itself is MIT-licensed; see the license included with your Godot installation and distribute Godot's required notices when exporting. No paid assets or third-party libraries are embedded. The project-specific code and art are delivered for the user's project; no external asset license claim is required.

Music (`music_road.wav`), wind and rain loops are original: `tools/generate_audio.py` builds them from math, with no samples or downloads. The hit, scrape, crate, pouring and horn sounds come from the same script. Menu icons are original line drawings written as SVG text in `scripts/menu_kit.gd`.

## Free models

| Folder | From | Licence |
| --- | --- | --- |
| `assets/vehicles/` | Kayque Rotondo; Kay Lousberg (cars, taxi) | CC0, see `assets/vehicles/LICENCES.md` |
| `assets/models/people`, `buildings`, `cargo`, `nature`, `roadside` | Kayque Rotondo | CC0 |
| `assets/models/herd/`, `assets/vehicles/forklift.glb`, `hindu_temple_*`, `indian_*` | Mint (mint.gg) | CC0 |
| `docs/future_models/` (not in the app) | Grab3D, pages in `docs/future_models/README.md` | CC0 |
| `docs/free_models/models/` (not in the app) | Grab3D, pages in `docs/free_models/INDEX.md` | CC0 |
| `docs/free_models/surface_kit/` photo surfaces (not in the app) | Poly Haven and ambientCG, names in its `README.md` | CC0 |
| `assets/models/animals/` (not in this repository) | Quaternius | Free to use in games. Not published here as separate files, so Git ignores the folder. Copy them in with `tools/get_private_models.sh` before a build. Without them no animals cross. |
