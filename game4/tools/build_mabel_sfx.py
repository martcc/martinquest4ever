"""Builds the Mabel-encounter sounds (numpy, deterministic). Run from game4/.
  assets/sfx/alert_exclaim.wav  "!" over someone's head: a quick bright two-note pop
  assets/sfx/alert_question.wav "?" over someone's head: a rising-then-dipping wobble
  assets/sfx/reveal_sting.wav   a big revelation: low hit, rising shimmer, ringing tail"""
import wave
from pathlib import Path
import numpy as np

R = 22050
OUT = Path(__file__).resolve().parent.parent / "assets" / "sfx"


def save(name, x):
    x = x / np.max(np.abs(x)) * 0.85
    with wave.open(str(OUT / name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(R)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    print("wrote", OUT / name)


def tone(f, dur, decay, shape="sq"):
    t = np.arange(int(R * dur)) / R
    ph = 2 * np.pi * np.cumsum(np.broadcast_to(f, t.shape)) / R
    s = np.sign(np.sin(ph)) * 0.5 + np.sin(ph) * 0.5 if shape == "sq" else np.sin(ph)
    return s * np.exp(-t / decay)


# "!": two quick rising square blips
a = tone(880, 0.07, 0.05)
b = tone(1320, 0.16, 0.07)
save("alert_exclaim.wav", np.concatenate([a, np.zeros(int(R * 0.015)), b]))

# "?": a single note that bends up then down
t = np.arange(int(R * 0.34)) / R
f = 620 + 260 * np.sin(np.pi * np.clip(t / 0.3, 0, 1))
save("alert_question.wav", tone(f, 0.34, 0.18))

# reveal: a low boom, a shimmer swelling up, and a bright chord ringing out
n = int(R * 2.4)
t = np.arange(n) / R
rng = np.random.default_rng(18)
boom = np.sin(2 * np.pi * (55 + 30 * np.exp(-t / 0.08)) * t) * np.exp(-t / 0.55)
shimmer = sum(np.sin(2 * np.pi * f0 * (1 + 0.004 * np.sin(2 * np.pi * 6 * t)) * t) for f0 in (659, 784, 988, 1319))
shimmer *= np.clip(t / 0.25, 0, 1) * np.exp(-np.clip(t - 0.25, 0, None) / 0.9) * 0.22
hit = rng.standard_normal(n) * np.exp(-t / 0.05) * 0.4
save("reveal_sting.wav", boom + shimmer + hit)

# suspense riser: a low drone and a high whine climbing together for ~6 s, tremolo speeding up
# (meant to be cut off by Coach's whistle just before it peaks)
n = int(R * 6.0)
t = np.arange(n) / R
k = t / 6.0
f_lo = 70 + 50 * k ** 2
f_hi = 700 + 900 * k ** 1.6
trem = 0.6 + 0.4 * np.sin(2 * np.pi * np.cumsum(3 + 14 * k) / R)
lo = np.sin(2 * np.pi * np.cumsum(f_lo) / R) + 0.4 * np.sin(4 * np.pi * np.cumsum(f_lo) / R)
hi = np.sin(2 * np.pi * np.cumsum(f_hi) / R) * 0.35
noise = np.convolve(rng.standard_normal(n), np.ones(30) / 30, "same") * 0.6
save("suspense_riser.wav", (lo * 0.6 + hi + noise * k) * trem * (0.15 + 0.85 * k ** 1.3))
