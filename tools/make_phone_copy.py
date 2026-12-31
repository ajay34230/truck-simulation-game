#!/usr/bin/env python3
"""Makes the small phone copies of the owner's pictures and the free files (P02.2, P02.3, P02.5).

    python3 tools/make_phone_copy.py [names or folders ...]      # nothing named: everything that is missing
    python3 tools/make_phone_copy.py --again cabin                # make these again

What to make stands in docs/realism/PHONE_COPIES.csv: one line per copy with its master, maker, page and
licence. Masters are only read and never belong in this repository. Where they are:
    free:   free files (docs/realism/FREE_FILES.md)      BR_FREE  (folder with surfaces/, models/, ...)
    sky:    free skies (docs/realism/SKIES.md)           BR_SKY
    art:    the owner's 130 pictures and ten skies       BR_ART   (docs/source_art of the main branch)
    hd:     the owner's 44 HD pictures                   BR_HD    (repository beyond-roads-hd-assets)
    trees:  the owner's 60 trees                         BR_TREES
Needs numpy, scipy and Pillow. Each kind of copy is one function below.
"""
import csv, json, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from pack_plants import plants

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(HERE, "assets", "realism")
SHARED = "/mnt/project-files/truck-game"
ROOTS = {
    "free": os.environ.get("BR_FREE", SHARED + "/free-assets"),
    "sky": os.environ.get("BR_SKY", SHARED + "/hdri"),
    "art": os.environ.get("BR_ART", "/tmp/art/main/docs/source_art"),
    "hd": os.environ.get("BR_HD", "/home/claude/ajay34230/beyond-roads-hd-assets"),
    "trees": os.environ.get("BR_TREES", SHARED + "/pictures-from-ajay/trees"),
}


def master(name):
    root, path = name.split(":", 1)
    return os.path.join(ROOTS[root], path)


def load(path, mode="RGB"):
    return Image.open(path).convert(mode)


def settings(path, normal=False, alpha=False):
    """The import settings Godot needs, written before its first import: compressed in picture memory, with mipmaps."""
    if os.path.exists(path + ".import"):
        return
    with open(path + ".import", "w") as f:
        f.write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\n')
        f.write("compress/mode=2\n")
        f.write("compress/normal_map=%d\n" % (1 if normal else 2))
        f.write("mipmaps/generate=true\n")
        f.write("mipmaps/preserve_alpha_test_coverage=%s\n" % ("true" if alpha else "false"))
        f.write("process/fix_alpha_border=true\ndetect_3d/compress_to=0\n")


def save(image, path, **kw):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if path.endswith(".webp"):
        image.save(path, quality=kw.pop("quality", 90), method=5, exact=True)
    else:
        image.save(path)
    settings(path, **kw)
    return image.size


# ---- kinds -------------------------------------------------------------------------------------

def surface(src, out, size):
    """A free surface: colour, bumps, and one picture with shade, roughness and metal in its channels."""
    files = os.listdir(src)
    def find(*keys):
        for k in keys:
            for f in sorted(files):
                if k in f.lower() and f.lower().endswith((".jpg", ".png")):
                    return os.path.join(src, f)
        return None
    fit = lambda p, m: load(p, m).resize((size, size), Image.LANCZOS)
    colour = fit(find("_diff", "_color", "_col_", "_albedo"), "RGB")
    hole = find("_opacity")
    if hole:
        colour = colour.convert("RGBA"); colour.putalpha(fit(hole, "L"))
    save(colour, out + "_c.webp", alpha=bool(hole))
    save(fit(find("_nor_gl", "_normalgl"), "RGB"), out + "_n.webp", normal=True, quality=94)
    white = Image.new("L", (size, size), 255); black = Image.new("L", (size, size), 0)
    ao, rough, metal = find("_ao", "ambientocclusion"), find("_rough"), find("_metal")
    save(Image.merge("RGB", [fit(ao, "L") if ao else white, fit(rough, "L") if rough else white, fit(metal, "L") if metal else black]), out + "_orm.webp")
    return colour.size


