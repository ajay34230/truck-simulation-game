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
