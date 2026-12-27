"""Greyson's pistol in battle: the shot and the spent casing hitting the floor.

Synthesised here (no outside recordings), so there's nothing to credit:
  pistol_shot.wav   a sharp crack (broadband noise, ~2 ms attack), the low body thump of the
                    charge, and a short gym-sized room tail.
  shell_casing.wav  a small brass casing: three inharmonic partials, bouncing twice on the floor.

    python tools/sfx_recorded/build_pistol.py
"""
import os
import wave

import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sfx")
rng = np.random.default_rng(7)


def lowpass(x, cutoff):
    # one-pole low-pass, run twice (12 dB/oct)
    a = np.exp(-2.0 * np.pi * cutoff / SR)
    for _ in range(2):
        y = np.empty_like(x)
        acc = 0.0
        for i, v in enumerate(x):
            acc = (1 - a) * v + a * acc
            y[i] = acc
        x = y
    return x


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def save(name, x):
    x = x / (np.max(np.abs(x)) + 1e-9) * 0.89
    pcm = (x * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print(name, round(len(x) / SR, 2), "s")


def shot():
    n = int(SR * 0.9)
    t = np.arange(n) / SR
    noise = rng.standard_normal(n)
    # the crack: bright noise, near-instant attack, gone in ~60 ms
    crack_env = (1 - np.exp(-t / 0.0015)) * np.exp(-t / 0.018)
    crack = highpass(noise, 900.0) * crack_env
    # the thump of the charge: a falling sine (150 -> 55 Hz) and low noise
    f = 55 + 95 * np.exp(-t / 0.03)
    thump = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.06)
    thump += lowpass(noise, 300.0) * 6.0 * np.exp(-t / 0.05)
    # the room: darker noise, slow decay, a few ms after the crack
    room = lowpass(rng.standard_normal(n), 2200.0) * np.exp(-np.maximum(t - 0.012, 0) / 0.16)
    room *= (t > 0.008)
    x = 1.0 * crack + 0.9 * thump + 0.35 * room
    # a touch of saturation so it reads as loud on small speakers
    x = np.tanh(2.2 * x / np.max(np.abs(x)))
    return x


def casing():
    n = int(SR * 0.75)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for start, amp in [(0.0, 1.0), (0.17, 0.55), (0.29, 0.3), (0.36, 0.15)]:
        tt = t - start
        on = tt >= 0
        tt = np.where(on, tt, 0)
        tone = (np.sin(2 * np.pi * 3150 * tt) + 0.7 * np.sin(2 * np.pi * 5230 * tt)
                + 0.45 * np.sin(2 * np.pi * 7410 * tt))
        hit = highpass(rng.standard_normal(n), 3000.0) * np.exp(-tt / 0.002)
        x += on * amp * (tone * np.exp(-tt / 0.045) + 0.6 * hit)
    return x


if __name__ == "__main__":
    save("pistol_shot.wav", shot())
    save("shell_casing.wav", casing())
