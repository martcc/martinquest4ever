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

# ------------------------------------------------------------------ ceiling: white panels, a raised coffer over the office
rect(0, 0, W, CEIL, (220, 220, 214))
for x in range(0, W, 12):
    rect(x, 0, x + 1, CEIL - 2, (196, 196, 190))
rect(0, 7, W, 8, (196, 196, 190))
for x in range(4, W, 24):                                              # panel lights, dead
    rect(x, 2, x + 9, 5, (186, 190, 194))
    rect(x, 10, x + 9, 13, (186, 190, 194))
rect(122, 0, 256, 3, (236, 236, 230))                                  # the coffer, stepping up
rect(118, 3, 260, 5, (200, 200, 194))
rect(0, CEIL - 2, W, CEIL, (176, 176, 170))

# ------------------------------------------------------------------ walls: pale blue, royal blue upper walls over the offices
ROYAL = (30, 52, 160)
rect(0, CEIL, W, FLOOR_Y, BLUE)
for x0, x1 in ((0, 118), (348, W)):
    rect(x0, CEIL, x1, CEIL + 26, ROYAL)
    rect(x0, CEIL + 26, x1, CEIL + 27, (60, 80, 170))
rect(118, CEIL, 348, CEIL + 4, (206, 210, 210))                        # white soffit edge elsewhere
rect(0, FLOOR_Y - 3, W, FLOOR_Y, (60, 64, 80))
for _ in range(900):
    x, y = rnd.randrange(W), rnd.randrange(CEIL, FLOOR_Y)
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


BLOND = (206, 190, 150)                                                # the pale wood the glass offices are framed in
BLOND_D = (170, 152, 112)


