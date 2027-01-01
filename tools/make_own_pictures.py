#!/usr/bin/env python3
"""Light phone copies of the owner's pictures. The originals stay on branch main (assets/indian_png_pack).

    python3 tools/make_own_pictures.py FOLDER_WITH_ORIGINALS && godot --headless --editor --import --path . --quit
    python3 tools/make_own_pictures.py --settings && godot --headless --editor --import --path . --quit

Pictures that he wants untouched (his ZIP files of 31 December, 22:23: "Preserve filenames, dimensions, transparency") are copied into the
folder as they are, as .png; then only --settings is needed.

The kind is told by the start of the name, so new pictures with the same starts need no change here (shop_, hoarding_, wall_paint_,
poster_, truck_side_N with truck_back_N, bus_side_N). White paper round a board is cut off. All small signs share one sheet, sign_small.
"""
import glob, os, re, sys
import numpy as np
from PIL import Image, ImageFilter
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); out = os.path.join(root, "assets/realism/pictures"); paint = os.path.join(root, "assets/paintings")
MOST = {"shop": (1024, 256), "hoarding": (1024, 512), "wall_paint": (1024, 512), "poster": (256, 384), "fuel_station": (512, 512), "sign_direction": (512, 256), "sign_place": (512, 128)}
TRIM = ["sign_direction_green", "sign_place_name", "shop_tyre", "poster_fair"]
SMALL = [["sign_warning_set", ["curve_left", "curve_right", "steep", "narrow"]], ["sign_warning_set_2", ["cattle", "school", "breaker", "rocks"]], ["sign_rules_set", ["40", "60", "80", "no_horn"]]]

def trim(im):
    """Cuts the white paper round a board and fills what is left of it in the corners with the board's own edge colour."""
    a = np.asarray(im.convert("RGB")).astype(int); white = a.min(axis=2) > 246; h, w = white.shape
    # paper = white that reaches the picture's edge
    from collections import deque
    s = 4; g = white[::s, ::s]; gh, gw = g.shape; seen = np.zeros_like(g); q = deque()
    for y in range(gh):
        for x in range(gw):
            if (y in (0, gh-1) or x in (0, gw-1)) and g[y, x]: seen[y, x] = True; q.append((y, x))
    while q:
        y, x = q.popleft()
        for ny, nx in ((y+1, x), (y-1, x), (y, x+1), (y, x-1)):
            if 0 <= ny < gh and 0 <= nx < gw and g[ny, nx] and not seen[ny, nx]: seen[ny, nx] = True; q.append((ny, nx))
    paper = np.asarray(Image.fromarray((seen*255).astype("uint8")).resize((w, h), Image.NEAREST).filter(ImageFilter.MaxFilter(9))) > 0
    rows = np.where(paper.mean(axis=1) < 0.5)[0]; cols = np.where(paper.mean(axis=0) < 0.5)[0]
    return im.convert("RGB"), paper, (cols[0]+3, rows[0]+3, cols[-1]-2, rows[-1]-2)

def board(name, im):
    if name not in TRIM: return im.convert("RGB")
    rgb, paper, box = trim(im); alpha = Image.fromarray(((~paper)*255).astype("uint8")).filter(ImageFilter.GaussianBlur(1.2))
    rgba = rgb.copy(); rgba.putalpha(alpha); rgba = bleed(rgba).crop(box)
    return rgba.convert("RGB") if name.startswith("shop") else rgba # see-through corners cost twice the memory, a shop board needs none

def bleed(im, r=24):
    """Colour under the see-through parts, so that no light rim shows when the picture gets small."""
    rgb = im.convert("RGB"); a = im.getchannel("A"); solid = a.point(lambda v: 255 if v > 200 else 0)
    base = Image.new("RGB", im.size); base.paste(rgb, mask=solid); num = np.asarray(base.filter(ImageFilter.BoxBlur(r))).astype(float); den = np.asarray(solid.filter(ImageFilter.BoxBlur(r))).astype(float)[..., None]/255
    fill = np.where(den > 0.004, num/np.maximum(den, 0.004), 128).clip(0, 255).astype("uint8"); r2 = Image.fromarray(fill); r2.paste(rgb, mask=solid); r2.putalpha(a); return r2

