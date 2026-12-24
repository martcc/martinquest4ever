"""Draws assets/gssm/bg_rotunda.png: the MAIN OFFICE (the school's front lobby, "the center office"),
448 x 150 pixel art (shown 4x, 1792 wide). It picks up where the Vishnu hallway ends (bg_west_hall.png's
last 76 px are the start of this lobby: blue walls, navy band, the brick column, the front desk).
Built from the tour video: 0:20 (Martin's pick, the office doorway onto a yellow room) and the same lobby
at 2:14-2:22. References in MartinQuest4Ever_Handoff/2_project_files/hallway/video_ref.

Modelled normally, as Martin asked: the game darkens it later (no windows reach it from the hall; a torch
scene). No text anywhere: the "where smart is fun" banner hangs blank.

Things in data/gssm_level.json line up with it (bg x = level x / 4): from the hallway (left edge) 35,
the pile of bodies 265, the front doors 296 (the pile outside holds them shut), the east hall 415.
Run from game4/:  python tools/build_main_office.py
"""
from pathlib import Path
import random
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
W, H = 448, 150
CEIL, FLOOR_Y = 16, 112
rnd = random.Random(20)
nrng = np.random.default_rng(20)
img = np.zeros((H, W, 3), np.int16)


def rect(x0, y0, x1, y1, col):
    x0, x1 = max(0, int(x0)), min(W, int(x1))
    y0, y1 = max(0, int(y0)), min(H, int(y1))
    if x0 < x1 and y0 < y1:
        img[y0:y1, x0:x1] = col


def px(x, y, col):
    if 0 <= x < W and 0 <= y < H:
        img[int(y), int(x)] = col


def line(x0, y0, x1, y1, col):
    n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
    for i in range(n):
        t = i / max(1, n - 1)
        px(round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t), col)


def shade(x0, y0, x1, y1, k):
    x0, x1 = max(0, int(x0)), min(W, int(x1))
    y0, y1 = max(0, int(y0)), min(H, int(y1))
    if x0 < x1 and y0 < y1:
        img[y0:y1, x0:x1] = np.clip(img[y0:y1, x0:x1] * k, 0, 255)


CLOTH = [(40, 44, 60), (70, 76, 96), (96, 70, 56), (60, 70, 50), (120, 116, 108), (150, 140, 120), (30, 30, 34),
         (110, 40, 40), (200, 196, 186), (70, 90, 130)]
SKIN = [(176, 136, 104), (140, 100, 72), (100, 70, 52), (196, 160, 130)]


