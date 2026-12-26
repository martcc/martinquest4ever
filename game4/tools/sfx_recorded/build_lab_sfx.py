"""The lounge-to-lab sounds (Martin: kick ass, high budget). All synthesized here, nothing recorded.
  lab_button.wav   the giant red button: a heavy mechanical clunk, a relay click, a sub drop
  lab_klaxon.wav   one cycle of the alarm: a two-tone siren through a horn (loops)
  lab_slam.wav     a blast shutter hitting the floor: impact, metal ring, rattle, debris
  lab_shutter.wav  a shutter rolling down fast: geared rattle rising in pitch
  lab_grind.wav    the floor splitting: deep grinding rumble, metal scrape, a hydraulic groan
  lab_hiss.wav     a burst of hydraulic steam
  lab_clank.wav    a wall panel flipping over and locking: a whoosh, then a clank
  lab_powerup.wav  the lab coming on: a rising sweep into a big hum and a bass hit
Run from game4/:  python tools/sfx_recorded/build_lab_sfx.py"""
import numpy as np
import wave

R = 44100
rng = np.random.default_rng(31)


def t_(sec):
    return np.arange(int(R * sec)) / R


def lp(x, a):
    """one-pole low-pass, a in (0,1): smaller = darker"""
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += a * (v - acc)
        y[i] = acc
    return y


def hp(x, a):
    return x - lp(x, a)


def env(n, att, dec, curve=4.0):
    e = np.ones(n)
    na = max(1, int(att * R))
    e[:na] = np.linspace(0, 1, na)
    e[na:] = np.exp(-np.arange(n - na) / R * curve / max(dec, 1e-3))
    return e


def metal(sec, freqs, decay, amp=1.0):
    t = t_(sec)
    out = np.zeros_like(t)
    for k, f in enumerate(freqs):
        out += np.sin(2 * np.pi * f * t + rng.random() * 6) * np.exp(-t * decay * (1 + 0.3 * k)) / (1 + 0.4 * k)
    return out * amp


def noise(sec):
    return rng.standard_normal(int(R * sec))


def mix(*parts, length=None):
    n = length or max(len(p[1]) + int(p[0] * R) for p in parts)
    out = np.zeros(n)
    for start, x in parts:
        s = int(start * R)
        e = min(n, s + len(x))
        out[s:e] += x[:e - s]
    return out


def sat(x, k=2.0):
    return np.tanh(x * k) / np.tanh(k)


def write(name, x, peak=0.9):
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    fade = min(len(x), int(0.01 * R))
    x[-fade:] *= np.linspace(1, 0, fade)
    with wave.open(f"assets/sfx/{name}", "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(R)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    print("wrote", name, round(len(x) / R, 2), "s")


def thud(sec, f0, f1, decay):
    t = t_(sec)
    f = f1 + (f0 - f1) * np.exp(-t * 18)
    ph = 2 * np.pi * np.cumsum(f) / R
    return np.sin(ph) * np.exp(-t * decay)


# the button: clunk + click + sub drop
clunk = lp(noise(0.12), 0.25) * env(int(0.12 * R), 0.001, 0.04) * 1.2
click = hp(noise(0.02), 0.6) * env(int(0.02 * R), 0.0005, 0.004)
sub = thud(0.9, 120, 38, 3.0)
relay = metal(0.25, [2300, 3410, 5200], 30, 0.25)
write("lab_button.wav", mix((0, clunk), (0, click * 0.8), (0.01, sub * 0.9), (0.09, relay)))

# klaxon: two tones alternating, horn-ish (odd harmonics, saturated), 1.2 s cycle
t = t_(1.2)
f = np.where((t % 1.2) < 0.6, 640.0, 480.0)
f = lp(f, 0.004) if False else f
ph = 2 * np.pi * np.cumsum(f) / R
horn = sum(np.sin(k * ph) / k for k in (1, 3, 5, 7))
horn = sat(horn * 1.4, 2.5)
horn += 0.3 * sat(np.sin(ph * 0.5 + 0.3), 2.0)
trem = 0.85 + 0.15 * np.sin(2 * np.pi * 7 * t)
horn = lp(horn * trem, 0.35)
write("lab_klaxon.wav", horn, 0.7)

# slam: big impact, metal ring, rattle, grit
imp = lp(noise(0.3), 0.08) * env(int(0.3 * R), 0.001, 0.08) * 2.0
boom = thud(1.4, 90, 30, 2.4) * 1.4
ring = metal(1.6, [182, 247, 391, 523, 777, 1103], 3.2, 0.6)
rattle = hp(noise(0.7), 0.3) * env(int(0.7 * R), 0.002, 0.25) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 26 * t_(0.7)))) * 0.35
grit = hp(noise(1.0), 0.5) * env(int(1.0 * R), 0.05, 0.5) * 0.12
write("lab_slam.wav", sat(mix((0, imp), (0, boom), (0.005, ring), (0.03, rattle), (0.05, grit)), 1.6))

