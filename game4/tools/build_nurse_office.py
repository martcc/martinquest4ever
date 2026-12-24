"""Draws assets/gssm/bg_nurse_office.png: the nurse's office off the Vishnu hallway, 256 x 150 pixel art
(shown 4x, 1024 wide). The way back out to the hallway is the shut door in its right wall (the game's glowing blue exit).

Martin: a small room with nurse stuff. A bed, a little curtain, the desk, a jar with peppermints in it, and a
metal drawer next to the bed. Nurse theme, but a SCHOOL nurse's room, not too professional like a hospital.

Bed on the left, desk on the right, no window (Martin). Everything below is drawn the other way round and the
whole picture is mirrored at the end (the room is symmetric, so only the things in it swap sides).

So: a vinyl cot with a paper sheet, a pillow and a folded blanket, a striped privacy curtain on a ceiling track,
half drawn across the foot of the cot, a little steel three-drawer cabinet at its head (tissues on top, a first
aid box on the wall above), and an old steel teacher's desk under a bulletin board with the peppermint jar, a sign-in
clipboard and a pen cup. School touches: an orange plastic classroom chair, a food-pyramid poster and a
handwashing poster, an eye chart on the side wall, the two-tone wall paint and the blue-and-cream tile floor.
The power's out past the gym and there's no window, so it's dim. Decayed like the rest of the school: grime,
leaks, a hole in the ceiling with a fallen tile, the curtain torn, papers and wrappers on the floor.

Drawn as a small box seen from its open front (one-point perspective), like the side office, at the same
scale (the party is ~55 px tall here, a desk ~26). No text anywhere: the posters are pictures only.
Everything is drawn here in code (no renders), so there are no high-res originals to keep for this room.
Run from game4/:  python tools/build_nurse_office.py
"""
from pathlib import Path
import random
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
W, H = 256, 150
VX, VY = 128, 70                       # vanishing point
BX0, BX1, BY0, BY1 = 60, 196, 44, 112  # the back wall
RX0, RX1 = 28, 228                     # the room is only this wide: black bars either side
rnd = random.Random(73)
nrng = np.random.default_rng(73)
img = np.zeros((H, W, 3), np.int16)

WALL = (172, 182, 160)                 # pale institutional mint, upper wall
WAIN = (118, 146, 140)                 # the darker teal band below the chair rail
RAIL = (196, 198, 184)
CEIL = (214, 214, 206)
TILE_A = np.array([170, 164, 146])     # cream tile
TILE_B = np.array([104, 128, 150])     # faded school blue tile
STEEL = (146, 150, 154)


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


def shade(x0, y0, x1, y1, k):
    x0, x1 = max(0, int(x0)), min(W, int(x1))
    y0, y1 = max(0, int(y0)), min(H, int(y1))
    if x0 < x1 and y0 < y1:
        img[y0:y1, x0:x1] = np.clip(img[y0:y1, x0:x1] * k, 0, 255)


def depth(x):
    """How much nearer than the back wall a side-wall column is (1 at the back corners)."""
    return abs(x - VX) / (VX - BX0)


def wy(x, y):
    """A height on the back wall (y), carried along the side wall to column x."""
    return VY + (y - VY) * max(1.0, depth(x))


def side(x):
    return x < BX0 or x >= BX1


# ------------------------------------------------------------------ ceiling: drop-ceiling panels running back
for y in range(0, BY0):
    rect(0, y, W, y + 1, CEIL)
for i in range(-14, 26):
    bx = BX0 + i * 12
    line(VX + (bx - VX) * (VY - 0) / (VY - BY0), 0, bx, BY0, (192, 192, 184))
for yb in (BY0 - 1, 22, 9):
    rect(0, yb, W, yb + 1, (192, 192, 184))
for x0_ in (92, 150):                                                  # panel lights, dead
    rect(x0_, 27, x0_ + 18, 31, (184, 188, 190))
    rect(x0_, 31, x0_ + 18, 32, (156, 160, 162))
rect(BX0, BY0 - 2, BX1, BY0, (176, 176, 168))

# ------------------------------------------------------------------ floor: blue and cream school tile, checkered at random
FLOOR0 = BY1
for y in range(FLOOR0, H):
    rect(0, y, W, y + 1, TILE_A * (0.92 + 0.08 * (y - FLOOR0) / (H - FLOOR0)))
# the tile grid in perspective: columns run to the vanishing point, rows get wider as they come near
rows = [BY1, BY1 + 4, BY1 + 9, BY1 + 15, BY1 + 23, BY1 + 33, BY1 + 46, H + 1]
cols = [BX0 + i * 11 for i in range(-22, 34)]


