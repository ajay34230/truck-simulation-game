#!/usr/bin/env python3
"""Joins far views into one strip that closes round the horizon (step P07.10), for scripts/far_ring.gd.

    python3 tools/make_far_ring.py
Reads the phone copies in assets/realism/far; brings them to one tone, so that the hour can colour them all alike.
"""
import os
import numpy as np
from PIL import Image

FAR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "realism", "far")
RINGS = {"desert_ring": (["canyon_1", "canyon_A", "canyon_4", "canyon_2", "canyon_5", "canyon_B", "canyon_3"], (0.47, 0.30, 0.215))}
WIDE, HIGH, LAP = 4096, 224, 0.35


def linear(a): return np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4)
def shown(a): a = np.clip(a, 0, 1); return np.where(a <= 0.0031308, a * 12.92, 1.055 * a ** (1 / 2.4) - 0.055)


for name, (views, tone) in RINGS.items():
    step = WIDE / len(views); wide = int(round(step * (1 + LAP))); lap = wide - int(step)
    ring = np.zeros((HIGH, WIDE, 4)); x = np.arange(wide); inside = np.minimum(np.minimum(x, wide - 1 - x) / lap, 1.0)
    # Towards its ends a view slopes down like a hill instead of being cut off, with a broken line.
    up = np.linspace(1, 0, HIGH)[:, None]; rough = 0.05 * np.sin(x * 0.045) + 0.035 * np.sin(x * 0.13 + 1.0) + 0.02 * np.sin(x * 0.41)
    ramp = np.clip((inside * 1.25 - up + rough * (inside < 1) * np.minimum(1, inside * 4)) / 0.06 + 0.5, 0, 1); ramp = np.where(inside >= 1, 1, ramp)
    # The first view comes again at the end, only over the last seam.
    for i, view in enumerate(views + views[:1]):
        pic = Image.open(os.path.join(FAR, view + ".webp")).convert("RGBA")
        pic = pic.resize((wide, int(pic.height * wide / pic.width)), Image.LANCZOS)
        a = np.asarray(pic, float) / 255; rgb = linear(a[..., :3]); solid = a[..., 3:4]
        a_low = rgb[-a.shape[0] // 2:][solid[-a.shape[0] // 2:, :, 0] > 0.9].mean(0)
        rgb = rgb * (np.array(tone) / a_low) ** 0.85
        rgb = rgb / (1 + np.maximum(0, rgb - 0.6))
        high = min(HIGH, a.shape[0]); x = (np.arange(wide) + int((i % len(views)) * step)) % WIDE
        weight = solid[-high:] * ramp[-high:, :, None]
        if i == len(views): weight = weight * (np.arange(wide) < lap)[None, :, None]
        old = ring[HIGH - high:, x]
        ring[HIGH - high:, x, :3] = old[..., :3] * (1 - weight) + rgb[-high:] * weight; ring[HIGH - high:, x, 3:] = old[..., 3:] * (1 - weight) + weight
    colour = ring[..., :3] / np.maximum(ring[..., 3:], 1e-4); alpha = np.clip(ring[..., 3], 0, 1)
    # Under the clear part the colour of the edge goes on upwards, so that no dark line shows.
    for y in range(HIGH - 2, -1, -1):
        hole = alpha[y] < 0.05; colour[y][hole] = colour[y + 1][hole]
    out = np.dstack([shown(colour), alpha]); path = os.path.join(FAR, name + ".webp")
    Image.fromarray((out * 255 + 0.5).astype("uint8"), "RGBA").save(path, quality=88, method=6, exact=True)
    print(name, os.path.getsize(path) // 1024, "KB")
