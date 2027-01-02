#!/usr/bin/env python3
"""Pictures that Godot unpacks beside a model start uncompressed. This sets them to phone compression with mipmaps.
Run it after a model came in, then import again.

    python3 tools/compress_model_pictures.py && godot --headless --editor --import --path . --quit
"""
import glob, os, re
from PIL import Image
root = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "realism"); n = 0
for f in glob.glob(root + "/models/*.import") + glob.glob(root + "/cabin/*.import") + glob.glob(root + "/life/*.import") + glob.glob(root + "/trucks/*.import") + glob.glob(os.path.dirname(root) + "/vehicles/*.import") + glob.glob(os.path.dirname(root) + "/models/*/*.import"):
    s = open(f).read()
    if 'importer="texture"' not in s: continue
    if "realism" not in f and max(Image.open(f[:-7]).size) < 256: continue  # small colour tables would bleed
    t = re.sub(r"compress/mode=\d", "compress/mode=2", s); t = t.replace("mipmaps/generate=false", "mipmaps/generate=true"); t = re.sub(r"detect_3d/compress_to=\d", "detect_3d/compress_to=0", t)
    if t != s: open(f, "w").write(t); n += 1
print(n, "changed")
