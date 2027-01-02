#!/usr/bin/env python3
"""Makes the land between the roads of each region: scripts/maps/land_N.gd.

    python3 tools/maps/build_land.py /tmp/trunks.json scripts/maps [regions] [picture folder]

Run after build_maps.py. A 20 m height grid: roads run level with it, hills, dunes and
valleys rise between them, streams are cut under bridges and lakes lie beside the roads
that are named after water. Heights are decimetres * 2; the lowest bit marks cells that the
road itself draws. Deterministic.
"""
import base64, json, math, os, re, sys, zlib
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_maps import fine, headings, right

CELL = 20.0
HOLE = 10.5       # m beyond the paved edge that the road strip always covers
# height of the hills, their length, sharpness of ridges, how fast they rise beside a road
HILL = [(125, 520, .75, 95), (15, 210, .25, 60), (3, 500, 0, 60), (48, 430, .35, 80), (120, 560, .8, 100),
        (9, 420, .1, 70), (34, 460, .35, 80), (85, 430, .9, 60), (4, 420, 0, 60), (80, 470, .45, 85)]
FLAT = {"lake", "fishing", "frozenlake", "swamp", "canal", "dam", "docks", "saltflat", "fields", "mustard", "cane", "solar", "park"}
WATER = {"lake": 95, "fishing": 60, "frozenlake": 110, "swamp": 45, "dam": 100, "canal": 30, "docks": 70, "oasis": 40, "waterfall": 30}

def read_map(i, folder):
    s = open(os.path.join(folder, "map_%d.gd" % i)).read(); out = []
    for m in re.finditer(r'"scenery":"(\w+)".*?"length":(\d+),"start":\[([-\d,]+)\],"end":\[([-\d,]*)\],"bridge":(-?\d+),"gate":-?\d+,"line":"([^"]+)"', s):
        b = base64.b64decode(m[6]); a = np.frombuffer(b[:12], "<i4").astype(float); d = np.frombuffer(b[12:], "<i2").reshape(-1, 3).astype(float)
        line = np.vstack([a, a + np.cumsum(d, 0)]) / 100
        out.append(dict(scenery=m[1], p=fine(line), start=[int(x) for x in m[3].split(",")], end=[int(x) for x in m[4].split(",")] if m[4] else [], bridge=int(m[5])))
    places = [(k, int(r), int(at), int(sd)) for k, r, at, sd in re.findall(r'\["(\w+)",(\d+),(\d+),(-?\d+)\]', s[s.index("PLACES"):])]
    return out, places

def noise(rng, shape, cells):
    nx, nz = shape; m = rng.random((int(nx / cells) + 3, int(nz / cells) + 3)) * 2 - 1
    x = np.arange(nx) / cells; y = np.arange(nz) / cells; i, j = x.astype(int), y.astype(int); u, v = (x - i)[:, None], (y - j)[None, :]
    u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    return m[np.ix_(i, j)] * (1 - u) * (1 - v) + m[np.ix_(i + 1, j)] * u * (1 - v) + m[np.ix_(i, j + 1)] * (1 - u) * v + m[np.ix_(i + 1, j + 1)] * u * v

