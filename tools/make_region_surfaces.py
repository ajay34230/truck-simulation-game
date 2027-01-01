#!/usr/bin/env python3
"""Ground surfaces of the later regions, from CC0 mirrors of Poly Haven and ambientCG on GitHub (github.com/zuujis-cc0),
because the makers' own pages cannot be reached from the work machine.

    python3 tools/make_region_surfaces.py FOLDER      # FOLDER holds <repo part>/<name>/1k/<name>_diff_1k.jpg and so on
"""
import os, sys
import numpy as np
from PIL import Image
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "realism", "surfaces")
LIST = {"snow": "ground-and-terrain-5/snow_02", "snow_soil": "acg-snow/Snow012", "beach": "ground-and-terrain/aerial_beach_01", "coast_ground": "ground-and-terrain/coast_sand_01",
        "forest_floor": "ground-and-terrain-2/forrest_ground_01", "red_laterite": "ground-and-terrain-4/red_laterite_soil_stones", "red_mud": "ground-and-terrain-4/red_mud_stones",
        "cliff_brown": "stone-3/rock_face_03", "rock_pale": "stone-3/rock_boulder_dry", "clover": "acg-grass/Grass007", "old_concrete": "concrete/concrete_floor_02", "grey_slabs": "stone-2/large_grey_tiles"}
for name, place in LIST.items():
    base = place.split("/")[1]; d = os.path.join(sys.argv[1], place)
    f = [os.path.join(d, "1K-JPG", base + "_1K-JPG_" + k + ".jpg") for k in ("Color", "NormalGL", "Roughness")] if place.startswith("acg") else [os.path.join(d, "1k", base + "_" + k + "_1k.jpg") for k in ("diff", "nor_gl", "rough")]
    c, n = [Image.open(x).convert("RGB").resize((1024, 1024), Image.LANCZOS) for x in f[:2]]; r = np.asarray(Image.open(f[2]).convert("L").resize((1024, 1024))).astype(float)
    r = np.clip(195 + (r - r.mean()) * 0.6, 150, 250).astype("uint8"); g = np.asarray(c.convert("L")).astype(float); low, high = np.percentile(g, [2, 60])
    ao = (255 * (0.7 + 0.3 * np.clip((g - low) / max(1, high - low), 0, 1))).astype("uint8"); shine = Image.fromarray(np.dstack([ao, r, np.zeros_like(r)]))
    if name == "snow":  # the dark scratches of the photo would repeat all over the land
        v = np.asarray(c).astype(float); m = v.mean(); c = Image.fromarray(np.where(v < m * 0.92, m * 0.92 - (m * 0.92 - v) * 0.18, v).astype("uint8"))
    for part, pic, q in (("c", c, 88), ("n", n, 86), ("orm", shine.resize((512, 512)), 84)): pic.save(os.path.join(OUT, "%s_%s.webp" % (name, part)), quality=q, method=6)
