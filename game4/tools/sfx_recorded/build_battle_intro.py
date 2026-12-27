"""battle_intro.wav: the sting as a fight starts (scripts/ui/battle_intro.gd, every fight): a reversed
swell sucking in, a bright sword "shing" as the slash crosses the screen, then a huge bass hit and a
crash as the screen splits open. Synthesized. Run from game4/: python tools/sfx_recorded/build_battle_intro.py"""
import numpy as np
import wave

R = 44100
rng = np.random.default_rng(5)


def t_(s):
    return np.arange(int(R * s)) / R


def lp(x, a):
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += a * (v - acc)
        y[i] = acc
    return y


def place(buf, at, x):
    s = int(at * R)
    e = min(len(buf), s + len(x))
    buf[s:e] += x[:e - s]


L = int(R * 1.8)
buf = np.zeros(L)
# reversed swell: noise rising into the hit
sw = t_(0.32)
swell = rng.standard_normal(len(sw)) * (sw / 0.32) ** 3
swell = swell - lp(swell, 0.08)
place(buf, 0.0, swell * 0.5)
# shing: a bright inharmonic ring with a fast pitch drop
sh = t_(0.6)
ring = sum(np.sin(2 * np.pi * f * sh * (1 + 0.04 * np.exp(-sh * 30))) / (k + 1) for k, f in enumerate((2400, 3170, 4310, 5870)))
ring *= np.exp(-sh * 7) * np.minimum(1, sh / 0.002)
place(buf, 0.14, ring * 0.45)
# the hit: a sub drop and a crunchy body
hb = t_(1.2)
f = 45 + 110 * np.exp(-hb * 16)
boom = np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-hb * 3.2)
crunch = lp(rng.standard_normal(len(hb)), 0.2) * np.exp(-hb * 14) * 1.5
place(buf, 0.32, np.tanh((boom * 1.6 + crunch) * 1.8))
# crash: bright noise tail
cr = t_(1.3)
crash = rng.standard_normal(len(cr))
crash = (crash - lp(crash, 0.3)) * np.exp(-cr * 3.5) * 0.35
place(buf, 0.33, crash)
buf = buf / np.max(np.abs(buf)) * 0.9
buf[-500:] *= np.linspace(1, 0, 500)
with wave.open("assets/sfx/battle_intro.wav", "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(R)
    w.writeframes((buf * 32767).astype("<i2").tobytes())
print("wrote assets/sfx/battle_intro.wav")
