"""Original music and nature loops, made from math. No samples, no downloads.
python3 tools/generate_audio.py   (needs numpy)
"""
from pathlib import Path
import wave
import numpy as np
RATE = 22050
OUT = Path(__file__).resolve().parents[1] / 'assets/audio'
rng = np.random.default_rng(82731)

def save(name, x, peak):
    x = x / np.max(np.abs(x)) * peak
    with wave.open(str(OUT / name), 'wb') as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
        f.writeframes((x * 32767).astype('<i2').tobytes())

def note(midi): return 440.0 * 2 ** ((midi - 69) / 12)

def add(track, start, sound):
    # Wrap the tail to the beginning so the loop has no seam.
    index = (int(start * RATE) + np.arange(len(sound))) % len(track)
    np.add.at(track, index, sound)

def pluck(midi, seconds, bright):
    t = np.arange(int(seconds * RATE)) / RATE
    f = note(midi)
    body = sum(np.sin(2 * np.pi * f * k * t) * bright ** (k - 1) / k * np.exp(-t * (1.6 + 1.5 * k)) for k in range(1, 6))
    return body * np.minimum(1, t / 0.006)

def pad(midi, seconds):
    t = np.arange(int(seconds * RATE)) / RATE
    f = note(midi)
    voice = sum(np.sin(2 * np.pi * f * d * t + p) for d, p in [(0.9975, 0.0), (1.0, 1.1), (1.0028, 2.3)])
    voice = voice + 0.25 * np.sin(4 * np.pi * f * t)
    return voice * np.minimum(1, t / 1.4) * np.minimum(1, (seconds - t) / 1.6)

def soft_noise(seconds, low, high, fade=0.6):
    n = int((seconds + fade) * RATE)
    spectrum = np.fft.rfft(rng.normal(size=n)); freq = np.fft.rfftfreq(n, 1 / RATE)
    spectrum *= 1 / (1 + (freq / high) ** 4) * (freq / low) ** 2 / (1 + (freq / low) ** 2)
    x = np.fft.irfft(spectrum, n); k = int(fade * RATE); ramp = np.linspace(0, 1, k)
    x[:k] = x[:k] * np.sqrt(ramp) + x[-k:] * np.sqrt(1 - ramp)
    return x[:-k]

BEAT = 60 / 84
CHORDS = [(45, [57, 60, 64, 67]), (41, [57, 60, 65, 69]), (48, [55, 60, 64, 67]), (43, [55, 59, 62, 69]),
          (45, [57, 60, 64, 71]), (41, [57, 60, 65, 72]), (38, [57, 62, 65, 69]), (40, [56, 59, 64, 68])]
music = np.zeros(int(len(CHORDS) * 4 * BEAT * RATE))
for bar, (root, chord) in enumerate(CHORDS):
    at = bar * 4 * BEAT
    for m in chord[:3]: add(music, at, pad(m, 4 * BEAT + 1.5) * 0.045)
    for b, m in [(0, root), (1.5, root), (2.5, root + 7)]: add(music, at + b * BEAT, pluck(m, 1.8, 0.35) * 0.42)
    for step, pick in enumerate([0, 1, 2, 3, 2, 1, 3, 2]):
        accent = 0.20 if step % 4 == 0 else 0.13
        add(music, at + step * BEAT / 2, pluck(chord[pick] + 12, 1.3, 0.45) * accent)
    for b in range(4):
        t = np.arange(int(0.05 * RATE)) / RATE
        add(music, at + (b + 0.5) * BEAT, rng.normal(size=len(t)) * np.exp(-t * 120) * 0.018)
save('music_road.wav', music, 0.72)

wind = soft_noise(6.0, 90, 520)
wind *= 0.75 + 0.25 * np.sin(2 * np.pi * np.arange(len(wind)) / len(wind) * 2)
save('wind.wav', wind, 0.7)
save('rain.wav', soft_noise(4.0, 900, 5200), 0.6)

# --- Hits, scrapes, loading and horns -----------------------------------------
def ring(seconds, parts, decay):
    t = np.arange(int(seconds * RATE)) / RATE
    return sum(a * np.sin(2 * np.pi * f * t + i) * np.exp(-t * decay * (1 + i * 0.35)) for i, (f, a) in enumerate(parts))

def burst(seconds, low, high, decay):
    n = int(seconds * RATE); t = np.arange(n) / RATE
    x = soft_noise(seconds, low, high, 0.05)[:n]
    return x / np.max(np.abs(x)) * np.exp(-t * decay) * np.minimum(1, t / 0.002)

save('hit_light.wav', burst(0.35, 120, 1400, 22) + 0.5 * ring(0.35, [(174, 1), (311, 0.5), (523, 0.3)], 18), 0.75)
heavy = burst(0.9, 60, 2600, 9) + 0.9 * ring(0.9, [(62, 1.2), (143, 0.7), (271, 0.45), (487, 0.3), (811, 0.2)], 7)
rattle = np.zeros_like(heavy)
for at, loud in [(0.12, 0.35), (0.21, 0.24), (0.33, 0.16), (0.47, 0.10)]:
    k = int(at * RATE); piece = burst(0.18, 700, 4200, 30) * loud; rattle[k:k + len(piece)] += piece
save('hit_heavy.wav', heavy + rattle, 0.85)
save('hit_plastic.wav', burst(0.22, 300, 2600, 34) + 0.6 * ring(0.22, [(392, 1), (655, 0.4)], 32), 0.6)
scrape = soft_noise(1.6, 500, 3200, 0.3)
t = np.arange(len(scrape)) / RATE
scrape *= 0.7 + 0.3 * np.sin(2 * np.pi * t * 20 / 1.6) * np.sin(2 * np.pi * t * 5 / 1.6)
save('scrape.wav', scrape, 0.55)
save('crate.wav', burst(0.28, 70, 700, 24) + 0.8 * ring(0.28, [(98, 1), (187, 0.5)], 20), 0.7)
pour = soft_noise(2.4, 180, 1500, 0.5)
t = np.arange(len(pour)) / RATE
save('pour.wav', pour * (0.75 + 0.25 * np.sin(2 * np.pi * t * 12 / 2.4) * np.sin(2 * np.pi * t * 5 / 2.4)), 0.5)
save('paid.wav', np.concatenate([pluck(76, 0.13, 0.4), pluck(81, 0.13, 0.4), pluck(88, 0.7, 0.4)]), 0.5)

def horn(pitches, seconds):
    t = np.arange(int(seconds * RATE)) / RATE
    x = sum(np.sin(2 * np.pi * f * k * t + k) * 0.62 ** k for f in pitches for k in range(1, 9))
    return x * np.minimum(1, t / 0.03) * np.minimum(1, (seconds - t) / 0.08)
save('horn_deep.wav', horn([146.8, 174.6, 220.0], 1.1), 0.72)
save('horn_tune.wav', np.concatenate([horn([note(m)], 0.17) for m in [67, 72, 76, 79, 76, 79]]), 0.6) # an original six-note tune
