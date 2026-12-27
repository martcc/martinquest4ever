"""Sounds for the Warden's entrance in the gym (synthesised here, no outside recordings):

  assets/sfx/time_freeze.wav   a clock ticking that slows and stops, under a deep reversed swell and a
                               glassy ring: the moment time stops
  assets/sfx/time_resume.wav   the swell played forwards and cut off: time starts again
  assets/sfx/armor_step.wav    one heavy plate-armour footstep (a thud and a short metal jingle)
  assets/sfx/sword_slash.wav   a long blade cutting the air, with a ringing steel edge

    python3 tools/build_warden_sfx.py      (from game4/)
"""
import wave
from pathlib import Path

import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "assets" / "sfx"
rng = np.random.default_rng(13)


def save(name, x, peak=0.85):
    x = x / max(1e-9, np.abs(x).max()) * peak
    with wave.open(str(OUT / name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())


def t_(sec):
    return np.arange(int(sec * SR)) / SR


def lowpass(x, a):
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += a * (v - acc)
        y[i] = acc
    return y


def tick(sec=0.05, f=2600):
    t = t_(sec)
    return (np.sin(2 * np.pi * f * t) * 0.6 + rng.normal(0, 1, t.size) * 0.4) * np.exp(-t * 90)


def ring(sec, freqs, decay):
    t = t_(sec)
    return sum(np.sin(2 * np.pi * f * t) * a for f, a in freqs) * np.exp(-t * decay)


def swell(sec):
    t = t_(sec)
    f = 38 + 30 * t / sec
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.5 * np.sin(2 * np.pi * np.cumsum(f * 1.5) / SR)
    n = lowpass(rng.normal(0, 1, t.size), 0.03)
    return (s * 0.7 + n * 1.5) * (t / sec) ** 2.2


def main():
    # time freeze: ticks slowing to a stop, the swell builds under them, a ring when it all stops
    total = 2.8
    x = np.zeros(int(total * SR))
    at, gap = 0.0, 0.18
    while at < 1.5:
        k = tick()
        i = int(at * SR)
        x[i:i + k.size] += k * 0.5
        at += gap
        gap *= 1.28
    sw = swell(1.7)
    x[:sw.size] += sw * 0.9
    r = ring(1.0, [(880, 0.5), (1320, 0.35), (2093, 0.25), (2794, 0.12)], 3.2)
    i = int(1.68 * SR)
    x[i:i + r.size] += r * 0.8
    save("time_freeze.wav", x)

    # time resumes: the swell backwards (falling away), with a single tick at the end
    sw = swell(1.1)[::-1]
    x = np.zeros(int(1.4 * SR))
    x[:sw.size] += sw
    k = tick()
    x[int(1.15 * SR):int(1.15 * SR) + k.size] += k * 0.6
    save("time_resume.wav", x, 0.75)

    # armour step: low thud + short jingle of plates
    t = t_(0.45)
    thud = np.sin(2 * np.pi * 70 * t) * np.exp(-t * 28) + lowpass(rng.normal(0, 1, t.size), 0.08) * np.exp(-t * 35) * 1.2
    jingle = np.zeros_like(t)
    for d in (0.0, 0.025, 0.06):
        rr = ring(0.3, [(rng.uniform(2400, 3600), 0.4), (rng.uniform(4200, 5200), 0.25)], 40)
        i = int((0.01 + d) * SR)
        jingle[i:i + rr.size] += rr[:max(0, min(rr.size, t.size - i))]
    save("armor_step.wav", thud + jingle * 0.35, 0.7)

    # sword slash: band-swept noise whoosh plus a steel ring on the edge
    t = t_(0.55)
    n = rng.normal(0, 1, t.size)
    env = np.exp(-((t - 0.13) / 0.06) ** 2)
    hi = n - lowpass(n, 0.25)
    wh = (lowpass(n, 0.35) * 0.6 + hi * 0.8) * env
    edge = ring(0.5, [(3150, 0.4), (4730, 0.2), (6300, 0.1)], 9)
    x = wh
    i = int(0.1 * SR)
    x[i:] += edge[:x.size - i] * 0.25
    save("sword_slash.wav", x, 0.8)


if __name__ == "__main__":
    main()