def body_lump(cx, cy, s=1.0, dim=1.0):
    """One body in a heap: a torso in clothes, a head, an arm or leg thrown out."""
    w, h = int(rnd.randint(9, 14) * s), int(rnd.randint(4, 6) * s)
    col = tuple(int(c * dim) for c in rnd.choice(CLOTH))
    rect(cx - w // 2, cy - h // 2, cx + w // 2, cy + h // 2, col)
    rect(cx - w // 2 + 1, cy - h // 2 - 1, cx + w // 2 - 1, cy - h // 2, col)
    rect(cx - w // 2, cy + h // 2 - 1, cx + w // 2, cy + h // 2, tuple(int(v * 0.7) for v in col))
    sk = tuple(int(c * dim) for c in rnd.choice(SKIN))
    hx = cx + (w // 2 + 1 if rnd.random() < 0.5 else -w // 2 - 4)
    rect(hx, cy - 2, hx + 3, cy + 1, sk)                               # head
    a = rnd.uniform(-2.8, -0.3)
    ln = rnd.randint(4, 8)
    line(cx, cy, cx + int(ln * np.cos(a)), cy + int(ln * np.sin(a)), rnd.choice([sk, col]))

BLUE = (150, 178, 202)
NAVY = (30, 48, 120)
BRICK = (150, 72, 52)
MORTAR = (178, 150, 130)
WOOD = (92, 64, 40)
GLASS = (226, 234, 232)

# ------------------------------------------------------------------ ceiling: white, a raised coffer, dead can lights
rect(0, 0, W, CEIL, (214, 214, 208))
rect(0, CEIL - 1, W, CEIL, (170, 170, 166))
rect(150, 2, 360, 6, (196, 196, 190))                                  # the coffer's lip
rect(150, 6, 360, 7, (160, 160, 156))
for x in range(6, W, 16):
    rect(x, 9, x + 4, 12, (150, 150, 146))
for x in range(170, 350, 26):
    rect(x, 3, x + 10, 5, (178, 180, 182))                             # panel lights in the coffer, off

# ------------------------------------------------------------------ walls
rect(0, CEIL, W, FLOOR_Y, BLUE)
rect(0, CEIL, W, CEIL + 9, NAVY)                                       # navy band
rect(0, CEIL + 9, W, CEIL + 10, (70, 90, 150))
rect(0, FLOOR_Y - 3, W, FLOOR_Y, (50, 56, 74))
for _ in range(900):
    x, y = rnd.randrange(W), rnd.randrange(CEIL + 10, FLOOR_Y)
    shade(x, y, x + 1, y + rnd.randrange(2, 6), rnd.uniform(0.95, 1.03))


def pilaster(x, w=9, y_top=CEIL):
    rect(x - 1, y_top, x + w + 1, FLOOR_Y, (110, 52, 38))
    rect(x, y_top, x + w, FLOOR_Y, BRICK)
    for y in range(y_top, FLOOR_Y):
        if (y - y_top) % 3 == 2:
            rect(x, y, x + w, y + 1, MORTAR)
        else:
            jx = x + (4 if ((y - y_top) // 3) % 2 else 1)
            px(jx, y, MORTAR)
            if jx + 5 < x + w:
                px(jx + 5, y, MORTAR)
    for _ in range(30):
        bx, by = rnd.randrange(x, x + w - 2), rnd.randrange(y_top, FLOOR_Y - 2, 3)
        shade(bx, by, bx + 3, by + 2, rnd.uniform(0.82, 1.1))
    rect(x + w, y_top, x + w + 1, FLOOR_Y, (90, 42, 30))


def office_door(x0, x1, room=(214, 196, 96)):
    """An office doorway standing open on a lit room (0:20 in the tour)."""
    rect(x0, 48, x1, FLOOR_Y, (84, 84, 88))
    rect(x0 + 2, 50, x1 - 2, FLOOR_Y, room)
    rect(x0 + 2, 50, x0 + 8, FLOOR_Y, (150, 160, 150))                 # the door, swung open
    rect(x0 + 3, 56, x0 + 7, 80, (170, 190, 196))
    rect(x1 - 12, 94, x1 - 3, 101, (60, 60, 66))                       # a chair in there
    rect(x1 - 12, 101, x1 - 11, FLOOR_Y, (40, 40, 44))
    rect(x1 - 4, 101, x1 - 3, FLOOR_Y, (40, 40, 44))
    rect(x0 + 10, 62, x0 + 18, 72, (240, 236, 220))                    # a notice pinned up, blank


# the front desk, left: the long wooden reception counter with its navy top
rect(0, 78, 118, FLOOR_Y, WOOD)
rect(0, 76, 118, 80, (36, 44, 70))
rect(0, 80, 118, 81, (60, 70, 100))
for x in range(4, 118, 9):
    rect(x, 84, x + 1, FLOOR_Y - 3, (70, 48, 30))
rect(116, 76, 120, FLOOR_Y, (70, 48, 30))
rect(18, 62, 34, 74, (30, 30, 34))                                     # monitor, dead
rect(19, 63, 33, 73, (44, 52, 60))
rect(24, 74, 28, 77, (30, 30, 34))
rect(52, 70, 66, 76, (226, 222, 210))                                  # papers, a phone
rect(54, 68, 64, 70, (210, 206, 196))
rect(80, 71, 90, 76, (40, 40, 44))
rect(98, 66, 100, 76, (60, 120, 60))                                   # a dead plant
for k in range(5):
    line(99, 66, 95 + k * 2, 60 + (k % 2) * 2, (96, 110, 60))
rect(96, 72, 102, 76, (150, 90, 60))

pilaster(128)                                                          # the brick column
office_door(146, 176)

# the banner hanging from the coffer, blank now
rect(196, CEIL + 14, 246, CEIL + 28, (24, 128, 140))
rect(196, CEIL + 14, 246, CEIL + 15, (60, 170, 180))
line(198, 6, 198, CEIL + 14, (70, 70, 74))
line(244, 6, 244, CEIL + 14, (70, 70, 74))
rect(232, CEIL + 9, 240, CEIL + 13, (200, 60, 60))                     # the exit sign, dark

# the front entrance: glass wall with the double doors in it. The courtyard is out there; the pile of
# bodies is pressed against the doors from outside.
GX0, GX1, GY0 = 254, 342, 34
rect(GX0 - 2, GY0 - 2, GX1 + 2, FLOOR_Y, (96, 98, 102))
rect(GX0, GY0, GX1, FLOOR_Y, GLASS)
for _ in range(400):                                                   # the courtyard through the glass
    x, y = rnd.randrange(GX0, GX1), rnd.randrange(GY0 + 30, FLOOR_Y)
    px(x, y, rnd.choice([(170, 180, 150), (190, 196, 180), (150, 160, 140)]))
for x in range(GX0, GX1 + 1, 11):
    rect(x - 1, GY0, x + 1, FLOOR_Y, (96, 98, 102))
rect(GX0, GY0 + 22, GX1, GY0 + 24, (96, 98, 102))
DX0, DX1 = 282, 310                                                    # the doors themselves
rect(DX0 - 1, GY0 + 24, DX1 + 1, FLOOR_Y, (80, 82, 86))
rect(DX0 + 1, GY0 + 26, DX1 - 1, FLOOR_Y, GLASS)
rect((DX0 + DX1) // 2 - 1, GY0 + 24, (DX0 + DX1) // 2 + 1, FLOOR_Y, (80, 82, 86))
rect(DX0 + 2, 80, DX1 - 2, 82, (150, 152, 156))                        # push bars
for _ in range(26):                                                    # the bodies outside, pressed to the glass
    x = rnd.randrange(DX0 - 12, DX1 + 12)
    y = rnd.randrange(84, FLOOR_Y + 2)
    if y > 80 + abs(x - (DX0 + DX1) / 2) * 0.55:
        body_lump(x, y, 1.0, 0.75)
for x in range(GX0, GX1 + 1, 11):                                      # (frames stay in front of them)
    rect(x - 1, 78, x + 1, FLOOR_Y, (96, 98, 102))
rect(DX0 - 1, GY0 + 24, DX0 + 1, FLOOR_Y, (80, 82, 86))
rect(DX1 - 1, GY0 + 24, DX1 + 1, FLOOR_Y, (80, 82, 86))
line(DX0 + 4, GY0 + 30, DX0 + 10, GY0 + 46, (150, 156, 150))          # the glass cracked under the weight
line(DX0 + 10, GY0 + 46, DX0 + 6, GY0 + 52, (150, 156, 150))

pilaster(348)
# the clock, stopped; the bench with its yellow and red cushions; a potted plant
rect(366, 28, 374, 36, (230, 230, 226))
rect(365, 29, 375, 35, (230, 230, 226))
px(370, 31, (30, 30, 34)); px(370, 30, (30, 30, 34)); px(371, 32, (30, 30, 34))
rect(362, 96, 392, 100, (200, 170, 60))
rect(362, 92, 377, 96, (180, 60, 50))
rect(378, 92, 392, 96, (200, 170, 60))
for x in (363, 390):
    rect(x, 100, x + 1, FLOOR_Y, (60, 60, 64))
rect(396, 96, 404, FLOOR_Y, (110, 80, 60))
for k in range(7):
    line(400, 96, 394 + k * 2, 80 + (k % 3) * 3, (60, 110, 60))

# the way into the east hall: an opening, the hall running off into the dark
EX0, EX1 = 408, 442
rect(EX0 - 2, 40, EX1 + 2, FLOOR_Y, (84, 84, 88))
rect(EX0, 42, EX1, FLOOR_Y, (60, 64, 70))
rect(EX0 + 8, 52, EX1 - 8, FLOOR_Y - 4, (96, 92, 64))                  # the far yellow wall down there
rect(EX0, 42, EX0 + 8, FLOOR_Y, (82, 88, 98))
rect(EX1 - 8, 42, EX1, FLOOR_Y, (70, 74, 84))
for k in range(8):                                                     # its floor running away
    y = FLOOR_Y - 4 + k // 2
    rect(EX0 + 8 - k, y, EX1 - 8 + k, y + 1, (140, 140, 136))
pilaster(442, 6)

# ------------------------------------------------------------------ floor: glossy white tile, grey bands, the navy mat
TILE = np.array([214, 214, 210])
for y in range(FLOOR_Y, H):
    rect(0, y, W, y + 1, TILE * (0.92 + 0.08 * (y - FLOOR_Y) / (H - FLOOR_Y)))
for _ in range(1400):
    x, y = rnd.randrange(W), rnd.randrange(FLOOR_Y, H)
    px(x, y, rnd.choice([(200, 200, 196), (222, 222, 218), (190, 190, 186)]))
for y0, y1 in ((FLOOR_Y + 14, FLOOR_Y + 19), (FLOOR_Y + 30, FLOOR_Y + 33)):
    rect(0, y0, W, y1, (60, 64, 72))
for x in range(0, W + 40, 18):
    line(x, FLOOR_Y, x - 12, H, (200, 200, 196))
rect(0, FLOOR_Y, W, FLOOR_Y + 2, (90, 92, 98))
rect(272, FLOOR_Y + 3, 320, FLOOR_Y + 12, (26, 36, 80))                # navy mat at the front doors
rect(272, FLOOR_Y + 3, 320, FLOOR_Y + 4, (50, 62, 110))
for x, y in ((40, FLOOR_Y + 8), (190, FLOOR_Y + 24), (380, FLOOR_Y + 10)):   # reflections of the glass
    rect(x, y, x + 10, y + 1, (236, 236, 232))

# ------------------------------------------------------------------ the pile, in the middle of the office
PX = 265
for _ in range(60):                                                    # dried blood spreading on the tile
    x = int(nrng.normal(PX, 18))
    y = rnd.randrange(FLOOR_Y + 20, FLOOR_Y + 28)
    rect(x, y, x + rnd.randrange(2, 6), y + 1, rnd.choice([(96, 30, 28), (76, 24, 22)]))
for layer in range(9):                                                 # bottom of the heap up
    n = 9 - layer
    for _ in range(n):
        u = rnd.uniform(-1, 1)
        x = int(PX + u * (30 - layer * 3))
        y = FLOOR_Y + 22 - layer * 4 + rnd.randint(-1, 1)
        body_lump(x, y, 1.0, 0.85 + 0.02 * layer)
# ------------------------------------------------------------------ wear
for _ in range(30):
    cx_, cy_ = rnd.randrange(W), rnd.randrange(CEIL + 10, FLOOR_Y - 8)
    for _ in range(50):
        x, y = int(nrng.normal(cx_, 7)), int(nrng.normal(cy_, 4))
        if CEIL + 10 <= y < FLOOR_Y and not (GX0 <= x < GX1 and y >= GY0):
            shade(x, y, x + 1, y + 1, 0.86)
for _ in range(260):
    x, y = rnd.randrange(W), rnd.randrange(FLOOR_Y + 2, H)
    px(x, y, rnd.choice([(170, 168, 162), (140, 138, 132)]))

out = np.clip(img * 0.92 * np.array([1.0, 0.98, 0.95]), 0, 255).astype(np.uint8)   # "normal for now"
im = Image.fromarray(out, "RGB").quantize(colors=96, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
dest = ROOT / "assets" / "gssm" / "bg_rotunda.png"
im.save(dest)
print("wrote", dest)
