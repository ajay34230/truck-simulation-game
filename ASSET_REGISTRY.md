# v0.5 asset addendum
HUD drawing, road bay markings, signs and collision geometry are original procedural Godot source generated from existing game geometry; no external artwork, textures, dependencies or new source asset downloads. Existing v0.4 registry remains valid.


# Asset registry — v0.4 simulation foundation
All original generated assets are supplied by this project. No downloads from commercial games, paid libraries or third-party screenshots were used. Runtime is offline.

| Runtime asset | Source | Permission | HD source dimensions | Runtime | Source files in APK? |
|---|---|---|---|---|---|
| assets/environment/cloud_layer.png | tools/generate_environment.py (seed 294271) | Original project asset; no third-party attribution required | 2048 × 1024 RGBA | 512 × 256, 200255 bytes PNG before import | No HD source |
| assets/environment/pine_cutout.png | Same generator, original branch polygons | Original project asset; no third-party attribution required | 1024 × 2048 RGBA | 128 × 256, 30810 bytes PNG before import | No HD source |
| assets/environment/thunder.wav | Same generator, original filtered noise | Original project asset; no third-party attribution required | 16 kHz mono | 83244 bytes WAV before import | No additional source |
| Terrain, vehicle and cargo meshes | Original procedural geometry from project scripts | Original project assets | N/A | Shared primitive/array meshes | N/A |
| Existing engine and horn | Original project synthesis, see docs/ASSET_LICENSES.md | Original project assets | N/A | Existing runtime WAVs | N/A |

Godot imports cloud and pine textures as mobile ETC2 VRAM-compressed textures with mipmaps. The runtime images are intentionally small; PNG byte counts are not GPU memory measurements. HD source PNGs are regeneratable outside the project using Python/Pillow/NumPy (development tools only; no mobile runtime dependency). These are LDR artwork and a procedural sky, not a sampled true HDRI. Original HD sources are deliberately excluded from APK. Poly Haven/ambientCG CC0 research is recorded in RESEARCH_NOTES.md; no third-party assets were imported.

Observed local Android ETC2 import file sizes: clouds 174,852 B; pine 43,780 B. Thunder sample import 17,247 B. Combined new imported data is about 236 kB before APK container overhead.
