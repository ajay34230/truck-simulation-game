#!/usr/bin/env python3
"""Takes the pictures out of a GLB whose twin holds the same ones (the left arm wears the right arm's materials).

    python3 tools/strip_pictures.py IN.glb OUT.glb
"""
import json, struct, sys

data = open(sys.argv[1], "rb").read(); size = struct.unpack("<I", data[12:16])[0]
doc = json.loads(data[20:20 + size]); blob = data[20 + size + 8:]
views = {i["bufferView"] for i in doc.pop("images", [])}; doc.pop("textures", None); doc.pop("samplers", None)
for m in doc.get("materials", []):
    for part in (m, m.get("pbrMetallicRoughness", {})):
        for key in [k for k in part if k.endswith("Texture")]: del part[key]
keep, new, out = {}, [], b""
for i, v in enumerate(doc["bufferViews"]):
    if i in views: continue
    start = v.get("byteOffset", 0); piece = blob[start:start + v["byteLength"]]; out += b"\0" * (-len(out) % 4)
    keep[i] = len(new); new.append(dict(v, byteOffset=len(out))); out += piece
for a in doc["accessors"]:
    if "bufferView" in a: a["bufferView"] = keep[a["bufferView"]]
out += b"\0" * (-len(out) % 4); doc["bufferViews"] = new; doc["buffers"][0]["byteLength"] = len(out)
text = json.dumps(doc, separators=(",", ":")).encode(); text += b" " * (-len(text) % 4)
open(sys.argv[2], "wb").write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(text) + 8 + len(out)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(out), b"BIN\0") + out)
print(len(data) // 1024, "->", (28 + len(text) + len(out)) // 1024, "KB")
