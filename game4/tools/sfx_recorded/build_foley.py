"""Real foley for the story scenes, replacing the old cartoon whistle/boing cues. All CC0:
Kenney's RPG Audio (https://opengameart.org/content/50-rpg-sound-effects) and rubberduck's
100 CC0 SFX (https://opengameart.org/content/100-cc0-sfx).
    python build_foley.py SRC_DIR OUT_DIR      (SRC_DIR holds the .ogg files named below)
Makes:
  cloth_turn.wav, cloth_turn_2.wav, cloth_turn_3.wav  someone turning sharply to look (clothes rustle)
  run_steps.wav        a quick run on a hard floor (6 steps)
  scurry.wav           several small feet scattering at once (goblins running off)
  daggers_drawn.wav    three blades coming out, one after another
  stomp_charge.wav     big heavy footfalls closing in fast (the mother goblin)
  desk_slam.wav        a fist slammed on a wooden counter
"""
import sys, subprocess
import numpy as np
from scipy.signal import butter, sosfilt, resample_poly

R = 44100
SRC, OUT = sys.argv[1], sys.argv[2]


def load(name):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", f"{SRC}/{name}.ogg", "-ac", "1", "-ar", str(R), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32).astype(np.float64)
    on = np.argmax(np.abs(x) > 0.03 * np.abs(x).max())
    x = x[max(0, on - 30):]
    return x / np.abs(x).max()


def pitch(x, ratio):   # ratio < 1 = lower and slower (tape-style)
    up, down = int(round(100 / ratio)), 100
    return resample_poly(x, up, down)


def filt(x, kind, f, order=4):
    return sosfilt(butter(order, f, kind, fs=R, output="sos"), x)


def mix(parts, dur):
    m = np.zeros(int(dur * R))
    for x, at, g in parts:
        a = int(at * R)
        m[a:a + len(x)] += g * x[:len(m) - a]
    n = int(0.03 * R)
    m[-n:] *= np.linspace(1, 0, n)
    return m


def save(name, x, peak_db):
    x = x * (10 ** (peak_db / 20) / np.abs(x).max())
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(R), "-ac", "1", "-i", "-", f"{OUT}/{name}.wav"],
                   input=(x * 32767).astype("<i2").tobytes(), check=True)
    print(name, f"{len(x) / R:.2f}s")


steps = [load(f"footstep0{i}") for i in range(10)]
save("cloth_turn", mix([(load("cloth2"), 0, 1.0)], 0.45), -6)
save("cloth_turn_2", mix([(load("cloth3"), 0, 1.0)], 0.5), -6)
save("cloth_turn_3", mix([(load("cloth4"), 0, 1.0)], 0.45), -6)
save("run_steps", mix([(steps[i % 10], 0.13 * i, 1.0 - 0.08 * i) for i in range(6)], 1.05), -5)
rng = np.random.default_rng(7)
sc = []
for i in range(16):
    s = filt(pitch(steps[int(rng.integers(10))], 1.25), "highpass", 180)
    sc.append((s, 0.07 * i + rng.uniform(0, 0.04), 1.0 - 0.045 * i))
save("scurry", mix(sc, 1.5), -6)
save("daggers_drawn", mix([(load("drawKnife1"), 0.0, 1.0), (load("drawKnife3"), 0.11, 0.85), (load("drawKnife2"), 0.2, 0.75)], 0.75), -4)
st = []
for i in range(3):
    s = filt(pitch(steps[(i * 3) % 10], 0.55), "lowpass", 1400)
    st.append((s, 0.085 * i, 0.75 + 0.12 * i))
thud = filt(pitch(load("chop"), 0.5), "lowpass", 900)
st.append((thud, 0.25, 1.0))
save("stomp_charge", mix(st, 0.9), -2)
save("desk_slam", mix([(filt(load("wooden_01"), "lowpass", 3000), 0, 1.0),
                       (filt(pitch(load("chop"), 0.6), "lowpass", 1200), 0.0, 0.8)], 0.7), -2)
