#!/usr/bin/env python3
"""Packs cut-out trees and plants on one sheet for the phone (P02.4). Called by make_phone_copy.py, kind "plants".

A master is either a folder with one tree per file, or one sheet with several trees side by side: then
`name.png|3` says how many. Beside the picture stands a small .json: for each tree its place on the sheet,
its shape, and where the trunk stands, so the game can build a body of several layers round a solid trunk.
"""
import json, os
import numpy as np
from PIL import Image
from scipy import ndimage as nd


def split(im, n):
    """Gives every dot of a sheet to one of the n trees: the one whose trunk it reaches first through leaves and wood.
    So touching crowns part where they meet, not at a straight line."""
    a = np.asarray(im); solid = a[..., 3] > 30; h, w = solid.shape
    y = np.where(solid.any(1))[0]; low = solid[int(y[-1] - (y[-1] - y[0]) * 0.22):y[-1] + 1]
    label, k = nd.label(nd.binary_dilation(low, iterations=2)); size = nd.sum(low, label, range(1, k + 1))
    feet = sorted(np.argsort(size)[-n:] + 1, key=lambda j: nd.center_of_mass(label == j)[1])
    owner = np.zeros((h, w), int); top = int(y[-1] - (y[-1] - y[0]) * 0.22)
    for i, j in enumerate(feet): owner[top:top + low.shape[0]][(label == j) & low] = i + 1
    around = np.ones((3, 3), bool)
    for _ in range(4000):                               # grow all trees at the same speed
        grown = nd.grey_dilation(owner, footprint=around); new = (owner == 0) & solid & (grown > 0)
        if not new.any(): break
        owner[new] = grown[new]
    loose = solid & (owner == 0)                        # single leaves go to the nearest tree
    if loose.any():
        idx = nd.distance_transform_edt(owner == 0, return_distances=False, return_indices=True); owner[loose] = owner[tuple(idx)][loose]
    out = []
    for i in range(n):
        part = a.copy(); part[owner != i + 1] = 0; out.append(Image.fromarray(part, "RGBA"))
    return out


def tidy(im):
    """Trims, hardens the lower edge and spreads leaf colour under the clear parts, so no pale or dark rim shows."""
    a = np.asarray(im).copy(); solid = a[..., 3] > 200
    idx = nd.distance_transform_edt(~solid, return_distances=False, return_indices=True)
    a[..., :3] = a[..., :3][tuple(idx)]
    y, x = np.where(a[..., 3] > 24)
    return Image.fromarray(a[y.min():y.max() + 1, x.min():x.max() + 1], "RGBA")


def trunk(im):
    """Middle and width of the trunk near the ground, as parts of the tree's width."""
    a = np.asarray(im)[..., 3] > 128; h, w = a.shape
    rows = a[int(h * 0.90):int(h * 0.97)]
    mid, wide = [], []
    for r in rows:
        x = np.flatnonzero(r)
        if len(x): mid.append((x[0] + x[-1]) / 2); wide.append(len(x))
    return (round(float(np.median(mid)) / w, 3), round(float(np.median(wide)) / w, 3)) if mid else (0.5, 0.06)


def pack(items, size, high):
    """Shelves: the biggest share that still fits, with 6 free dots round each tree."""
    share = 1.0
    while share > 0.05:
        done, x, y, shelf = [], 4, 4, 0
        for name, im in sorted(items, key=lambda t: -t[1].height):
            w, h = round(im.width * share), round(im.height * share)
            if x + w + 4 > size: x, y, shelf = 4, y + shelf + 6, 0
            if x + w + 4 > size or y + h + 4 > high: break
            done.append((name, im, x, y, w, h)); x += w + 6; shelf = max(shelf, h)
        if len(done) == len(items): return done, share
        share *= 0.985
    raise ValueError("does not fit")


def plants(src, out, size, save):
    if "|" in src:
        path, n = src.rsplit("|", 1); stem = os.path.splitext(os.path.basename(path))[0]
        items = [("%s_%d" % (stem, i + 1), tidy(p)) for i, p in enumerate(split(Image.open(path).convert("RGBA"), int(n)))]
    else:
        items = [(os.path.splitext(f)[0], tidy(Image.open(os.path.join(src, f)).convert("RGBA"))) for f in sorted(os.listdir(src)) if f.endswith(".png")]
    done, share = pack(items, size, size); sheet = Image.new("RGBA", (size, size), (0, 0, 0, 0)); told = {}
    for name, im, x, y, w, h in done:
        sheet.paste(im.resize((w, h), Image.LANCZOS), (x, y)); mid, wide = trunk(im)
        told[name] = {"at": [x, y, w, h], "shape": round(im.width / im.height, 3), "trunk": mid, "trunk_width": wide}
    a = np.asarray(sheet).copy(); solid = a[..., 3] > 150                    # colour under the clear parts of the sheet
    idx = nd.distance_transform_edt(~solid, return_distances=False, return_indices=True); a[..., :3] = a[..., :3][tuple(idx)]
    json.dump({"size": size, "trees": told}, open(out + ".json", "w"), indent=1)
    return save(Image.fromarray(a, "RGBA"), out + ".webp", alpha=True, quality=92)