def floor_x(bx, y):
    return VX + (bx - VX) * (y - VY) / (BY1 - VY)


trnd = random.Random(9)
for r in range(len(rows) - 1):
    for c in range(len(cols) - 1):
        if trnd.random() < 0.28:                                       # the blue ones, a loose school pattern
            for y in range(rows[r], min(H, rows[r + 1])):
                xa, xb = floor_x(cols[c], y), floor_x(cols[c + 1], y)
                f = 0.92 + 0.08 * (y - FLOOR0) / (H - FLOOR0)
                rect(round(xa), y, round(xb), y + 1, TILE_B * f)
for _ in range(900):                                                   # the speckle in old VCT tile
    x, y = rnd.randrange(W), rnd.randrange(BY1, H)
    img[y, x] = np.clip(img[y, x] * rnd.uniform(0.86, 1.06), 0, 255)
for bx in cols:
    line(bx, BY1, floor_x(bx, H), H, (122, 118, 104))
for yb in rows[1:-1]:
    rect(0, yb, W, yb + 1, (122, 118, 104))

# ------------------------------------------------------------------ walls: mint above, teal wainscot below a chair rail, a dark baseboard
RAIL_Y = 86
for x in range(W):
    if side(x):
        top, bot = wy(x, BY0), wy(x, BY1)
        k = 0.84 if x < BX0 else 0.8                                    # the side walls catch less light
    else:
        top, bot, k = BY0, BY1, 1.0
    rail = wy(x, RAIL_Y) if side(x) else RAIL_Y
    for y in range(max(0, int(top)), min(H, int(bot))):
        col = WALL if y < rail else WAIN
        img[y, x] = [int(c * k) for c in col]
    for y in range(max(0, int(rail)), min(H, int((wy(x, RAIL_Y + 2) if side(x) else RAIL_Y + 2)))):
        img[y, x] = [int(c * k) for c in RAIL]
    sk0 = wy(x, BY1 - 3) if side(x) else BY1 - 3
    for y in range(max(0, int(sk0)), min(H, int(bot))):
        img[y, x] = [int(c * k) for c in (66, 70, 70)]
rect(BX1 - 1, BY0, BX1, BY1, (120, 130, 114))
for _ in range(700):                                                   # old paint, uneven
    x, y = rnd.randrange(W), rnd.randrange(0, H)
    if img[y, x, 1] > 110 and y < BY1 + 30:
        shade(x, y, x + 1, y + rnd.randrange(2, 6), rnd.uniform(0.95, 1.03))


def side_quad(xa, xb, ya, yb, col):
    """A flat thing on a side wall, between back-wall heights ya..yb, columns xa..xb."""
    for x in range(xa, xb):
        rect(x, wy(x, ya), x + 1, wy(x, yb), col)


# ------------------------------------------------------------------ no window (Martin): a nurse's bulletin board over the desk instead
# (drawn on the left here; the whole room is mirrored at the end, so it ends up on the right)
WX0, WX1, WY0, WY1 = 66, 100, 52, 76
rect(WX0 - 2, WY0 - 2, WX1 + 2, WY1 + 2, (120, 96, 66))                # wood frame
rect(WX0, WY0, WX1, WY1, (176, 146, 104))                              # cork
for _ in range(120):
    px(rnd.randrange(WX0, WX1), rnd.randrange(WY0, WY1), rnd.choice([(160, 130, 90), (190, 160, 118)]))
