"""Packs cut-out tree pictures into one sheet per kind and measures them for scripts/picture_trees.gd.

python3 tools/trees/pack_trees.py <folder with one sub-folder of PNGs per kind>

Which kinds there are, how high they grow and how they are cut stands in tree_list.json next to this
file. A new kind needs a folder of transparent PNGs and one line in that list, nothing else.
Pictures: transparent PNG, one whole tree, trunk foot at the bottom edge, 1000 pixels high or more if possible.
"""
import glob, json, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "assets", "trees")
PAD = 8
LONGEST = 1024  # px, higher pictures are made smaller


def clean(path):
    """Hard enough edge for the game, and the leaf colour spread under it, so no halo shows."""
    im = Image.open(path).convert("RGBA")
    if im.height > LONGEST:
        im = im.resize((round(im.width * LONGEST / im.height), LONGEST), Image.LANCZOS)
    px = np.asarray(im).astype(np.float32) / 255.0
    a = px[..., 3]
    solid = a > 0.93
    near = ndimage.distance_transform_edt(~solid, return_distances=False, return_indices=True)
    rgb = px[near[0], near[1], :3]
    keep = np.clip((a[..., None] - 0.93) / 0.07, 0, 1)
    rgb = rgb * (1 - keep) + px[..., :3] * keep
    a = np.clip((a - 0.22) / 0.56, 0, 1)
    # Crumbs of the cut-out that hang in the air.
    lab, n = ndimage.label(a > 0.4)
    size = ndimage.sum(np.ones_like(a), lab, range(1, n + 1))
    for k, s in enumerate(size):
        if s < 14:
            a[ndimage.binary_dilation(lab == k + 1)] = 0
    ys, xs = np.nonzero(a > 0.3)
    box = slice(ys.min(), ys.max() + 1), slice(xs.min(), xs.max() + 1)
    return np.dstack([rgb, a])[box]


def runs(row):
    d = np.diff(np.concatenate([[0], (row > 0.5).astype(int), [0]]))
    return list(zip(np.nonzero(d == 1)[0], np.nonzero(d == -1)[0]))


