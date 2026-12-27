"""Gym door scene + door-open highlight + Mabel reveal, from CC0 recordings (see LICENSES)."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from mix import *

OUT = ROOT + "\\out\\"
os.makedirs(OUT, exist_ok=True)
GYM = dict(rt=1.7, pre=0.03, dark=3500)   # the big, empty, wrecked gym


def gym(x, wet=0.32, seed=3):
    return reverb(x, wet=wet, seed=seed, **GYM)


# ---- chain_rattle_1..3: the chained double doors yanked from the other side, three takes.
# Door slamming against its lock (513392) + heavy chain jerking taut (734608) + the deep body of a
# steel door (same door, an octave down, low-passed), heard from across the gym.
TAKES = [  # door slice, chain slice
    ((1.35, 0.80), (0.60, 0.60)),
    ((5.15, 0.80), (2.30, 0.60)),
    ((6.00, 0.80), (7.95, 0.60)),
]
ref = old("chain_rattle.wav")
for i, ((da, dd), (ca, cd)) in enumerate(TAKES, 1):
    door = fade(src("door/513392.mp3", da, dd), 0.004, 0.15)
    chain = fade(src("door/734608.mp3", ca, cd), 0.004, 0.2)
    body = lp(door, 160) * 4.0   # the steel door's weight
    x = zeros(1.5)
    place(x, hp(door, 70), 0.0, 1.0)
    place(x, body, 0.0, 1.0)
    place(x, hp(chain, 300), 0.02, 0.55)
    x = lp(x, 7000)               # across the room: the top end dulls
    x = gym(x, seed=10 + i)[:int(1.9 * R)]
    save(OUT + f"chain_rattle_{i}.wav", fade(match(x, ref, db=-1.0), 0.001, 0.3))

# ---- door_bust: the chain gives, the steel doors bang open against the walls, the chain and
# padlock hit the floor.
x = zeros(3.4)
place(x, fade(src("door/452609.mp3", 2.08, 1.3), 0.002, 0.4), 0.0, 1.0)        # the hit
place(x, fade(src("door/80449.mp3", 1.15, 2.6), 0.002, 0.8), 0.02, 0.9)        # steel door slam, ringing
place(x, lp(pitch(src("door/452609.mp3", 2.08, 1.0), 0.5), 180) * 2.5, 0.0)    # weight
place(x, fade(hp(src("door/734608.mp3", 0.62, 0.55), 300), 0.003, 0.2), 0.12, 0.5)  # chain flies
place(x, fade(hp(src("door/345070.mp3", 3.10, 0.5), 200), 0.002, 0.2), 0.42, 0.45)  # padlock lands
x = gym(x, wet=0.28, seed=21)[:int(3.6 * R)]
save(OUT + "door_bust.wav", fade(match(x, old("door_bust.wav"), db=1.0), 0.001, 0.4))

# ---- door_open: the busted doors glow, the way into the school is open. A low swell drawn in
# (reversed steel-door ring), then a deep, far-off boom and a dark cello tremolo dying away.
swell = lp(src("door/80449.mp3", 1.2, 0.6)[::-1], 2500)
swell = fade(swell * np.linspace(0, 1, len(swell)) ** 2, 0.2, 0.01)
boom = fade(src("boom/255111.mp3", 0.0, 3.5), 0.002, 1.2)
cello = fade(src("vsco/trem_C1_v2_1.wav", 0.35, 3.2), 0.25, 1.6)
x = zeros(4.6)
place(x, swell, 0.0, 0.35)
place(x, lp(boom, 900), len(swell) / R, 1.0)
place(x, lp(cello, 1800), len(swell) / R - 0.05, 0.22)
x = reverb(x, rt=2.4, wet=0.3, pre=0.04, dark=2500, seed=31)[:int(4.6 * R)]
save(OUT + "door_open.wav", fade(match(x, old("reveal_sting.wav"), db=-1.5), 0.01, 0.6))

# ---- reveal_sting: Mabel isn't washed up, she's 18. A low piano minor second over a timpani hit
# with a cinematic boom under it.
pno = fade(src("boom/319143.mp3", 0.22, 3.2), 0.002, 1.0)
boom = fade(src("boom/255111.mp3", 0.0, 3.0), 0.002, 1.0)
x = zeros(3.4)
place(x, pno, 0.0, 1.0)
place(x, lp(boom, 500), 0.0, 0.8)
x = reverb(x, rt=2.0, wet=0.2, pre=0.02, dark=3000, seed=41)[:int(3.4 * R)]
save(OUT + "reveal_sting.wav", fade(match(x, old("reveal_sting.wav")), 0.001, 0.5))
print("door set done")