def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def land(t, folder):
    rid = t["region"]; rng = np.random.default_rng(8800 + rid); roads, places = read_map(rid, folder)
    trunk = np.array(t["pts"]); wide = t["width"] / 2 + .4
    lines = [(trunk, wide)] + [(r["p"], wide) for r in roads] + [(np.array(b), 4.0) for b in t["bypass"]]
    allp = np.vstack([l[0] for l in lines]); lo = np.floor((allp.min(0)[:2] - 420) / CELL) * CELL; hi = allp.max(0)[:2] + 420
    n = np.ceil((hi - lo) / CELL).astype(int) + 1; gx = lo[0] + np.arange(n[0]) * CELL; gz = lo[1] + np.arange(n[1]) * CELL
    X, Z = np.meshgrid(gx, gz, indexing="ij")
    # Smooth land through all road heights: a few sizes of blurred averages, coarse to fine.
    H = np.full(X.shape, allp[:, 2].mean())
    I = ((allp[:, :2] - lo) / CELL + .5).astype(int)
    from numpy.lib.stride_tricks import sliding_window_view as win
    def box(a, r):
        for ax in (0, 1):
            p = np.pad(a, [(r + 1, r) if k == ax else (0, 0) for k in (0, 1)], mode="edge"); c = np.cumsum(p, ax)
            a = (np.take(c, range(2 * r + 1, c.shape[ax]), ax) - np.take(c, range(0, c.shape[ax] - 2 * r - 1), ax)) / (2 * r + 1)
        return a
    for r in (40, 20, 10, 5, 2):
        w = np.zeros(X.shape); v = np.zeros(X.shape)
        np.add.at(w, (I[:, 0], I[:, 1]), 1.0); np.add.at(v, (I[:, 0], I[:, 1]), allp[:, 2] - H[I[:, 0], I[:, 1]])
        for _ in range(2): w = box(w, r); v = box(v, r)
        k = w * (2 * r + 1) ** 2; H = H + np.where(w > 1e-12, v / np.maximum(w, 1e-12), 0) * np.clip(k * .5, 0, 1)
    # Nearest road: distance beyond the paved edge, and its height.
    D = np.full(X.shape, 1e9); Y = H.copy()
    pad = {}   # half widths at bays, junctions and places
    def wider(road, m, half, w): 
        a = lines[road][1] if np.isscalar(lines[road][1]) else None
        if road not in pad: pad[road] = np.full(len(lines[road][0]), lines[road][1])
        i0, i1 = max(0, int((m - half) / 5)), int((m + half) / 5) + 1; pad[road][i0:i1] = np.maximum(pad[road][i0:i1], w)
    for m, _ in t["bays"]: wider(0, m, 60, 12.5)
    for i, r in enumerate(roads, 1):
        wider(r["start"][0], r["start"][1], 50, 13); wider(i, 10, 35, 13)
        if r["end"]: wider(r["end"][0], r["end"][1], 50, 13); wider(i, len(r["p"]) * 5 - 10, 35, 13)
        else: wider(i, len(r["p"]) * 5 - 45, 60, 13)
    for kind, road, m, side in places: wider(road, m, 40, 12)
    for i, (p, half) in enumerate(lines):
        hw = pad.get(i, np.full(len(p), half))
        for q, h in zip(p[::2], hw[::2]):
            a = np.maximum(((q[:2] - 150 - lo) / CELL).astype(int), 0); b = ((q[:2] + 150 - lo) / CELL).astype(int) + 1
            sl = (slice(a[0], b[0]), slice(a[1], b[1])); d = np.maximum(0, np.hypot(X[sl] - q[0], Z[sl] - q[1]) - h)
            near = d < D[sl]; Y[sl] = np.where(near, q[2], Y[sl]); D[sl] = np.where(near, d, D[sl])
    D = np.minimum(D, 400)
    amp, size, sharp, rise = HILL[rid]
    f = noise(rng, X.shape, size / CELL) * .72 + noise(rng, X.shape, size / 2.6 / CELL) * .36
    ridge = 1 - np.abs(noise(rng, X.shape, size * .8 / CELL)) * 2.2
    f = f * (1 - sharp * .6) + ridge * sharp * .55
    if rid == 7: f = np.round(f * 3.2) / 3.2 * .8 + f * .2      # flat-topped rock
    calm = np.ones(X.shape)
    for kind, road, m, side in places:
        p = lines[road][0]; q = p[min(len(p) - 1, int(m / 5)), :2]; calm = np.minimum(calm, .12 + .88 * smooth(45, 120, np.hypot(X - q[0], Z - q[1])))
    for r in roads:
        for e, at in ((r["start"], 0), (r["end"], -1)):
            if e: q = r["p"][at, :2]; calm = np.minimum(calm, .12 + .88 * smooth(60, 150, np.hypot(X - q[0], Z - q[1])))
        if r["scenery"] in FLAT:
            for q in r["p"][::8]:
                a = np.maximum(((q[:2] - 160 - lo) / CELL).astype(int), 0); b = ((q[:2] + 160 - lo) / CELL).astype(int) + 1
                sl = (slice(a[0], b[0]), slice(a[1], b[1])); calm[sl] = np.minimum(calm[sl], .25 + .75 * smooth(60, 160, np.hypot(X[sl] - q[0], Z[sl] - q[1])))
    G = H + f * amp * calm * smooth(6, rise * 2.2, D)
    G = Y * (1 - smooth(4, 34, D)) + G * smooth(4, 34, D) - .25 * (1 - smooth(4, 34, D))
    water = []
    if rid == 6:        # the sea lies right of the old coast road
        k = trunk[::4]; f0 = np.gradient(k[:, :2], axis=0); f0 /= np.hypot(*f0.T)[:, None]; best = np.full(X.shape, 1e9); S = np.zeros(X.shape)
        for q, v in zip(k, f0):
            d = np.hypot(X - q[0], Z - q[1]); lat = (X - q[0]) * -v[1] + (Z - q[1]) * v[0]; m = d < best; best = np.where(m, d, best); S = np.where(m, lat, S)
        sea = S > 0; G = np.where(sea, G * (1 - smooth(8, 70, D)) - 7 * smooth(8, 70, D), np.maximum(G, 8.5))
    # Lakes: a level stretch of a road named after water, on its free side.
    for ri, r in enumerate(roads, 1):
        R = WATER.get(r["scenery"])
        if not R: continue
        p = r["p"]; got = 0; m = 150
        spots = [q[2] for q in places if q[1] == ri]; joins = [e["start"][1] for e in roads if e["start"][0] == ri] + [e["end"][1] for e in roads if e["end"] and e["end"][0] == ri]
        while m < len(p) * 5 - 150 and got < 7:
            i = int(m / 5); w = p[max(0, i - int(R / 4)):i + int(R / 4), 2]; f1 = p[i + 4, :2] - p[i - 4, :2]; f1 /= np.hypot(*f1); ok = False
            if w.max() - w.min() < 5 and all(abs(m - x) > R * .75 + 25 for x in joins) and (r["bridge"] < 0 or abs(m - r["bridge"]) > R + 60):
                for side in (1, -1):
                    if any(abs(m - q[2]) < R * .75 + 25 and q[3] == side for q in places if q[1] == ri): continue
                    c = p[i, :2] + right(f1) * side * (wide + 13 + R * .62); far = min(np.hypot(*(l[0][::3, :2] - c).T).min() for k, l in enumerate(lines) if k != ri); own = np.hypot(*(p[:, :2] - c).T).min()
                    if far < R * .7 + wide + 14 or own < R * .62 + wide + 9: continue
                    lvl = w.min() - (1.1 if r["scenery"] != "dam" else 3.0); ang = math.atan2(f1[0], -f1[1])
                    u = (X - c[0]) * f1[0] + (Z - c[1]) * f1[1]; v = (X - c[0]) * -f1[1] + (Z - c[1]) * f1[0]; e = np.hypot(u / R, v / (R * .62))
                    G = np.where(e < .92, np.minimum(G, lvl - 2.5), G); ring = (e >= .92) & (np.maximum(np.abs(u) / (R * 1.1), np.abs(v) / (R * .7)) < 1.0 + 30 / R) & (D > 7)
                    G = np.where(ring, np.maximum(G, lvl + 1.0), G); water.append([round(float(c[0]), 1), round(float(c[1]), 1), round(R * 1.06, 1), round(R * .62 * 1.08, 1), round(ang, 3), round(float(lvl), 2), 1 if r["scenery"] in ("frozenlake",) else (2 if r["scenery"] == "swamp" else 0)]); ok = True; got += 1; break
            m += R * 2.4 if ok else 40
    # Streams under bridges.
    cut = [(trunk, a, b) for a, b in t["spans"]] + [(r["p"], r["bridge"] - 15, r["bridge"] + 15) for r in roads if r["bridge"] > 0]
    wet = np.zeros(X.shape, bool)
    for p, a, b in cut:
        i = int((a + b) / 10); q = p[i]; f1 = p[i + 4, :2] - p[i - 4, :2]; f1 /= np.hypot(*f1); L = (b - a) / 2
        u = (X - q[0]) * f1[0] + (Z - q[1]) * f1[1]; v = (X - q[0]) * -f1[1] + (Z - q[1]) * f1[0]
        inside = (np.abs(u) < L + 6) & (np.abs(v) < 112); wet |= inside & (np.abs(v) < 86); G = np.where(inside & (D > .5), np.minimum(G, q[2] - 5.5), G)
    # Cells the road strips draw themselves.
    hole = np.zeros((n[0], n[1]), bool); cd = np.minimum(np.minimum(D[:-1, :-1], D[1:, :-1]), np.minimum(D[:-1, 1:], D[1:, 1:]))
    cx, cz = X[:-1, :-1] + CELL / 2, Z[:-1, :-1] + CELL / 2
    for i, (p, half) in enumerate(lines):
        hw = pad.get(i, np.full(len(p), half))
        for q, h in zip(p, hw):
            c = ((q[:2] - lo) / CELL).astype(int); r = 2
            a = np.maximum(c - r, 0); b = np.minimum(c + r + 1, n - 1); sl = (slice(a[0], b[0]), slice(a[1], b[1]))
            dx = np.maximum(0, np.abs(cx[sl] - q[0]) - CELL / 2); dz = np.maximum(0, np.abs(cz[sl] - q[1]) - CELL / 2); hole[sl] |= np.hypot(dx, dz) < h + HOLE
    hole[:-1, :-1] |= wet[:-1, :-1] & wet[1:, 1:] & wet[1:, :-1] & wet[:-1, 1:]
    return G, hole, lo, n, water