def stems(px, stout, split):
    """Follows the trunk from the foot upwards until it disappears in the crown.
    Returns one or more lists of [x, y, half width] in pixels, y counted from the ground."""
    a = px[..., 3]; h = a.shape[0]
    foot = max(runs(a[h - 6]), key=lambda r: r[1] - r[0])
    thick = np.median([max((r[1] - r[0] for r in runs(a[h - 1 - k]) if r[1] > foot[0] and r[0] < foot[1]), default=foot[1] - foot[0]) for k in range(6, max(12, h // 14))])
    live = [[[(foot[0] + foot[1]) / 2, 0, (foot[1] - foot[0]) / 2]]]; done = []
    for y in range(4, h, 2):
        grown = []
        for path in live:
            x, _, r = path[-1]
            hits = [q for q in runs(a[h - 1 - y]) if q[1] > x - r - 1 and q[0] < x + r + 1 and q[1] - q[0] > max(2.5, thick * 0.22)]
            if split and len(hits) == 2 and all(q[1] - q[0] < thick * stout for q in hits) and y > h * 0.12:
                for q in hits: grown.append(path + [[(q[0] + q[1]) / 2, y, (q[1] - q[0]) / 2]])
                continue
            hits = [q for q in hits if q[1] - q[0] < thick * (stout if y > h * 0.10 else 2.6)]
            if len(hits) != 1: done.append(path); continue
            q = hits[0]; path.append([(q[0] + q[1]) / 2, y, (q[1] - q[0]) / 2]); grown.append(path)
        live = grown
        if not live: break
    done = [p for p in done + live if len(p) > 3]
    done.sort(key=lambda p: -p[-1][1])
    if split:  # a short branch is no stem of its own
        done = [p for p in done if p[-1][1] > h * 0.35][:2] or done[:1]
    else: done = done[:1]
    out = []
    for p in done:
        p = np.array(p, dtype=float)
        for c in (0, 2): p[:, c] = ndimage.gaussian_filter1d(p[:, c], 3, mode="nearest")
        pick = np.unique(np.linspace(0, len(p) - 1, 9 if split else 6).round().astype(int))
        out.append(p[pick])
    return out


def pieces(px, paths, count, rng):
    """Cuts the crown into round pieces that together cover it: [stem, x, y, half width, half height]."""
    a = px[..., 3]; h = a.shape[0]
    ys, xs = np.nonzero(a > 0.45); up = h - 1 - ys
    start = min(p[-1][1] for p in paths)
    crown = up > start - 4
    for p in paths:  # the stem itself is drawn on its own
        r = np.interp(up, p[:, 1], p[:, 2]); cx = np.interp(up, p[:, 1], p[:, 0])
        crown &= ~((up < p[-1][1] - 2) & (np.abs(xs - cx) < r + 2))
    pts = np.stack([xs[crown], up[crown]], 1).astype(float)
    owner = np.argmin([np.hypot(pts[:, 0] - p[-1][0], pts[:, 1] - p[-1][1]) for p in paths], 0)
    out = []
    for k, p in enumerate(paths):
        own = pts[owner == k]
        if len(own) < 50: continue
        n = max(1, round(count / len(paths)))
        mid = own[rng.choice(len(own), n, replace=False)]
        for _ in range(25):
            near = np.argmin(((own[:, None] - mid[None]) ** 2).sum(2), 1) if len(own) * n < 4e6 else np.argmin([((own - m) ** 2).sum(1) for m in mid], 0)
            mid = np.array([own[near == j].mean(0) if (near == j).any() else mid[j] for j in range(n)])
        for j in range(n):
            q = own[near == j]
            if len(q) < 20: continue
            lo, hi = q.min(0), q.max(0); c = (lo + hi) / 2; half = (hi - lo) / 2
            # An ellipse that holds the piece: grow until nearly every pixel is inside.
            grow = np.quantile(np.hypot(*((q - c) / np.maximum(half, 1)).T), 0.985)
            half = half * max(1.0, grow) + 3
            out.append([k, *c, *half])
    return out


def main(src):
    os.makedirs(OUT, exist_ok=True)
    kinds = json.load(open(os.path.join(HERE, "tree_list.json"))); data = {}
    for name, how in kinds.items():
        files = sorted(glob.glob(os.path.join(src, how["folder"], "*.png")))
        if not files: print("no pictures for", name); continue
        px = [clean(f) for f in files]; tall = max(p.shape[0] for p in px)
        cols = how.get("columns", 5); rows = -(-len(px) // cols)
        cw = [max(p.shape[1] for p in px[c::cols]) + PAD * 2 for c in range(cols) if px[c::cols]]
        rh = [max(p.shape[0] for p in px[r * cols:(r + 1) * cols]) + PAD * 2 for r in range(rows)]
        size = [4 * -(-sum(cw) // 4), 4 * -(-sum(rh) // 4)]
        sheet = np.zeros((size[1], size[0], 4), np.float32); trees = []
        for i, p in enumerate(px):
            x0 = sum(cw[:i % cols]) + PAD; y0 = sum(rh[:i // cols]) + PAD; h, w = p.shape[:2]
            cell = np.pad(p, ((PAD, PAD), (PAD, PAD), (0, 0)), mode="edge"); cell[..., 3] = np.pad(p[..., 3], PAD)
            sheet[y0 - PAD:y0 + h + PAD, x0 - PAD:x0 + w + PAD] = cell
            rng = np.random.default_rng(i + 7)
            paths = stems(p, how.get("stout", 1.9), how.get("stems", 1) > 1)
            cut = pieces(p, paths, how.get("pieces", 9), rng)
            trees.append({"at": [x0, y0, w, h], "stems": [[[round(float(v), 1) for v in q] for q in s] for s in paths],
                          "pieces": [[int(c[0])] + [round(float(v), 1) for v in c[1:]] for c in cut]})
            print(name, os.path.basename(files[i]), "stems", [len(s) for s in paths], "up to", [int(s[-1][1]) for s in paths], "of", h, "pieces", len(cut))
        # Colour behind the cut-outs, so small mipmaps stay leaf coloured.
        solid = sheet[..., 3] > 0; near = ndimage.distance_transform_edt(~solid, return_distances=False, return_indices=True)
        sheet[..., :3] = sheet[near[0], near[1], :3]
        Image.fromarray((sheet * 255 + 0.5).astype(np.uint8)).save(os.path.join(OUT, name + ".png"), optimize=True)
        data[name] = {"height": how["height"], "tall": tall, "size": size, "trees": trees}
        print(name, "sheet", size)
    with open(os.path.join(OUT, "trees.json"), "w") as f: json.dump(data, f, separators=(",", ":"))


if __name__ == "__main__": main(sys.argv[1])