def cut_sky(a):
    """1 where there is land, 0 where there is sky, soft at the edge. The sky is whatever joins the top edge and looks like it."""
    a = a.astype(float)
    top = np.median(a[:8], axis=(0, 1))
    slow = nd.gaussian_filter(a, (6, 6, 0))
    step = np.abs(a - slow).max(2)
    near = np.abs(a - top).max(2)
    blue = a[..., 2] - a[..., 0]
    sky = ((near < 34) & (blue > -6) & (step < 9))
    label, _ = nd.label(sky)
    keep = np.unique(label[0]); keep = keep[keep > 0]
    sky = np.isin(label, keep)
    sky = nd.binary_closing(sky, iterations=2, border_value=0) | sky
    for _ in range(3):                              # walk on to the real edge, held against the sky colour just above it
        idx = nd.distance_transform_edt(~sky, return_distances=False, return_indices=True)
        like = np.abs(a - slow_sky(a, sky)[tuple(idx)]).max(2) < 13
        sky = sky | (nd.binary_dilation(sky, iterations=6) & like)
    label, _ = nd.label(sky); keep = np.unique(label[0]); sky = np.isin(label, keep[keep > 0])
    land = ~sky
    label, n = nd.label(land)                       # drop specks that float in the sky
    size = nd.sum(land, label, range(1, n + 1))
    land = np.isin(label, [i + 1 for i, s in enumerate(size) if s > 400])
    land = nd.binary_fill_holes(land)
    land = nd.binary_erosion(land, iterations=1, border_value=1)
    return np.clip(nd.gaussian_filter(land.astype(float), 0.8) * 1.25 - 0.12, 0, 1)


def slow_sky(a, sky):
    """The sky's own colour, smoothed without the land."""
    w = nd.gaussian_filter(sky.astype(float), 4)[..., None]
    return nd.gaussian_filter(a * sky[..., None], (4, 4, 0)) / np.maximum(w, 1e-6)


def bleed(a, solid):
    """Colour of the nearest solid pixel everywhere else, so no pale rim shows."""
    idx = nd.distance_transform_edt(~solid, return_distances=False, return_indices=True)
    return a[tuple(idx)]


