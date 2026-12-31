# Surface kit: one material for every model

State 31 December 2026: used on 410 of the 455 models, looked at on a computer with the game's renderer (Godot 4.8, Compatibility). Not on a phone. Not in the game yet. The owner approved the first 290 models with it.

**How it works.** Each model keeps its shape. Its colour sits in the mesh (vertex colour), and the grain, bumps and roughness come from 27 photo surfaces that all models share. One shader, `world_surface.gdshader`, serves them all. No picture was drawn by code; the photo surfaces are CC0.

| In the file | Meaning |
|---|---|
| UV | metres divided by the surface's tile size |
| UV2 | place in the model's own shade picture (`NAME_shade.png`); below 0 means none |
| vertex colour rgb | paint colour: change it to repaint a vehicle |
| vertex colour alpha | surface number * 8 + edge wear (0 to 7) |

**Use in Godot.**
1. Import `surfaces_albedo_512.png` and `surfaces_normal_rough_512.png` (1024 for strong phones) as Texture2DArray, 1 column, 27 rows, with mipmaps. Do not mark them as sRGB or as normal maps. Phone memory with ETC2, estimated: about 10 MB together at 512, 38 MB at 1024.
2. Shade picture: normal texture with mipmaps.
3. One ShaderMaterial per model: `surface_albedo`, `surface_normal_rough`, `shade`, and `dust` (0 clean to 1 dusty: washing and dirt can move it). Put it on every surface except the one named `world_glass`.
4. The mesh needs tangents (import default).

The colours are meant for the Compatibility renderer, which lights in screen colours; the shader converts by itself for Mobile and Forward+.

**Light copies.** `../textured/`: `NAME.glb` for near (7,000 triangles on average, up to 24,000 for the most detailed houses), `NAME_far.glb` for far. Both use the same shade picture and material. Switch between them with visibility ranges. `plants` in `NAME.json` lists where real bushes and trees belong, in the model's own metres.

**Speed.** Most models are one surface with one material. Nothing was measured on a phone yet. For many copies of one model use a MultiMesh.

**Make it again.** `make/`: `batch.py 04 05 barn` (groups or names: surfaces and light copies), `specs.py` (colours and surfaces per model), `auto.py` (rules for the rest), `retex.py`, `node lod.mjs`, `phone.py` (people and animals, Blender as Python module), `keep.py` (models with their own pictures), `mklib.py` and `layers.py` (picture stacks), `shoot.sh` and `grid.py` (picture sheets), `save.py` and `index.py` (project folder and list). Needs numpy, scipy, numba, pillow, bpy, npm meshoptimizer and @gltf-transform.

| No. | Surface | Photo | Source (CC0) |
|---|---|---|---|
| 0 | paint | blue_metal_plate | Poly Haven |
| 1 | steel | Metal032 | ambientCG |
| 2 | rust | rusty_metal_02 | Poly Haven |
| 3 | rubber | Rubber004 | ambientCG |
| 4 | plastic | Plastic010 | ambientCG |
| 5 | plaster | painted_plaster_wall | Poly Haven |
| 6 | brick | red_brick | Poly Haven |
| 7 | concrete | concrete_wall_008 | Poly Haven |
| 8 | floor | concrete_floor_worn_001 | Poly Haven |
| 9 | asphalt | Asphalt025C | ambientCG |
| 10 | planks | brown_planks_03 | Poly Haven |
| 11 | wood | rough_wood | Poly Haven |
| 12 | bark | bark_brown_02 | Poly Haven |
| 13 | claytile | clay_roof_tiles | Poly Haven |
| 14 | slate | grey_roof_tiles_02 | Poly Haven |
| 15 | sheet | box_profile_metal_sheet | Poly Haven |
| 16 | thatch | thatch_roof_angled | Poly Haven |
| 17 | mud | red_plaster_weathered | Poly Haven |
| 18 | stone | rough_block_wall | Poly Haven |
| 19 | cloth | hessian_230 | Poly Haven |
| 20 | card | Cardboard004 | ambientCG |
| 21 | leaf | leafy_grass | Poly Haven |
| 22 | glass | Plastic010 | ambientCG |
| 23 | brushed | Metal009 | ambientCG |
| 24 | leather | brown_leather | Poly Haven |
| 25 | rock | Rock030 | ambientCG |
| 26 | gloss (vehicle paint) | Plastic010 | ambientCG |