# shutter coming down: geared rattle, pitch rising
sec = 0.9
t = t_(sec)
rate = 30 + 50 * t / sec
ph = 2 * np.pi * np.cumsum(rate) / R
teeth = (np.sin(ph) > 0.6).astype(float)
gear = hp(noise(sec), 0.4) * teeth * 0.8 + lp(noise(sec), 0.05) * 0.5
gear *= np.minimum(1, t / 0.05)
write("lab_shutter.wav", gear, 0.75)

# floor grinding open: rumble + scrape + groan (3 s)
sec = 3.0
t = t_(sec)
rumble = lp(noise(sec), 0.01) * 4 * (0.6 + 0.4 * np.sin(2 * np.pi * 1.3 * t))
scrape = hp(noise(sec), 0.2) * (0.5 + 0.5 * np.sin(2 * np.pi * 11 * t + 2 * np.sin(2 * np.pi * 0.7 * t))) ** 4 * 0.6
gf = 70 + 25 * np.sin(2 * np.pi * 0.35 * t)
groan = sat(np.sin(2 * np.pi * np.cumsum(gf) / R) * 1.5, 2) * 0.35
g = (rumble + scrape + groan) * np.minimum(1, t / 0.2) * np.minimum(1, (sec - t) / 0.5)
write("lab_grind.wav", sat(g, 1.4))

# hiss: steam burst
sec = 1.4
h = hp(noise(sec), 0.35) * env(int(sec * R), 0.01, 0.6)
h += lp(noise(sec), 0.2) * env(int(sec * R), 0.005, 0.15) * 0.6
write("lab_hiss.wav", h, 0.6)

# panel flip: whoosh then clank
sec = 0.35
w_ = lp(noise(sec), 0.12) * np.sin(np.pi * t_(sec) / sec) ** 2 * 0.5
ck = mix((0, metal(0.5, [420, 610, 1240, 1870, 2950], 9, 0.8)), (0, lp(noise(0.08), 0.2) * env(int(0.08 * R), 0.0005, 0.02)))
write("lab_clank.wav", mix((0, w_), (0.22, ck)), 0.8)

# power-up: rising sweep into a hum and a bass hit
sec = 2.4
t = t_(sec)
f = 60 * 2 ** (4 * np.minimum(t, 1.4) / 1.4)
ph = 2 * np.pi * np.cumsum(f) / R
sweep = (np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.25 * np.sign(np.sin(ph))) * np.minimum(1, t / 1.4) * 0.5
hum = (np.sin(2 * np.pi * 120 * t) + 0.5 * np.sin(2 * np.pi * 240 * t) + 0.2 * np.sin(2 * np.pi * 360 * t)) * (t > 1.4) * np.exp(-(t - 1.4).clip(0) * 1.4) * 0.6
hit = np.zeros_like(t)
hb = thud(1.0, 140, 40, 3.0)
s = int(1.4 * R)
hit[s:s + len(hb)] += hb[:len(t) - s]
write("lab_powerup.wav", sat(sweep + hum + hit * 1.2, 1.5))

# ---- the bots coming in
# servo: a whining motor, up then settling
sec = 0.8
t = t_(sec)
f = 300 + 500 * np.sin(np.pi * np.minimum(t / 0.5, 1)) ** 2
ph = 2 * np.pi * np.cumsum(f) / R
servo = (np.sign(np.sin(ph)) * 0.3 + np.sin(2 * ph) * 0.4) * env(len(t), 0.02, 0.5, 2.5)
servo = lp(servo, 0.3) + hp(noise(sec), 0.5) * 0.05 * env(len(t), 0.02, 0.4)
write("lab_servo.wav", servo, 0.6)

