#!/usr/bin/env python3
"""Lays ten new roads round each region's old main road, so every region is one connected map.

    godot --headless --path . --script res://tools/maps/dump_trunks.gd -- /tmp/trunks.json
    python3 tools/maps/build_maps.py /tmp/trunks.json scripts/maps        # needs numpy, Pillow for pictures

Deterministic: the same input gives the same maps. Rules every road must meet are at the
end (check). Nothing here runs on the phone; the game only reads scripts/maps/map_N.gd.
"""
import base64, heapq, json, math, sys, os
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from map_data import R, TRUNK, LINKS

STEP = 20.0          # stored spacing; the game makes 5 m samples from it
CELL = 30.0
CLEAR = 72.0         # wanted distance between centre lines
MIN_CLEAR = 58.0     # least allowed, away from a shared junction
MIN_R = 26.0
RUN_R = 34.0
PAD = 40.0           # flat and nearly straight, either side of a junction
BENDS = {"straight": (0, 600), "sweep": (55, 620), "wavy": (34, 270), "hairpin": (62, 330), "lane": (16, 150)}
HILLS = {"mountain": 1.0, "desert": .8, "city": .6, "forest": .9, "snow": 1.0, "rural": .7, "coast": .8, "canyon": 1.0, "industrial": .6, "tropical": 1.0}

def norm(v): return v / max(1e-9, float(np.hypot(*v)))
def right(f): return np.array([-f[1], f[0]])   # (x, z), forward -z: right is +x

def resample(p, step):
    d = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
    n = max(2, int(round(d[-1] / step)) + 1)
    s = np.linspace(0, d[-1], n)
    return np.stack([np.interp(s, d, p[:, k]) for k in range(p.shape[1])], 1)

def fine(p):
    """5 m samples exactly as open_road.gd makes them: Catmull-Rom, then even spacing."""
    q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    a, b, c, d = q[:-3], q[1:-2], q[2:-1], q[3:]
    t = np.array([0, .25, .5, .75])[None, :, None]
    a, b, c, d = (x[:, None, :] for x in (a, b, c, d))
    o = .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)
    return resample(np.vstack([o.reshape(-1, p.shape[1]), p[-1:]]), 5.0)

def bend(p):
    """Tightest radius of a coarse line, quickly."""
    d = np.diff(p, axis=0); h = np.unwrap(np.arctan2(d[:, 0], -d[:, 1])); return STEP / max(1e-6, np.abs(np.diff(h)).max())

def headings(p):
    d = np.gradient(p[:, :2], axis=0)
    return np.unwrap(np.arctan2(d[:, 0], -d[:, 1]))

def radius(p):
    h = headings(p); k = np.abs(np.gradient(h)) / 5.0
    return 1 / np.maximum(k, 1e-6)

class Road:
    def __init__(s, pts, name=None):
        s.p = pts                      # 5 m samples: x, z, y
        s.len = (len(pts) - 1) * 5.0
        s.joins = []                   # (s, side, other road) of roads that start or end here
        s.places = []
        s.bridge = None
        s.name = name
        s.gate = -1
        s.h = headings(pts)
    def at(s, m):
        i = int(np.clip(round(m / 5), 0, len(s.p) - 1)); return s.p[i]
    def fwd(s, m):
        i = int(np.clip(round(m / 5), 0, len(s.p) - 1)); return np.array([math.sin(s.h[i]), -math.cos(s.h[i])])

