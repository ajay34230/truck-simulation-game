#!/usr/bin/env python3
"""Wheat out of the owner's picture and half-size tree sheets for the lowest graphics level.

    python3 tools/make_field_sheets.py plants_wheat.png     # the master lies on main: docs/source_art/09_plants_wheat
The master stays as it is. Its soft white edge is the sky of the photo: what has no colour is cut away.
"""
import os, sys
import numpy as np
from PIL import Image
T = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "realism", "trees")


def settings(path):
    text = open(os.path.join(T, "gulmohar.webp.import")).read().split("[params]")[1]
    open(path + ".import", "w").write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://%s"\n\n[params]' % os.path.relpath(path, os.path.dirname(os.path.dirname(os.path.dirname(T)))) + text)


if len(sys.argv) > 1:
    im = Image.open(sys.argv[1]).convert("RGBA").crop((0, 715, 1536, 1016)); a = np.asarray(im).astype(float)
    top = a[..., :3].max(2); grey = 1 - (top - a[..., :3].min(2)) / np.maximum(top, 1)          # 1 where there is no colour
    alpha = np.minimum(a[..., 3], 255 * np.clip((0.66 - grey) / 0.16, 0, 1)); deep = np.arange(a.shape[0])[:, None] > 150
    alpha = np.where(deep, 255, alpha); rgb = a[..., :3]
    gold = rgb[alpha > 200].mean(0); rgb = np.where((alpha < 40)[..., None], gold, rgb)                                    # no white creeps in from behind
    out = os.path.join(T, "wheat.webp"); Image.fromarray(np.dstack([rgb, alpha]).astype("uint8")).resize((1024, 256), Image.LANCZOS).save(out, quality=90, exact=True); settings(out)
os.makedirs(os.path.join(T, "small"), exist_ok=True)
for name in ["gulmohar", "coconut", "tropical_A", "tropical_B", "snowy_conifers"]:
    im = Image.open(os.path.join(T, name + ".webp")); out = os.path.join(T, "small", name + ".webp")
    im.resize((im.width // 2, im.height // 2), Image.LANCZOS).save(out, quality=90, exact=True); settings(out)
