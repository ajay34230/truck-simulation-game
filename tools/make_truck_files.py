#!/usr/bin/env python3
"""Turns an approved vehicle GLB into what the game loads: the shape alone (NAME.glb) and its pictures beside it
(NAME_c, _n, _orm .jpg; red of _orm = where the body paint is). Prints the mean brightness under the mask, which
scripts/truck_model.gd needs to repaint the body.

    python3 tools/make_truck_files.py FOLDER_WITH_GLB NAME assets/realism/trucks [legs]

legs: lifts a trailer's landing legs, as they are on the road.
"""
import json, struct, sys, os
import numpy as np
from PIL import Image
src, name, out = sys.argv[1:4]; legs = "legs" in sys.argv[4:]
b = open(os.path.join(src, name + ".glb"), "rb").read(); n = struct.unpack("<I", b[12:16])[0]
j = json.loads(b[20:20 + n]); data = bytearray(b[28 + n:]); view = j["bufferViews"]
part = lambda i: bytes(data[view[i].get("byteOffset", 0):view[i].get("byteOffset", 0) + view[i]["byteLength"]])
m = j["materials"][0]; pic = lambda t: j["textures"][t["index"]]["source"]
for end, t in (("c", m["pbrMetallicRoughness"]["baseColorTexture"]), ("n", m["normalTexture"]), ("orm", m["pbrMetallicRoughness"]["metallicRoughnessTexture"])):
    open(f"{out}/{name}_{end}.jpg", "wb").write(part(j["images"][pic(t)]["bufferView"]))
colour = Image.open(f"{out}/{name}_c.jpg").convert("RGB"); mask = Image.open(os.path.join(src, name + "_paint.png")).convert("L")
orm = Image.open(f"{out}/{name}_orm.jpg").convert("RGB").split(); Image.merge("RGB", (mask.resize(orm[1].size), orm[1], orm[2])).save(f"{out}/{name}_orm.jpg", quality=90)
c = (np.asarray(colour, np.float32) / 255) ** 2.2; w = np.asarray(mask.resize(colour.size), np.float32) / 255
lum = c @ np.array([0.2126, 0.7152, 0.0722], np.float32); print(name, "mean", round(float((lum * w).sum() / w.sum()), 4), "painted", round(float(w.mean()), 3))
if legs:
    for nd in j["nodes"]:
        if nd.get("name") != "body": continue
        a = j["accessors"][j["meshes"][nd["mesh"]]["primitives"][0]["attributes"]["POSITION"]]
        p = np.frombuffer(data, np.float32, a["count"] * 3, view[a["bufferView"]].get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, 3).copy()
        low = (p[:, 1] < 0.84) & (p[:, 2] > -4.9) & (p[:, 2] < -3.2); p[low, 1] = 0.84 - (0.84 - p[low, 1]) * 0.45
        o = view[a["bufferView"]].get("byteOffset", 0) + a.get("byteOffset", 0); data[o:o + p.nbytes] = p.astype(np.float32).tobytes()
        a["min"] = [float(x) for x in p.min(0)]; a["max"] = [float(x) for x in p.max(0)]
# Shape only: drop pictures and materials.
used = sorted({a["bufferView"] for a in j["accessors"]}); fresh = bytearray(); views = []
for i in used:
    while len(fresh) % 4: fresh.append(0)
    v = dict(view[i]); v["byteOffset"] = len(fresh); fresh += part(i); views.append(v)
for a in j["accessors"]: a["bufferView"] = used.index(a["bufferView"])
for k in ("images", "textures", "samplers", "materials", "extensionsUsed", "extensionsRequired"): j.pop(k, None)
for me in j["meshes"]:
    for pr in me["primitives"]: pr.pop("material", None)
j["bufferViews"] = views
while len(fresh) % 4: fresh.append(0)
j["buffers"] = [{"byteLength": len(fresh)}]; t = json.dumps(j, separators=(",", ":")).encode(); t += b" " * (-len(t) % 4)
open(f"{out}/{name}.glb", "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(t) + len(fresh)) + struct.pack("<II", len(t), 0x4E4F534A) + t + struct.pack("<II", len(fresh), 0x004E4942) + bytes(fresh))