brnd = random.Random(31)
for x0_, y0_, w_, h_, colr in ((68, 54, 8, 10, (232, 228, 214)), (78, 55, 7, 8, (236, 214, 120)),
                               (87, 54, 10, 7, (180, 210, 232)), (69, 66, 9, 8, (232, 190, 196)),
                               (80, 65, 7, 9, (232, 228, 214)), (89, 63, 9, 11, (200, 228, 190))):
    rect(x0_, y0_, x0_ + w_, y0_ + h_, colr)                           # flyers and sign-up sheets, pictures only
    rect(x0_ + 1, y0_ + h_, x0_ + w_, y0_ + h_ + 1, (120, 96, 66))
    for ly in range(y0_ + 3, y0_ + h_ - 1, 2):
        rect(x0_ + 1, ly, x0_ + w_ - 1 - brnd.randint(0, 3), ly + 1, (150, 150, 150))
    px(x0_ + w_ // 2, y0_, brnd.choice([(200, 40, 40), (40, 90, 200), (40, 160, 60)]))   # pushpins
rect(89, 66, 96, 68, (200, 50, 50)); rect(91, 64, 94, 70, (200, 50, 50))   # a little red cross on the flu-shot flyer
line(70, 74, 76, 70, (150, 120, 84))                                   # one flyer torn half off
# ------------------------------------------------------------------ posters (pictures only): food pyramid and handwashing, taped up
def poster(x0, y0, w, h, base):
    rect(x0, y0, x0 + w, y0 + h, base)
    rect(x0, y0 + h, x0 + w, y0 + h + 1, (100, 104, 92))
    for cx, cy in ((x0, y0), (x0 + w - 2, y0)):                         # tape
        rect(cx, cy - 1, cx + 2, cy + 1, (210, 206, 170))


poster(104, 52, 14, 18, (222, 216, 196))                               # the food pyramid
for i, colr in enumerate([(200, 170, 90), (90, 150, 70), (200, 90, 70), (120, 120, 200), (230, 210, 110)][::-1]):
    yy = 54 + i * 3
    half = 1 + i
    rect(111 - half, yy, 111 + half + (1 if i else 0), yy + 3, colr)
line(111, 53, 104 + 1, 69, (222, 216, 196))
poster(122, 54, 11, 14, (214, 222, 228))                               # handwashing: a tap, drops, two hands
rect(124, 56, 130, 57, (140, 146, 150)); rect(129, 57, 130, 59, (140, 146, 150))
for dx, dy in ((129, 60), (128, 62), (130, 63)):
    px(dx, dy, (70, 130, 200))
rect(124, 63, 127, 67, (210, 170, 140)); rect(128, 63, 131, 67, (200, 160, 130))
px(127, 64, (240, 240, 240)); px(126, 66, (240, 240, 240))
# a corner of the handwashing poster has come off and curled
rect(131, 66, 133, 68, (96, 120, 116)); px(132, 66, (190, 196, 200)); px(131, 67, (190, 196, 200))

# the eye chart, on the side wall by the bed (drawn on the right here, so it ends up on the left wall, Martin):
# rows of letters too small to read, smaller down the chart
EX0, EX1 = 199, 214
side_quad(EX0, EX1, 54, 84, (220, 218, 206))
for x in range(EX0, EX1):
    for r_, (ya, step) in enumerate(((57, 4), (62, 3), (66, 2), (70, 2), (73, 2), (76, 2), (79, 2))):
        if (x - EX0 - 1) % step == 0 and EX0 + 2 <= x <= EX1 - 2 - r_ // 2:
            y = wy(x, ya)
            px(x, y, (40, 40, 44))
            if r_ < 2:
                px(x, y + 1, (40, 40, 44))
    if x in (EX0, EX1 - 1):
        rect(x, wy(x, 54), x + 1, wy(x, 84), (160, 160, 150))

# a wall clock, stopped
CX, CY = 148, 52
for y in range(CY - 5, CY + 6):
    for x in range(CX - 5, CX + 6):
        d = (x - CX) ** 2 + (y - CY) ** 2
        if d <= 25:
            px(x, y, (60, 60, 64) if d > 16 else (230, 228, 216))
line(CX, CY, CX, CY - 3, (30, 30, 30)); line(CX, CY, CX + 2, CY + 1, (30, 30, 30)); line(CX, CY, CX - 2, CY + 3, (180, 40, 40))

# ------------------------------------------------------------------ the first aid box on the wall, above the drawer cabinet
rect(158, 62, 170, 73, (226, 224, 214)); rect(158, 73, 170, 74, (150, 150, 140)); rect(169, 62, 170, 73, (196, 194, 184))
rect(163, 64, 165, 71, (186, 40, 40)); rect(160, 66, 168, 68, (186, 40, 40))
rect(156, 63, 157, 73, (200, 198, 188))                                # its door, hanging open a little
rect(157, 62, 158, 74, (170, 168, 160))

# ------------------------------------------------------------------ the desk: an old steel teacher's desk with a wood-look top, under the window
DX0, DX1, DT, DF, DB = 62, 104, 95, 99, 121
for y in range(DT, DF):                                                # its top, seen from a little above
    t = (y - DT) / (DF - DT)
    rect(DX0 + 3 - 3 * t, y, DX1 - 3 + 3 * t, y + 1, (150, 126, 92))
rect(DX0, DF, DX1, DF + 2, (96, 84, 66))                               # the lip
rect(DX0, DF + 2, DX1, DB, (118, 124, 124))                            # steel body, school-grey
rect(DX1 - 15, DF + 2, DX1, DB, (128, 134, 134))                       # the drawer pedestal
for yy in (DF + 8, DF + 15):
    rect(DX1 - 14, yy, DX1 - 1, yy + 1, (84, 88, 88))
for yy in (DF + 5, DF + 12, DF + 19):
    rect(DX1 - 10, yy, DX1 - 5, yy + 1, (190, 192, 190))               # chrome pulls
rect(DX0 + 2, DF + 3, DX1 - 17, DF + 6, (110, 116, 116))                # the centre drawer
rect(DX0 + 14, DF + 4, DX0 + 19, DF + 5, (190, 192, 190))
rect(DX0 + 2, DF + 6, DX1 - 17, DB, (52, 54, 56))                      # the knee hole, dark
rect(DX0, DB - 1, DX1, DB, (74, 78, 78))
for x in range(DX0 - 1, DX1 + 1):
    px(x, DB, (100, 96, 84))
for _ in range(12):                                                    # rust and chipped paint
    x, y = rnd.randrange(DX0, DX1), rnd.randrange(DF + 2, DB)
    if not (DX0 + 2 <= x < DX1 - 17 and y >= DF + 6):
        px(x, y, rnd.choice([(112, 92, 70), (100, 84, 66), (150, 150, 146)]))

# on the desk: the sign-in clipboard, a pen cup, a box of band-aids, and the peppermint jar
rect(66, 94, 76, 97, (160, 120, 70)); rect(67, 94, 75, 96, (232, 228, 214))   # clipboard with a sheet
rect(70, 93, 72, 94, (170, 170, 170))
rect(79, 89, 82, 96, (60, 90, 150)); rect(79, 89, 82, 90, (90, 120, 180))     # pen cup
px(79, 87, (200, 40, 40)); px(80, 88, (200, 40, 40)); px(81, 86, (230, 200, 60)); px(81, 87, (230, 200, 60))
rect(84, 92, 89, 96, (210, 170, 110)); rect(84, 92, 89, 93, (230, 200, 140)); px(86, 94, (200, 60, 60))  # band-aids

# the peppermint jar: a glass jar with a red lid, full of red-and-white swirled mints
JX0, JX1, JT, JB = 91, 100, 85, 97
rect(JX0 + 1, JT, JX1 - 1, JT + 2, (196, 44, 48)); rect(JX0 + 1, JT, JX1 - 1, JT + 1, (226, 80, 76))   # lid
rect(JX0, JT + 2, JX1, JB, (150, 172, 178))                            # glass, a little green-blue
mrnd = random.Random(5)
for y in range(JT + 5, JB - 1):                                        # the mints: a heap of white with red swirls,
    for x in range(JX0 + 1, JX1 - 1):                                  # glass showing in the gaps, the top left empty
        r_ = mrnd.random()
        if r_ < 0.14:
            continue
        px(x, y, (200, 34, 40) if r_ < 0.42 else ((246, 246, 240) if r_ < 0.86 else (206, 204, 196)))
for x in range(JX0 + 2, JX1 - 2):                                      # a rounded top to the heap
    if mrnd.random() < 0.6:
        px(x, JT + 4, (246, 246, 240) if mrnd.random() < 0.6 else (200, 34, 40))
rect(JX0, JT + 2, JX0 + 1, JB, (214, 230, 232))                        # glass highlight and rim
rect(JX1 - 1, JT + 2, JX1, JB, (120, 140, 146))
rect(JX0, JB - 1, JX1, JB, (150, 170, 176))
px(JX0 + 2, JT + 3, (255, 255, 255)); px(JX0 + 2, JT + 4, (255, 255, 255))
px(JX1 + 1, JB - 1, (236, 236, 230)); px(JX1 + 2, JB - 1, (200, 40, 44))   # one mint out on the desk

# ------------------------------------------------------------------ the orange plastic classroom chair, by the desk
OX = 106
rect(OX, 93, OX + 9, 101, (222, 112, 36)); rect(OX, 93, OX + 9, 94, (244, 144, 60))   # back
rect(OX + 1, 101, OX + 8, 102, (120, 120, 120))
rect(OX - 1, 104, OX + 10, 107, (230, 120, 40)); rect(OX - 1, 104, OX + 10, 105, (248, 152, 70))   # seat
rect(OX, 107, OX + 1, 121, (110, 112, 114)); rect(OX + 8, 107, OX + 9, 121, (110, 112, 114))
rect(OX + 2, 107, OX + 3, 119, (90, 92, 94)); rect(OX + 6, 107, OX + 7, 119, (90, 92, 94))
rect(OX - 1, 121, OX + 10, 122, (100, 96, 84))

# ------------------------------------------------------------------ the metal drawer cabinet, at the head of the cot
MX0, MX1, MT, MB = 154, 170, 96, 121
rect(MX0, MT, MX1, MB, STEEL)
rect(MX0, MT, MX1, MT + 1, (178, 182, 186)); rect(MX1 - 1, MT, MX1, MB, (110, 114, 118))
for i, yy in enumerate((MT + 2, MT + 9, MT + 16)):
    rect(MX0 + 1, yy, MX1 - 1, yy + 6, (156, 160, 164) if i != 1 else (150, 154, 158))
    rect(MX0 + 1, yy + 6, MX1 - 1, yy + 7, (104, 108, 112))
    rect(MX0 + 5, yy + 2, MX1 - 5, yy + 3, (200, 204, 206))           # pulls
    rect(MX0 + 7, yy + 4, MX1 - 7, yy + 5, (220, 220, 200))           # label holders, empty
rect(MX0 + 1, MT + 9, MX1 - 1, MT + 10, (60, 62, 66))                  # the middle drawer, pulled out a crack
for x, y in ((MX0 + 1, MB - 1), (MX1 - 2, MB - 1)):                    # casters
    rect(x, y, x + 2, y + 2, (50, 50, 52))
for _ in range(10):
    x, y = rnd.randrange(MX0, MX1), rnd.randrange(MT, MB)
    px(x, y, rnd.choice([(118, 102, 84), (108, 96, 82)]))
rect(156, 91, 163, 96, (226, 226, 230)); rect(156, 91, 163, 92, (120, 160, 210))     # tissues on top
px(159, 90, (244, 244, 244)); px(160, 89, (244, 244, 244))
rect(165, 93, 168, 96, (200, 200, 196)); px(166, 92, (60, 120, 200))  # a little bottle (hand sanitiser)

# ------------------------------------------------------------------ the cot: a vinyl school-nurse cot on chrome legs, paper sheet, pillow, blanket
CX0, CX1, CT, CB = 172, 216, 100, 121
# legs and frame
for lx in (CX0 + 1, CX0 + 24, CX1 - 3):
    rect(lx, CT + 7, lx + 1, CB, (176, 180, 184))
    px(lx, CB, (60, 60, 60))
rect(CX0, CT + 7, CX1, CT + 8, (160, 164, 168))
rect(CX0, CT + 13, CX1, CT + 14, (150, 154, 158))                      # the lower rail
# the vinyl mattress, seen from a little above
for y in range(CT, CT + 3):
    t = (y - CT) / 3
    rect(CX0 + 2 - 2 * t, y, CX1 - 2 + 2 * t, y + 1, (126, 164, 158))
rect(CX0, CT + 3, CX1, CT + 7, (98, 134, 130))
rect(CX0, CT + 3, CX1, CT + 4, (140, 176, 170))
# the paper sheet down the middle, crumpled and torn at the end
rect(CX0 + 10, CT, CX1 - 8, CT + 3, (226, 224, 212))
for x in range(CX0 + 10, CX1 - 8, 4):
    px(x, CT + 1, (200, 198, 186))
rect(CX1 - 10, CT + 3, CX1 - 8, CT + 7, (226, 224, 212))
px(CX1 - 9, CT + 7, (226, 224, 212))
# a split in the vinyl, yellow foam showing
rect(CX0 + 30, CT + 4, CX0 + 35, CT + 6, (196, 176, 110)); px(CX0 + 31, CT + 5, (214, 196, 130))
# the pillow, at the head (by the drawers)
rect(CX0 + 1, CT - 3, CX0 + 11, CT + 2, (232, 230, 220)); rect(CX0 + 1, CT + 1, CX0 + 11, CT + 2, (196, 194, 184))
rect(CX0 + 2, CT - 4, CX0 + 10, CT - 3, (232, 230, 220)); px(CX0 + 5, CT - 1, (210, 208, 198))
# the folded blanket at the foot, faded pink with a stripe
rect(CX1 - 16, CT - 2, CX1 - 3, CT + 3, (196, 140, 150)); rect(CX1 - 16, CT, CX1 - 3, CT + 1, (230, 220, 210))
rect(CX1 - 16, CT + 3, CX1 - 3, CT + 4, (150, 100, 110))

# ------------------------------------------------------------------ the curtain: a ceiling track in front of the cot, the curtain half drawn across its foot
TRACK_Y = 38
rect(150, TRACK_Y, RX1, TRACK_Y + 1, (176, 178, 180)); rect(150, TRACK_Y + 1, RX1, TRACK_Y + 2, (120, 122, 126))
for hx in range(152, RX1, 4):                                          # empty hooks along the open part
    px(hx, TRACK_Y + 2, (150, 152, 156))
CU0, CU1, CUB = 216, RX1, 117                                          # the drawn part
STRIPE = [(150, 186, 196), (198, 214, 206), (150, 186, 196), (226, 220, 170)]
for x in range(CU0, CU1):
    fold = 0.82 + 0.18 * np.sin((x - CU0) * 1.1)                       # gathered folds catch the light
    base = STRIPE[((x - CU0) // 3) % len(STRIPE)]
    hem = CUB + int(2 * np.sin(x * 0.9))
    rect(x, TRACK_Y + 3, x + 1, hem, tuple(int(c * fold) for c in base))
    if x % 3 == 0:
        px(x, TRACK_Y + 2, (90, 90, 94))                               # rings on the track
rect(CU0, TRACK_Y + 3, CU0 + 1, CUB, (100, 120, 126))                  # its leading edge, in shadow
rect(CU0, TRACK_Y + 3, CU1, TRACK_Y + 5, (90, 120, 130))               # the mesh band along the top
for x in range(CU0, CU1, 2):
    px(x, TRACK_Y + 4, (60, 80, 86))
# a tear and a hanging flap
for y in range(76, 94):
    w = 1 + (y - 76) // 6
    rect(221, y, 221 + w, y + 1, (62, 72, 74))
line(222, 93, 224, 104, (170, 196, 200))
# stained and dirty along the hem
for x in range(CU0, CU1):
    for y in range(CUB - 10, CUB + 2):
        if img[y, x, 2] > 120:
            img[y, x] = (img[y, x] * (0.78 + 0.02 * (CUB - y))).astype(np.int16)

# ------------------------------------------------------------------ the door: the way in and out, in the side wall (Martin), shut.
# The same wooden door as from the hallway side: grooves low down, a cross, and the narrow window slit, the
# only way any light gets in (Martin). Drawn on the left wall here, so it ends up on the right once mirrored.
DA, DB_, DTOP = 31, 47, 50                                             # door columns, top height (back-wall units)
SLIT = (36, 39, 56, 76)                                                # its window: columns, heights
for x in range(DA, DB_):
    top, bot = int(wy(x, DTOP)), int(wy(x, BY1))
    rect(x, top, x + 1, bot, (142, 84, 50))
    if x % 3 == 0:
        rect(x, int(wy(x, 92)), x + 1, bot, (120, 70, 42))             # the grooves low on it
for x in range(SLIT[0], SLIT[1]):                                      # the slit: the hallway's weak daylight
    rect(x, int(wy(x, SLIT[2])), x + 1, int(wy(x, SLIT[3])), (150, 156, 150))
for x in range(SLIT[0] - 1, SLIT[1] + 1):                              # its frame
    px(x, int(wy(x, SLIT[2] - 1)), (96, 56, 34)); px(x, int(wy(x, SLIT[3])), (96, 56, 34))
rect(SLIT[0] - 1, int(wy(SLIT[0] - 1, SLIT[2])), SLIT[0], int(wy(SLIT[0] - 1, SLIT[3])), (96, 56, 34))
for x in range(41, 45):                                                # the cross
    rect(x, int(wy(x, 60)), x + 1, int(wy(x, 61)), (96, 54, 36))
rect(42, int(wy(42, 57)), 43, int(wy(42, 65)), (96, 54, 36))
rect(44, int(wy(44, 88)), 45, int(wy(44, 89)) + 1, (200, 190, 150))   # the knob
for x in range(DA - 2, DB_ + 2):                                       # the frame round it
    rect(x, int(wy(x, DTOP - 2)), x + 1, int(wy(x, DTOP)), (110, 96, 74))
for x in (DA - 2, DA - 1, DB_, DB_ + 1):
    rect(x, int(wy(x, DTOP)), x + 1, int(wy(x, BY1)), (110, 96, 74))
for x in range(DA, DB_):                                               # the crack of light under it
    px(x, int(wy(x, BY1)) - 1, (120, 120, 112))

# ------------------------------------------------------------------ the light: only the window, falling down-right across the floor
lk = np.ones((H, W), np.float32) * 0.78
yy, xx = np.mgrid[0:H, 0:W]
d_mid = np.hypot((xx - 128) / 120.0, (yy - 96) / 80.0)
lk += 0.2 * np.clip(1 - d_mid, 0, 1)
lk[:, RX1 - 30:RX1] *= np.linspace(1.0, 0.84, 30)[None, :]

# ------------------------------------------------------------------ decay
drnd = random.Random(505)
gk = np.ones((H, W), np.float32)
for _ in range(30):
    cx_, cy_ = drnd.randrange(W), drnd.randrange(0, BY1 + 10)
    r = drnd.randint(5, 14)
    y0_, y1_, x0_, x1_ = max(0, cy_ - r), min(H, cy_ + r), max(0, cx_ - 2 * r), min(W, cx_ + 2 * r)
    yg, xg = np.mgrid[y0_:y1_, x0_:x1_]
    d = ((xg - cx_) / (2.0 * r)) ** 2 + ((yg - cy_) / float(r)) ** 2
    gk[y0_:y1_, x0_:x1_] *= 1 - 0.09 * np.clip(1 - d, 0, 1)
img[:] = (img * (gk * lk)[..., None]).astype(np.int16)
for y in range(BY1 - 6, BY1):
    img[y, BX0:BX1] = (img[y, BX0:BX1] * (0.97 - 0.012 * (y - BY1 + 6))).astype(np.int16)


def stain(x, y0, w, ln):
    for yy_ in range(y0, y0 + ln):
        f = (yy_ - y0) / ln
        ww = max(1, int(w * (1 - 0.5 * f)))
        for xx_ in range(x - ww, x + ww + 1):
            if 0 <= xx_ < W and 0 <= yy_ < H:
                e = abs(xx_ - x) / (ww + 0.5)
                k = 1 - 0.18 * (1 - f) * (1 - e * e)
                img[yy_, xx_] = (img[yy_, xx_] * np.array([k, k * 0.96, k * 0.84])).astype(np.int16)


stain(140, BY0, 4, 36)                                                 # leaks down the back wall
stain(186, BY0, 3, 26)
# a hole in the ceiling over the middle, wires hanging, and the tile that fell lies on the floor
for x in range(120, 138):
    top_ = drnd.randint(1, 3); bot_ = 16 - drnd.randint(0, 3)
    rect(x, top_ + 4, x + 1, bot_, (34, 32, 30))
    if drnd.random() < 0.5:
        px(x, bot_, (150, 148, 140))
for c, (x0c, ln) in enumerate(((124, 16), (133, 24))):
    for i in range(ln):
        px(x0c + int(2 * np.sin(i / 4.0 + c)), 14 + i, (30, 30, 34))
# the fallen tile, broken in two, lying flat-ish in front of the desk/chair
FT = [(118, 128), (126, 131)]
for (fx, fy), w_ in zip(FT, (10, 7)):
    rect(fx, fy, fx + w_, fy + 2, (182, 180, 172)); rect(fx, fy + 2, fx + w_, fy + 3, (96, 94, 88))
for _ in range(60):                                                    # crumbs of ceiling on the floor
    x = int(drnd.gauss(128, 12)); y = int(drnd.gauss(BY1 + 14, 5))
    if BY1 + 1 <= y < H - 6:
        rect(x, y, x + drnd.randint(1, 2), y + 1, drnd.choice([(196, 194, 186), (170, 168, 160), (120, 118, 112)]))
# papers and wrappers on the floor: a dropped sign-in sheet, a couple of band-aid wrappers, a mint wrapper
for (x, y, w_, h_, col) in ((86, 126, 7, 3, (214, 210, 196)), (146, 132, 6, 2, (222, 218, 204)),
                            (164, 125, 3, 1, (230, 220, 200)), (186, 128, 3, 1, (230, 220, 200)),
                            (100, 135, 2, 1, (240, 240, 236))):
    rect(x, y, x + w_, y + h_, col)
    rect(x, y + h_, x + w_, y + h_ + 1, (110, 106, 96))
px(101, 135, (200, 40, 44))
for _ in range(140):                                                   # dust and grit
    x, y = rnd.randrange(W), rnd.randrange(BY1 + 2, H)
    img[y, x] = np.clip(img[y, x] * rnd.uniform(0.8, 0.92), 0, 255)
# scuff marks where the cot's been dragged
for i in range(10):
    x = 174 + i * 3 + rnd.randint(-1, 1)
    line(x, 124, x + 3, 126, (110, 106, 94))

out = np.clip(img * np.array([1.0, 0.99, 0.96]), 0, 255).astype(np.uint8)
q = np.array(Image.fromarray(out, "RGB").quantize(colors=112, method=Image.Quantize.MEDIANCUT,
                                                  dither=Image.Dither.NONE).convert("RGB"))
# the bright little things keep their own colours (the palette squeeze would turn them brown): the
# peppermint jar, the orange chair, the red cross, the blanket
for x0_, y0_, x1_, y1_ in ((JX0, JT, JX1 + 3, JB), (OX - 1, 93, OX + 10, 122), (160, 64, 168, 71),
                           (CX1 - 16, CT - 2, CX1 - 3, CT + 4)):
    q[y0_:y1_, x0_:x1_] = out[y0_:y1_, x0_:x1_]
q = q[:, ::-1].copy()                                                  # mirrored (Martin): bed on the left, desk on the right
q[:, :RX0] = 0
q[:, RX1:] = 0
im = Image.fromarray(q, "RGB")
dest = ROOT / "assets" / "gssm" / "bg_nurse_office.png"
im.save(dest)
print("wrote", dest)

# ------------------------------------------------------------------ the dark (Martin): the room is pitch black but for the hallway's weak
# daylight through the door's window slit, a thin beam slanting down onto the floor where the torch lies.
# A black layer in front of the party ("front" decal), its alpha = how dark each pixel is, so the party is
# dark too and lights up when they step into the beam. It stays up: firelight cuts holes in it (dark_mask).
# Worked out in the mirrored picture (door on the right).
mx = lambda x: W - 1 - x                                               # pre-mirror column -> picture column
light = np.zeros((H, W), np.float32)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
# the slit itself, and the line of light under the door
for x in range(SLIT[0], SLIT[1]):
    light[int(wy(x, SLIT[2])):int(wy(x, SLIT[3])), mx(x)] = 0.85
for x in range(DA, DB_):
    light[int(wy(x, BY1)) - 1, mx(x)] = 0.6
    light[int(wy(x, BY1)), mx(x)] = 0.25
# the patch on the floor: a long thin streak running from near the door down-left across the tile
# laid along the torch's own axis (worked out from its sprite at (124, 127): through (134.6, 132.7) at 15.2 degrees),
# its handle right down the middle (Martin), clear of the bottom bar; narrow at the door, wider by the time it reaches the torch
_ly = lambda x: 132.7 - 0.2725 * (x - 134.6)
NEAR, FAR = 204, 117
PATCH = [(NEAR, _ly(NEAR) - 2.5), (FAR, _ly(FAR) - 5.5), (FAR, _ly(FAR) + 5.5), (NEAR, _ly(NEAR) + 2.5)]
def inside(poly, x, y):
    n, c = len(poly), np.zeros_like(x, bool)
    for i in range(n):
        x1, y1 = poly[i]; x2, y2 = poly[(i + 1) % n]
        cond = ((y1 > y) != (y2 > y)) & (x < (x2 - x1) * (y - y1) / (y2 - y1 + 1e-9) + x1)
        c ^= cond
    return c
patch = inside(PATCH, xx, yy).astype(np.float32)
# soft edges: blur it a little at 1 px (a 3x3 box, twice)
for _ in range(2):
    pp = np.pad(patch, 1, mode="edge")
    patch = sum(pp[1 + dy:1 + dy + H, 1 + dx:1 + dx + W] for dy in (-1, 0, 1) for dx in (-1, 0, 1)) / 9.0
t_along = np.clip((NEAR - xx) / 100.0, 0, 1)                             # dimmer the further it falls
light = np.maximum(light, patch * (0.78 - 0.28 * t_along))
# the beam through the air, slit to streak: faint, a little dust in it
sx0, sx1 = mx(SLIT[1] - 1), mx(SLIT[0])
sy0, sy1 = wy(SLIT[0], SLIT[2]), wy(SLIT[0], SLIT[3])
beam = inside([(sx0, sy0), (sx1 + 1, sy0), PATCH[2], PATCH[1]], xx, yy)   # the slit's top edge falls furthest
beam |= inside([(sx0, sy1), (sx1 + 1, sy1), PATCH[3], PATCH[0]], xx, yy)
beam |= inside([(sx0, sy0), (sx0, sy1), PATCH[0], PATCH[1]], xx, yy)
drng = np.random.default_rng(3)
dust = (drng.random((H, W)) < 0.03) * 0.06
light = np.maximum(light, beam * (0.05 + dust))
# (the torch itself is drawn in front of this layer, so it shows in the beam; the hole stays torch-free once it's taken)
light = np.maximum(light, 0.035)                                       # pitch black, but not a flat void
dark = np.zeros((H, W, 4), np.uint8)
dark[..., :3] = (4, 4, 7)
dark[..., 3] = np.clip((1 - light) * 255, 0, 255).astype(np.uint8)
dark[:, :RX0] = (0, 0, 0, 255)                                         # the black bars stay black, even over
dark[:, RX1:] = (0, 0, 0, 255)                                         # someone standing half out of the room
Image.fromarray(dark, "RGBA").save(ROOT / "assets" / "gssm" / "nurse_dark.png")
# once Sanjeev lights the torch: firelight, still dim at the edges
lit = np.zeros((H, W, 4), np.uint8)
lit[..., :3] = (10, 6, 4)
d_c = np.hypot((xx - 128) / 120.0, (yy - 110) / 90.0)
lit[..., 3] = np.clip((0.25 + 0.45 * np.clip(d_c, 0, 1)) * 255, 0, 255).astype(np.uint8)
lit[:, :RX0] = (0, 0, 0, 255)
lit[:, RX1:] = (0, 0, 0, 255)
Image.fromarray(lit, "RGBA").save(ROOT / "assets" / "gssm" / "nurse_lit.png")
print("wrote nurse_dark.png, nurse_lit.png")