# boot: a robot powering on: three rising chirps and a bright confirm tone, a crunchy buzz under it
parts = []
for k, (f0, f1) in enumerate(((300, 900), (450, 1300), (600, 1800))):
    tt = t_(0.12)
    ff = f0 + (f1 - f0) * tt / 0.12
    parts.append((k * 0.14, sat(np.sin(2 * np.pi * np.cumsum(ff) / R) * 2, 3) * env(len(tt), 0.003, 0.1, 2)))
tt = t_(0.7)
conf = (np.sin(2 * np.pi * 1320 * tt) + 0.5 * np.sin(2 * np.pi * 1980 * tt)) * env(len(tt), 0.005, 0.6, 3)
buzz = sat(np.sin(2 * np.pi * 55 * t_(1.2)) * 3, 3) * 0.25 * env(int(1.2 * R), 0.05, 1.0, 2)
write("lab_boot.wav", mix(*parts, (0.45, conf * 0.6), (0.0, buzz)), 0.7)

# scan: a laser scan drawing a body in: a buzzing sweep with crackle
sec = 1.5
t = t_(sec)
f = 900 + 600 * np.sin(2 * np.pi * 2.2 * t)
ph = 2 * np.pi * np.cumsum(f) / R
scan = sat(np.sin(ph) + 0.6 * np.sin(3.01 * ph), 2.5) * 0.4
crack = hp(noise(sec), 0.7) * (rng.random(len(t)) > 0.985) * 1.2
zap = sat(np.sin(2 * np.pi * np.cumsum(2000 * np.exp(-t * 6) + 80) / R) * 3, 3) * env(len(t), 0.001, 0.25, 3)
write("lab_scan.wav", (scan + crack) * np.minimum(1, t / 0.05) * np.minimum(1, (sec - t) / 0.2) + zap * 0.6, 0.7)

# lift: a hydraulic platform rising: low motor drone up in pitch, clanks at the end
sec = 2.2
t = t_(sec)
f = 50 + 40 * t / sec
ph = 2 * np.pi * np.cumsum(f) / R
lift = sat(np.sin(ph) * 2 + 0.5 * np.sin(2 * ph), 2) * 0.5 + lp(noise(sec), 0.05) * 1.5
lift *= np.minimum(1, t / 0.2) * np.minimum(1, (sec - t) / 0.15)
write("lab_lift.wav", mix((0, lift), (2.0, metal(0.6, [300, 470, 920], 8, 0.8))), 0.8)

# cable: a winch paying out fast, then a heavy landing
sec = 1.0
t = t_(sec)
rate = 60 - 30 * t / sec
teeth = (np.sin(2 * np.pi * np.cumsum(rate) / R) > 0.7).astype(float)
winch = hp(noise(sec), 0.3) * teeth * 0.5 + np.sin(2 * np.pi * np.cumsum(220 - 80 * t) / R) * 0.15
write("lab_cable.wav", winch, 0.6)

