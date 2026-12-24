"""Dr. Monkey's jungle, up the stairs from the teacher hallway (bg_monkey_jungle.png, 672x150 at 4x).

Martin's D&D map for it (assets/gssm/source/monkey_refs/monkey_dungeon_map.png) is a square of jungle floor
walled in by thorny brambles: a grey rock in one corner, trees all over (the brown circles, with a layer of
canopy over them), a crate with spilled liquor bottles in the middle, a KFC sign and buckets in a bush, a
pile of bananas, a river winding off one side, and a crashed black car in the bushes. Here it is turned on
its side so you walk through it, left to right, in the order you meet them on the map from the corner:
the top of the stairs (a school doorway in the bramble wall, the way back down), the rock, a tree, the
liquor crate, a tree, the KFC bush, a tree, the banana pile, the river across the floor, and the car nosed
into the bushes at the far end, where the brambles close it off. It is still the second floor of the school:
a few ceiling tiles and a dead fluorescent tube hang in the canopy.
Run from game4/:  python tools/build_monkey_jungle.py
"""
from pathlib import Path
import math
import random
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
W, H = 672, 150
FLOOR = 100                     # where the floor meets the jungle behind it
FEET = 134                      # where the party walks (GROUND_Y 536 / 4)
rnd = random.Random(7)
img = np.zeros((H, W, 3), np.int16)


def rect(x0, y0, x1, y1, col):
    x0, x1 = max(0, int(x0)), min(W, int(x1))
    y0, y1 = max(0, int(y0)), min(H, int(y1))
    if x0 < x1 and y0 < y1:
        img[y0:y1, x0:x1] = col


def px(x, y, col):
    x, y = int(x), int(y)
    if 0 <= x < W and 0 <= y < H:
        img[y, x] = col


def line(x0, y0, x1, y1, col):
    n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
    for i in range(n):
        t = i / max(1, n - 1)
        px(round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t), col)


def disc(cx, cy, rx, ry, col):
    for y in range(int(cy - ry), int(cy + ry) + 1):
        for x in range(int(cx - rx), int(cx + rx) + 1):
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0:
                px(x, y, col)


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


LEAF = [(22, 70, 30), (30, 92, 36), (40, 112, 44), (58, 132, 52), (26, 80, 34)]
LEAF_D = (14, 44, 22)
GRASS = (130, 176, 124)          # the map's pale green floor
GRASS_D = (100, 146, 96)
BARK = (104, 86, 54)             # the map's brown circles
BARK_D = (70, 56, 34)
WATER = (16, 98, 160)            # the map's river blue
WATER_D = (10, 70, 122)


def bush(cx, cy, r, seed, dark=0.0):
    """A clump of leaves: overlapping blobs, lit from the top."""
    br = random.Random(seed)
    for _ in range(int(r * 2.2)):
        a = br.uniform(0, 2 * math.pi)
        d = br.uniform(0, r * 0.7)
        bx, by = cx + math.cos(a) * d, cy + math.sin(a) * d * 0.7
        rr = br.uniform(r * 0.3, r * 0.55)
        disc(bx, by, rr, rr * 0.85, mix(LEAF[br.randrange(len(LEAF))], LEAF_D, dark))
        disc(bx - rr * 0.25, by - rr * 0.3, rr * 0.45, rr * 0.35, mix(LEAF[3], LEAF_D, dark * 0.6))


# ------------------------------------------------------------------ deep jungle behind: dark layers, getting lighter toward the floor
for y in range(FLOOR):
    t = y / FLOOR
    rect(0, y, W, y + 1, mix((10, 30, 18), (34, 76, 40), t))
for i in range(70):                                                    # far trunks in the gloom
    x = rnd.randrange(W)
    w_ = rnd.choice((2, 3, 3, 4))
    rect(x, 10, x + w_, FLOOR, mix((24, 40, 26), (40, 58, 36), rnd.random()))
