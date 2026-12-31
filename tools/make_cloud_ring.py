#!/usr/bin/env python3
"""Sets the approved clouds (cut out of a real sky photo) into one strip round the sky, for WeatherManager.

    python3 tools/make_cloud_ring.py FOLDER_WITH_cloud_1.png_TO_cloud_5.png
"""
import os, sys
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "realism", "fx", "clouds_ring.webp")
WIDE, HIGH = 4096, 640
# cloud, middle in the strip, height of its foot over the bottom, width, mirrored
PLACES = [(4, 330, 60, 470, 0), (1, 900, 330, 640, 0), (3, 1390, 40, 420, 1), (2, 1930, 200, 600, 0), (5, 2460, 50, 260, 1), (4, 2900, 300, 640, 1), (1, 3390, 70, 430, 1), (3, 3830, 380, 560, 0)]
strip = np.zeros((HIGH, WIDE, 4))
for n, at, foot, wide, turn in PLACES:
    pic = Image.open(os.path.join(sys.argv[1], "cloud_%d.png" % n)).convert("RGBA")
    if turn: pic = pic.transpose(Image.FLIP_LEFT_RIGHT)
    a = np.asarray(pic.resize((wide, pic.height * wide // pic.width), Image.LANCZOS), float) / 255
    high = min(a.shape[0], HIGH - foot); a = a[-high:]; x = (np.arange(wide) + at - wide // 2) % WIDE; y0 = HIGH - foot - high
    old = strip[y0:y0 + high, x]; k = a[..., 3:]
    strip[y0:y0 + high, x] = np.dstack([a[..., :3] * k + old[..., :3] * (1 - k), k + old[..., 3:] * (1 - k)])
light = strip[..., :3] / np.maximum(strip[..., 3:], 1e-3); light[strip[..., 3] < 0.02] = 0.85
Image.fromarray((np.dstack([light, strip[..., 3]]).clip(0, 1) * 255 + 0.5).astype("uint8"), "RGBA").save(OUT, quality=86, method=6, exact=True)
print(os.path.getsize(OUT) // 1024, "KB")
