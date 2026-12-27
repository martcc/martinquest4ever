"""spirit_chosen.wav: a happy "you got it!" jingle for picking a guardian spirit (Martin: a good
thing, not dramatic). A quick rising major arpeggio of bells, a bright held chord, and sparkles."""
import math, random, struct, wave
random.seed(7)
RATE = 44100
L = int(RATE * 1.6)
buf = [0.0] * L
def bell(t0, f, amp, decay):
    s = int(t0 * RATE)
    for i in range(int(RATE * 1.2)):
        if s + i >= L: break
        t = i / RATE
        env = min(1.0, t / 0.003) * math.exp(-t * decay)
        buf[s + i] += amp * env * (math.sin(2*math.pi*f*t) + 0.4*math.sin(2*math.pi*2*f*t) + 0.15*math.sin(2*math.pi*3.01*f*t))
C5 = 523.25
semis = [0, 4, 7, 12, 16]           # C E G C E: up a major arpeggio
for k, st in enumerate(semis):
    bell(k * 0.075, C5 * 2 ** (st / 12), 0.22, 5.0)
for st in (12, 16, 19, 24):          # the held chord on top
    bell(0.40, C5 * 2 ** (st / 12), 0.13, 2.6)
for n in range(22):                  # sparkles
    bell(0.42 + random.random() * 0.9, C5 * 4 * 2 ** (random.choice([0, 4, 7, 12]) / 12), 0.05, 14.0)
peak = max(abs(v) for v in buf)
with wave.open("assets/sfx/spirit_chosen.wav", "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
    w.writeframes(b"".join(struct.pack("<h", int(v / peak * 0.85 * 32767)) for v in buf))
print("ok")