def far_view(src, out, size):
    """Land of a far view without its sky; the lowest rows fade out."""
    im = np.asarray(load(src)); alpha = cut_sky(im)
    colour = bleed(im, alpha > 0.97)
    rows = np.where((alpha > 0.5).sum(1) > 4)[0]
    top = max(0, rows[0] - 6)
    colour, alpha = colour[top:], alpha[top:].copy()
    fade = min(30, len(alpha) // 6)
    alpha[-fade:] *= np.linspace(1, 0, fade)[:, None]
    pic = np.dstack([colour, (alpha * 255)]).astype("uint8")
    im = Image.fromarray(pic, "RGBA")
    high = max(64, round(im.height * size / im.width / 4) * 4)
    return save(im.resize((size, high), Image.LANCZOS), out + ".webp", quality=92)


def glow(src, out, size):
    """Dust, smoke and rain on black: brightness becomes opacity, colour is scaled up to match."""
    a = np.asarray(load(src, "RGBA")).astype(float); own = a[..., 3] / 255
    rgb = a[..., :3]
    see = rgb.max(2) / 255
    see = np.clip((see - 0.03) / 0.97, 0, 1) * own
    lit = np.where(see[..., None] > 0.004, rgb / np.maximum(rgb.max(2, keepdims=True), 1) * 255, 200)
    im = Image.fromarray(np.dstack([lit, see * 255]).astype("uint8"), "RGBA")
    return save(im.resize((size, round(size * im.height / im.width / 4) * 4), Image.LANCZOS), out + ".webp")


def picture(src, out, size):
    im = Image.open(src); im = im.convert("RGBA" if im.mode in ("RGBA", "LA", "P") else "RGB")
    return save(im.resize((size, round(size * im.height / im.width / 4) * 4), Image.LANCZOS), out + ".webp", quality=92)


def read_hdr(path):
    raw = open(path, "rb").read(); at = raw.index(b"\n\n") + 2; end = raw.index(b"\n", at)
    head = raw[at:end].split(); h, w = int(head[1]), int(head[3]); p = end + 1
    d = np.frombuffer(raw, "uint8"); out = np.empty((h, w, 4), "uint8")
    if not (d[p] == 2 and d[p + 1] == 2):
        return decode(d[p:p + h * w * 4].reshape(h, w, 4))
    for y in range(h):
        p += 4
        for c in range(4):
            x = 0
            while x < w:
                n = int(d[p]); p += 1
                if n > 128: out[y, x:x + n - 128, c] = d[p]; p += 1; x += n - 128
                else: out[y, x:x + n, c] = d[p:p + n]; p += n; x += n
    return decode(out)


def decode(e):
    return e[..., :3].astype("float32") * np.where(e[..., 3:] > 0, np.exp2(e[..., 3:].astype("float32") - 136.0), 0)


def shrink(a, w, h):
    H, W = a.shape[:2]
    if (H, W) == (h, w): return a
    ch = [np.asarray(Image.fromarray(a[..., c]).resize((w, h), Image.BOX if W >= w else Image.BICUBIC)) for c in range(3)]
    return np.maximum(np.dstack(ch), 0)


def sky(src, out, size):
    """A sky for scripts/real_sky.gd. All skies get the same brightness (the game sets it by the hour). The sun is taken
    down to a cap, because the game's own lamp is the sun; the .json tells where it stands and how strong it was.
    The picture holds y = v / (1 + v) in sRGB, so bright and dark parts both fit into 8 bits."""
    a = shrink(read_hdr(src), size, size // 2); h, w = a.shape[:2]
    weigh = np.array([0.2126, 0.7152, 0.0722], "float32"); lum = a @ weigh
    solid = np.sin((np.arange(h) + 0.5) / h * np.pi)[:, None] * (2 * np.pi / w) * (np.pi / h)
    up = lum[:h // 2 + h // 40]
    scale = 0.35 / max(1e-6, float(np.median(lum[int(h * 0.12):int(h * 0.46)])))
    a = a * scale; lum = lum * scale; up = up * scale
    soft = nd.gaussian_filter(up, 1.5, mode=["nearest", "wrap"]); y, x = np.unravel_index(np.argmax(soft), up.shape)
    peak = float(up[y, x]); cap = min(peak, 9.0)
    keep = np.minimum(1, cap / np.maximum(lum, 1e-9))[..., None]
    sun = (a * (1 - keep) * solid[..., None]).sum((0, 1)); a = a * keep
    band = a[int(h * 0.44):int(h * 0.50)].mean(0)
    ring = [band[i * w // 16:(i + 1) * w // 16].mean(0).round(3).tolist() for i in range(16)]
    light = (a[:h // 2] * solid[:h // 2, :, None]).sum((0, 1)) / (solid[:h // 2].sum() * w)
    info = {"sun_yaw": round(float((x + 0.5) / w * 360), 1), "sun_height": round(float(90 - (y + 0.5) / h * 180), 1),
            "sun_colour": (sun / max(1e-9, sun.max())).round(3).tolist() if sun.max() > 0.01 else [],
            "sun_share": round(float(sun @ weigh) / float(light @ weigh) / np.pi, 3),
            "sky_light": light.round(3).tolist(), "horizon": ring}
    code = a / (1 + a); code = np.where(code <= 0.0031308, code * 12.92, 1.055 * np.power(np.maximum(code, 1e-9), 1 / 2.4) - 0.055)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    Image.fromarray((np.clip(code, 0, 1) * 255 + 0.5).astype("uint8")).save(out + ".webp", quality=99, method=5)
    if not os.path.exists(out + ".webp.import"):
        with open(out + ".webp.import", "w") as f:
            f.write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=0\nmipmaps/generate=false\ndetect_3d/compress_to=0\n')
    json.dump(info, open(out + ".json", "w"))
    return w, h


def cloud_layer(src, out, size):
    """The clouds of a free sky, seen as a flat layer from below: how white the sky is becomes how thick the cloud is."""
    a = read_hdr(src); h, w = a.shape[:2]
    y, x = np.mgrid[0:size, 0:size]; px, py = (x / (size - 1) * 2 - 1) * 2.4, (y / (size - 1) * 2 - 1) * 2.4
    v = np.arctan(np.hypot(px, py)) / np.pi * h; u = (np.arctan2(px, -py) / (2 * np.pi) % 1) * w
    c = np.dstack([nd.map_coordinates(a[..., i], [v, u], order=1, mode="wrap") for i in range(3)])
    white = c[..., 0] / np.maximum(c[..., 2], 1e-6); low, high = np.percentile(white, [35, 88]); t = np.clip((white - low) / (high - low), 0, 1); thick = t * t * (3 - 2 * t)
    lum = nd.gaussian_filter(c.mean(2), 1.0); lum = np.clip(0.86 * (lum / np.median(lum[thick > 0.4])) ** 0.4, 0.45, 1)
    thick = nd.gaussian_filter(thick, 1.0)
    pic = Image.fromarray((np.dstack([lum, lum, lum, thick]) * 255).astype("uint8"), "RGBA")
    return save(pic, out + ".webp", quality=92)


KINDS = {"cloud_layer": cloud_layer, "plants": lambda src, out, size: plants(src, out, size, save), "surface": surface, "far_view": far_view, "glow": glow, "picture": picture, "sky": sky}


def main(args):
    again = "--again" in args; names = [a for a in args if not a.startswith("--")]
    for row in csv.DictReader(open(os.path.join(HERE, "docs", "realism", "PHONE_COPIES.csv"), encoding="utf-8")):
        if names and not any(row["file"].startswith(n) for n in names): continue
        out = os.path.join(OUT, row["file"]); kind = row["kind"]
        if kind not in KINDS: continue
        first = out + {"surface": "_c.webp"}.get(kind, ".webp")
        if os.path.exists(first) and not again: continue
        src = master(row["master"])
        if not os.path.exists(src.split("|")[0]): print("MISSING master", row["master"]); continue
        print(row["file"], *KINDS[kind](src, out, int(row["size"])))


if __name__ == "__main__":
    main(sys.argv[1:])
