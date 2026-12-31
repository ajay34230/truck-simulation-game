"""Puts his pictures on the 1024 x 1024 sheet that vehicle_paint.gdshader reads.
python3 make_painting.py out.png side.png [--back back.png] [--front front.png] [--shape 2.0]
--shape is the width divided by the height of the vehicle's side panel (table in INDEX.md). Pictures are cut to fit, never stretched."""
import argparse
from PIL import Image
def fit(path, shape, size):
    im = Image.open(path).convert("RGBA"); w, h = im.size
    if w / h > shape: c = int(h * shape); im = im.crop(((w - c) // 2, 0, (w - c) // 2 + c, h))
    else: c = int(w / shape); im = im.crop((0, (h - c) // 2, w, (h - c) // 2 + c))
    return im.resize(size, Image.LANCZOS)
a = argparse.ArgumentParser(); a.add_argument("out"); a.add_argument("side"); a.add_argument("--back"); a.add_argument("--front"); a.add_argument("--shape", type=float, default=2.0); a = a.parse_args()
sheet = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0)); sheet.paste(fit(a.side, a.shape, (1024, 512)), (0, 0))
if a.back: sheet.paste(fit(a.back, 1.0, (512, 512)), (0, 512))
if a.front: sheet.paste(fit(a.front, 1.0, (512, 512)), (512, 512))
sheet.save(a.out)
