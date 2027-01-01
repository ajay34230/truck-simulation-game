#!/usr/bin/env python3
"""Ground surfaces that came by way of two open Godot projects, because the makers' own pages were not within reach.

    python3 tools/make_github_surfaces.py TERRAIN3D_FOLDER HTERRAIN_DEMO_FOLDER
Sources: github.com/TokisanGames/Terrain3D (project/demo/assets/textures, its asset_licenses.txt names ambientCG, CC0)
and github.com/Zylann/godot_hterrain_demo (its README names cc0textures.com, now ambientCG, CC0).
"""
import os, sys
import numpy as np
from PIL import Image
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "realism", "surfaces")
a = os.path.join(sys.argv[1], "project/demo/assets/textures"); b = os.path.join(sys.argv[2], "addons/zylann.hterrain_demo/textures/ground/src")


def save(name, colour, normal, rough, hollow):
    size = (1024, 1024); colour = colour.convert("RGB").resize(size, Image.LANCZOS); normal = normal.convert("RGB").resize(size, Image.LANCZOS)
    r = np.asarray(rough.convert("L").resize(size)); h = np.asarray(hollow.convert("L").resize(size)).astype(float)
    low, high = np.percentile(h, [2, 70]); dark = 0.62 + 0.38 * np.clip((h - low) / max(1.0, high - low), 0, 1)  # low spots lie in shade
    r = np.clip(185 + (r.astype(float) - r.mean()) * 0.6, 150, 250).astype("uint8")  # dry land has no gloss; rain adds it in the game
    shine = Image.fromarray(np.dstack([(dark * 255).astype("uint8"), r, np.zeros_like(r)]))
    for part, pic in (("c", colour), ("n", normal), ("orm", shine)):
        pic.save(os.path.join(OUT, "%s_%s.webp" % (name, part)), quality=90 if part == "c" else 92, method=6)


for name, file in (("meadow", "ground037"), ("grey_cliff", "rock023")):
    c = Image.open("%s/%s_alb_ht.png" % (a, file)); n = Image.open("%s/%s_nrm_rgh.png" % (a, file)); save(name, c, n, n.split()[3], c.split()[3])
for name, file in (("grass_soil", "grass"), ("field_soil", "sand")):
    save(name, *[Image.open("%s/%s/%s_%s.png" % (b, file, file, k)) for k in ("albedo", "normal", "roughness", "depth")])