def glass_office(x0, x1, inside):
    """A glass-fronted office in pale wood frames (left of the lobby in the tour): glass above a waist
    rail, solid panels below, a lit room seen through it."""
    top = CEIL + 30
    rect(x0, top, x1, FLOOR_Y, BLOND)
    rect(x0 + 2, top + 2, x1 - 2, 86, inside)                          # the room through the glass
    rect(x0 + 2, top + 2, x1 - 2, top + 3, BLOND_D)
    bays = max(2, (x1 - x0) // 22)
    for k in range(bays + 1):
        bx = x0 + (x1 - x0 - 3) * k // bays
        rect(bx, top, bx + 3, FLOOR_Y, BLOND)
        rect(bx + 2, top, bx + 3, FLOOR_Y, BLOND_D)
    rect(x0, 86, x1, 90, BLOND)                                        # the rail
    rect(x0, 89, x1, 90, BLOND_D)
    for k in range(bays):                                              # lower panels
        bx0 = x0 + (x1 - x0 - 3) * k // bays + 5
        bx1 = x0 + (x1 - x0 - 3) * (k + 1) // bays - 2
        rect(bx0, 93, bx1, FLOOR_Y - 4, (196, 180, 140))
    return top


# far left, from the hallway: a glass office with a framed picture and a desk inside, the bench in front
pilaster(0, 6)
t = glass_office(10, 104, (214, 214, 196))
rect(24, t + 8, 34, t + 20, (110, 90, 60))                             # a framed picture inside
rect(26, t + 10, 32, t + 18, (170, 180, 150))
rect(52, 74, 84, 78, (120, 96, 70))                                    # a desk, a monitor on it
rect(58, 64, 70, 73, (30, 30, 34))
rect(76, 70, 80, 86, (60, 60, 66))                                     # a chair back
for x in range(30, 74, 2):                                             # glass sheen
    if (x // 2) % 7 == 0:
        line(x, t + 4, x + 8, t + 20, (236, 240, 236))
rect(26, 96, 76, 100, (200, 170, 60))                                  # the bench, its patchwork cushions
for k, x in enumerate(range(26, 76, 7)):
    rect(x, 92, x + 6, 96, [(200, 60, 60), (60, 150, 80), (230, 200, 70), (70, 110, 190)][k % 4])
for x in (27, 74):
    rect(x, 100, x + 1, FLOOR_Y, (90, 70, 50))

pilaster(110)                                                          # the brick column

# THE MAIN OFFICE (the center of the lobby): the front counter, and behind it the office itself
OX0, OX1 = 122, 252
rect(OX0, CEIL + 4, OX1, FLOOR_Y, (164, 188, 206))                     # its back wall, a touch lighter
for fx, fy in ((132, 40), (148, 44), (176, 40)):                       # framed pictures
    rect(fx, fy, fx + 9, fy + 8, (60, 48, 36))
    rect(fx + 1, fy + 1, fx + 8, fy + 7, rnd.choice([(170, 176, 150), (150, 160, 176), (190, 180, 160)]))
rect(198, 44, 212, FLOOR_Y, (84, 84, 88))                              # its wooden door
rect(199, 45, 211, FLOOR_Y, (156, 108, 62))
rect(208, 74, 210, 76, (200, 196, 180))
rect(218, 30, 250, FLOOR_Y, (110, 112, 116))                           # windows at the back of the office
rect(220, 32, 248, FLOOR_Y, GLASS)
for x in (227, 234, 241):
    rect(x, 32, x + 1, FLOOR_Y, (110, 112, 116))
rect(220, 56, 248, 57, (110, 112, 116))
rect(140, 66, 172, 70, (110, 86, 60))                                  # desks behind the counter
rect(186, 64, 216, 68, (110, 86, 60))
for mx in (144, 160, 192, 206):                                        # monitors, all dead
    rect(mx, 56, mx + 9, 64, (26, 26, 30))
    rect(mx + 1, 57, mx + 8, 63, (40, 48, 56))
    rect(mx + 4, 64, mx + 5, 66, (26, 26, 30))
rect(168, 58, 172, 66, (150, 90, 60))                                  # a plant on the desk, dead
for k in range(5):
    line(170, 58, 165 + k * 3, 48 + (k % 2) * 3, (100, 112, 64))
rect(224, 60, 236, 70, (40, 40, 44))                                   # an office chair by the window
rect(229, 70, 231, 76, (40, 40, 44))
# the counter: dark wood panels, a raised navy ledge on top
CT = FLOOR_Y - 30
rect(OX0, CT, OX1, FLOOR_Y, WOOD)
rect(OX0, CT - 4, OX1, CT, NAVY)                                       # navy counter top
rect(OX0, CT - 4, OX1, CT - 3, (60, 80, 150))
rect(OX0 + 4, CT - 9, OX1 - 30, CT - 4, (62, 42, 28))                  # the raised transaction ledge
rect(OX0 + 4, CT - 11, OX1 - 30, CT - 9, NAVY)
rect(OX0 + 4, CT - 11, OX1 - 30, CT - 10, (60, 80, 150))
for x in range(OX0 + 2, OX1 - 4, 16):                                  # the panels in its front
    rect(x, CT + 3, x + 13, FLOOR_Y - 4, (104, 74, 48))
    rect(x, CT + 3, x + 13, CT + 4, (70, 48, 30))
    rect(x + 12, CT + 3, x + 13, FLOOR_Y - 4, (70, 48, 30))
rect(OX0, FLOOR_Y - 4, OX1, FLOOR_Y, (50, 36, 24))
rect(150, CT - 14, 162, CT - 11, (226, 222, 210))                      # papers left on the ledge, a sign-in book
rect(180, CT - 13, 190, CT - 11, (40, 40, 44))

# the banner hanging from the coffer (blank now), the exit sign
rect(176, CEIL + 10, 232, CEIL + 24, (24, 128, 140))
rect(176, CEIL + 10, 232, CEIL + 11, (60, 170, 180))
line(180, 4, 180, CEIL + 10, (70, 70, 74))
line(228, 4, 228, CEIL + 10, (70, 70, 74))
rect(240, CEIL + 5, 248, CEIL + 9, (200, 60, 60))

# the front entrance: glass wall with the double doors in it. The courtyard is out there; the pile of
# bodies is pressed against the doors from outside.
GX0, GX1, GY0 = 258, 342, 30
rect(GX0 - 2, GY0 - 2, GX1 + 2, FLOOR_Y, (96, 98, 102))
rect(GX0, GY0, GX1, FLOOR_Y, GLASS)
for _ in range(400):
    x, y = rnd.randrange(GX0, GX1), rnd.randrange(GY0 + 30, FLOOR_Y)
    px(x, y, rnd.choice([(170, 180, 150), (190, 196, 180), (150, 160, 140)]))
for x in range(GX0, GX1 + 1, 12):
    rect(x - 1, GY0, x + 1, FLOOR_Y, (96, 98, 102))
rect(GX0, GY0 + 22, GX1, GY0 + 24, (96, 98, 102))
DX0, DX1 = 282, 310
rect(DX0 - 1, GY0 + 24, DX1 + 1, FLOOR_Y, (80, 82, 86))
rect(DX0 + 1, GY0 + 26, DX1 - 1, FLOOR_Y, GLASS)
rect((DX0 + DX1) // 2 - 1, GY0 + 24, (DX0 + DX1) // 2 + 1, FLOOR_Y, (80, 82, 86))
rect(DX0 + 2, 80, DX1 - 2, 82, (150, 152, 156))
for _ in range(26):                                                    # the bodies outside, pressed to the glass
    x = rnd.randrange(DX0 - 12, DX1 + 12)
    y = rnd.randrange(84, FLOOR_Y + 2)
    if y > 80 + abs(x - (DX0 + DX1) / 2) * 0.55:
        body_lump(x, y, 1.0, 0.75)
for x in range(GX0, GX1 + 1, 12):                                      # (frames stay in front of them)
    rect(x - 1, 78, x + 1, FLOOR_Y, (96, 98, 102))
rect(DX0 - 1, GY0 + 24, DX0 + 1, FLOOR_Y, (80, 82, 86))
rect(DX1 - 1, GY0 + 24, DX1 + 1, FLOOR_Y, (80, 82, 86))
line(DX0 + 4, GY0 + 30, DX0 + 10, GY0 + 46, (150, 156, 150))
line(DX0 + 10, GY0 + 46, DX0 + 6, GY0 + 52, (150, 156, 150))

pilaster(348)
# right: the clock, a bright poster, another glass office, then the way into the east hall
rect(364, 22, 372, 30, (230, 230, 226))
rect(363, 23, 373, 29, (230, 230, 226))
px(368, 25, (30, 30, 34)); px(368, 24, (30, 30, 34)); px(369, 26, (30, 30, 34))
t = glass_office(360, 402, (214, 214, 196))
rect(372, t + 10, 390, t + 26, (60, 48, 36))                           # a colourful poster inside
for k in range(6):
    rect(373 + k * 3, t + 11, 376 + k * 3, t + 25, [(200, 60, 80), (230, 190, 60), (60, 150, 190), (120, 190, 90)][k % 4])
rect(372, 100, 400, FLOOR_Y, (200, 170, 60))                           # a heap of yellow cushions on the floor
for _ in range(30):
    x, y = rnd.randrange(372, 400), rnd.randrange(98, FLOOR_Y)
    rect(x, y, x + 3, y + 2, rnd.choice([(230, 200, 70), (200, 160, 50), (90, 160, 90)]))
EX0, EX1 = 408, 440
rect(EX0 - 2, 40, EX1 + 2, FLOOR_Y, (84, 84, 88))
rect(EX0, 42, EX1, FLOOR_Y, (150, 156, 160))
rect(EX0 + 8, 52, EX1 - 8, FLOOR_Y - 4, (200, 176, 70))                # the yellow wall at the end of the east hall
rect(EX0, 42, EX0 + 8, FLOOR_Y, (172, 178, 184))
rect(EX1 - 8, 42, EX1, FLOOR_Y, (140, 146, 152))
for k in range(8):
    y = FLOOR_Y - 4 + k // 2
    rect(EX0 + 8 - k, y, EX1 - 8 + k, y + 1, (200, 200, 196))
pilaster(442, 6)

# ------------------------------------------------------------------ floor: glossy white tile, grey bands, the navy mat
TILE = np.array([214, 214, 210])
for y in range(FLOOR_Y, H):
    rect(0, y, W, y + 1, TILE * (0.92 + 0.08 * (y - FLOOR_Y) / (H - FLOOR_Y)))
for _ in range(1400):
    x, y = rnd.randrange(W), rnd.randrange(FLOOR_Y, H)
    px(x, y, rnd.choice([(200, 200, 196), (222, 222, 218), (190, 190, 186)]))
for y0, y1 in ((FLOOR_Y + 15, FLOOR_Y + 21),):                       # the wide dark band across the lobby
    rect(0, y0, W, y1, (70, 74, 82))
    rect(0, y0 - 1, W, y0, (150, 150, 150))
    rect(0, y1, W, y1 + 1, (150, 150, 150))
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
