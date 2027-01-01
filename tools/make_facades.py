#!/usr/bin/env python3
"""House fronts for the city: five day pictures and their lit windows, each in one layered picture.

    python3 tools/make_facades.py FOLDER     # a clone of github.com/zuujis-cc0/ambientcg-materials-facade (ambientCG, CC0)
"""
import os, re, sys
from PIL import Image
G = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "realism", "ground")
NUMBERS = ["018", "019", "020", "021", "022"]
for out, letter, part, size in (("facade_c", "A", "Color", 1024), ("facade_small", "A", "Color", 512), ("facade_lit", "B", "Emission", 512)):
    sheet = Image.new("RGB", (size, size * len(NUMBERS)))
    for i, n in enumerate(NUMBERS):
        name = "Facade%s%s" % (n, letter); pic = Image.open(os.path.join(sys.argv[1], name, "1K-JPG", "%s_1K-JPG_%s.jpg" % (name, part))).convert("RGB")
        sheet.paste(pic.resize((size, size), Image.LANCZOS), (0, i * size))
    sheet.save(os.path.join(G, out + ".webp"), quality=86, method=6)
    text = open(os.path.join(G, "villages_c.webp.import")).read(); layers = re.search(r"slices/vertical=(\d+)", text)
    text = '[remap]\n\nimporter="2d_array_texture"\ntype="CompressedTexture2DArray"\n\n[deps]\n\nsource_file="res://assets/realism/ground/%s.webp"\n\n[params]' % out + text.split("[params]")[1]
    open(os.path.join(G, out + ".webp.import"), "w").write(text.replace(layers[0], "slices/vertical=%d" % len(NUMBERS)))
