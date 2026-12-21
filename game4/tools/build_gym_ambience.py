"""Builds assets/sfx/gym_drip.wav: the wrecked gym's background, a 20 s seamless loop.
An occasional leak from the broken roof (two far-off spots, a drop every several seconds), a faint
trickle, a low empty-room rumble and one far-off metal creak, all in a big echoey room.
Run from game4/:  python tools/build_gym_ambience.py      (numpy + scipy, deterministic)"""
import wave
from pathlib import Path
import numpy as np
from scipy.signal import butter, sosfilt, lfilter

R = 22050
SEC = 20
OUT = Path(__file__).resolve().parent.parent / "assets" / "sfx" / "gym_drip.wav"
rng = np.random.default_rng(21)
n = R * (SEC + 4)          # 4 s extra so the echo tail can wrap round the loop
t = np.arange(n) / R


def drip(f0, loud):
    d = int(R * 0.09)
    tt = np.arange(d) / R
    f = f0 * (1.9 - 0.9 * np.exp(-tt / 0.012))          # the "plip": pitch jumps up as it lands
    s = np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-tt / 0.018)
    s[:40] += rng.standard_normal(40) * 0.3 * np.linspace(1, 0, 40)   # tiny splash
    return s * loud


x = np.zeros(n)
# drip spots: (pitch, loudness, mean gap seconds)
# Martin: "an occasional leak, background, not so strong": two spots, a drop every 5-9 s
for f0, loud, gap in [(780, 0.45, 6.5), (1050, 0.3, 9.0)]:
    pos = rng.uniform(0, gap)
    while pos < SEC + 3:
        s = drip(f0 * rng.uniform(0.96, 1.04), loud * rng.uniform(0.7, 1.0))
        i = int(pos * R)
        x[i:i + len(s)] += s[:n - i]
        pos += gap * rng.uniform(0.6, 1.4)

# thin trickle somewhere: band-passed noise that swells and thins
tr = sosfilt(butter(2, [1800, 4200], 'band', fs=R, output='sos'), rng.standard_normal(n))
swell = np.interp(t, np.linspace(0, t[-1], 9), rng.uniform(0.2, 1.0, 9))
x += tr * swell * 0.02

# far metal creak, once
c0 = 7.5
cd = 1.8
m = (t > c0) & (t < c0 + cd)
tc = t[m] - c0
f = 95 + 25 * tc / cd + 6 * np.sin(2 * np.pi * 7 * tc)
cr = np.cumsum(f) / R
creak = ((cr % 1.0) * 2 - 1) * np.sin(np.pi * tc / cd) ** 2
x[m] += sosfilt(butter(2, [300, 1600], 'band', fs=R, output='sos'), creak) * 0.5

# big empty room: a few feedback echoes (comb filters) mixed under the dry sound
wet = np.zeros(n)
for ms, g in [(97, 0.62), (131, 0.58), (173, 0.55), (211, 0.5)]:
    k = int(R * ms / 1000)
    a = np.zeros(k + 1)
    a[0] = 1
    a[k] = -g
    wet += lfilter([1.0], a, x)
wet = sosfilt(butter(2, 3500, 'low', fs=R, output='sos'), wet)
x = x * 0.55 + wet * 0.22

# low room rumble
x += sosfilt(butter(2, 90, 'low', fs=R, output='sos'), rng.standard_normal(n)) * 0.6

# seamless: fold the extra tail back onto the start
L = R * SEC
x[:n - L] += x[L:]
x = x[:L]
x = x / np.max(np.abs(x)) * 0.5
with wave.open(str(OUT), "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(R)
    w.writeframes((x * 32767).astype(np.int16).tobytes())
print("wrote", OUT)
