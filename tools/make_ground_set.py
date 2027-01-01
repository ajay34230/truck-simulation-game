#!/usr/bin/env python3
"""Stacks the surfaces of a region into one picture per map (colour, bumps, shine), which Godot reads as layers.

    python3 tools/make_ground_set.py            # every set of SETS below
The order must be the order of `GroundLook.SETS` in scripts/ground_look.gd. Prints the mean colours for it.
"""
import os
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FROM = os.path.join(HERE, "assets", "realism", "surfaces")
TO = os.path.join(HERE, "assets", "realism", "ground")
SETS = {"desert": ["asphalt", "asphalt_worn", "gravel_road", "sandy_gravel", "sand", "cracked_earth", "red_rock"],
        "villages": ["asphalt", "asphalt_worn", "gravel_road", "meadow", "grass_soil", "field_soil", "grey_cliff"],
        "canyon": ["asphalt", "asphalt_worn", "gravel_road", "red_laterite", "red_mud", "sandy_gravel", "red_rock"],
        "coast": ["asphalt", "asphalt_worn", "gravel_road", "meadow", "coast_ground", "beach", "rock_pale"],
        "hills": ["asphalt", "asphalt_worn", "gravel_road", "clover", "forest_floor", "red_laterite", "grey_cliff"],
        "forest": ["asphalt", "asphalt_worn", "gravel_road", "forest_floor", "clover", "field_soil", "grey_cliff"],
        "himalaya": ["asphalt", "asphalt_worn", "gravel_road", "meadow", "forest_floor", "sandy_gravel", "cliff_brown"],
        "city": ["asphalt", "asphalt_worn", "gravel_road", "old_concrete", "grey_slabs", "field_soil", "grey_cliff"],
        "industry": ["asphalt", "asphalt_worn", "gravel_road", "old_concrete", "sandy_gravel", "field_soil", "grey_cliff"],
        "snow": ["asphalt", "asphalt_worn", "gravel_road", "snow", "snow_soil", "rock_pale"]}
SIZE = 1024
IMPORT = """[remap]

importer="2d_array_texture"
type="CompressedTexture2DArray"

[deps]

source_file="res://assets/realism/ground/%s"

[params]

compress/mode=2
compress/high_quality=false
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
slices/horizontal=1
slices/vertical=%d
"""


def linear(a):
    a = a / 255.0
    return np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4)


os.makedirs(TO, exist_ok=True)
for name, layers in SETS.items():
    for part in ["c", "n", "orm"]:
        SIZE = 512 if part == "orm" and name not in ("desert", "villages") else 1024
        sheet = Image.new("RGB", (SIZE, SIZE * len(layers)))
        for i, layer in enumerate(layers):
            pic = Image.open(os.path.join(FROM, "%s_%s.webp" % (layer, part))).convert("RGB")
            sheet.paste(pic.resize((SIZE, SIZE), Image.LANCZOS), (0, SIZE * i))
            if part == "c":
                m = linear(np.asarray(pic, float)).reshape(-1, 3).mean(0)
                print('%s: Vector3(%.3f,%.3f,%.3f)' % (layer, *m))
        file = "%s_%s.webp" % (name, part)
        sheet.save(os.path.join(TO, file), quality=86 if part == "n" and name != "desert" else 90, method=6)
        with open(os.path.join(TO, file + ".import"), "w") as f: f.write(IMPORT % (file, len(layers)))
        print(file, os.path.getsize(os.path.join(TO, file)) // 1024, "KB")
