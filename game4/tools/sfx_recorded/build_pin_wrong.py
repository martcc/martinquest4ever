"""pin_wrong.wav: the keypad's wrong-PIN sound. A soft, low double beep like a real door keypad,
instead of the harsh disc_error buzz (Martin 2026-12-25). Pure sine tones with gentle attack and release.
Usage: python build_pin_wrong.py <game4 folder>"""
import sys, os, wave
import numpy as np
R = 44100

def beep(f, dur):
    t = np.arange(int(dur * R)) / R
    x = np.sin(2 * np.pi * f * t) + 0.12 * np.sin(2 * np.pi * 2 * f * t)
    a, r = int(0.008 * R), int(0.06 * R)
    env = np.ones(len(t)); env[:a] = np.linspace(0, 1, a) ** 2; env[-r:] = np.linspace(1, 0, r) ** 2
    return x * env

x = np.zeros(int(0.5 * R))
for at, f in ((0.0, 523.0), (0.2, 440.0)):   # two short beeps, the second a step lower: "nope"
    b = beep(f, 0.14); i = int(at * R); x[i:i + len(b)] += b
x = x / np.abs(x).max() * 0.35
with wave.open(os.path.join(sys.argv[1], "assets", "sfx", "pin_wrong.wav"), "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
    w.writeframes((x * 32767).astype(np.int16).tobytes())
print("ok")