for i in range(140):                                                   # layers of leaves, far to near
    t = i / 140
    bush(rnd.randrange(-10, W + 10), rnd.uniform(20, FLOOR - 6) + t * 6, rnd.uniform(6, 14), 1000 + i, dark=0.65 - 0.5 * t)
# ------------------------------------------------------------------ still the school: the ceiling grid in the canopy, a dead light
for x0 in range(0, W, 24):
    if rnd.random() < 0.45:
        sag = rnd.randrange(0, 4)
        rect(x0, 0, x0 + 23, 3 + sag, (150, 150, 140)); line(x0, 3 + sag, x0 + 23, 2, (110, 110, 104))
        px(x0 + rnd.randrange(23), 4 + sag, (90, 90, 84))
rect(276, 9, 306, 12, (200, 204, 200)); rect(277, 12, 305, 13, (150, 154, 150))  # a fluorescent fixture, hanging by one chain
line(278, 0, 278, 9, (90, 90, 90)); line(306, 12, 309, 18, (160, 164, 160))

# ------------------------------------------------------------------ the canopy: the map's tree layer, hanging over the top
for x in range(-20, W + 20, 9):
    bush(x + rnd.randrange(-3, 4), rnd.uniform(4, 16), rnd.uniform(10, 18), 2000 + x, dark=0.25)
for i in range(46):                                                    # vines hanging down
    x = rnd.randrange(W)
    ln = rnd.randrange(14, 70)
    sway = rnd.uniform(-0.08, 0.08)
    for y in range(8, 8 + ln):
        px(x + round(math.sin(y * 0.2) * 1.2 + (y - 8) * sway), y, (36, 96, 40) if y % 3 else (54, 122, 50))
        if y % 6 == 0:
            px(x + round((y - 8) * sway) + 1, y, (70, 140, 60))

# ------------------------------------------------------------------ the floor: the map's pale green, packed dirt where people walk
for y in range(FLOOR, H):
    t = (y - FLOOR) / (H - FLOOR)
    rect(0, y, W, y + 1, mix((70, 110, 66), GRASS, t))
for x in range(W):                                                     # the worn path
    for y in range(FEET - 8, FEET + 6):
        if abs(y - FEET + 1) < 6 + math.sin(x * 0.05) * 1.5:
            px(x, y, mix(GRASS_D, (128, 112, 80), 0.55 + 0.1 * math.sin(x * 0.3 + y)))
for _ in range(1600):                                                  # grass blades and leaf litter
    x, y = rnd.randrange(W), rnd.randrange(FLOOR, H)
    c = rnd.choice([(84, 130, 74), (150, 190, 130), (110, 150, 90), (120, 100, 60), (70, 112, 60)])
    px(x, y, c)
    if rnd.random() < 0.4:
        px(x, y - 1, mix(c, (170, 210, 140), 0.3))
for x in range(0, W, 2):                                               # fringe of ferns where the floor meets the jungle
    h = rnd.randrange(2, 7)
    line(x, FLOOR + 1, x + rnd.choice((-1, 0, 1)), FLOOR + 1 - h, rnd.choice(LEAF[1:4]))

# ------------------------------------------------------------------ the river: winds out of the jungle and across the floor, toward you
RX = 548
for y in range(FLOOR - 2, H):
    t = (y - FLOOR + 2) / (H - FLOOR + 2)
    cx = RX + math.sin(t * 2.6) * 18 + t * 14
    hw = 4 + t * 22
    for x in range(int(cx - hw), int(cx + hw) + 1):
        e = abs(x - cx) / hw
        px(x, y, mix(WATER, WATER_D, 0.35 * e + 0.15 * math.sin(x * 0.4 + y * 0.9)))
    px(cx - hw - 1, y, (70, 96, 60)); px(cx + hw + 1, y, (70, 96, 60))  # muddy banks
    if y % 3 == 0:
        px(cx + rnd.randrange(-int(hw), int(hw) + 1), y, (120, 180, 220))   # glints