def cliffs(G, t, folder, lo, n):
    """Cuts the drops and raises the walls listed in scripts/cliffs.gd."""
    s = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../scripts/cliffs.gd")).read()
    rows = {int(k): re.findall(r"\[(\d+),(\d+),(\d+),(-?\d+)\]", v) for k, v in re.findall(r"(\d+):\[\n(.*?)\n\]", s, re.S)}.get(t["region"], [])
    shape = {k: np.array([[float(x) for x in q] for q in re.findall(r"Vector2\(([-\d.]+),([-\d.]+)\)", re.search("const %s:.*" % k, s)[0])]) for k in ("DROP", "WALL")}
    roads, _ = read_map(t["region"], folder); lines = [np.array(t["pts"])] + [r["p"] for r in roads] + [np.array(b) for b in t["bypass"]]
    X, Z = np.meshgrid(lo[0] + np.arange(n[0]) * CELL, lo[1] + np.arange(n[1]) * CELL, indexing="ij")
    half = t["width"] / 2 - .5
    for road, a, b, drop in rows:
        road, a, b, drop = int(road), int(a), int(b), int(drop); p = lines[road]; i0, i1 = a // 5, b // 5 + 1; q = p[i0:i1]
        f = np.gradient(q[:, :2], axis=0); f /= np.hypot(*f.T)[:, None]
        lo2 = np.maximum(((q[:, :2].min(0) - 310 - lo) / CELL).astype(int), 0); hi2 = ((q[:, :2].max(0) + 310 - lo) / CELL).astype(int) + 1; sl = (slice(lo2[0], hi2[0]), slice(lo2[1], hi2[1]))
        x, z = X[sl], Z[sl]; dx, dz = x[..., None] - q[:, 0], z[..., None] - q[:, 1]; d = np.hypot(dx, dz); j = d.argmin(-1); pick = lambda v: np.take_along_axis(v, j[..., None], -1)[..., 0]
        lat = pick(dx) * -f[j, 1] + pick(dz) * f[j, 0]; d = np.maximum(0, pick(d) - half); s0 = (i0 + j) * 5
        rest = np.vstack([np.vstack([l[:max(0, i0 - 20)], l[i1 + 20:]]) if k == road else l for k, l in enumerate(lines)])[::2, :2]
        rest = rest[(np.abs(rest - q[:, :2].mean(0)).max(1) < 700)]; far = np.full(x.shape, 1e9)
        for o in np.array_split(rest, max(1, len(rest) // 100)):
            if len(o): far = np.minimum(far, np.hypot(x[..., None] - o[:, 0], z[..., None] - o[:, 1]).min(-1))
        w = smooth(0, 40, np.minimum(s0 - a, b - s0)) * smooth(28, 85, far) * (1 - np.where(lat * drop > 0, smooth(130, 300, d), smooth(85, 200, d))); down = lat * drop > 0
        T = q[j, 2] + np.where(down, np.interp(d, *shape["DROP"].T), np.interp(d, *shape["WALL"].T)); g = G[sl]
        G[sl] = g + (np.where(down, np.minimum(g, T), np.maximum(g, T)) - g) * w
    return G

def write(t, folder, out):
    G, hole, lo, n, water = land(t, folder); G = cliffs(G, t, folder, lo, n)
    v = (np.round(np.clip(G, -1500, 1500) * 10).astype(np.int32) * 2 + hole).astype("<i2").T   # rows along x
    raw = v.tobytes(); z = zlib.compress(raw, 9)
    L = ["class_name RoadLand%d" % t["region"], "extends RefCounted", "## Made by tools/maps/build_land.py. Do not edit by hand.",
         "const X := %.1f" % lo[0], "const Z := %.1f" % lo[1], "const W := %d" % n[0], "const H := %d" % n[1], "const RAW := %d" % len(raw),
         "## Water: [x, z, half length, half width, heading, level, 0 water 1 ice 2 swamp]", "const WATER: Array[Array] = %s" % json.dumps(water).replace(" ", ""),
         'const DATA := "%s"' % base64.b64encode(z).decode(), ""]
    open(os.path.join(folder, "land_%d.gd" % t["region"]), "w").write("\n".join(L))
    print("region", t["region"], "grid", n, "bytes", len(z), "heights %.0f to %.0f" % (G.min(), G.max()), "water", len(water), "holes %.0f%%" % (hole.mean() * 100), flush=True)
    if out:
        from PIL import Image
        gy, gx = np.gradient(G); s = np.clip(.62 + (gx - gy) * .035, 0, 1); a = (G - G.min()) / max(1, G.max() - G.min())
        im = np.stack([s * (90 + 150 * a), s * (130 + 90 * a), s * (80 + 130 * a)], -1); im[hole] = im[hole] * .5
        Image.fromarray(im.clip(0, 255).astype("uint8")).resize((G.shape[1] * 3, G.shape[0] * 3)).save("%s/land_%d.png" % (out, t["region"]))

if __name__ == "__main__":
    data = json.load(open(sys.argv[1])); only = [int(x) for x in sys.argv[3].split(",")] if len(sys.argv) > 3 else range(10)
    for i in only: write(data[i], sys.argv[2], sys.argv[4] if len(sys.argv) > 4 else None)
