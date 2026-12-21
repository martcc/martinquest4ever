"""Placeholder sounds for the chapter 1 wake-up, until recorded ones replace them (same names):
  assets/sfx/wind.wav      ~7 s of gusting wind for the pull-back over the courtyard
  assets/sfx/ambience.wav  10 s seamless loop of quiet wind, the courtyard's background noise
  assets/sfx/sniff.wav     two quick sniffs (Sanjeev noticing the smell)
  assets/sfx/flies.wav     4 s seamless loop of flies buzzing (the body pile)
  assets/sfx/reveal.wav    ~5 s low hit and dissonant drone (seeing who is in the pile)
Mono 22 kHz. Run from game4/:  python tools/build_wake_sounds.py
"""
from pathlib import Path
import wave
import numpy as np

RATE = 22050
SFX = Path(__file__).resolve().parent.parent / "assets" / "sfx"
rng = np.random.default_rng(7)


def lowpass(x, cutoff):
    out = np.empty_like(x)
    y = 0.0
    for i in range(len(x)):
        y += cutoff * (x[i] - y)
        out[i] = y
    return out


def write(name, sig, peak=0.8):
    sig = sig / np.max(np.abs(sig)) * peak
    with wave.open(str(SFX / name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((sig * 32767).astype(np.int16).tobytes())
    print("wrote", SFX / name)


def wind(seconds, seed):
    n = int(RATE * seconds)
    x = np.random.default_rng(seed).standard_normal(n)
    x = lowpass(lowpass(x, 0.02), 0.05)
    t = np.arange(n) / RATE
    gust = 0.55 + 0.3 * np.sin(2 * np.pi * 0.23 * t) + 0.15 * np.sin(2 * np.pi * 0.61 * t + 1.3)
    return x * gust, t


# Pull-back gust: fades in and out.
w, t = wind(7.0, 7)
write("wind.wav", w * np.minimum(1.0, t / 1.2) * np.minimum(1.0, (7.0 - t) / 1.8))

# Background loop: the end crossfades into the start so it loops without a click.
L, X = 10.0, 1.5
a, t = wind(L + X, 11)
n, nx = int(RATE * L), int(RATE * X)
loop = a[:n].copy()
fade = np.linspace(0.0, 1.0, nx)
loop[:nx] = a[:nx] * fade + a[n:n + nx] * (1.0 - fade)
write("ambience.wav", loop, 0.5)

# Sniff sniff: short bursts of breathy noise, rising then cut.
n = int(RATE * 0.75)
x = rng.standard_normal(n)
x = x - lowpass(x, 0.08)            # keep the hiss, drop the rumble
x = lowpass(x, 0.35)
env = np.zeros(n)
for start, length in ((0.02, 0.16), (0.28, 0.24)):
    s, ln = int(RATE * start), int(RATE * length)
    ramp = np.linspace(0.0, 1.0, ln) ** 1.5
    ramp[-int(ln * 0.12):] *= np.linspace(1.0, 0.0, int(ln * 0.12))
    env[s:s + ln] = ramp
write("sniff.wav", x * env, 0.7)

# Flies: a few buzzing "wings" (thin, bright tones around 180-320 Hz) that wobble in pitch and
# swell in and out, like flies flying past. Built to loop: every wobble fits the 4 s exactly.
L = 4.0
n = int(RATE * L)
t = np.arange(n) / RATE
buzz = np.zeros(n)
for k, (f0, depth, rate, swell) in enumerate([(190, 18, 5, 1), (236, 25, 7, 2), (282, 14, 4, 3), (318, 22, 6, 1)]):
    f = f0 + depth * np.sin(2 * np.pi * rate / L * 4 * t / 4 + k)   # whole cycles in L
    phase = 2 * np.pi * np.cumsum(f) / RATE
    phase *= (round(phase[-1] / (2 * np.pi)) * 2 * np.pi) / phase[-1]  # end on a whole turn
    saw = 2 * ((phase / (2 * np.pi)) % 1.0) - 1
    amp = 0.5 + 0.5 * np.sin(2 * np.pi * swell / L * t + k * 1.7)
    buzz += saw * amp ** 2
buzz = buzz - lowpass(buzz, 0.03)     # thin it out
buzz = lowpass(buzz, 0.5)
write("flies.wav", buzz, 0.6)


# Reveal: a deep hit (falling sine thump + noise burst) under a dissonant low drone that swells
# and dies away. Plays once when Dr. Sris is seen in the pile.
L = 5.5
n = int(RATE * L)
t = np.arange(n) / RATE
thump = np.sin(2 * np.pi * np.cumsum(38 + 60 * np.exp(-t * 9)) / RATE) * np.exp(-t * 1.6)
burst = lowpass(rng.standard_normal(n), 0.04) * np.exp(-t * 6) * 3
drone = np.zeros(n)
for f in (55.0, 58.3, 82.4, 116.5):          # A1, a hair-sharp A#, E2, A#2: uneasy
    drone += np.sin(2 * np.pi * f * t + f)
drone *= np.minimum(1, t / 0.6) * np.exp(-np.maximum(0, t - 1.2) * 0.9) * 0.35
tail = np.minimum(1, (L - t) / 0.4)
write("reveal.wav", (thump + burst + drone) * tail, 0.9)
