#!/usr/bin/env python3
"""Cuts free recordings to the game's sounds: clean loops and short sounds, one loudness for each kind.

    python3 tools/cut_sounds.py FOLDER [name ...]     FOLDER holds the recordings as <number>.mp3
    python3 tools/cut_sounds.py --credits             writes the lists in docs/ASSET_LICENSES.md and docs/SOUNDS.md

Reads tools/sound_list.json: "sources" (number, maker, title, licence) and "sounds" (what is cut from where).
Nothing is made up here: only cutting, joining the ends of a loop, filtering noise and levelling.
Needs ffmpeg, numpy and scipy.
"""
import json, subprocess, sys
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
LIST = ROOT / 'tools/sound_list.json'
OUT = ROOT / 'assets/audio'
SR = 44100

def load(path, a, b):
    raw = subprocess.run(['ffmpeg', '-v', 'quiet', '-i', str(path), '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True).stdout
    x = np.frombuffer(raw, np.float32).astype(np.float64)
    return x[int(a * SR):int(b * SR) if b else None]

def filt(x, hp, lp):
    from scipy.signal import butter, sosfiltfilt
    if hp: x = sosfiltfilt(butter(2, hp, 'hp', fs=SR, output='sos'), x)
    if lp: x = sosfiltfilt(butter(4, lp, 'lp', fs=SR, output='sos'), x)
    return x

def loudness(x):
    """K-weighted level in dB, as in ITU-R BS.1770, over the loud half of the sound."""
    from scipy.signal import bilinear, lfilter
    f0, q = 1681.97, 0.7072; vh, vb, k = 10 ** (3.9998 / 20), 10 ** (3.9998 / 40), np.tan(np.pi * f0 / SR)
    d = 1 + k / q + k * k
    y = lfilter([(vh + vb * k / q + k * k) / d, 2 * (k * k - vh) / d, (vh - vb * k / q + k * k) / d], [1, 2 * (k * k - 1) / d, (1 - k / q + k * k) / d], x)
    f0, q = 38.135, 0.5003; k = np.tan(np.pi * f0 / SR); d = 1 + k / q + k * k
    y = lfilter([1, -2, 1], [1, 2 * (k * k - 1) / d, (1 - k / q + k * k) / d], y)
    n = SR // 20; e = np.mean(y[:max(1, len(y) // n) * n].reshape(-1, n) ** 2, 1) if len(y) >= n else np.array([np.mean(y * y)])
    return -0.691 + 10 * np.log10(np.mean(np.sort(e)[len(e) // 2:]) + 1e-12)

def loop(x, seconds, fade):
    """The steadiest stretch of that length; its end runs over into its beginning."""
    n, f = int(seconds * SR), int(fade * SR)
    if n + f >= len(x): n = len(x) - f - 1
    hop = SR // 20
    e = 10 * np.log10(np.array([np.mean(x[i:i + hop] ** 2) for i in range(0, len(x) - hop, hop)]) + 1e-10)
    m = (n + f) // hop
    starts = range(0, max(1, len(e) - m), 2)
    s = min(starts, key=lambda i: np.std(e[i:i + m]) + 0.5 * abs(np.mean(e[i:i + 4]) - np.mean(e[i + m - 4:i + m]))) * hop
    # Move the join a little so both ends swing together.
    w = min(f, SR // 5); head = x[s:s + w]; best, at = -2.0, n
    for d in range(-min(SR // 16, n // 4), min(SR // 16, len(x) - s - n - f) , 8):
        t = x[s + n + d:s + n + d + w]
        if len(t) < w: break
        c = float(np.dot(head, t) / (np.linalg.norm(head) * np.linalg.norm(t) + 1e-9))
        if c > best: best, at = c, n + d
    y = x[s:s + at].copy(); r = np.linspace(0, 1, f); c = max(0.0, best)
    a, b = r, 1 - r
    norm = np.sqrt(a * a + b * b + 2 * a * b * c)
    y[:f] = (x[s:s + f] * a + x[s + at:s + at + f] * b) / norm
    return y, best

def shot(x, d):
    fi, fo = int(d.get('in', 0.004) * SR), int(min(d.get('out', 0.06), len(x) / SR * 0.5) * SR)
    x = x.copy(); x[:fi] *= np.linspace(0, 1, fi); x[-fo:] *= np.cos(np.linspace(0, np.pi / 2, fo)) ** 2
    return x

LEVEL = {'engines': -19, 'faults': -21, 'traffic': -20, 'horns': -14, 'people': -18, 'animals': -18, 'places': -24, 'hits': -15, 'work': -18, 'cab': -20, 'shop': -18, 'music': -20}

def cut(name, d, folder):
    if 'mix' in d:
        parts = [cut_raw(name, p, folder) for p in d['mix']]; n = min(len(p) for p in parts); x = sum(p[:n] for p in parts); best = None
    else: x = cut_raw(name, d, folder)
    x = np.asarray(x); best = None
    if 'loop' in d: x, best = loop(x, d['loop'], d.get('fade', 0.35))
    else: x = shot(x, d)
    want = LEVEL[name.split('/')[0]] + d.get('gain', 0)
    x = x * 10 ** ((want - loudness(x)) / 20); top = np.max(np.abs(x))
    if top > 0.89: x = np.tanh(x / 0.89 * 1.0) * 0.89 if top < 2.2 else x / top * 0.89
    p = OUT / (name + '.ogg'); p.parent.mkdir(parents=True, exist_ok=True)
    rate = d.get('rate', 32000)
    if 'loop' in d:  # changed as a ring, so the ends still fit
        from scipy.signal import resample
        x = resample(x, round(len(x) * rate / SR)); src = rate
    else: src = SR
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(src), '-ac', '1', '-i', '-', '-map_metadata', '-1', '-ar', str(rate), '-c:a', 'libvorbis', '-q:a', str(d.get('q', 2)), str(p)], input=x.astype(np.float32).tobytes(), check=True)
    print(f"{name:26} {len(x) / src:6.2f}s {p.stat().st_size / 1024:6.1f} KB  level {loudness(x):6.1f}  top {np.max(np.abs(x)):.2f}" + (f"  join {best:.2f}" if best is not None else ''))

def cut_raw(name, d, folder):
    x = np.concatenate([load(Path(folder) / f"{d['from']}.mp3", a, b) for a, b in d.get('parts', [[d.get('a', 0), d.get('b', 0)]])])
    x = filt(x, d.get('hp', 35), d.get('lp', 0))
    if 'pitch' in d:  # slower or faster playing, like a tape
        n = int(len(x) / d['pitch']); x = np.interp(np.linspace(0, len(x) - 1, n), np.arange(len(x)), x)
    return x * d.get('mul', 1.0)

def credits(data):
    use = {}
    for name, d in data['sounds'].items():
        for p in d.get('mix', [d]): use.setdefault(str(p['from']), []).append(name)
    rows = ['| Recording | Maker | Licence | Used for |', '| --- | --- | --- | --- |']
    for i in sorted(use, key=lambda i: (data['sources'][i]['licence'], data['sources'][i]['maker'].lower())):
        s = data['sources'][i]
        rows.append(f"| [{s['title']}](https://freesound.org/s/{i}/) | {s['maker']} | {s['licence']} | {', '.join(sorted(set(use[i])))} |")
    uses = ['| Sound | Recording | Maker | Licence |', '| --- | --- | --- | --- |']
    for name, d in data['sounds'].items():
        ids = list(dict.fromkeys(str(p['from']) for p in d.get('mix', [d])))
        src = [data['sources'][i] for i in ids]
        uses.append(f"| {name} | {', '.join(f'[{i}](https://freesound.org/s/{i}/)' for i in ids)} | {', '.join(s['maker'] for s in src)} | {', '.join(s['licence'] for s in src)} |")
    write('docs/ASSET_LICENSES.md', rows); write('docs/SOUNDS.md', uses); print(len(use), 'recordings credited')

def write(name, rows):
    p = ROOT / name; t = p.read_text(); a, b = '<!-- sounds -->', '<!-- /sounds -->'
    p.write_text(t[:t.index(a) + len(a)] + '\n' + '\n'.join(rows) + '\n' + t[t.index(b):])

if __name__ == '__main__':
    data = json.loads(LIST.read_text())
    if sys.argv[1] == '--credits': credits(data)
    else:
        for name, d in data['sounds'].items():
            if len(sys.argv) < 3 or any(name.startswith(w) for w in sys.argv[2:]): cut(name, d, sys.argv[1])