class Region:
    def __init__(g, t):
        g.id = t["region"]; g.t = t
        g.grade = t["grade"]; g.rng = np.random.default_rng(4100 + g.id)
        g.trunk = Road(np.array(t["pts"])); g.roads = [g.trunk]
        z = g.trunk.p
        k = 160 // 2
        pad = np.vstack([np.repeat(z[:1], k, 0) + 0, z, np.repeat(z[-1:], k, 0)])
        c = np.cumsum(np.vstack([np.zeros((1, 3)), pad]), 0)
        g.axis = (c[2 * k:-1] - c[:-2 * k - 1])[: len(z)] / (2 * k)
        room = np.array([2300, 5200]); lo = z.min(0)[:2] - room; hi = z.max(0)[:2] + room
        g.lo = lo; g.n = np.ceil((hi - lo) / CELL).astype(int)
        gx, gz = np.meshgrid(np.arange(g.n[0]), np.arange(g.n[1]), indexing="ij")
        g.cells = np.stack([gx, gz], -1) * CELL + lo + CELL / 2
        g.near = np.full(g.n, 1e9)
        g.mark(g.trunk)
        g.free = [b for b in t["bays"]]

    def mark(g, road):
        # Distance from every cell to the nearest road.
        for q in road.p[::4, :2]:
            i = ((q - g.lo) / CELL).astype(int); r = 14
            a = np.maximum(i - r, 0); b = np.minimum(i + r + 1, g.n)
            sub = g.cells[a[0]:b[0], a[1]:b[1]] - q
            w = g.near[a[0]:b[0], a[1]:b[1]]
            np.minimum(w, np.hypot(sub[..., 0], sub[..., 1]), out=w)

    def point(g, u, v):
        n = len(g.axis) - 1; i = int(np.clip(round(u * n), 0, n)); j = min(n, i + 10); i0 = max(0, i - 10)
        f = norm(g.axis[j, :2] - g.axis[i0, :2])
        return g.axis[i, :2] + right(f) * v + f * ((u - np.clip(u, 0, 1)) * n * 5)

    def search(g, a, b, weight, ends):
        n0, n1 = g.n
        A = int((a[0] - g.lo[0]) // CELL) * n1 + int((a[1] - g.lo[1]) // CELL); B = int((b[0] - g.lo[0]) // CELL) * n1 + int((b[1] - g.lo[1]) // CELL)
        free = g.near >= CLEAR + 12
        for e in ends: free |= (g.near >= 44) & (np.hypot(g.cells[..., 0] - e[0], g.cells[..., 1] - e[1]) < 105)
        free[0] = free[-1] = False; free[:, 0] = free[:, -1] = False; free[1] = free[-2] = False; free[:, 1] = free[:, -2] = False
        w = np.where(free, weight, 0.0).ravel().tolist()
        if w[B] == 0.0: return None
        bx, by = divmod(B, n1); best = {A: 0.0}; back = {}; heap = [(0.0, A)]; done = set()
        steps = [(i * n1 + j, math.hypot(i, j)) for i in range(-2, 3) for j in range(-2, 3) if (i or j) and math.gcd(i, j) == 1]
        while heap:
            _, c = heapq.heappop(heap)
            if c == B: break
            if c in done: continue
            done.add(c); at = best[c]
            for k, d in steps:
                e = c + k; x = w[e]
                if x == 0.0: continue
                cost = at + d * x
                if cost < best.get(e, 1e18):
                    best[e] = cost; back[e] = c; q, r = divmod(e, n1)
                    heapq.heappush(heap, (cost + math.hypot(q - bx, r - by), e))
        if B not in back: return None
        path = [B]
        while path[-1] != A: path.append(back[path[-1]])
        return np.array([g.cells[divmod(c, n1)] for c in path[::-1]])

    def room(g, p, start, reach=520):
        d = np.hypot(g.cells[..., 0] - p[0], g.cells[..., 1] - p[1])
        far = np.hypot(g.cells[..., 0] - start[0], g.cells[..., 1] - start[1])
        v = np.where((d < reach) & (g.near > 110), np.minimum(g.near, 230) - d * .2 - np.abs(far - 760) * .5, -1e9); return g.cells[np.unravel_index(np.argmax(v), v.shape)]

    def snap(g, p):
        """The nearest cell with room round it."""
        d = np.hypot(g.cells[..., 0] - p[0], g.cells[..., 1] - p[1]); d[g.near < 125] = 1e9; d[:3] = d[-3:] = 1e9; d[:, :3] = d[:, -3:] = 1e9
        return g.cells[np.unravel_index(np.argmin(d), d.shape)]

    def noise(g, seed, scale=7):
        r = np.random.default_rng(seed); m = r.random((g.n[0] // scale + 3, g.n[1] // scale + 3))
        x = np.arange(g.n[0]) / scale; y = np.arange(g.n[1]) / scale
        i, j = x.astype(int), y.astype(int); u, v = (x - i)[:, None], (y - j)[None, :]
        u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
        return (m[np.ix_(i, j)] * (1 - u) * (1 - v) + m[np.ix_(i + 1, j)] * u * (1 - v) + m[np.ix_(i, j + 1)] * (1 - u) * v + m[np.ix_(i + 1, j + 1)] * u * v)

    def ways(g, start, end, via, seed):
        """The rough way through the free land, found once; lay() shapes it."""
        rng = np.random.default_rng(seed); weight = 1 + 1.6 * g.noise(seed)
        legs = [start[0] + start[1] * 80] + [v + (rng.normal(0, 45, 2) if end is not None else 0) for v in via]; ends = [start[0], legs[0]]
        if end is not None: legs.append(end[0] + end[1] * 80); ends += [end[0], legs[-1]]
        path = []
        for a, b in zip(legs[:-1], legs[1:]):
            leg = g.search(a, b, weight, ends)
            if leg is None: return None
            path.append(leg if not path else leg[1:])
        return np.vstack(path)

    def lay(g, start, end, mid, bends, seed):
        """start, end = (point, outward direction) or None for a free end. Returns 20 m points or a reason."""
        rng = np.random.default_rng(seed)
        q = resample(mid, 40.0); amp, wave = BENDS[bends]; amp *= rng.uniform(.7, 1.1)
        if amp and len(q) > 6:
            for _ in range(5): q[1:-1] = (q[:-2] + 2 * q[1:-1] + q[2:]) / 4
            q = resample(q, 20.0); f = np.gradient(q, axis=0); f /= np.maximum(1e-6, np.hypot(*f.T))[:, None]
            s = np.arange(len(q)) * 20.0; L = s[-1]
            w = np.clip(np.minimum(s, L - s) / 160.0, 0, 1) if end is not None else np.minimum(1, s / 160.0)
            ph = rng.uniform(0, 6.28); wob = np.sin(2 * math.pi * s / (wave * rng.uniform(.85, 1.2)) + ph + .8 * np.sin(s / 410 + ph))
            q = q + np.stack([-f[:, 1], f[:, 0]], 1) * (amp * w * wob)[:, None]
        # Drive a point along that way with a limited turning circle: every bend is then drivable.
        line = np.vstack([start[0], start[0] + start[1] * 60, resample(q, 20.0)[(0 if len(q) else 0):]] + ([end[0] + end[1] * 60, end[0] - end[1] * 40] if end is not None else []))
        line = resample(line, 10.0); at = start[0].astype(float).copy(); h = math.atan2(start[1][0], -start[1][1]); k = 0.0; i = 0; out = [at.copy()]
        goal = end[0] if end is not None else line[-1]; look = 7
        for n in range(6000):
            j = i + int(np.argmin(np.hypot(*(line[i:i + 16] - at).T))); i = j; aim = line[min(len(line) - 1, i + look)] - at
            want = math.atan2(aim[0], -aim[1]); turn = (want - h + math.pi) % (2 * math.pi) - math.pi
            if n < 8: turn = 0.0
            k += float(np.clip(np.clip(2 * math.sin(np.clip(turn, -1.5, 1.5)) / 70.0, -1 / RUN_R, 1 / RUN_R) - k, -.009, .009))
            h += k * 5; at = at + np.array([math.sin(h), -math.cos(h)]) * 5; out.append(at.copy())
            if end is not None and (goal - at) @ -end[1] <= 0 and np.hypot(*(goal - at)) < 40: break
            if end is None and np.hypot(*(goal - at)) < 12: break
        else: return "lost"
        full = np.array(out)
        if end is not None:
            miss = goal - full[-1]; s = np.arange(len(full))[::-1] * 5.0
            if np.hypot(*miss) > 9: return "misses"
            full = full + miss * (np.clip(1 - s / 220.0, 0, 1) ** 2 * (3 - 2 * np.clip(1 - s / 220.0, 0, 1)))[:, None]
            if abs((h - math.atan2(-end[1][0], end[1][1]) + math.pi) % (2 * math.pi) - math.pi) > .2: return "crooked"
        full = resample(full, STEP); r = fine(full)
        if radius(r)[2:-2].min() < MIN_R: return "too tight %d" % radius(r)[2:-2].min()
        # Clear of itself and of every other road, except round its own two junctions.
        p = r[::2, :2]; d = np.hypot(p[:, None, 0] - p[None, :, 0], p[:, None, 1] - p[None, :, 1])
        i = np.arange(len(p)); far = np.abs(i[:, None] - i[None, :]) * 10 > 190
        if (d[far] < MIN_CLEAR).any(): return "meets itself"
        away = np.minimum(np.hypot(*(p - start[0]).T), np.hypot(*(p - end[0]).T) if end is not None else 1e9)
        for o in g.roads:
            t = o.p[::2, :2]; d = np.hypot(p[:, None, 0] - t[None, :, 0], p[:, None, 1] - t[None, :, 1]).min(1)
            if (d[away > 95] < MIN_CLEAR).any() or (d < np.minimum(MIN_CLEAR, away * .55 - 6)).any(): return "too near " + (o.name[0] if o.name else "main")
        return full

    def spot(g, road, frac, side, near=.16, taken=()):
        """A straight place on a road where another road can join it, away from others."""
        best = None
        for m in np.arange(math.ceil(max(170, (frac - near) * road.len) / 5) * 5, min(road.len - 170, (frac + near) * road.len), 5):
            if any(abs(m - j[0]) < 230 for j in road.joins) or any(q is not None and abs(m - q) < 235 for q in taken): continue
            i = int(m / 5); w = road.h[i - 9:i + 10]; dev = np.abs(w - road.h[i]).max()
            if dev > math.radians(9) or np.abs(road.p[i - 7:i + 8, 2] - road.p[i, 2]).max() > .03: continue
            out = road.p[i, :2] + right(road.fwd(m)) * side * 90
            c = ((out - g.lo) / CELL).astype(int)
            if g.near[tuple(c)] < 70: continue
            score = dev * 6 + abs(m / road.len - frac)
            if best is None or score < best[0]: best = (score, m)
        return None if best is None else best[1]

    def heights(g, r, y0, y1, flats, seed, hills):
        """Grade first, then height, so no part is steeper than the region allows."""
        rng = np.random.default_rng(seed); n = len(r); s = np.arange(n) * 5.0; L = s[-1]
        lim = min(.088, max(.03, g.grade * .92)); a, b = rng.uniform(0, 6.28, 2)
        shape = .62 * np.sin(s / rng.uniform(260, 430) + a) + .30 * np.sin(s / rng.uniform(95, 140) + b)
        mask = np.ones(n)
        for m, half in flats: mask *= np.clip((np.abs(s - m) - half) / 55.0, 0, 1)
        if y1 is None: y1 = y0 + float(np.clip(rng.normal(0, .35), -.6, .6)) * lim * L * .5
        lo, hi = -3.0, 3.0
        def rise(k): return np.clip((shape * hills + k) * lim, -lim, lim) * mask
        for _ in range(50):
            k = (lo + hi) / 2
            if rise(k)[:-1].sum() * 5 < y1 - y0: lo = k
            else: hi = k
        gr = rise(k)
        if abs(gr[:-1].sum() * 5 - (y1 - y0)) > .2: return None
        return y0 + np.concatenate([[0], np.cumsum(gr[:-1] * 5)])

    def add(g, name, frm, to, via, pads, tries=48, least=0):
        """frm/to: ("T", bay order, side) or (road index, fraction, side). pads: wanted joins on it."""
        def end(e):
            if e is None: return None
            if e[0] == "T":
                m, h = g.t["bays"][e[1]]; road = g.trunk
            elif e[0] == "P": road, m = g.roads[e[1]], e[3]
            else:
                road = g.roads[e[0]]; m = g.spot(road, e[1], e[2])
                if m is None: return "no"
            return (road.at(m)[:2].copy(), right(road.fwd(m)) * e[2], road, m, e[2])
        a, b = end(frm), end(to)
        if a == "no" or b == "no": return "no straight spot"
        why = []; mid = None
        for n in range(tries):
            seed = 1000 * g.id + 97 * len(g.roads) + n * 7919
            if n % 12 == 0:
                pts = [g.point(*v) for v in via]
                if b is None and not least: pts[-1] = g.room(pts[-1], a[0])
                if least: pts = [g.snap(p) for p in pts]
                mid = g.ways(a, b, pts, seed)
            if mid is None: why.append("no way"); break
            r = g.lay(a, b, mid, name[4], seed)
            if isinstance(r, str): why.append(r); continue
            f = fine(r)
            if (len(f) - 1) * 5 < (least or (640 if b is None else 520)): why.append("short"); continue
            road = Road(np.column_stack([f, np.zeros(len(f))]), name)
            ok = []
            for p in pads: ok.append(g.spot(road, *p, taken=ok))
            if any(o is None for o in ok): why.append("pads"); continue
            flats = [(0, 45), (road.len, 45 if b else 70)] + [(o, PAD) for o in ok]
            y0 = a[2].at(a[3])[2]; y1 = b[2].at(b[3])[2] if b else None
            y = g.heights(f, y0, y1, flats, seed, .55 + .45 * (g.grade > .05))
            if y is None: why.append("steep"); continue
            # Stored line carries the height too.
            road.p[:, 2] = y; s = np.linspace(0, len(f) - 1, len(r))
            road.line = np.column_stack([r, np.interp(s, np.arange(len(f)), y)])
            road.spare = [(m, p[1]) for m, p in zip(ok, pads)][1:] if len(pads) == 3 else []
            g.roads.append(road); road.flats = flats; g.mark(road)
            i = len(g.roads) - 1
            a[2].joins.append((a[3], a[4], i, 0)); road.start = (g.roads.index(a[2]), a[3], a[4])
            road.end = None
            if b: b[2].joins.append((b[3], b[4], i, 1)); road.end = (g.roads.index(b[2]), b[3], b[4])
            return i
        return ", ".join("%s x%d" % (k, why.count(k)) for k in dict.fromkeys(why))

def layouts(bays, region, attempt):
    """Topologies for one side, as (from, to, via, pads) with road numbers counted from the first one laid."""
    j = np.random.default_rng(region * 10 + attempt * 1000 + 5)
    n = len(bays); a, b, c = bays[0], bays[n // 2], bays[-1]
    w1 = j.uniform(480, 640); w2 = w1 + j.uniform(420, 560)
    return a, b, c, w1, w2, j

START = {0: 120}   # the first layout that works, where the early ones fail

def build(t, log):
    first = int(os.environ.get("FIRST_TRY", START.get(t["region"], 0)))
    for attempt in range(first, first + 120):
        g = Region(t); bays = list(range(len(t["bays"]))); L = t["length"]; u = lambda k: t["bays"][k][0] / L
        ok = True; names = R[g.id]
        sides = [(1, names[:5]), (-1, names[5:])]
        if g.id == 6: sides = [(-1, names)]
        for side, nm in sides:
            first = len(g.roads)
            j = np.random.default_rng(g.id * 10 + attempt * 1000 + (side + 1))
            w1 = j.uniform(450, 640) + (130 if g.id in (2, 5, 8) else 0); w2 = w1 + j.uniform(400, 560); w3 = w2 + j.uniform(520, 800); v = lambda x: x * side
            pick = sorted(j.choice(bays, 3, replace=False)) if len(bays) > 3 else bays
            if g.id == 6:
                k = sorted(j.choice(bays, 6, replace=False))
                plan = [(0, ("T", k[0], side), ("T", k[2], side), [(u(k[0]) + .03, v(w1)), (u(k[2]) - .03, v(w1))], [(.3, side), (.55, -side), (.78, side)]),
                        (1, ("T", k[1], side), (first, .55, -side), [], []),
                        (2, ("T", k[3], side), ("T", k[5], side), [(u(k[3]) + .03, v(w1)), (u(k[5]) - .03, v(w1))], [(.25, side), (.5, -side), (.75, side)]),
                        (3, ("T", k[4], side), (first + 2, .5, -side), [], []),
                        (4, (first, .3, side), (first + 2, .75, side), [(u(k[0]) + .1, v(w2)), (.5, v(w2 + 60)), (u(k[5]) - .1, v(w2))], [(.2, side), (.38, -side), (.6, -side), (.5, side), (.8, side)]),
                        (5, (first, .78, side), (first + 4, .38, -side), [], []),
                        (6, (first + 2, .25, side), (first + 4, .6, -side), [], []),
                        (7, (first + 4, .2, side), None, [(.12, v(w3))], []),
                        (8, (first + 4, .5, side), None, [(.55, v(w3 + 150))], []),
                        (9, (first + 4, .8, side), None, [(.93, v(w3))], [])]
            else:
                a, b, c = pick; mid = (u(a) + u(c)) / 2
                # Loop beside the main road, a road across its middle, an outer road, two lanes.
                plan = [(0, ("T", a, side), ("T", c, side), [(u(a) + .05, v(w1)), (mid, v(w1 + j.uniform(-90, 90))), (u(c) - .05, v(w1))], [(.2, side), (.34, -side), (.5, -side), (.8, side)]),
                        (1, ("T", b, side), (first, .5, -side), [], []),
                        (2, (first, .2, side), (first, .8, side), [(mid - (u(c) - u(a)) * .22, v(w2)), (mid, v(w2 + j.uniform(0, 150))), (mid + (u(c) - u(a)) * .22, v(w2))], [(.5, side)] + ([(.17, side), (.83, side)] if len(bays) == 3 else [])),
                        (3, (first, .34, -side), None, [((u(a) + u(b)) / 2 + .01, v(w1 * .5))], []),
                        (4, (first + 2, .5, side), None, [(mid + j.uniform(-.12, .12), v(w3))], [])]
            for k, frm, to, via, pads in plan:
                got = g.add(nm[k], frm, to, via, pads)
                if isinstance(got, str): ok = False; log(f"  region {g.id} try {attempt}: {nm[k][0]}: {got}"); break
            if not ok: break
        if ok:
            ok = links(g, attempt, log)
        if ok:
            g.missing = 0; g.list = places(g)
            if g.missing == 0: return g
            log(f"  region {g.id} try {attempt}: places missing")
    raise SystemExit(f"region {t['region']}: no map found")

def links(g, attempt, log):
    """Two long roads to the neighbouring regions. With them a map takes 20 minutes or more to cross."""
    j = np.random.default_rng(g.id * 31 + attempt); bays = g.t["bays"]; L = g.t["length"]
    want = max(3000, (15800 - .8 * L) / 2)
    for tail, name in zip((1, 0), LINKS[g.id]):
        why = []; done = False; starts = []
        for bay in (range(len(bays) - 1, max(-1, len(bays) - 4), -1) if tail else range(min(3, len(bays)))):
            starts += [(("T", bay, sd), sd) for sd in ((-1,) if g.id == 6 else (1, -1)) if not any(m == bays[bay][0] and s == sd for m, s, _, _ in g.trunk.joins)]
        spare = [(float(r.at(m)[1]) * (1 if tail else -1), i, m, sd) for i, r in enumerate(g.roads[1:11], 1) for m, sd in r.spare if not any(abs(q[0] - m) < 200 for q in r.joins)]
        starts = [(("P", i, sd, m), 1 if i < 6 else -1) for _, i, m, sd in sorted(spare)] + starts
        # Else straight on across a junction of two side roads, the nearest to that end first.
        cross = [(float(g.roads[i].at(m)[1]) * (1 if tail else -1), i, m, -sd) for i in range(1, 11) for m, sd, _, _ in g.roads[i].joins if not any(q[0] == m and q[1] == -sd for q in g.roads[i].joins)]
        starts += [(("P", i, sd, m), 1 if i < 6 and g.id != 6 else -1) for _, i, m, sd in sorted(cross)]
        for frm, side in starts:
            for swing in (720, 560):
                if done: break
                way = 1 if tail else -1; edge = 1.0 if tail else 0.0; via = [] if g.id == 6 else [(edge - way * .02, side * j.uniform(330, 480))]
                for k in range(math.ceil(want / math.hypot(850, 2 * swing)) + (g.id == 6)):
                    via.append((edge + way * 850 / L * (k + .55), side * swing * (1 if k % 2 == 0 else -1) * j.uniform(.85, 1.1) if g.id != 6 else -(300 + (swing * 1.7 if k % 2 == 0 else 0))))
                got = g.add(name, frm, None, via, [], tries=24, least=want * .85)
                if isinstance(got, str): why.append(got)
                else: done = True; g.roads[got].gate = (g.id + (1 if tail else 9)) % 10
        if not done: log(f"  region {g.id} try {attempt}: {name[0]}: {why[:4]}"); return False
    return True

def places(g):
    """Puts each place beside its road, on a level and nearly straight stretch."""
    rng = np.random.default_rng(900 + g.id); out = []
    def put(ri, kind, want):
        road = g.roads[ri]; best = None
        if want == "end":
            road.places.append(road.len - 55); out.append((kind, ri, road.len - 55, 1)); return True
        y = road.p[:, 2]
        for m in np.arange(120, road.len - 120, 10):
            if any(abs(m - q[0]) < 125 for q in road.joins) or any(abs(m - q) < 170 for q in road.places): continue
            if ri == 0 and any(b[0] - 130 < m < b[1] + 130 for b in g.t["bridges"]): continue
            i = int(m / 5); dev = np.abs(road.h[i - 6:i + 7] - road.h[i]).max(); fall = abs(y[i + 6] - y[i - 6]) / 60
            if dev > math.radians(10) or fall > .05: continue
            sc = dev * 4 + fall * 12 + abs(m / road.len - want) * 1.5
            if best is None or sc < best[0]: best = (sc, m)
        if best is None: return False
        m = best[1]; f = right(road.fwd(m)); p = road.at(m)[:2]; room = []
        for sd in (1, -1):
            q = p + f * sd * 60; room.append(min(np.hypot(*(o.p[::4, :2] - q).T).min() if o is not road else 60 for o in g.roads))
        sd = 1 if room[0] >= room[1] - 5 else -1
        road.places.append(m); out.append((kind, ri, m, sd)); return True
    for ri, road in enumerate(g.roads[1:], 1):
        kinds = list(road.name[5])
        if road.end is None: put(ri, kinds.pop(), "end")
        for k, kind in enumerate(kinds):
            if not put(ri, kind, (k + 1) / (len(kinds) + 1)) and not put(ri, kind, .5): g.missing += 1
    used = {j[0] for j in g.trunk.joins}
    bays = [b[0] for b in g.t["bays"] if b[0] not in used]
    for kind, m in zip(TRUNK[g.id], bays):
        g.trunk.places.append(m); out.append((kind, 0, m, 1 if rng.random() < .5 else -1))
    # Every map has enough stops for the jobs with several of them.
    for kind, least in (("pump", 4), ("house", 4), ("dairy", 3), ("fuel_co", 1), ("feed_mill", 1), ("milk_plant", 1)):
        have = sum(1 for o in out if o[0] == kind); order = sorted(range(1, len(g.roads)), key=lambda i: len(g.roads[i].places) * 900 - g.roads[i].len)
        for ri in order:
            if have >= least: break
            if any(o[0] == kind and o[1] == ri for o in out): continue
            if put(ri, kind, rng.uniform(.25, .75)): have += 1
        if have < least: g.missing += 1
    return out

def bridges(g):
    # A stream under about half of the new roads, where the road is straight and free.
    for ri, road in enumerate(g.roads[1:], 1):
        if (ri + g.id) % 2: continue
        best = None
        for m in np.arange(200, road.len - 200, 10):
            if any(abs(m - q[0]) < 190 for q in road.joins) or any(abs(m - q) < 150 for q in road.places): continue
            i = int(m / 5); dev = np.abs(road.h[i - 8:i + 9] - road.h[i]).max()
            p = road.at(m)[:2]; f = right(road.fwd(m))
            if min(np.hypot(*(o.p[::4, :2] - (p + f * d)).T).min() for o in g.roads if o is not road for d in (-90, 0, 90)) < 85: continue
            if best is None or dev < best[0]: best = (dev, m)
        if best and best[0] < math.radians(12): road.bridge = best[1]

def pack(line):
    c = np.round(line * 100).astype(np.int64); d = np.diff(c, axis=0)
    assert np.abs(d).max() < 32000
    return base64.b64encode(c[0].astype("<i4").tobytes() + d.astype("<i2").tobytes()).decode()

def write(g, pl, folder):
    o = ["class_name RoadMap%d" % g.id, "extends RefCounted", "## Made by tools/maps/build_maps.py. Do not edit by hand.",
         "## start and end: [road, metres along it, side], or [] where the road ends at a place.", "const ROADS: Array[Dictionary] = ["]
    for r in g.roads[1:]:
        n = r.name; e = r.end
        o.append('\t{"name":"%s","hi":"%s","scenery":"%s","surface":"%s","bends":"%s","length":%d,"start":[%d,%d,%d],"end":%s,"bridge":%d,"gate":%d,"line":"%s"},' % (n[0], n[1], n[2], n[3], n[4], r.len, *r.start, "[%d,%d,%d]" % e if e else "[]", r.bridge or -1, r.gate, pack(r.line)))
    o[-1] = o[-1][:-1]; o += ["]", "## [kind, road (0 = the old main road), metres along it, side]", "const PLACES: Array[Array] = ["]
    o += ['\t["%s",%d,%d,%d]%s' % (k, r, m, s, "," if i < len(pl) - 1 else "") for i, (k, r, m, s) in enumerate(pl)] + ["]", "## The old main road, for menus and missions. The world builds the same road itself.", 'const MAIN: String = "%s"' % pack(g.trunk.p[::4]), ""]
    open(os.path.join(folder, "map_%d.gd" % g.id), "w").write("\n".join(o))

def picture(g, pl, path):
    from PIL import Image, ImageDraw
    a = np.vstack([r.p[:, :2] for r in g.roads]); lo = a.min(0) - 150; hi = a.max(0) + 150; k = 1500 / (hi - lo).max()
    im = Image.new("RGB", tuple(((hi - lo) * k)[::-1].astype(int)), "#e8e4d8"); d = ImageDraw.Draw(im)
    f = lambda q: ((q[1] - lo[1]) * k, (q[0] - lo[0]) * k)
    cols = ["#444"] + ["#c0392b", "#2874a6", "#1e8449", "#b9770e", "#6c3483"] * 2
    for i, r in enumerate(g.roads):
        d.line([f(q) for q in r.p[::3, :2]], fill=cols[i], width=5 if i == 0 else 3)
        if i: d.text(f(r.p[len(r.p) // 2]), "%s %.1fkm" % (r.name[0], r.len / 1000), fill="black")
    for kind, ri, m, s in pl:
        x, y = f(g.roads[ri].at(m)); d.ellipse([x - 4, y - 4, x + 4, y + 4], fill="#fff", outline="#000"); d.text((x + 6, y - 5), kind, fill="#555")
    im.save(path)

if __name__ == "__main__":
    data = json.load(open(sys.argv[1])); folder = sys.argv[2]; only = [int(x) for x in sys.argv[3].split(",")] if len(sys.argv) > 3 else range(10)
    os.makedirs(folder, exist_ok=True)
    for i in only:
        g = build(data[i], lambda m: None if len(sys.argv) < 5 else print(m)); pl = g.list; bridges(g); write(g, pl, folder)
        lens = [int(r.len) for r in g.roads]
        print("region", i, "roads", lens, "km %.1f" % (sum(lens) / 1000), "places", len(pl), "bridges", sum(r.bridge is not None for r in g.roads), "min radius %.0f" % min(radius(r.p)[3:-3].min() for r in g.roads[1:]), "grade %.3f" % max(np.abs(np.diff(r.p[:, 2])).max() / 5 for r in g.roads[1:]), flush=True)
        if len(sys.argv) > 4: picture(g, pl, "%s/map_%d.png" % (sys.argv[4], i))
