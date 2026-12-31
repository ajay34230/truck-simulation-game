#!/usr/bin/env python3
"""Straight, clean window edges for the cabin shell. The openings of the model are cut by the see-through part of its
picture, and that cut was wavy. This redraws each opening with few points and round corners, and stores the distance
to the edge instead of a hard cut, so that the shader in scripts/cockpit_view.gd can draw a fine line at any size.

    python3 tools/smooth_cabin_edges.py ORIGINAL.png assets/realism/cabin/truck_cabin_cabin_shell.png
"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage
RAMP = 12.0  # pixels from the edge to full; 128 = the edge itself
im = Image.open(sys.argv[1]).convert("RGBA"); w, h = im.size; a = np.asarray(im.split()[3]) > 127

def trace(mask):
    """The outer line of one opening, by walking round it."""
    ys, xs = np.nonzero(mask); start = (int(xs[ys == ys.min()].min()), int(ys.min())); out = [start]; way = 0
    step = [(1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)]
    p = start
    for _ in range(40000):
        for k in range(8):
            d = (way + 6 + k) % 8; q = (p[0] + step[d][0], p[1] + step[d][1])
            if 0 <= q[0] < w and 0 <= q[1] < h and mask[q[1], q[0]]: p = q; way = d; break
        if p == start: break
        out.append(p)
    return np.array(out, float)

def fewer(p, tol):
    """Douglas-Peucker."""
    if len(p) < 3: return p
    d = p[-1] - p[0]; n = np.hypot(*d) or 1.0
    off = np.abs(d[0] * (p[:, 1] - p[0, 1]) - d[1] * (p[:, 0] - p[0, 0])) / n if np.hypot(*d) > 0 else np.hypot(*(p - p[0]).T)
    i = int(off.argmax())
    return np.array([p[0], p[-1]]) if off[i] <= tol else np.vstack([fewer(p[:i + 1], tol)[:-1], fewer(p[i:], tol)])

def flood(mask, seed):
    names, _ = ndimage.label(mask); return names == names[seed[1], seed[0]]

S = 2; open_ = Image.new("L", (w * S, h * S), 0); draw = ImageDraw.Draw(open_); X = np.arange(w)
hole = ~a
# The front edge of the roof and the lower edge of the windscreen are one smooth curve each.
left = int(w / 3); cols = np.arange(4, left - 4); edge = np.array([np.nonzero(a[:h // 2, x])[0][0] for x in cols]); f = np.polyfit(cols, edge, 1)
keep = np.abs(edge - np.polyval(f, cols)) < 4; f = np.polyfit(cols[keep], edge[keep], 2); edge0 = np.polyval(f, left / 2)
draw.polygon([(0, 0)] + [(x * S, np.polyval(f, x) * S) for x in range(0, left + 1, 4)] + [(left * S, 0)], fill=255)
cols = np.arange(left + 6, 2 * left - 6); edge = np.array([800 + np.nonzero(hole[800:, x])[0][0] for x in cols]); g = np.polyfit(cols, edge, 4)
draw.polygon([(left * S, h * S)] + [(x * S, np.polyval(g, x) * S) for x in range(left, 2 * left + 1, 4)] + [(2 * left * S, h * S)], fill=255)
for seed in [(int(w * 0.5), 100), (int(w * 0.83), 100), (int(w * 0.6667), 60)]:
    part = flood(hole, seed)
    if seed[0] == int(w * 0.6667): part[:, :left + 4] = False
    line = trace(part); half = len(line) // 2; few = np.vstack([fewer(line[:half + 1], 5.0)[:-1], fewer(line[half:], 5.0)])
    print(seed, len(line), "points, now", len(few), few.astype(int).tolist())
    draw.polygon([tuple(p * S) for p in few], fill=255)
# Round the corners: a wide blur, cut in the middle.
R = 9; full = open_.filter(ImageFilter.GaussianBlur(R * S)); cut = np.asarray(full) > 127
top = np.asarray(open_) > 127
cut[:, :left * S] = top[:, :left * S]; cut[int(h * 0.75) * S:, :] = top[int(h * 0.75) * S:, :]; cut[:int(6 * S * 3), :] |= top[:int(6 * S * 3), :] & (np.arange(w * S) > left * S)
# Distance to the edge.
solid = ~cut; dist = np.full(cut.shape, RAMP * S, np.float64); L2, H2 = left * S, h // 2 * S
for tile in [np.s_[:, :L2], np.s_[:H2, L2:], np.s_[H2:, L2:2 * L2], np.s_[H2:, 2 * L2:]]:  # the picture holds four separate sheets
    c = cut[tile]
    if c.any(): dist[tile] = np.minimum(np.where(c, ndimage.distance_transform_edt(c), ndimage.distance_transform_edt(~c)) - 0.5, RAMP * S)
signed = np.where(solid, dist, -dist) / (RAMP * S); alpha = Image.fromarray(np.clip(127.5 + 127.5 * signed, 0, 255).astype(np.uint8)).resize((w, h), Image.BOX)
# A dark rubber seal along the new edge hides what was painted for the old one.
near = np.asarray(Image.fromarray((np.clip(1.6 - np.where(solid, dist, 0) / (RAMP * S) * 1.6, 0, 1) * 255).astype(np.uint8)).resize((w, h), Image.BOX), np.float32)[..., None] / 255
rgb = np.asarray(im.convert("RGB"), np.float32).copy(); e = int(edge0); rgb[e - 30:e + 34, :left] = rgb[e + 60:e + 124, :left][::-1]  # leather over the old wavy seal
rgb = rgb * (1 - near) + np.array([22, 22, 23]) * near
out = Image.fromarray(rgb.astype(np.uint8)); out.putalpha(alpha); out.save(sys.argv[2], optimize=True)
