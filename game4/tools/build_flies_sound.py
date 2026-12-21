"""Builds the fly sounds for the body pile: separate synthesized flies, each wobbling in pitch,
drifting in volume and landing now and then, a couple zooming past close. 12 s seamless loops.
  python tools/build_flies_sound.py <out_dir>        writes options A, B and C there
Option A (A_swarm_with_flybys.wav) is the one in the game: copy it to assets/sfx/flies.wav.
Needs numpy and scipy; deterministic."""
import sys, wave
import numpy as np
from scipy.signal import butter, sosfilt

R = 22050
O = sys.argv[1]


def smooth(rng, n, rate):
    k = max(2, int(n / R * rate) + 2)
    pts = rng.standard_normal(k)
    return np.interp(np.linspace(0, k - 1, n), np.arange(k), pts)


def fly(rng, n, base, near=False):
    t = np.arange(n) / R
    f = base * (1 + 0.035 * smooth(rng, n, 3) + 0.012 * smooth(rng, n, 25))
    amp = np.clip(0.55 + 0.45 * smooth(rng, n, 0.8), 0.05, 1.0)
    on = np.ones(n)
    i = 0
    while i < n:
        i += int(R * rng.uniform(1.5, 5))
        if i >= n:
            break
        L = int(R * rng.uniform(0.4, 1.8))
        on[i:i + L] = 0
        i += L
    on = sosfilt(butter(1, 12, fs=R, output='sos'), on)
    if near:
        for c in rng.uniform(1, n / R - 1, 2):
            g = np.exp(-((t - c) / 0.35) ** 2)
            amp = amp + 1.8 * g
            f = f * (1 + 0.08 * np.tanh((c - t) / 0.25) * g ** 0.3)
    ph = 2 * np.pi * np.cumsum(f) / R
    wing = sum(np.sin(h * ph + rng.uniform(0, 6)) / h ** 1.15 for h in range(1, 14))
    wing *= 1 + 0.25 * np.sin(ph * 0.5)
    return wing * amp * on


def build(name, seconds, count, nears, seed, hiss=0.04):
    rng = np.random.default_rng(seed)
    n = int(R * (seconds + 1))
    x = np.zeros(n)
    for k in range(count):
        near = k < nears
        x += fly(rng, n, rng.uniform(170, 255), near) * (1.0 if near else rng.uniform(0.25, 0.6))
    x = sosfilt(butter(2, [120, 5000], 'band', fs=R, output='sos'), x)
    x += hiss * rng.standard_normal(n) * np.max(np.abs(x)) * 0.15
    L = int(R * seconds)
    fade = n - L
    w = np.linspace(0, 1, fade)
    x = np.concatenate([x[:fade] * w + x[L:] * (1 - w), x[fade:L]])
    x = x / np.max(np.abs(x)) * 0.8
    with wave.open(O + '/' + name, 'wb') as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(R)
        f.writeframes((x * 32767).astype(np.int16).tobytes())


build('A_swarm_with_flybys.wav', 12, 9, 2, 1)
build('B_few_flies_close.wav', 12, 4, 2, 2)
build('C_big_swarm.wav', 12, 18, 1, 3)