def save(name, im, size=None, quality=88):
    if size: im = im.resize(size, Image.LANCZOS)
    for old in glob.glob(os.path.join(out, name + ".*")):
        if not old.endswith(".webp.import"): os.remove(old)
    im.save(os.path.join(out, name + ".webp"), quality=quality, method=6); print(name, im.size, os.path.getsize(os.path.join(out, name + ".webp"))//1024, "KB")

def side(im, shape, size):
    w, h = im.size
    if w/h > shape: c = int(h*shape); im = im.crop(((w-c)//2, 0, (w-c)//2+c, h))
    else: c = int(w/shape); im = im.crop((0, (h-c)//2, w, (h-c)//2+c))
    return im.convert("RGB").resize(size, Image.LANCZOS)

# Sheets of the paintings sent by name instead of number: [side, back]; the place in the list + 4 is the sheet's number (scripts/fleet.gd ART).
TRUCKS = [["assam_rhino", "safe_journey"], ["deccan_monsoon", "drive_safe"], ["desert_camel", "horn_floral"], ["himachal_snow", "keep_distance_eagle"], ["jaipur_peacock", "dipper_moon"], ["kerala_backwaters", "sound_horn"],
    ["kolkata_alpana", "dipper_moon"], ["kutch_mirrorwork", "safe_journey"], ["mumbai_sea", "keep_distance_eagle"], ["odisha_sunwheel", "horn_floral"], ["punjab_phulkari", "drive_safe"]]
BUSES = ["aravali", "sahyadri"] # sheets 3 and 4
NAMES = {1: 274, 2: 375, 3: 496, 4: 488} # height of the middle of the name in each bus picture of 3072 x 1024
def bus_sheet(im, n):
    """Two strips for the free band under the windows, 7.66 x 1.14 m: above the side without doors, the band of the picture that holds
    the name; below the side with doors, the whole picture between the two doors and plain paint beside them."""
    im = im.convert("RGB").resize((3072, 1024), Image.LANCZOS) if im.size != (3072, 1024) else im.convert("RGB"); tall = round(3072*1.14/7.66)
    top = max(0, min(1024-tall, NAMES.get(n, 512)-tall//2)); small = im.resize((96, 32)).quantize(6).convert("RGB"); plain = max(small.getcolors(), key=lambda c: c[0])[1]
    sheet = Image.new("RGB", (2048, 512), plain); sheet.paste(im.crop((0, top, 3072, top+tall)).resize((2048, 256), Image.LANCZOS), (0, 0))
    a, b = (round((z+3.83)/7.66*2048) for z in DOORS); cut = (1024-round(3072*1.14/(DOORS[1]-DOORS[0])))//2; sheet.paste(im.crop((0, max(0, cut), 3072, 1024-max(0, cut))).resize((b-a, 256), Image.LANCZOS), (a, 256)); return sheet
DOORS = (-2.86, 0.86) # metres along the bus between its front and rear door

def small_walls():
    """Half-size copies of the painted walls for the lowest graphics level (own_picture.gd). The pictures themselves stay as they are."""
    here = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "realism", "pictures")
    for f in sorted(os.listdir(here)):
        if f.startswith("wall_") and f.endswith(".png"):
            im = Image.open(os.path.join(here, f)).convert("RGB"); im.resize((im.width//2, im.height//2), Image.LANCZOS).save(os.path.join(here, "small", f[:-4]+".webp"), quality=92, method=6)

def make(folder):
    os.makedirs(out, exist_ok=True); have = {os.path.splitext(os.path.basename(f))[0]: f for f in sorted(glob.glob(folder + "/*.png"))}
    for name, f in have.items():
        kind = next((k for k in MOST if name.startswith(k)), None)
        if kind: save(name, board(name, Image.open(f)), MOST[kind])
    if "sign_km_stone" in have: im = Image.open(have["sign_km_stone"]); save("sign_km_stone", bleed(im.crop(im.getbbox())), (256, 384))
    if all(s in have for s, _ in SMALL):
        sheet = Image.new("RGBA", (1024, 768))
        for row, (s, names) in enumerate(SMALL):
            im = Image.open(have[s]); w, h = im.size
            for i in range(4):
                cell = im.crop((i%2*w//2, i//2*h//2, (i%2+1)*w//2, (i//2+1)*h//2)); a = cell.getchannel("A").point(lambda v: 255 if v > 40 else 0); cell = cell.crop(a.getbbox())
                k = 236/max(cell.size); cell = bleed(cell).resize((round(cell.width*k), round(cell.height*k)), Image.LANCZOS); sheet.paste(cell, (i*256+(256-cell.width)//2, row*256+(256-cell.height)//2))
        save("sign_small", bleed(sheet), (768, 576))
    if "menu_background" in have: save("menu_background", Image.open(have["menu_background"]).convert("RGB"), (1920, 1080), 84)
    # Paintings of the traffic: sides above, backs below, as vehicle_paint.gdshader reads them.
    for i, (a, b) in enumerate(TRUCKS):
        if "truck_side_"+a in have: have[f"truck_side_{i+4}"] = have["truck_side_"+a]; have[f"truck_back_{i+4}"] = have["truck_back_"+b]
    for i, a in enumerate(BUSES):
        if "bus_side_"+a in have: have[f"bus_side_{i+3}"] = have["bus_side_"+a]
    for n in range(1, 16):
        if f"truck_side_{n}" in have:
            s = Image.open(have[f"truck_side_{n}"]).convert("RGB").resize((1, 1), Image.BOX).resize((1024, 1024)); s.paste(side(Image.open(have[f"truck_side_{n}"]), 1.9, (1024, 512)), (0, 0))
            if f"truck_back_{n}" in have: s.paste(side(Image.open(have[f"truck_back_{n}"]), 1.0, (512, 512)), (0, 512))
            s.save(os.path.join(paint, f"box_truck_small_{n}.webp"), quality=88, method=6)
        if f"bus_side_{n}" in have: bus_sheet(Image.open(have[f"bus_side_{n}"]), n).save(os.path.join(paint, f"city_bus_{n}.webp"), quality=92, method=6)
    # App icon: the whole picture inside the part every phone shows, its own colours running on to the edge.
    if "app_icon_1" in have:
        im = Image.open(have["app_icon_1"]).convert("RGB"); d = os.path.join(root, "assets/icon"); os.makedirs(d, exist_ok=True); im.resize((512, 512), Image.LANCZOS).save(d+"/icon.png"); im.resize((192, 192), Image.LANCZOS).save(d+"/launcher.png")
        im.resize((432, 432), Image.LANCZOS).filter(ImageFilter.GaussianBlur(16)).save(d+"/back.png"); f = im.resize((336, 336), Image.LANCZOS); m = Image.new("L", (432, 432)); m.paste(255, (60, 60, 372, 372)); m = m.filter(ImageFilter.GaussianBlur(8)); front = Image.new("RGB", (432, 432)); front.paste(f, (48, 48)); front.putalpha(m); front.save(d+"/front.png")
    if "app_icon_2" in have: Image.open(have["app_icon_2"]).convert("RGB").resize((640, 640), Image.LANCZOS).quantize(256, dither=Image.Dither.FLOYDSTEINBERG).save(os.path.join(root, "assets/icon/loading.png"))

def settings():
    """Phone compression with small copies; the menu picture stays sharp and without them."""
    n = 0
    for f in glob.glob(out + "/*.import") + glob.glob(paint + "/*.import"):
        flat = re.search(r"/(menu_background|play_|garage_)", f); s = open(f).read()
        if flat: continue
        t = re.sub(r"compress/mode=\d", "compress/mode=2", s).replace("mipmaps/generate=false", "mipmaps/generate=true"); t = re.sub(r"detect_3d/compress_to=\d", "detect_3d/compress_to=0", t)
        if t != s: open(f, "w").write(t); n += 1
    print(n, "changed")
if "--small-walls" in sys.argv: small_walls() # after a new wall picture; then import once
elif "--settings" in sys.argv: settings()
else: make(sys.argv[1])
