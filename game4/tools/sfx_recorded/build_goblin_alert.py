"""goblin_alert.wav: the goblins' attack cue (replaces the slide-whistle "!" in the goblin scenes).
A dark orchestral stab: low strings hit C1 against a C#2 (minor 9th), a low piano C1, a timpani
under it, and a short filtered metal scrape on top like a blade coming out. Room reverb tail.
All CC0, from the VSCO 2 Community Edition samples (https://github.com/sgossner/VSCO-2-CE).
    python build_goblin_alert.py VSCO_DIR OUT.wav
"""
import sys, subprocess
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve, resample_poly

R = 44100
V, OUT = sys.argv[1], sys.argv[2]


def load(rel, dur):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", f"{V}/{rel}", "-ac", "1", "-ar", str(R), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32).astype(np.float64)
    on = np.argmax(np.abs(x) > 0.05 * np.abs(x).max())      # start right on the attack
    x = x[max(0, on - 40):][:int(dur * R)]
    x /= np.abs(x).max()
    n = int(0.25 * R)
    x[-n:] *= np.linspace(1, 0, n) ** 2
    return x


def filt(x, kind, f, order=4):
    return sosfilt(butter(order, f, kind, fs=R, output="sos"), x)


def place(mix, x, at, gain):
    a = int(at * R)
    mix[a:a + len(x)] += gain * x[:len(mix) - a]


mix = np.zeros(int(1.6 * R))
place(mix, load("Strings/Cello Section/spic/spic_C1_v2_RR1.wav", 1.2), 0.0, 0.9)
place(mix, load("Strings/Cello Section/spic/spic_C1_v2_RR2.wav", 1.2), 0.012, 0.6)
place(mix, load("Strings/Solo Contrabass/Spic/BKCtbss_Spic_C1_v3_rr1.wav", 1.2), 0.0, 0.8)
place(mix, load("Strings/Solo Contrabass/Spic/BKCtbss_Spic_C#2_v1_rr1.wav", 1.2), 0.004, 0.45)
place(mix, filt(load("Keys/Upright Nr1/UR1_C1_f_RR1.wav", 1.5), "lowpass", 1800), 0.0, 0.7)
place(mix, load("Percussion/Timpani/Timpani2_Hit_v4_rr1_Sum.wav", 1.5), 0.0, 0.9)
# blade: the metal scrape, a bit lower, only its bright part, short
blade = load("VSCO 1 Percussion/varMetal/various/bell_tree_metalscrape1.wav", 0.45)
blade = filt(resample_poly(blade, 5, 4), "highpass", 2500)
blade /= np.abs(blade).max()
place(mix, blade, 0.02, 0.22)
# a little low-end weight and the room
mix = filt(mix, "highpass", 30, 2)
rng = np.random.default_rng(3)
t = np.arange(int(0.9 * R)) / R
ir = rng.standard_normal(len(t)) * np.exp(-t / 0.22)
ir = filt(ir, "lowpass", 3500)
wet = fftconvolve(mix, ir)[:len(mix)]
mix = mix + 0.18 * wet / np.abs(wet).max() * np.abs(mix).max()
n = int(0.35 * R)
mix[-n:] *= np.linspace(1, 0, n) ** 2
mix *= 0.89 / np.abs(mix).max()          # about -1 dBFS peak
pcm = (mix * 32767).astype("<i2").tobytes()
subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(R), "-ac", "1", "-i", "-", OUT],
               input=pcm, check=True)
print("wrote", OUT, f"{len(mix) / R:.2f}s")
