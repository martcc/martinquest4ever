"""The dorm elevator (Martin: doors open, they get in, the doors close, the ride, then the same backwards on
the other floor, with proper sounds). All synthesized here, nothing recorded.
  elevator_ding.wav    the arrival chime: two soft bell tones, high then low
  elevator_doors.wav   the doors sliding (open or shut): a motor whine, a rolling rumble, a soft bump at the end
  elevator_ride.wav    the ride: the brake lets go, the motor spins up, a hum with cable creaks, it slows, a settle
Run from game4/:  python tools/sfx_recorded/build_elevator_sfx.py"""
import numpy as np
import wave
from scipy.signal import lfilter

R = 44100
rng = np.random.default_rng(57)


def t_(sec):
    return np.arange(int(R * sec)) / R


def lp(x, a):
    return lfilter([a], [1, a - 1], x)


def noise(sec):
    return rng.standard_normal(int(R * sec))


def write(name, x, peak=0.85):
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    fade = min(len(x), int(0.02 * R))
    x[-fade:] *= np.linspace(1, 0, fade)
    x[:64] *= np.linspace(0, 1, 64)
    with wave.open(f"assets/sfx/{name}", "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(R)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    print("wrote", name, round(len(x) / R, 2), "s")


def bell(sec, f, decay):
    t = t_(sec)
    out = np.zeros_like(t)
    for k, (m, a) in enumerate(((1, 1.0), (2.0, 0.35), (2.76, 0.18), (5.4, 0.06))):
        out += a * np.sin(2 * np.pi * f * m * t) * np.exp(-t * decay * (1 + 0.6 * k))
    return out * np.minimum(1, t / 0.004)


# ding: E6 then C6, like a hall lantern
d = np.zeros(int(R * 1.6))
b1 = bell(1.2, 1318.5, 3.2)
b2 = bell(1.3, 1046.5, 2.8)
d[:len(b1)] += b1
s = int(0.38 * R)
d[s:s + len(b2)] += b2[:len(d) - s]
write("elevator_ding.wav", d, 0.6)

# doors: 1.2 s of motor whine + rolling rumble, a soft thump at the end
t = t_(1.3)
whine = np.sin(2 * np.pi * np.cumsum(180 + 60 * np.sin(np.pi * np.minimum(t / 1.1, 1))) / R) * 0.25
roll = lp(noise(1.3), 0.04) * 3.0
shape = np.sin(np.pi * np.minimum(t / 1.15, 1)) ** 0.6
doors = (whine + roll) * shape
thump = lp(noise(0.12), 0.08) * np.exp(-t_(0.12) * 40) * 4
s = int(1.12 * R)
doors[s:s + len(thump)] += thump[:len(doors) - s]
write("elevator_doors.wav", doors, 0.55)

# the ride: 3.4 s
T = 3.4
t = t_(T)
speed = np.clip(t / 0.8, 0, 1) * np.clip((T - 0.4 - t) / 0.8, 0, 1)
motor = np.sin(2 * np.pi * np.cumsum(55 + 45 * speed) / R) * 0.6 + np.sin(2 * np.pi * np.cumsum(110 + 90 * speed) / R) * 0.25
hum = lp(noise(T), 0.02) * 4 * (0.3 + speed)
ride = (motor + hum) * (0.15 + 0.85 * speed)
clunk = lp(noise(0.15), 0.12) * np.exp(-t_(0.15) * 30) * 3
ride[:len(clunk)] += clunk
s = int((T - 0.35) * R)
ride[s:s + len(clunk)] += clunk[:len(ride) - s] * 0.8
for c0 in (1.1, 1.9, 2.5):           # cable creaks
    n = int(0.18 * R)
    cr = np.sin(2 * np.pi * np.cumsum(np.linspace(700, 520, n)) / R) * np.exp(-np.linspace(0, 4, n)) * 0.12
    s = int(c0 * R)
    ride[s:s + n] += cr
write("elevator_ride.wav", ride, 0.7)