# ---- the robot people breaking apart (scripts/battle/bot_break.gd)
# explode: a crack, a big boom, metal shrapnel ringing, debris
sec = 2.0
boom = thud(sec, 160, 34, 2.2) * 1.5
crack = hp(noise(0.08), 0.5) * env(int(0.08 * R), 0.0005, 0.03) * 2
body = lp(noise(sec), 0.06) * env(int(sec * R), 0.002, 0.5) * 2.5
shrap = metal(1.4, [880, 1330, 2210, 3170, 4400], 4.0, 0.4)
deb = hp(noise(1.6), 0.4) * env(int(1.6 * R), 0.2, 1.0) * (rng.random(int(1.6 * R)) > 0.97) * 1.5
write("bot_explode.wav", sat(mix((0, crack), (0.01, boom), (0.01, body), (0.03, shrap), (0.25, deb)), 1.8))
# short: crackling electric arcs, buzzing, sputtering
sec = 1.6
t = t_(sec)
buzz = sat(np.sin(2 * np.pi * 120 * t) * 4, 3) * 0.3 * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 7 * t + 3 * np.sin(2 * np.pi * 2 * t))))
arcs = hp(noise(sec), 0.6) * (rng.random(len(t)) > 0.93) * 1.6
zz = sat(np.sin(2 * np.pi * np.cumsum(2400 + 1200 * np.sin(2 * np.pi * 13 * t)) / R) * 2, 3) * 0.12 * (np.sin(2 * np.pi * 3 * t) > 0)
write("bot_short.wav", (buzz + arcs + zz) * np.minimum(1, (sec - t) / 0.3), 0.75)
# laser: a whining beam that wavers and dies
sec = 1.6
t = t_(sec)
f = 1800 + 700 * np.sin(2 * np.pi * 6 * t) + 400 * np.sin(2 * np.pi * 1.1 * t)
ph = 2 * np.pi * np.cumsum(f) / R
las = (sat(np.sin(ph) * 2, 3) * 0.4 + np.sin(0.5 * ph) * 0.2) * np.minimum(1, t / 0.03) * np.minimum(1, (sec - t) / 0.2)
write("bot_laser.wav", las + hp(noise(sec), 0.5) * 0.04, 0.65)
# clatter: a metal piece hitting the floor
c = mix((0, metal(0.4, [640, 1020, 1710, 2600], 14, 0.8)), (0, lp(noise(0.05), 0.3) * env(int(0.05 * R), 0.0005, 0.015)))
write("bot_clatter.wav", c, 0.7)
# pop: a part snapping off: a crack and a spring
p1 = hp(noise(0.05), 0.4) * env(int(0.05 * R), 0.0005, 0.02) * 1.5
spr = np.sin(2 * np.pi * np.cumsum(900 - 500 * t_(0.3)) / R) * env(int(0.3 * R), 0.002, 0.2, 3) * 0.5
write("bot_pop.wav", mix((0, p1), (0.005, spr), (0.0, thud(0.25, 200, 80, 14) * 0.6)), 0.8)

# ---- the drones and Mecha Kirti's bench (scripts/battle/kirti_bench.gd)
# drone: rotor buzz, loops (2 s): a saw at the blade rate, chopped, with a motor whine
sec = 2.0
t = t_(sec)
blade = sat(np.sin(2 * np.pi * 95 * t) * 3, 3) * (0.6 + 0.4 * np.sin(2 * np.pi * 47.5 * t))
whine = np.sin(2 * np.pi * 760 * t + 0.4 * np.sin(2 * np.pi * 3 * t)) * 0.12
air = lp(noise(sec), 0.1) * 0.6
write("lab_drone.wav", lp(blade * 0.5 + whine + air, 0.5), 0.6)
# tractor: a rising, warbling beam hum
sec = 1.6
t = t_(sec)
f = 220 + 260 * t / sec
ph = 2 * np.pi * np.cumsum(f) / R
tr = (np.sin(ph) + 0.6 * np.sin(1.5 * ph + np.sin(2 * np.pi * 8 * t))) * np.minimum(1, t / 0.1) * np.minimum(1, (sec - t) / 0.2) * 0.4
write("lab_tractor.wav", tr, 0.6)
# unplug: a heavy connector yanked: a clunk, a spark crackle, a cable whip
cl = mix((0, thud(0.2, 260, 90, 16) * 0.8), (0, lp(noise(0.06), 0.25) * env(int(0.06 * R), 0.0005, 0.02)))
spark = hp(noise(0.25), 0.6) * (rng.random(int(0.25 * R)) > 0.9) * env(int(0.25 * R), 0.001, 0.15)
whip = hp(noise(0.18), 0.3) * np.sin(np.pi * t_(0.18) / 0.18) ** 2 * 0.5
write("lab_unplug.wav", mix((0, cl), (0.01, spark), (0.04, whip)), 0.8)
# data: computer chatter, fast random beeps (loops, 2 s)
sec = 2.0
dat = np.zeros(int(sec * R))
for k in range(int(sec / 0.05)):
    if rng.random() < 0.7:
        f = rng.choice([880, 1320, 1760, 2093, 2640])
        bt = t_(0.035)
        place = int(k * 0.05 * R)
        dat[place:place + len(bt)] += np.sign(np.sin(2 * np.pi * f * bt)) * 0.25 * env(len(bt), 0.001, 0.03, 2)
write("lab_data.wav", lp(dat, 0.5), 0.45)
