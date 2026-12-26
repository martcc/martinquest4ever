"""Synth sound effects for the Sanjeev Central Intelligence System scene (sac_story.gd _scis):
  key_type.wav      one keystroke on an old keyboard (a click and a thock), pitch varied in-game
  computer_work.wav  the computer churning away: a low hum, drive chatter and little status beeps (~4 s)
  fairy_giggle.wav   three tiny voices giggling, high and sing-song, with a sparkle (~2.4 s)
Run: python3 tools/sfx_recorded/build_scis_sfx.py  (writes to assets/sfx/)"""
import numpy as np, wave, os
SR = 44100
rng = np.random.default_rng(7)
OUT = os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'sfx')


def save(name, x):
    x = x / max(1e-9, np.abs(x).max()) * 0.85
    d = (x * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes())


def t(n):
    return np.arange(int(n * SR)) / SR


# --- a keystroke: a bright click, then a short body thock
k = np.zeros(int(0.09 * SR))
c = rng.standard_normal(int(0.006 * SR)) * np.exp(-np.linspace(0, 6, int(0.006 * SR)))
k[:c.size] += c
tt = t(0.06)
body = np.sin(2 * np.pi * 180 * tt) * np.exp(-tt * 70) * 0.6
nz = rng.standard_normal(tt.size) * np.exp(-tt * 120) * 0.3
k[int(0.008 * SR):int(0.008 * SR) + tt.size] += body + nz
save('key_type.wav', k)

# --- computer working
tt = t(4.2)
hum = 0.12 * np.sin(2 * np.pi * 60 * tt) + 0.06 * np.sin(2 * np.pi * 120 * tt)
fan = rng.standard_normal(tt.size)
fan = np.convolve(fan, np.ones(40) / 40, 'same') * 0.18
x = hum + fan
for s in np.arange(0.1, 4.0, 0.07):          # hard drive chatter, in bursts
    if rng.random() < 0.55:
        i = int(s * SR); n = int(0.012 * SR)
        x[i:i + n] += rng.standard_normal(n) * np.exp(-np.linspace(0, 5, n)) * 0.5
for s, f in [(0.5, 1200), (0.65, 1500), (1.6, 900), (2.3, 1800), (2.42, 1800), (3.3, 1100), (3.45, 1400), (3.6, 1700)]:
    i = int(s * SR); bt = t(0.07)
    x[i:i + bt.size] += 0.25 * np.sign(np.sin(2 * np.pi * f * bt)) * np.minimum(1, (0.07 - bt) * 60)
env = np.minimum(1, tt * 4) * np.minimum(1, (4.2 - tt) * 3)
save('computer_work.wav', x * env)

# --- fairy giggle: three little voices, each a run of "hee"s falling in pitch, with vibrato
tt = t(2.4)
x = np.zeros(tt.size)
for v, (start, base, n) in enumerate([(0.0, 1900, 5), (0.35, 2300, 6), (0.75, 1650, 5)]):
    for h in range(n):
        s = max(0.0, start + h * 0.11 + rng.uniform(-0.01, 0.01))
        d = 0.075
        ht = t(d)
        f0 = base * (1 - 0.035 * h) * (1 + 0.12 * (1 - ht / d))   # each "hee" slides down
        ph = 2 * np.cumsum(np.pi * f0 * (1 + 0.03 * np.sin(2 * np.pi * 28 * ht))) / SR
        tone = np.sin(ph) + 0.35 * np.sin(2 * ph) + 0.12 * np.sin(3 * ph)
        e = np.sin(np.pi * ht / d) ** 2
        i = int(s * SR)
        x[i:i + ht.size] += tone * e * (0.8 if v != 1 else 0.6)
for s in np.arange(0.0, 2.3, 0.045):           # sparkle: tiny high pings
    if rng.random() < 0.5:
        f = rng.uniform(4500, 8000); pt = t(0.05)
        i = int(s * SR)
        x[i:i + pt.size] += 0.18 * np.sin(2 * np.pi * f * pt) * np.exp(-pt * 70)
x *= np.minimum(1, (2.4 - tt) * 4)
save('fairy_giggle.wav', x)
print('ok')