for (sx, sy) in ((552, 128), (560, 134), (568, 140), (546, 122)):       # stepping stones on the path
    disc(sx, sy, 4, 2, (130, 130, 124)); disc(sx - 1, sy - 1, 2, 1, (170, 170, 162))
bush(RX - 4, FLOOR - 4, 10, 77, dark=0.2)                              # where it comes out of the jungle

# ------------------------------------------------------------------ the bramble walls: the map's thorny border, closing off both ends
def brambles(x0, x1, seed):
    br = random.Random(seed)
    rect(x0, 0, x1, H, (34, 28, 22))
    for _ in range((x1 - x0) * 26):
        x, y = br.uniform(x0 - 2, x1 + 2), br.uniform(0, H)
        a = br.uniform(0, math.pi)
        ln = br.uniform(3, 9)
        c = br.choice([(70, 54, 36), (96, 76, 50), (54, 42, 30), (120, 100, 70)])
        line(x, y, x + math.cos(a) * ln, y + math.sin(a) * ln, c)
    for _ in range((x1 - x0) * 4):
        px(br.uniform(x0, x1), br.uniform(0, H), (200, 190, 160))       # thorns catching the light


brambles(0, 14, 11)
brambles(W - 14, W, 12)

# ------------------------------------------------------------------ the top of the stairs: a school doorway in the brambles, the way back down
DX0, DX1 = 20, 48
rect(DX0 - 3, 44, DX1 + 3, FEET + 2, (34, 46, 98))                     # the hallway's navy frame
rect(DX0, 47, DX1, FEET + 2, (18, 18, 22))                             # dark down there
rect(DX0, 47, DX1, 50, (60, 60, 66))                                   # the ceiling over the stairwell
for i in range(7):                                                     # the stairs, dropping away from the landing
    y = FEET - 2 - i * 5
    shade = max(14, 150 - i * 20)
    x0 = DX0 + 2 + i * 2
    rect(x0, y - 4, DX1 - 2, y - 3, (shade, shade, shade + 4))         # each tread's lit nose
    rect(x0, y - 3, DX1 - 2, y, (shade // 2, shade // 2, shade // 2 + 3))
line(DX0 + 1, FEET - 18, DX1 - 3, 62, (150, 154, 160))                 # the handrail going down
line(DX0 + 1, FEET - 17, DX1 - 3, 63, (90, 92, 96))
rect(DX0, FEET - 1, DX1, FEET + 2, (176, 180, 186))                    # the landing's white tile
for y in range(46, FEET, 4):                                           # vines over the frame
    px(DX0 - 3 + (y // 4) % 2, y, LEAF[2]); px(DX1 + 2 - (y // 5) % 2, y + 1, LEAF[3])
bush(DX0 - 2, 46, 7, 31, dark=0.1); bush(DX1 + 4, 50, 6, 32, dark=0.1)

# ------------------------------------------------------------------ the rock (the map's grey corner)
for (cx, cy, rx, ry, c) in ((76, 120, 20, 18, (130, 130, 128)), (66, 126, 14, 12, (150, 150, 146)),
                            (88, 126, 12, 10, (116, 116, 114))):
    disc(cx, cy, rx, ry, c)
for _ in range(200):
    x, y = rnd.randrange(56, 98), rnd.randrange(102, 138)
    if tuple(img[y, x]) in ((130, 130, 128), (150, 150, 146), (116, 116, 114)):
        img[y, x] = np.clip(img[y, x] + rnd.choice((-18, -10, 12)), 0, 255)
line(62, 108, 72, 104, (176, 176, 170)); line(72, 104, 84, 103, (176, 176, 170))   # lit top edge
disc(76, 138, 22, 3, (60, 90, 56))                                     # its shadow
bush(60, 106, 5, 41, dark=0.0)                                         # moss on top


# ------------------------------------------------------------------ the trees: the map's brown circles, trunks with roots, into the canopy
def tree(cx, w, seed):
    tr = random.Random(seed)
    for y in range(0, FEET + 2):
        flare = max(0, (y - (FEET - 14))) * 0.6
        hw = w / 2 + flare
        for x in range(int(cx - hw), int(cx + hw) + 1):
            e = (x - cx) / max(1, hw)
            px(x, y, mix(BARK, BARK_D, max(0.0, 0.5 + 0.5 * e) ** 1.4) if abs(e) < 0.92 else BARK_D)
    for y in range(4, FEET, 5):                                        # bark lines
        x = cx + tr.randrange(-int(w / 3), int(w / 3) + 1)
        line(x, y, x + tr.choice((-1, 0, 1)), y + 3, BARK_D)
    for side in (-1, 1):                                               # roots
        line(cx + side * w / 2, FEET - 4, cx + side * (w / 2 + 7), FEET + 2, BARK_D)
        line(cx + side * w / 2 - side, FEET - 3, cx + side * (w / 2 + 6), FEET + 3, BARK)
    for _ in range(5):                                                 # a vine round it
        y = tr.randrange(20, FEET - 20)
        line(cx - w / 2, y, cx + w / 2, y + 4, LEAF[2])
    bush(cx, 14, 24, seed + 1, dark=0.15)
    disc(cx, FEET + 3, w, 2, (70, 104, 64))


for (cx, w, s) in ((128, 12, 51), (238, 14, 52), (372, 11, 53), (518, 9, 54)):
    tree(cx, w, s)

# ------------------------------------------------------------------ the liquor crate in the middle of the floor, bottles spilled around it
CX0, CX1, CY0, CY1 = 168, 194, 110, 132
rect(CX0, CY0, CX1, CY1, (128, 88, 50))
rect(CX0, CY0, CX1, CY0 + 2, (156, 110, 64)); rect(CX0, CY1 - 2, CX1, CY1, (96, 64, 36))
rect(CX0, CY0, CX0 + 2, CY1, (96, 64, 36)); rect(CX1 - 2, CY0, CX1, CY1, (96, 64, 36))
line(CX0 + 2, CY0 + 2, CX1 - 3, CY1 - 3, (96, 64, 36)); line(CX1 - 3, CY0 + 2, CX0 + 2, CY1 - 3, (96, 64, 36))
for y in range(CY0 + 4, CY1 - 2, 4):
    line(CX0 + 2, y, CX1 - 3, y, (116, 78, 44))
rect(CX0 + 3, CY0 - 5, CX0 + 6, CY0, (230, 230, 220)); rect(CX0 + 4, CY0 - 8, CX0 + 5, CY0 - 5, (200, 200, 190))   # a clear bottle on top
rect(CX0 + 9, CY0 - 6, CX0 + 12, CY0, (130, 70, 20)); rect(CX0 + 10, CY0 - 9, CX0 + 11, CY0 - 6, (90, 50, 14))     # whiskey
rect(CX0 + 9, CY0 - 4, CX0 + 12, CY0 - 2, (230, 210, 160))                                                      # its label
rect(158, 129, 166, 132, (230, 230, 220)); rect(156, 130, 158, 131, (200, 200, 190))   # one on its side, empty
rect(198, 128, 202, 135, (130, 70, 20)); rect(199, 125, 201, 128, (90, 50, 14)); rect(198, 130, 202, 132, (230, 210, 160))
for (x, y) in ((204, 134), (206, 135), (203, 135), (208, 134), (205, 133)):   # the spill
    px(x, y, (180, 120, 30))
disc(181, 133, 16, 2, (80, 110, 66))


# ------------------------------------------------------------------ the KFC bush: the sign leaning in a bush, a bucket spilled, one still full
bush(306, 116, 20, 61, dark=0.05)
SX0, SY0 = 282, 90                                                     # the sign, leaning
for i in range(26):
    line(SX0 + i, SY0 + i * 0.35, SX0 + i, SY0 + 12 + i * 0.35, (196, 40, 36))
line(SX0, SY0, SX0 + 25, SY0 + 9, (240, 240, 236)); line(SX0, SY0 + 12, SX0 + 25, SY0 + 21, (240, 240, 236))
disc(SX0 + 5, SY0 + 6, 4, 4, (240, 240, 236))                          # the old man's face, white hair and goatee
disc(SX0 + 5, SY0 + 7, 2, 2, (236, 200, 170)); px(SX0 + 4, SY0 + 6, (40, 40, 40)); px(SX0 + 6, SY0 + 6, (40, 40, 40))
px(SX0 + 5, SY0 + 9, (240, 240, 236))
F = {"K": ["1001", "1010", "1100", "1010", "1001"], "F": ["111", "100", "110", "100", "100"],
     "C": ["011", "100", "100", "100", "011"]}
lx = SX0 + 11
for ch in "KFC":
    for r, row in enumerate(F[ch]):
        for c, b in enumerate(row):
            if b == "1":
                px(lx + c, SY0 + 4 + r + round((lx + c - SX0) * 0.35), (250, 250, 246))
    lx += len(F[ch][0]) + 1
line(SX0 + 4, SY0 + 13, SX0 + 2, FEET - 6, (120, 120, 120))           # its post


def bucket(x, y, tipped=False):
    if tipped:
        for i in range(9):
            line(x + i, y - 3 - i * 0.2, x + i, y + 3 + i * 0.2, (196, 40, 36) if (i // 2) % 2 else (246, 246, 240))
        disc(x + 10, y, 2, 4, (60, 30, 20))                            # the open end
        for (dx, dy) in ((12, 2), (14, 3), (13, 0)):                   # drumsticks rolled out
            disc(x + dx, y + dy, 2, 1, (176, 106, 44))
    else:
        for i in range(9):
            line(x + i, y, x + i + (0 if i < 4 else 0), y + 10, (196, 40, 36) if (i // 2) % 2 else (246, 246, 240))
        rect(x - 1, y - 2, x + 10, y, (176, 106, 44)); px(x + 2, y - 3, (190, 120, 52)); px(x + 6, y - 3, (190, 120, 52))
        disc(x + 4, y + 5, 2, 2, (240, 240, 236))


bucket(296, 130, tipped=True)
bucket(320, 121)

# ------------------------------------------------------------------ the banana pile: a mountain of them, strays rolled off
PX, PY = 446, 122


def banana(x, y, ang, ripe):
    """One banana, 9 px along a curve, 2 px thick, dark edge underneath, stem and tip."""
    c = [(255, 226, 80), (246, 204, 52), (232, 186, 40)][ripe]
    ca, sa = math.cos(ang), math.sin(ang)
    for k in range(-4, 5):
        bend = (16 - k * k) * 0.16
        bx, by = x + ca * k + sa * bend, y + sa * k - ca * bend
        px(bx, by, c); px(bx + sa * 0.9, by - ca * 0.9 + 0.2, mix(c, (255, 250, 200), 0.4))
        px(bx - sa * 0.9, by + ca * 0.9, (150, 110, 20))
    px(x + ca * 5, y + sa * 5, (70, 52, 18)); px(x - ca * 5, y - sa * 5, (60, 44, 16))


for layer in range(16):                                                # the heap, taller than any of them, back rows first
    width = 42 * (1 - layer / 17) ** 0.8
    for i in range(int(width * 1.1)):
        bx = PX + rnd.uniform(-width, width)
        by = PY - layer * 3.4 - rnd.uniform(0, 3)
        banana(bx, by, rnd.uniform(-0.9, 0.9) + (math.pi if rnd.random() < 0.5 else 0), rnd.randrange(3))
for (x, y) in ((400, 134), (412, 138), (488, 136), (478, 140), (392, 131), (500, 132)):  # strays
    banana(x, y, rnd.uniform(-0.5, 0.5), 1)
disc(PX, PY + 4, 46, 3, (90, 118, 64))

# ------------------------------------------------------------------ the crashed car: a black sedan nosed into the bushes at the far end
bush(650, 96, 24, 91, dark=0.0)
CAR = (34, 36, 40)
CARL = (70, 74, 82)
K0, K1, KY = 572, 662, 126                                             # the car: tail at K0, nose at K1, sills at KY
rect(K0, KY - 20, K1, KY, CAR)                                         # body
for x in range(K1 - 16, K1):                                           # the front crumpled in
    rect(x, KY - 20, x + 1, KY - 20 + (x - K1 + 16) // 2, (20, 22, 26))
rect(K0 + 16, KY - 38, K0 + 66, KY - 20, CAR)                          # cabin
line(K0 + 16, KY - 38, K0 + 8, KY - 20, CAR); line(K0 + 66, KY - 38, K0 + 76, KY - 20, CAR)
for x in range(K0 + 9, K0 + 16):
    rect(x, KY - 20 - (x - K0 - 8) * 18 // 8, x + 1, KY - 20, CAR)
for x in range(K0 + 66, K0 + 76):
    rect(x, KY - 38 + (x - K0 - 66) * 18 // 10, x + 1, KY - 20, CAR)
rect(K0 + 19, KY - 35, K0 + 39, KY - 22, (110, 140, 160)); rect(K0 + 43, KY - 35, K0 + 64, KY - 22, (110, 140, 160))   # windows
for (x0_, y0_, x1_, y1_) in ((K0 + 44, KY - 34, K0 + 63, KY - 23), (K0 + 50, KY - 35, K0 + 57, KY - 22),
                             (K0 + 43, KY - 29, K0 + 64, KY - 28), (K0 + 46, KY - 23, K0 + 61, KY - 34)):   # the smashed one
    line(x0_, y0_, x1_, y1_, (220, 230, 236))
line(K0, KY - 13, K1 - 14, KY - 13, CARL)                              # a highlight down the side
line(K0 + 40, KY - 19, K0 + 40, KY - 2, (22, 24, 28))                  # door seam
rect(K0 + 44, KY - 14, K0 + 49, KY - 13, (120, 124, 130))              # handle
for wx in (K0 + 18, K1 - 20):                                          # wheels, the front one sunk in mud
    disc(wx, KY, 8, 8, (16, 16, 18)); disc(wx, KY, 4, 4, (90, 92, 96))
rect(K1 - 32, KY + 2, K1, KY + 9, (60, 80, 50))
rect(K0 - 1, KY - 17, K0 + 3, KY - 12, (220, 60, 50))                  # a tail light
bush(K1 + 2, KY - 18, 16, 92, dark=0.05)                               # the bushes it went into, over its nose
disc(K0 + 45, KY + 8, 50, 3, (70, 100, 60))

# ------------------------------------------------------------------ light: green-gold shafts through the canopy, dark at the edges
yy, xx = np.mgrid[0:H, 0:W]
lk = 0.78 + 0.0 * xx
for (sx, ww) in ((90, 16), (200, 22), (330, 18), (450, 24), (560, 18)):
    shaft = np.clip(1 - np.abs((xx - sx) - (yy - 20) * 0.35) / ww, 0, 1) * np.clip((yy - 10) / 40, 0, 1) * np.where(yy > FLOOR, 0.45, 1.0)
    lk = lk + 0.32 * shaft
edge = np.clip(np.minimum(xx, W - 1 - xx) / 60.0, 0, 1)
lk = lk * (0.7 + 0.3 * edge)
warm = np.array([1.04, 1.02, 0.9])
img[:] = np.clip(img * lk[..., None] * warm, 0, 255).astype(np.int16)

out = np.clip(img, 0, 255).astype(np.uint8)
q = np.array(Image.fromarray(out, "RGB").quantize(colors=128, method=Image.Quantize.MEDIANCUT,
                                                  dither=Image.Dither.NONE).convert("RGB"))
dest = ROOT / "assets" / "gssm" / "bg_monkey_jungle.png"
Image.fromarray(q, "RGB").save(dest)
src = ROOT / "assets" / "gssm" / "source"
Image.fromarray(out, "RGB").save(src / "monkey_jungle_src.png")
print("wrote", dest)
