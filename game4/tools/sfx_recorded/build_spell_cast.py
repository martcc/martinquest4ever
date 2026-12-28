"""spell_cast.wav: Sanjeev gathering power for a serious spell (Memory Unlock on Mabel and Kevius,
tracing the Warden's mind lock). Martin, 2026-12-28: the old bell jingle was too silly here, it has to
sound serious. Synthesised, no recordings:
  - a low weighted thump as he plants the staff
  - a dark swelling drone (G1, D2, G2 on detuned saws, low-passed), with a quiet Ab2 rubbing against
    the G for tension, slow beating
  - a breathy rising air (band-passed noise sweeping up) as the power gathers
  - a long low tail
    python3 tools/sfx_recorded/build_spell_cast.py      (from game4/)  -> assets/sfx/spell_cast.wav
"""
import wave
import numpy as np

RATE = 44100
DUR = 4.2
t = np.arange(int(RATE * DUR)) / RATE
rng = np.random.default_rng(3)


def saw(f, detune=0.0):
    ph = (f * (1 + detune)) * t
    return 2.0 * (ph - np.floor(ph + 0.5))


def lowpass(x, cutoff):
    # one-pole, run twice for a softer 12 dB slope
    a = np.exp(-2 * np.pi * cutoff / RATE)
    for _ in range(2):
        y = np.empty_like(x)
        acc = 0.0
        for i, v in enumerate(x):
            acc = (1 - a) * v + a * acc
            y[i] = acc
        x = y
    return x


# the drone: swells in over 1.9 s, holds, fades out over the last 1.4 s
swell = np.clip(t / 1.9, 0, 1) ** 1.6
fade = np.clip((DUR - t) / 1.4, 0, 1)
env = swell * fade
drone = np.zeros_like(t)
for f, amp in [(49.0, 1.0), (73.42, 0.55), (98.0, 0.45)]:
    for d in (-0.004, 0.0, 0.0045):
        drone += amp * saw(f, d)
drone += 0.18 * saw(103.83)           # Ab2 against the G: the uneasy rub
drone = lowpass(drone, 420.0)
drone *= env * (0.85 + 0.15 * np.sin(2 * np.pi * 0.9 * t))

# the air: noise band-passed by a rising centre, gathering, cut short before the tail
noise = rng.standard_normal(len(t))
lo = lowpass(noise, 300.0)
hi = lowpass(noise, 2200.0)
air = (hi - lo) * np.clip(t / 2.6, 0, 1) ** 2 * np.clip((3.1 - t) / 0.5, 0, 1)

# the thump as the staff comes up
th = np.sin(2 * np.pi * (52.0 * t - 18.0 * t ** 2)) * np.exp(-t * 7.0) * (t < 0.6)

mix = 0.55 * drone / np.max(np.abs(drone)) + 0.14 * air / np.max(np.abs(air)) + 0.6 * th
mix = np.tanh(mix * 1.3)
mix *= np.clip(t / 0.004, 0, 1)
mix = mix / np.max(np.abs(mix)) * 0.8
with wave.open("assets/sfx/spell_cast.wav", "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(RATE)
    w.writeframes((mix * 32767).astype("<i2").tobytes())
print("ok", len(mix) / RATE)
