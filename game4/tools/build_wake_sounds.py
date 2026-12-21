"""Placeholder sounds for the chapter 1 wake-up, until recorded ones replace them (same names):
  assets/sfx/wind.wav      ~7 s of gusting wind for the pull-back over the courtyard
  assets/sfx/ambience.wav  10 s seamless loop of quiet wind, the courtyard's background noise
  assets/sfx/flies.wav     16 s seamless loop of flies buzzing around (the body pile)
  assets/sfx/uneasy.wav    ~8 s high suspense whine under the Dr. Sris close-up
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

# sniff.wav is not made here any more: it's the take Martin picked (two sniffs and a gag).
rng.standard_normal(int(RATE * 0.75))   # what the old sniff drew, so later sounds stay the same

# Flies: a handful of separate flies, each its own buzz (a wingbeat around 170-260 Hz, full of
# harmonics, wavering in pitch) that flies in and out: close fly-bys get loud and bend in pitch as
# they pass, some fly off and land (quiet), then take off again. 16 s, the end crossfaded into the
# start so it loops without a seam. Its own random stream, so the sounds after it stay the same.
def smooth_noise(g, n, rate_hz):
    """Slow random wobble, -1..1, changing about rate_hz times a second."""
    k = max(2, int(n / RATE * rate_hz) + 2)
    pts = g.uniform(-1, 1, k)
    return np.interp(np.linspace(0, k - 1, n), np.arange(k), pts)


def fly(g, n, f0):
    t = np.arange(n) / RATE
    # where it is: distance from the listener over time, a few passes plus landings
    dist = np.full(n, 6.0)
    on = np.zeros(n)
    pos = int(g.uniform(0, 2.0) * RATE)
    while pos < n:
        dur = int(g.uniform(1.2, 4.0) * RATE)          # one flight
        seg = np.arange(min(dur, n - pos))
        u = seg / max(1, dur - 1)
        closest = g.uniform(0.25, 1.6)
        d = closest + 5.0 * (2 * u - 1) ** 2            # comes in, passes, goes away
        dist[pos:pos + len(seg)] = d
        on[pos:pos + len(seg)] = 1.0
        pos += dur + int(g.uniform(0.3, 2.5) * RATE)   # lands for a bit
    on = np.convolve(on, np.ones(int(0.06 * RATE)) / int(0.06 * RATE), "same")  # soft take-offs
    gain = on / (1.0 + dist ** 2)
    # doppler: pitch goes up while it closes in, down as it leaves
    vel = np.gradient(dist) * RATE
    f = f0 * (1 + 0.035 * smooth_noise(g, n, 3) + 0.012 * smooth_noise(g, n, 17)) * (1 - 0.02 * np.clip(vel, -4, 4))
    f *= 1 + 0.08 * (gain / gain.max())                 # wings work harder up close
    ph = 2 * np.pi * np.cumsum(f) / RATE
    # rich, raspy wingbeat: many harmonics, a little uneven from beat to beat
    w = np.zeros(n)
    for h in range(1, 14):
        w += np.sin(h * ph + g.uniform(0, 2 * np.pi)) * (1.0 / h ** 0.8)
    w *= 1 + 0.3 * np.sin(ph) ** 8                       # the "zz" edge of each beat
    return w * gain


L, X = 16.0, 1.5
n = int(RATE * (L + X))
fg = np.random.default_rng(101)
buzz = sum(fly(fg, n, f0) for f0 in (172, 198, 214, 236, 252, 228))
buzz += 0.004 * fg.standard_normal(n)                     # air
buzz = buzz - lowpass(buzz, 0.015)                        # no rumble
buzz = lowpass(buzz, 0.45)                                # take off the harsh top
nl, nx = int(RATE * L), int(RATE * X)
loopf = buzz[:nl].copy()
fade = np.linspace(0.0, 1.0, nx)
loopf[:nx] = buzz[:nx] * fade + buzz[nl:nl + nx] * (1.0 - fade)
write("flies.wav", loopf, 0.7)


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


# Puke: a throaty retch, then a wet gush and splatter on the ground. Played once, when Ben's
# throw-up animation reaches the gush. (Own random stream so the sounds above stay the same.)
prng = np.random.default_rng(23)
L = 1.7
n = int(RATE * L)
t = np.arange(n) / RATE
# retch: a low, rough voice pulse that strains upward (0 - 0.35 s)
f = 95 + 60 * np.clip(t / 0.35, 0, 1)
retch = np.sign(np.sin(2 * np.pi * np.cumsum(f) / RATE)) * (0.6 + 0.4 * prng.standard_normal(n))
retch = lowpass(retch, 0.12) * np.clip(t / 0.05, 0, 1) * np.clip((0.4 - t) / 0.08, 0, 1)
# gush: thick low noise with a bubbling wobble (0.3 - 1.1 s)
g = lowpass(prng.standard_normal(n), 0.06) * (0.7 + 0.3 * np.sin(2 * np.pi * 23 * t) * np.sin(2 * np.pi * 7 * t))
g *= np.clip((t - 0.3) / 0.04, 0, 1) * np.exp(-np.maximum(0, t - 0.45) * 2.6)
# splatter: short wet clicks hitting the ground (0.45 - 1.5 s)
sp = np.zeros(n)
for _ in range(26):
    s0 = int(RATE * prng.uniform(0.45, 1.5))
    ln = int(RATE * prng.uniform(0.008, 0.03))
    if s0 + ln < n:
        sp[s0:s0 + ln] += lowpass(prng.standard_normal(ln), 0.3) * np.exp(-np.arange(ln) / (ln / 3)) * prng.uniform(0.3, 1.0)
write("puke.wav", retch * 0.8 + g * 2.2 + sp * 0.9, 0.85)


# Uneasy: the high, thin suspense whine that creeps in when the Dr. Sris close-up comes up.
# A ringing-ears tone near 3.1 kHz that slowly beats against a second one a few Hz off, over a
# dissonant cluster of high "violin" harmonics (bowed: wobbling vibrato, a little rosin noise),
# all swelling in from nothing. ~8 s; the scene cuts it off with a short fade.
ug = np.random.default_rng(57)
L = 8.0
n = int(RATE * L)
t = np.arange(n) / RATE
swell = np.minimum(1.0, (t / 3.0) ** 1.6) * np.minimum(1.0, (L - t) / 1.0)
ring = np.sin(2 * np.pi * 3120 * t) + 0.8 * np.sin(2 * np.pi * 3126.5 * t)
ring *= 0.35 * (0.6 + 0.4 * np.minimum(1.0, t / 5.0))
strings = np.zeros(n)
for f0 in (1397.0, 1480.0, 1568.0, 2093.0):          # F6, F#6, G6 and a high C: a tense cluster
    vib = 1 + 0.004 * np.sin(2 * np.pi * ug.uniform(4.5, 6.0) * t + ug.uniform(0, 6.28))
    ph = 2 * np.pi * np.cumsum(f0 * vib) / RATE
    bow = 0.7 + 0.3 * np.sin(2 * np.pi * ug.uniform(0.2, 0.5) * t + ug.uniform(0, 6.28))
    strings += (np.sin(ph) + 0.3 * np.sin(2 * ph) + 0.12 * np.sin(3 * ph)) * bow
rosin = ug.standard_normal(n)
rosin = lowpass(rosin - lowpass(rosin, 0.25), 0.6) * 0.06
write("uneasy.wav", (ring + 0.22 * strings + rosin) * swell, 0.55)
