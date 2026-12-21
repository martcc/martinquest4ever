"""Makes assets/sfx/wind.wav: about 7 s of soft, gusting wind (filtered noise), mono 22 kHz.
Placeholder until a recorded wind sound replaces it (same file name).
Run from game4/:  python tools/build_wind.py
"""
from pathlib import Path
import wave
import numpy as np

RATE = 22050
SECONDS = 7.0
OUT = Path(__file__).resolve().parent.parent / "assets" / "sfx" / "wind.wav"

rng = np.random.default_rng(7)
n = int(RATE * SECONDS)
noise = rng.standard_normal(n)
# Low-pass a few times (one-pole filters) for a soft "whoosh" instead of hiss.
out = np.empty(n)
for cutoff in (0.02, 0.05):
    y = 0.0
    for i in range(n):
        y += cutoff * (noise[i] - y)
        out[i] = y
    noise = out.copy()
t = np.arange(n) / RATE
gust = 0.55 + 0.3 * np.sin(2 * np.pi * 0.23 * t) + 0.15 * np.sin(2 * np.pi * 0.61 * t + 1.3)
env = np.minimum(1.0, t / 1.2) * np.minimum(1.0, (SECONDS - t) / 1.8)
sig = noise * gust * env
sig = sig / np.max(np.abs(sig)) * 0.8
pcm = (sig * 32767).astype(np.int16)
with wave.open(str(OUT), "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(RATE)
    w.writeframes(pcm.tobytes())
print("wrote", OUT)
