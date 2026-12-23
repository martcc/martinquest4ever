"""Builds the gym door scene sounds (procedural, 22050 Hz mono 16-bit):
assets/sfx/chain_rattle.wav  metal chain clinks against a door being yanked
assets/sfx/door_bust.wav     a heavy door slammed open: thud, crack, rattle of the chain falling
assets/sfx/roar.wav          a deep growling roar (STAR PLAYER transforms)
Run from game4/: python3 tools/build_door_sfx.py"""
import wave
import numpy as np

SR = 22050
rng = np.random.default_rng(7)


def save(name, x):
    x = x / max(1e-6, np.abs(x).max()) * 0.9
    with wave.open("assets/sfx/" + name, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())


def env(n, a, d):
    t = np.arange(n) / SR
    return np.minimum(1, t / max(a, 1e-4)) * np.exp(-t / d)


def clink(freq):
    n = int(0.18 * SR)
    t = np.arange(n) / SR
    s = sum(np.sin(2 * np.pi * freq * k * t) / k for k in (1, 2.76, 5.4))
    return s * env(n, 0.001, 0.04)


def thud(dur=0.5, f=55):
    n = int(dur * SR)
    t = np.arange(n) / SR
    body = np.sin(2 * np.pi * f * t * (1 - 0.4 * t)) * env(n, 0.002, 0.12)
    noise = rng.normal(0, 1, n) * env(n, 0.001, 0.03)
    return body + 0.5 * noise


def place(buf, s, at):
    i = int(at * SR)
    buf[i:i + len(s)] += s[: len(buf) - i]


# rattle: a burst of jangling clinks with a dull knock under them
r = np.zeros(int(0.9 * SR))
for k in range(16):
    place(r, clink(rng.uniform(1800, 3400)) * rng.uniform(0.4, 1), k * 0.045 + rng.uniform(0, 0.02))
for k in range(3):
    place(r, thud(0.3, 70) * 0.8, k * 0.25)
save("chain_rattle.wav", r)

# bust: big thud + wood crack + chain falling
b = np.zeros(int(1.6 * SR))
place(b, thud(0.9, 45) * 1.5, 0)
crack = rng.normal(0, 1, int(0.25 * SR)) * env(int(0.25 * SR), 0.0005, 0.05)
place(b, crack, 0.01)
for k in range(12):
    place(b, clink(rng.uniform(1500, 3000)) * (1 - k / 14), 0.25 + k * 0.06 + rng.uniform(0, 0.03))
save("door_bust.wav", b)

# roar: growl (low saw with jitter) through a noisy throat, swelling then fading
n = int(2.2 * SR)
t = np.arange(n) / SR
f0 = 70 + 25 * np.sin(2 * np.pi * 0.7 * t) + rng.normal(0, 4, n).cumsum() * 0.002
ph = 2 * np.pi * np.cumsum(f0) / SR
saw = 2 * ((ph / (2 * np.pi)) % 1) - 1
rough = 1 + 0.6 * np.sin(2 * np.pi * 31 * t) * rng.uniform(0.6, 1, n)
noise = np.convolve(rng.normal(0, 1, n), np.ones(12) / 12, "same")
shape = np.minimum(1, t / 0.25) * np.clip((2.2 - t) / 0.9, 0, 1)
roar = (saw * rough + 1.2 * noise) * shape
roar = np.tanh(roar * 2.5)
save("roar.wav", roar)
print("ok")
