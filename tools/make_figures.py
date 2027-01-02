#!/usr/bin/env python3
"""Makes the walking people and animals of the road from the free still models (Mint, CC0, docs/realism/PHONE_COPIES.csv; branch v0.8-free-models).
   python3 tools/make_figures.py <folder with people/ and animals/> assets/realism/life
The shape stays as it is. What the tool adds is a second UV that tells the shader of scripts/figures.gd what moves:
   people   u = leg (-1 right, +1 left, 0 body), v = arm (same)
   animals  u = leg with its step (+1 front left and back right, -1 the others), v = head (0..1)
Only the colour picture is kept, 512 x 512. Skin that the picture shows far too pale is made the brown of the other models."""
import io, json, os, struct, sys
import numpy as np
from PIL import Image

PEOPLE = {  # file: (short name, arms that may swing, cloth down to the feet, pale skin)
    "indian_man_in_kurta": ("man_kurta", "LR", 0, 1), "south_indian_man_in_dhoti": ("man_dhoti", "LR", 1, 1), "sikh_man_in_turban": ("man_turban", "LR", 0, 1),
    "realistic_young_indian_man": ("man_young", "", 0, 1), "auto_rickshaw_driver": ("man_driver", "LR", 0, 1), "indian_tea_seller": ("tea_seller", "L", 0, 0),
    "indian_old_man_in_dhoti": ("old_man", "L", 0, 0), "indian_farmer_character": ("farmer", "R", 0, 0), "indian_sadhu_holy_man": ("sadhu", "", 1, 0),
    "indian_village_woman": ("woman_village", "L", 1, 0), "indian_woman_in_salwar_kameez": ("woman_salwar", "LR", 0, 1), "woman_in_traditional_sari": ("woman_sari", "LR", 1, 1),
    "indian_old_woman_in_sari": ("old_woman", "LR", 1, 0), "realistic_young_indian_woman": ("woman_young", "LR", 0, 1), "indian_security_guard": ("guard", "L", 0, 1),
    "warehouse_worker_character": ("worker_yellow", "LR", 0, 1), "construction_worker_character": ("worker_orange", "LR", 0, 1)}
ANIMALS = {"brahman_cow": "cow_white", "brown_jersey_cow": "cow_brown", "dairy_cow": "cow_dairy", "calf": "calf", "baby_goat_kid": "goat_spotted", "woolly_sheep": "sheep",
    "donkey": "donkey", "dromedary_camel": "camel", "domestic_yak": "yak", "asian_elephant": "elephant", "rhesus_macaque": "monkey", "labrador_retriever_dog": "dog_sitting", "brown_hen": "hen", "black_crow": "crow"}
BELLY = {"cow_white": 0.66, "cow_brown": 0.56, "cow_dairy": 0.62, "calf": 0.40, "goat_spotted": 0.22, "sheep": 0.27, "donkey": 0.66, "camel": 1.12, "yak": 0.52, "elephant": 1.05} # m above the ground
STILL = ("monkey", "dog_sitting", "hen", "crow")  # these only move the head

def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def read(path):
    b = open(path, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); data = b[28 + n:]
    kind = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1", 5120: "i1", 5122: "<i2"}; size = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
    def get(i):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; off = v.get("byteOffset", 0) + a.get("byteOffset", 0); t = np.dtype(kind[a["componentType"]]); w = size[a["type"]]; stride = v.get("byteStride", t.itemsize * w)
        out = np.ndarray((a["count"], w), t, data, off, (stride, t.itemsize)).copy()
        return out.astype(float) / {"i1": 127, "<i2": 32767, "u1": 255, "<u2": 65535}[kind[a["componentType"]]] if a.get("normalized") else out
    p = j["meshes"][0]["primitives"][0]; at = p["attributes"]; m = j["materials"][p["material"]]["pbrMetallicRoughness"]
    im = j["images"][j["textures"][m["baseColorTexture"]["index"]]["source"]]; v = j["bufferViews"][im["bufferView"]]
    return get(at["POSITION"]).astype(float), get(at["NORMAL"]).astype(float), get(at["TEXCOORD_0"]).astype(float), get(p["indices"]).ravel().astype(np.uint32), Image.open(io.BytesIO(data[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]])).convert("RGB")

def arms(P, h, which):
    """Weight of each arm: outside the gap between arm and body, fading in below the shoulder."""
    out = np.zeros(len(P)); y = P[:, 1] / h
    for name, sg in (("L", 1), ("R", -1)):
        if name not in which: continue
        x = P[:, 0] * sg; edge = []
        for lo in np.arange(0.44, 0.80, 0.02):
            v = np.sort(x[(y > lo) & (y < lo + 0.035) & (x > 0.05)])
            if len(v) < 6: continue
            g = np.diff(v); k = g.argmax()
            if g[k] > 0.016: edge.append((lo + 0.017, (v[k] + v[k + 1]) / 2))
        if len(edge) < 2: print("   no gap on side", name); continue
        ys, xs = np.array(edge).T; top = ys.max(); line = np.interp(y, ys, xs)
        w = smooth(-0.012, 0.012, x - line) * smooth(0.40, 0.43, y)
        above = smooth(0.0, 0.05, x - line) * (1 - smooth(top, min(0.87, top + 0.12), y))
        out += sg * np.where(y > top, above, w)
    return np.clip(out, -1, 1)

def people(P, which, cloth):
    h = P[:, 1].max(); y = P[:, 1] / h; a = arms(P, h, which); near = 0.10 if cloth else 0.030
    leg = np.clip(P[:, 0] / near, -1, 1) * (1 - smooth(0.40, 0.53, y)) * (1 - np.abs(a))
    far = np.abs(P[:, 0]) > 0.30 * h / 1.7 + 0.03 # what is held far outside is no leg
    leg[far & (y > 0.25)] = 0
    return np.stack([leg, a], 1)

def animal(P, name):
    h = P[:, 1].max(); z = P[:, 2]; L = z.max(); y = P[:, 1]
    belly = BELLY.get(name, 0.1)
    leg = np.sign(P[:, 0]) * np.sign(z) * (1 - smooth(belly * 0.8, belly * 1.15, y)) * smooth(0.0, 0.015 * h, np.abs(P[:, 0]))
    head = smooth(0.50 * L, 0.78 * L, z) * smooth(belly * 0.9, belly * 1.2, y)
    if name in STILL: leg = np.zeros(len(P)); head = smooth(0.6 * h, 0.75 * h, y)
    return np.stack([leg, head], 1), belly

def skin(im, P, UV, I, h):
    """Head, hands and feet: pale pink becomes brown; white cloth and dark hair stay."""
    s = np.asarray(im).astype(float) / 255; n = s.shape[0]; mask = np.zeros((n, n), bool); tri = I.reshape(-1, 3); y = P[:, 1] / h
    for t in tri:
        a = y[t].mean(); uv = UV[t] * n
        lo = np.floor(uv.min(0)).astype(int) - 1; hi = np.ceil(uv.max(0)).astype(int) + 2; mask[max(0, lo[1]):hi[1], max(0, lo[0]):hi[0]] = True
    mx, mn = s.max(2), s.min(2); sat = (mx - mn) / np.maximum(mx, 1e-3); r, g, b = s[..., 0], s[..., 1], s[..., 2]
    hue = np.where(mx > mn, 60 * (g - b) / np.maximum(mx - mn, 1e-3), 90); w = (r >= g) & (g >= b * 0.97)
    k = smooth(0.10, 0.20, sat) * (1 - smooth(0.55, 0.68, sat)) * smooth(4, 10, hue) * (1 - smooth(30, 37, hue)) * smooth(0.28, 0.48, mx) * w * mask
    return Image.fromarray((np.clip(s * (1 - k[..., None] * (1 - np.array([0.80, 0.66, 0.56]))), 0, 1) * 255).astype(np.uint8))

def write(path, P, N, UV, UV2, I, im):
    buf = io.BytesIO(); im.resize((512, 512), Image.LANCZOS).save(buf, "JPEG", quality=90); parts = [P.astype("<f4").tobytes(), N.astype("<f4").tobytes(), UV.astype("<f4").tobytes(), UV2.astype("<f4").tobytes(), I.astype("<u4").tobytes(), buf.getvalue()]
    views, off, blob = [], 0, b""
    for q in parts: q += b"\0" * (-len(q) % 4); views.append({"buffer": 0, "byteOffset": off, "byteLength": len(q)}); blob += q; off += len(q)
    views[5]["byteLength"] = len(parts[5]); acc = lambda v, n, t, c=5126, **k: {"bufferView": v, "componentType": c, "count": n, "type": t, **k}; n = len(P)
    name = os.path.basename(path)[:-4]
    j = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": name}], "buffers": [{"byteLength": off}], "bufferViews": views,
        "accessors": [acc(0, n, "VEC3", min=P.min(0).tolist(), max=P.max(0).tolist()), acc(1, n, "VEC3"), acc(2, n, "VEC2"), acc(3, n, "VEC2"), acc(4, len(I), "SCALAR", 5125)],
        "meshes": [{"name": name, "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2, "TEXCOORD_1": 3}, "indices": 4, "material": 0}]}],
        "materials": [{"name": name, "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0, "roughnessFactor": 0.85}}], "textures": [{"source": 0}], "images": [{"bufferView": 5, "mimeType": "image/jpeg", "name": name}]}
    js = json.dumps(j, separators=(",", ":")).encode(); js += b" " * (-len(js) % 4)
    open(path, "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + off) + struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", off, b"BIN\0") + blob)

if __name__ == "__main__":
    src, out = sys.argv[1:3]; os.makedirs(out, exist_ok=True); sizes = {}
    for f, (name, which, cloth, pale) in PEOPLE.items():
        P, N, UV, I, im = read("%s/people/%s.glb" % (src, f)); m = people(P, which, cloth); h = P[:, 1].max()
        write("%s/%s.glb" % (out, name), P, N, UV, m, I, skin(im, P, UV, I, h) if pale else im); sizes[name] = [round(h, 2), cloth]
        print(name, "legs %d arms %d" % ((abs(m[:, 0]) > .5).sum(), (abs(m[:, 1]) > .5).sum()))
    for f, name in ANIMALS.items():
        P, N, UV, I, im = read("%s/animals/%s.glb" % (src, f)); m, belly = animal(P, name); write("%s/%s.glb" % (out, name), P, N, UV, m, I, im); sizes[name] = [round(P[:, 1].max(), 2), round(float(belly), 2), round(P[:, 2].max(), 2)]
        print(name, "belly %.2f" % belly, "legs %d head %d" % ((abs(m[:, 0]) > .5).sum(), (m[:, 1] > .5).sum()))
    print(json.dumps(sizes))
