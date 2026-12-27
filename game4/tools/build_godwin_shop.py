"""Draws assets/gssm/bg_godwin_class.png: Dr. Godwin's shop, the second door in the teacher hallway.
256 x 150 pixel art (shown 4x, 1024 wide), a small box seen from its open front in one-point perspective,
at the same scale as the nurse's office (party ~55 px tall, a desk ~26).

Martin (2026-12-24): the hallway's door 2 leads to Dr. Godwin's shop. His classroom, turned into a store
after the school came down: he's dragged a black-topped lab bench (sink, gooseneck tap) across the room as the counter, and
behind it the classroom's metal shelving is stacked with what he's scavenged and sells (bananas in a crate,
health potions in old lab bottles, a bucket of arrows, robotics power cells, jars). The student desks are
shoved into a heap in the front-right corner. The back wall is the real room from Martin's photo: cream
walls, two whiteboards side by side still covered in his thermodynamics notes, the red apple on the corner and the
meter stick, and the little "I <3 Physics!" sticker from beside the board blown up giant right over the boards
(Martin). Space posters on the side wall. A battery camping lantern
on the counter is the only light, so the shop glows warm in the middle and falls off dark at the edges.
The way out is the door in the left wall, the same wooden door with the navy frame as from the hallway.
Decayed like the rest of the school: a stain on the ceiling, cracked tiles, dust and a few scraps.

The navy trim and door match the teacher hallway. No text but the sticker.
Everything is drawn here in code (no renders), so there are no high-res originals to keep for this room.
Also writes assets/gssm/godwin_counter_over.png: the counter and what's on it alone, drawn over Dr. Godwin.
Run from game4/:  python tools/build_godwin_shop.py
"""
from pathlib import Path
import os
import subprocess
import sys
import random
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
W, H = 256, 150
VX, VY = 128, 70                       # vanishing point
BX0, BX1, BY0, BY1 = 60, 196, 44, 112  # the back wall
RX0, RX1 = 28, 228                     # the room is only this wide: black bars either side
rnd = random.Random(41)
img = np.zeros((H, W, 3), np.int16)
# The experiments move (Martin: "make the experiments have breathing animations"). The room is drawn once
# per phase (0..NPH-1); what changes between phases goes into the animated counter layer.
NPH = 8
PHASE = int(os.environ.get("GODWIN_PHASE", "0"))

WALL = (226, 220, 200)                 # the real room's cream walls (Martin's photo)
WAIN = (204, 198, 178)
NAVY = (34, 46, 98)
NAVY_D = (22, 30, 66)
CEIL = (214, 214, 206)
TILE_A = np.array([214, 214, 208])     # the hallway's white tile
TILE_B = np.array([176, 180, 186])
WOOD = (166, 104, 52)
WOOD_D = (120, 72, 34)
STEEL = (140, 146, 152)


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


def depth(x):
    return abs(x - VX) / (VX - BX0)


def wy(x, y):
    """A height on the back wall (y), carried along the side wall to column x."""
    return VY + (y - VY) * max(1.0, depth(x))


def side(x):
    return x < BX0 or x >= BX1


# ------------------------------------------------------------------ ceiling: drop-ceiling panels
for y in range(0, BY0):
    rect(0, y, W, y + 1, CEIL)
for i in range(-14, 26):
    bx = BX0 + i * 12
    line(VX + (bx - VX) * (VY - 0) / (VY - BY0), 0, bx, BY0, (192, 192, 184))
for yb in (BY0 - 1, 22, 9):
    rect(0, yb, W, yb + 1, (192, 192, 184))
for x0_ in (88, 150):                                                  # panel lights, dead
    rect(x0_, 27, x0_ + 18, 31, (184, 188, 190))
    rect(x0_, 31, x0_ + 18, 32, (156, 160, 162))
rect(BX0, BY0 - 2, BX1, BY0, (176, 176, 168))

# ------------------------------------------------------------------ floor: the hallway's white tile
for y in range(BY1, H):
    rect(0, y, W, y + 1, TILE_A * (0.9 + 0.1 * (y - BY1) / (H - BY1)))
rows = [BY1, BY1 + 4, BY1 + 9, BY1 + 15, BY1 + 23, BY1 + 33, BY1 + 46, H + 1]
cols = [BX0 + i * 11 for i in range(-22, 34)]


def floor_x(bx, y):
    return VX + (bx - VX) * (y - VY) / (BY1 - VY)


for _ in range(900):
    x, y = rnd.randrange(W), rnd.randrange(BY1, H)
    img[y, x] = np.clip(img[y, x] * rnd.uniform(0.88, 1.05), 0, 255)
for bx in cols:
    line(bx, BY1, floor_x(bx, H), H, (176, 176, 170))
for yb in rows[1:-1]:
    rect(0, yb, W, yb + 1, (176, 176, 170))

# ------------------------------------------------------------------ walls: cream, a navy baseboard
for x in range(W):
    if side(x):
        top, bot = wy(x, BY0), wy(x, BY1)
        k = 0.84 if x < BX0 else 0.8
    else:
        top, bot, k = BY0, BY1, 1.0
    for y in range(max(0, int(top)), min(H, int(bot))):
        img[y, x] = [int(c * k) for c in WALL]
    sk0 = wy(x, BY1 - 3) if side(x) else BY1 - 3
    for y in range(max(0, int(sk0)), min(H, int(bot))):
        img[y, x] = [int(c * k) for c in NAVY]
rect(BX1 - 1, BY0, BX1, BY1, (176, 170, 150))
rect(BX0, BY0, BX0 + 1, BY1, (190, 184, 164))
for _ in range(700):
    x, y = rnd.randrange(W), rnd.randrange(0, H)
    if img[y, x, 0] > 180 and y < BY1:
        img[y, x] = np.clip(img[y, x] * rnd.uniform(0.95, 1.03), 0, 255)


def side_quad(xa, xb, ya, yb, col):
    for x in range(xa, xb):
        rect(x, wy(x, ya), x + 1, wy(x, yb), col)


# ------------------------------------------------------------------ the whiteboards (Martin's photo of the real room): two panels side by side
# across the back wall, cork strip and clips along the top, a marker tray along the bottom, covered in his
# thermodynamics notes (scribbles too small to read: lines of "equations", a fridge diagram, a P-V curve).
CB0, CB1, CBT, CBB = 64, 192, 66, 92
MID = 128
rect(CB0 - 1, CBT - 3, CB1 + 1, CBT - 1, (150, 112, 70))               # the cork strip, with its aluminium edge
rect(CB0 - 1, CBT - 1, CB1 + 1, CBT, (180, 182, 184))
for cx in (84, 98, 150, 168):
    rect(cx, CBT - 3, cx + 1, CBT + 1, (200, 202, 204))                 # map clips
rect(CB0 - 1, CBT, CB1 + 1, CBB + 1, (176, 178, 180))                  # frames
rect(CB0, CBT + 1, MID - 1, CBB, (238, 238, 234))
rect(MID + 1, CBT + 1, CB1, CBB, (240, 240, 236))
rect(MID - 1, CBT, MID + 1, CBB + 1, (160, 162, 164))
rect(CB0 - 2, CBB + 1, CB1 + 2, CBB + 3, (168, 170, 172))              # the tray, markers in it
rect(CB0 - 2, CBB + 3, CB1 + 2, CBB + 4, (120, 122, 124))
for mx_, mc in ((140, (200, 40, 40)), (146, (40, 60, 170)), (152, (40, 40, 44)), (158, (40, 60, 170)), (178, (230, 120, 40))):
    rect(mx_, CBB, mx_ + 4, CBB + 1, (236, 236, 236)); px(mx_, CBB, mc)
rect(112, CBB - 1, 118, CBB + 1, (44, 44, 46))                         # the eraser
INK = (52, 52, 60)
BLU = (60, 80, 170)
wrnd = random.Random(1969)


def scribble(x0, y, w, col=INK):
    """A line of handwritten maths: little letter strokes with gaps, a fraction bar now and then."""
    x = x0
    while x < x0 + w:
        n = wrnd.randint(1, 4)
        for _ in range(n):
            h = wrnd.choice((1, 1, 2))
            px(x, y - wrnd.randint(0, 1), col)
            if h == 2:
                px(x, y - 1, col)
            x += 1
        x += wrnd.randint(1, 2)


# left board: "Ex. Fridge" with its little diagram, then the COP lines
for y, x0, w in ((72, 80, 18), (80, 76, 26), (84, 74, 30), (87, 80, 20), (90, 86, 16)):
    scribble(x0, y, w)
rect(104, 69, 109, 71, INK); px(106, 72, INK); px(106, 73, INK); rect(104, 74, 109, 76, INK)   # the fridge diagram
rect(105, 70, 108, 70, (238, 238, 234)); rect(105, 75, 108, 75, (238, 238, 234))
line(100, 73, 105, 73, INK)
rect(92, 80, 98, 81, INK)                                              # fraction bars
rect(90, 84, 98, 85, INK)
# right board: the long working, a boxed bit, the P-V diagram, the second fridge diagram
for y, x0, w in ((70, 134, 22), (73, 134, 30), (76, 136, 34), (79, 136, 36), (82, 134, 18), (86, 134, 14), (89, 134, 14)):
    scribble(x0, y, w)
line(133, 84, 147, 84, INK); line(147, 84, 148, 90, INK); line(133, 84, 133, 91, INK)   # the boxed part
line(174, 68, 174, 79, INK); line(174, 79, 188, 79, INK)               # P-V axes
for i in range(10):                                                    # the cycle
    px(176 + i, 70 + int(i * 0.7), INK); px(176 + i, 72 + int(i * 0.5) + (2 if i > 5 else 0), INK)
scribble(160, 83, 26)
scribble(170, 87, 16, BLU)                                             # the bit he wrote in blue
rect(166, 82, 168, 84, INK); line(167, 85, 167, 89, INK); rect(166, 89, 168, 91, INK)
# the red apple on top of the board's corner, and the wooden meter stick leaning at the right end
for y in range(CBT + 2, CBT + 7):
    for x in range(CB1 - 4, CB1 + 1):
        if (x - (CB1 - 2)) ** 2 + (y - (CBT + 4)) ** 2 <= 6:
            px(x, y, (200, 30, 36))
px(CB1 - 3, CBT + 3, (250, 140, 140)); px(CB1 - 2, CBT + 1, (90, 70, 30))
rect(CB1 - 3, CBT + 8, CB1 - 1, CBB, (176, 140, 80)); rect(CB1 - 3, CBT + 8, CB1 - 2, CBB, (200, 166, 100))

# ------------------------------------------------------------------ the sticker, giant (Martin): "I <3 Physics!" above the whiteboards
# In the photo it's a little white sticker: a black "I", a red heart, "Physics!" in bold blue italic.
# Here it's blown up into a banner-sized sticker right over the boards, peeling a little at one corner.
STW = 84
ST0, ST1, STT, STB = VX - STW // 2, VX + STW // 2, 46, 62          # centred on the back wall
rect(ST0 + 1, STT + 1, ST1 + 1, STB + 1, (150, 146, 132))              # its shadow on the wall
rect(ST0, STT, ST1, STB, (250, 250, 248))
for x, y in ((ST0, STT), (ST1 - 1, STT), (ST0, STB - 1), (ST1 - 1, STB - 1)):
    px(x, y, (196, 192, 178))                                          # rounded corners
GLYPH = {
    "I": ["111111", "111111", "001100", "001100", "001100", "001100", "001100", "001100", "111111", "111111"],
    "P": ["1111110", "1100011", "1100011", "1100011", "1111110", "1100000", "1100000", "1100000", "1100000", "1100000"],
    "h": ["110000", "110000", "110000", "111110", "110011", "110011", "110011", "110011", "110011", "110011"],
    "y": ["000000", "000000", "110011", "110011", "110011", "011111", "000011", "000011", "110011", "011110"],
    "s": ["000000", "000000", "011111", "110000", "110000", "011110", "000011", "000011", "000011", "111110"],
    "i": ["11", "00", "00", "11", "11", "11", "11", "11", "11", "11"],
    "c": ["000000", "000000", "011111", "110000", "110000", "110000", "110000", "110000", "110000", "011111"],
    "!": ["11", "11", "11", "11", "11", "11", "11", "00", "11", "11"],
}
HEART = ["01110001110", "11111011111", "11111111111", "11111111111", "11111111111",
         "01111111110", "00111111100", "00011111000", "00001110000", "00000100000"]


def glyph(rows, x0, y0, col, slant=0.0):
    for r, row in enumerate(rows):
        dx = round(slant * (len(rows) - 1 - r))
        for c, ch in enumerate(row):
            if ch == "1":
                px(x0 + c + dx, y0 + r, col)


TY = STT + 3
WORD = "Physics!"
gap = lambda ch: 2 if ch in "Pi!" else 1
word_w = sum(len(GLYPH[c][0]) + gap(c) for c in WORD) - gap(WORD[-1]) + 3
total = 6 + 3 + 11 + 4 + word_w
x = VX - total // 2                                                    # the whole line centred on the sticker
glyph(GLYPH["I"], x, TY, (20, 20, 24))
x += 6 + 3
glyph(HEART, x, TY, (214, 28, 44))
px(x + 2, TY + 1, (250, 150, 160)); px(x + 1, TY + 2, (250, 150, 160))
x += 11 + 4
for ch in WORD:
    g = GLYPH[ch]
    glyph(g, x, TY, (24, 64, 170), slant=0.3)
    x += len(g[0]) + gap(ch)
# the corner peeling off
rect(ST1 - 4, STB - 3, ST1, STB, (178, 176, 160)); px(ST1 - 4, STB - 3, (250, 250, 248)); px(ST1 - 3, STB - 2, (236, 236, 230))

# ------------------------------------------------------------------ the posters from the photo, pictures only: two on the back wall
# either side of the sticker, the Eagle Nebula on the right side wall
def frame_poster(x0, y0, x1, y1):
    rect(x0 + 1, y0 + 1, x1 + 1, y1 + 1, (160, 154, 136))              # shadow
    rect(x0, y0, x1, y1, (18, 16, 26))
    for cx, cy in ((x0, y0), (x1 - 1, y0), (x0, y1 - 1), (x1 - 1, y1 - 1)):
        px(cx, cy, (200, 200, 204))                                     # pins


# the James Webb telescope: gold hexagon mirror segments over a dark red-grey nebula, the silver sunshield below
JW = (64, 47, 84, 63)
frame_poster(*JW)
prnd = random.Random(11)
for x in range(JW[0] + 1, JW[2] - 1):
    for y in range(JW[1] + 1, JW[3] - 1):
        r_ = prnd.random()
        px(x, y, (70, 34, 40) if r_ < 0.3 else ((40, 30, 44) if r_ < 0.8 else (110, 70, 70)))
for cx, cy in ((70, 52), (73, 50), (76, 52), (70, 55), (73, 54), (76, 55), (73, 57)):   # the gold hexes
    rect(cx - 1, cy - 1, cx + 2, cy + 1, (212, 170, 70)); px(cx, cy - 1, (250, 220, 130))
for i in range(6):                                                    # the sunshield layers
    line(66 + i, 61 - i // 2, 82, 58 + i // 3, (150 + i * 12, 150 + i * 12, 160 + i * 10))
rect(76, 48, 83, 49, (230, 230, 236)); rect(78, 50, 83, 51, (180, 180, 190))   # the title bar, a white smear of type
# the Nobel owl: "the two faces of light", a dark poster with an owl's two big orange eyes in the middle
OW = (172, 47, 193, 64)
frame_poster(*OW)
for x in range(OW[0] + 1, OW[2] - 1):
    for y in range(OW[1] + 1, OW[3] - 1):
        px(x, y, (36, 34, 44) if (x + y) % 5 else (52, 48, 58))
for ex in (179, 185):
    rect(ex, 54, ex + 3, 57, (232, 140, 30)); px(ex + 1, 55, (20, 14, 10)); px(ex + 1, 54, (255, 220, 120))
line(178, 52, 181, 53, (80, 70, 60)); line(188, 52, 185, 53, (80, 70, 60))    # brows
for y in (49, 50):
    rect(174, y, 191, y + 1, (180, 168, 140) if y == 49 else (120, 110, 96))  # its serif title
for x in range(174, 192, 2):
    px(x, 60, (150, 150, 150)); px(x, 62, (120, 120, 120))            # columns of tiny print
rect(174, 59, 177, 63, (200, 180, 160)); rect(187, 59, 190, 63, (200, 180, 160))   # the laureates' photos
# the Eagle Nebula, on the right side wall: green-teal sky, the brown pillars, stars
NX0, NX1 = 199, 222
side_quad(NX0, NX1, 48, 76, (18, 22, 30))
for x in range(NX0 + 1, NX1 - 1):
    y0n, y1n = int(wy(x, 48)) + 1, int(wy(x, 76)) - 1
    for y in range(y0n, y1n):
        t = (y - y0n) / max(1, y1n - y0n)
        r_ = prnd.random()
        col = (40 + 30 * t, 90 - 20 * t, 90 - 10 * t) if r_ < 0.7 else (70, 110, 100)
        px(x, y, tuple(int(c) for c in col))
    for pc, w_ in ((NX0 + 6, 3), (NX0 + 12, 2), (NX0 + 17, 2)):         # the pillars, rising from the bottom
        if pc <= x < pc + w_:
            top = y0n + (y1n - y0n) * (0.35 if pc == NX0 + 6 else 0.55)
            rect(x, top, x + 1, y1n, (120, 76, 50)); px(x, top, (220, 180, 120))
    if prnd.random() < 0.5:
        px(x, prnd.randint(y0n, y1n - 1), (240, 240, 250))
    px(x, y0n - 1, (196, 190, 176)); px(x, y1n, (196, 190, 176))
for x in range(NX0 + 1, NX0 + 9):                                       # "EARTH" in big white letters, a smear
    rect(x, int(wy(x, 70)), x + 1, int(wy(x, 73)), (220, 220, 214) if x % 2 else (140, 150, 150))

# ------------------------------------------------------------------ the door: the way back to the hallway, in the left wall, ajar
DA, DB_, DTOP = 30, 47, 50
for x in range(DA - 2, DB_ + 2):                                       # the navy steel frame
    rect(x, int(wy(x, DTOP - 3)), x + 1, int(wy(x, BY1)), NAVY)
for x in range(DA, DB_):                                               # the doorway: the hallway's light beyond
    rect(x, int(wy(x, DTOP)), x + 1, int(wy(x, BY1)), (150, 170, 186))
    rect(x, int(wy(x, BY1 - 10)), x + 1, int(wy(x, BY1)), (196, 198, 196))
for x in range(DB_ - 6, DB_):                                          # the door leaf, swung in against the wall
    rect(x, int(wy(x, DTOP)), x + 1, int(wy(x, BY1)), WOOD if x % 3 else WOOD_D)
rect(DB_ - 6, int(wy(DB_ - 6, DTOP)), DB_ - 5, int(wy(DB_ - 6, BY1)), WOOD_D)

# ------------------------------------------------------------------ the shelves behind the counter: grey steel classroom shelving, two units
def shelf_unit(x0, x1, top, bot):
    rect(x0, top, x0 + 1, bot, (110, 116, 122)); rect(x1 - 1, top, x1, bot, (110, 116, 122))
    levels = [top + 1, top + 9, top + 17, top + 25]
    for yy in levels:
        rect(x0, yy, x1, yy + 2, STEEL); rect(x0, yy + 2, x1, yy + 3, (100, 104, 110))
    rect(x0 + 1, top, x1 - 1, bot, (110, 132, 152)) if False else None
    return levels


L1 = shelf_unit(62, 90, 94, 120)
L2 = shelf_unit(168, 196, 94, 120)
srnd = random.Random(19)
# left unit: jars, potion bottles, a stack of power cells
for x in range(79, 88, 4):                                             # top shelf: lab bottles of red potion
    rect(x, L1[0] - 6, x + 3, L1[0], (186, 60, 66)); rect(x + 1, L1[0] - 8, x + 2, L1[0] - 6, (200, 200, 196))
    px(x, L1[0] - 5, (236, 160, 160))
for x in range(66, 88, 5):                                             # middle shelf: big medium potions
    rect(x, L1[1] - 7, x + 4, L1[1], (176, 50, 120)); rect(x + 1, L1[1] - 9, x + 3, L1[1] - 7, (200, 200, 196))
    px(x, L1[1] - 6, (230, 150, 200))
for x in range(66, 88, 6):                                             # bottom: robotics power cells
    rect(x, L1[2] - 5, x + 5, L1[2], (60, 64, 70)); rect(x + 1, L1[2] - 5, x + 4, L1[2] - 4, (220, 180, 40))
    px(x + 4, L1[2] - 3, (90, 200, 90))
# right unit: jars, books, a tin, a box
for x in range(170, 192, 4):
    rect(x, L2[0] - 5, x + 3, L2[0], (170, 190, 186)); px(x + 1, L2[0] - 3, srnd.choice([(200, 160, 80), (120, 160, 90), (190, 110, 70)]))
    rect(x, L2[0] - 6, x + 3, L2[0] - 5, (90, 90, 96))
for x in range(170, 192, 2):                                           # old textbooks
    rect(x, L2[1] - srnd.randint(6, 8), x + 2, L2[1], srnd.choice([(150, 50, 50), (50, 80, 140), (60, 120, 70), (190, 160, 70)]))
rect(170, L2[2] - 6, 178, L2[2], (110, 116, 120))                  # a bucket of arrows
for ax in range(171, 178, 2):
    line(ax, L2[2] - 6, ax + 1, L2[2] - 13, (180, 150, 100)); px(ax + 1, L2[2] - 14, (210, 210, 210))
rect(182, L2[2] - 4, 192, L2[2], (100, 120, 140))   # a box

# price tags hanging off every shelf (Martin: it has to read as a shop): a white tag with a silver coin on it
for (x0_, x1_, levels) in ((62, 90, L1), (168, 196, L2)):
    for yy in levels[1:]:
        for tx in range(x0_ + 3, x1_ - 3, 7):
            rect(tx, yy + 3, tx + 4, yy + 6, (240, 238, 226)); px(tx + 1, yy + 4, (196, 200, 206)); px(tx + 2, yy + 4, (160, 166, 172))
            px(tx + 2, yy + 2, (90, 90, 90))
# a plasma globe on the left unit's top (it still glows: it's on a battery now)
for y in range(L1[0] - 14, L1[0] - 3):
    for x in range(66, 78):
        d2 = (x - 71.5) ** 2 + (y - (L1[0] - 9)) ** 2
        if d2 <= 30:
            px(x, y, (60, 30, 90) if d2 > 20 else (90, 50, 130))
for i in range(5):                                                      # the filaments crawl round the glass
    a_ = (i / 5 + PHASE / NPH * 0.4 + 0.07 * ((i * 3 + PHASE) % 4)) * 2 * np.pi
    line(71, L1[0] - 9, 71 + round(5 * np.cos(a_)), L1[0] - 9 + round(4.6 * np.sin(a_)),
         (230, 140, 255) if (i + PHASE) % 3 else (250, 190, 255))
px(71, L1[0] - 9, (255, 240, 255)); px(72, L1[0] - 9, (255, 220, 255))
rect(68, L1[0] - 3, 76, L1[0], (30, 30, 34))
# the student desks, shoved into a heap against the left wall
def desk(x, y, flip=False):
    """A one-piece school desk, side on: tan top, chrome legs, blue plastic seat and back."""
    rect(x, y, x + 14, y + 2, (196, 170, 120)); rect(x, y + 2, x + 14, y + 3, (140, 116, 80))
    rect(x + 1, y + 3, x + 2, y + 16, (176, 180, 184)); rect(x + 12, y + 3, x + 13, y + 16, (150, 154, 158))
    sx = x + 14 if not flip else x - 8
    rect(sx, y + 7, sx + 8, y + 9, (54, 86, 156)); rect(sx, y + 9, sx + 8, y + 10, (34, 54, 110))
    bx = sx + 7 if not flip else sx
    rect(bx, y - 2, bx + 1, y + 7, (54, 86, 156))
    rect(sx + 4, y + 10, sx + 5, y + 16, (150, 154, 158))
    rect(x, y + 16, sx + 8 if not flip else x + 14, y + 17, (90, 88, 84))


# the heap, in the front-right corner (the door's on the left): two on the floor, one tipped on its side on top
desk(198, 110)
desk(212, 112, True)
rect(200, 98, 216, 100, (196, 170, 120)); rect(200, 100, 216, 101, (140, 116, 80))     # the tipped one: top on edge
rect(201, 101, 202, 109, (176, 180, 184)); rect(214, 101, 215, 109, (150, 154, 158))
rect(203, 92, 211, 94, (54, 86, 156)); rect(210, 88, 211, 94, (54, 86, 156))
line(216, 99, 223, 106, (150, 154, 158))                               # a bent leg sticking out

# ------------------------------------------------------------------ the counter: a black-topped lab bench across the middle
# a crate of bananas on the floor in front of the left shelves (moved off the counter so Godwin stands in the middle)
rect(72, 116, 88, 126, (170, 130, 80)); line(72, 121, 88, 121, (130, 96, 56)); rect(72, 125, 88, 126, (110, 80, 46))
for (bx, by) in ((74, 114), (79, 113), (83, 114), (76, 112), (81, 111), (85, 112)):
    line(bx, by, bx + 4, by + 1, (255, 236, 90)); px(bx, by - 1, (90, 70, 30)); px(bx + 1, by + 1, (230, 196, 50))
rect(84, 119, 88, 123, (240, 238, 226)); px(85, 120, (196, 200, 206))  # its price tag
_pre_counter = img.copy()                                              # (for the layer in front of Godwin, below)
KX0, KX1, KT, KF, KB = 92, 166, 100, 104, 126
for y in range(KT, KF):
    t = (y - KT) / (KF - KT)
    rect(KX0 + 3 - 3 * t, y, KX1 - 3 + 3 * t, y + 1, (40, 42, 46))
rect(KX0, KF, KX1, KF + 1, (70, 72, 76))
rect(KX0, KF + 1, KX1, KB, (126, 96, 62))                              # the oak cabinet front
for cx in range(KX0 + 2, KX1 - 2, 12):                                 # cabinet doors
    rect(cx, KF + 3, cx + 10, KB - 3, (140, 108, 70))
    rect(cx + 10, KF + 3, cx + 11, KB - 3, (96, 72, 46))
    rect(cx + 8, KF + 9, cx + 9, KF + 12, (200, 196, 180))
rect(KX0, KB - 1, KX1, KB, (70, 54, 36))
rect(KX0 + 30, KF + 1, KX0 + 32, KF + 6, (180, 180, 184))              # the gas tap on its front, useless now
# the lab sink set into the bench top and its tall chrome gooseneck tap (the photo)
rect(134, 101, 146, 103, (18, 18, 20))
rect(139, 84, 141, 101, (190, 194, 198)); rect(139, 84, 147, 86, (190, 194, 198)); rect(146, 86, 148, 89, (190, 194, 198))
px(139, 84, (236, 240, 244)); px(140, 92, (236, 240, 244)); rect(137, 96, 143, 97, (200, 40, 40))
# on the counter: the lantern, a cash tin, a crate of bananas, a bucket of arrows, a bell
LX, LY = 111, 74                                                        # on top of the cash register
rect(LX - 3, LY, LX + 3, LY + 1, (40, 60, 40))                          # lantern cap
rect(LX - 3, LY + 1, LX + 3, LY + 10, (252, 232, 170)); rect(LX - 2, LY + 2, LX + 2, LY + 9, (255, 248, 210))
rect(LX - 3, LY + 10, LX + 3, LY + 12, (40, 60, 40))
line(LX - 2, LY - 2, LX + 2, LY - 2, (60, 70, 60)); px(LX - 2, LY - 1, (60, 70, 60)); px(LX + 2, LY - 1, (60, 70, 60))
# the cash register: an old beige one, its drawer open with coins in it
rect(106, 90, 118, 100, (196, 188, 166)); rect(106, 90, 118, 91, (220, 214, 194))
rect(107, 86, 117, 90, (160, 152, 130)); rect(108, 87, 116, 89, (40, 70, 50)); px(110, 88, (120, 230, 140))   # the little display
for kx in range(108, 117, 2):
    px(kx, 93, (90, 86, 76)); px(kx, 95, (90, 86, 76))
rect(105, 100, 119, 103, (150, 144, 126)); rect(107, 101, 117, 102, (60, 56, 50))
for kx in (108, 111, 114, 116):
    px(kx, 101, (210, 214, 220))                                        # silver coins in the drawer
# Newton's cradle at the left end of the counter, swinging: one end ball out, back, the other end out
CR = 93
rect(CR, 97, CR + 8, 99, (30, 30, 32)); line(CR, 89, CR, 97, (170, 170, 176)); line(CR + 8, 89, CR + 8, 97, (170, 170, 176))
line(CR, 89, CR + 8, 89, (170, 170, 176))
_sw = [2, 1, 0, -1, -2, -1, 0, 1][PHASE]                                # >0: the left ball is out, <0: the right one
for i, bx in enumerate((CR + 2, CR + 4, CR + 6)):
    if (i == 0 and _sw > 0) or (i == 2 and _sw < 0):
        dx = -_sw if i == 0 else -_sw
        line(bx, 89, bx + dx, 94 - abs(_sw) // 2, (120, 120, 124)); px(bx + dx, 95 - abs(_sw) // 2, (220, 224, 230))
    else:
        line(bx, 89, bx, 94, (120, 120, 124)); px(bx, 95, (220, 224, 230))
# the e/m apparatus (Martin: the giant glass ball that glowed green when the electrons hit): a big glass bulb
# between two copper Helmholtz coils, on a black base with dials, its beam bent into a glowing green circle
EX, EY = 156, 84
for y in range(EY - 14, EY + 15):                                       # the coils: a copper ring seen nearly face on
    for x in range(EX - 15, EX + 16):
        d2 = ((x - EX) / 1.0) ** 2 + ((y - EY) / 1.0) ** 2
        if 12.0 ** 2 <= d2 <= 14.2 ** 2:
            px(x, y, (196, 120, 60) if (x + y) % 3 else (150, 86, 40))
for y in range(EY - 10, EY + 11):                                       # the glass bulb
    for x in range(EX - 10, EX + 11):
        d2 = (x - EX) ** 2 + (y - EY) ** 2
        if d2 <= 90:
            px(x, y, (52, 66, 70) if d2 < 70 else (120, 150, 156))
_pulse = [0.0, 0.35, 0.7, 1.0, 0.7, 0.35, 0.0, -0.2][PHASE]               # the beam brightens and fades
_beam = tuple(int(min(255, c * (0.82 + 0.25 * _pulse))) for c in (150, 255, 190))
for i in range(64):                                                     # the beam: a glowing green-cyan circle
    a_ = i / 64 * 2 * np.pi
    px(EX + 1 + round(5 * np.cos(a_)), EY + round(5 * np.sin(a_)), _beam)
    if _pulse >= 0.7:                                                   # at its brightest a halo inside and out
        for r_ in (4, 6):
            q_ = (EX + 1 + round(r_ * np.cos(a_)), EY + round(r_ * np.sin(a_)))
            px(*q_, (70, 140, 110) if _pulse < 1 else (90, 180, 130))
line(EX - 4, EY + 7, EX - 4, EY + 4, (150, 255, 190))                   # out of the electron gun at the bottom
rect(EX - 1, EY + 6, EX + 2, EY + 10, (90, 90, 96))                     # the gun's neck
px(EX - 6, EY - 6, (230, 250, 250)); px(EX - 5, EY - 7, (230, 250, 250))   # glint on the glass
rect(EX - 13, EY + 13, EX + 14, EY + 17, (26, 26, 30))                  # the base, with dials
for dx in (-9, -3, 3, 9):
    rect(EX + dx, EY + 14, EX + dx + 2, EY + 16, (200, 200, 190))
rect(EX - 1, EY + 10, EX + 2, EY + 13, (60, 60, 64))
rect(EX + 5, EY + 13, EX + 11, EY + 16, (240, 238, 226)); px(EX + 7, EY + 14, (196, 200, 206))   # NOT FOR SALE? a tag anyway
# a little service bell at the left end
rect(131, 101, 136, 103, (210, 190, 100)); px(133, 100, (230, 210, 120))
_counter_mask = (img != _pre_counter).any(-1)                          # the counter and everything on it
# the hanging sign over the counter: a piece of cardboard on two strings with OPEN in marker
SX0, SX1, SY0, SY1 = 108, 148, 33, 43
line(112, 21, 112, SY0, (110, 100, 90)); line(144, 21, 144, SY0, (110, 100, 90))
rect(SX0, SY0, SX1, SY1, (176, 140, 92)); rect(SX0, SY1 - 1, SX1, SY1, (140, 108, 70))
OPEN = {"O": ["01110", "11011", "11011", "11011", "11011", "01110"], "P": ["11110", "11011", "11011", "11110", "11000", "11000"],
        "E": ["11111", "11000", "11110", "11000", "11000", "11111"], "N": ["10001", "11001", "11101", "10111", "10011", "10001"]}
ox = 112
for ch in "OPEN":
    for r_, row in enumerate(OPEN[ch]):
        for c_, v in enumerate(row):
            if v == "1":
                px(ox + c_, SY0 + 2 + r_, (30, 30, 34))
    ox += 6
rect(ox + 1, SY0 + 2, ox + 6, SY0 + 8, (200, 204, 210)); px(ox + 2, SY0 + 3, (240, 240, 244)); px(ox + 4, SY0 + 6, (150, 154, 160))   # a coin drawn after it

# the Van de Graaff generator on the floor by the door: a tall clear column on a black base, the silver dome on top
VG = 54
rect(VG - 5, 118, VG + 6, 124, (30, 30, 34)); rect(VG - 5, 118, VG + 6, 119, (60, 60, 66))
rect(VG - 1, 92, VG + 2, 118, (180, 200, 210)); rect(VG, 92, VG + 1, 118, (220, 230, 236))
for y in range(80, 94):
    for x in range(VG - 8, VG + 9):
        d2 = (x - VG) ** 2 + ((y - 87) * 1.1) ** 2
        if d2 <= 52:
            k = 1 - 0.5 * ((x - VG + 3) ** 2 + (y - 84) ** 2) / 120
            px(x, y, tuple(int(c * max(0.45, k)) for c in (220, 224, 230)))
px(VG - 3, 84, (255, 255, 255)); px(VG - 2, 83, (255, 255, 255))
_sp = [((4, 80), (7, 76), (6, 73)), None, ((-4, 81), (-7, 78), (-9, 74)), ((-4, 81), (-6, 77)), None,
       ((5, 82), (9, 79), (10, 75)), None, ((4, 80), (7, 76))][PHASE]           # a little spark, now and then
if _sp:
    for (a0, b0), (a1, b1) in zip(_sp, _sp[1:]):
        line(VG + a0, b0, VG + a1, b1, (180, 220, 255))
rect(VG - 6, 124, VG + 7, 125, (90, 88, 84))
rect(VG + 6, 114, VG + 10, 117, (240, 238, 226)); px(VG + 8, 115, (196, 200, 206))   # price tag on a string

# ------------------------------------------------------------------ a stool behind the counter for him
rect(122, 108, 134, 110, (70, 70, 76))

# ------------------------------------------------------------------ the light: the lantern in the middle, dark at the edges
yy, xx = np.mgrid[0:H, 0:W]
d = np.hypot((xx - LX) / 95.0, (yy - (LY + 6)) / 70.0)
lk = 0.42 + 0.72 * np.clip(1 - d, 0, 1) ** 1.3
warm = np.clip(1 - d, 0, 1)[..., None] * np.array([1.08, 1.0, 0.82]) + (1 - np.clip(1 - d, 0, 1))[..., None]
img[:] = np.clip(img * lk[..., None] * warm, 0, 255).astype(np.int16)
rect(LX - 2, LY + 2, LX + 2, LY + 9, (255, 250, 220))
dg = np.hypot((xx - EX) / 26.0, (yy - EY) / 22.0)
gl = np.clip(1 - dg, 0, 1) ** 1.5
img[:] = np.clip(img * (1 + gl[..., None] * np.array([-0.1, 0.25, 0.08])), 0, 255).astype(np.int16)
dp = np.hypot((xx - 71.5) / 12.0, (yy - 86) / 10.0)                    # the plasma globe's purple
gp = np.clip(1 - dp, 0, 1) * [0.8, 1.0, 1.15, 0.95, 0.85, 1.1, 1.0, 0.9][PHASE]
img[:] = np.clip(img * (1 + gp[..., None] * np.array([0.12, -0.05, 0.2])), 0, 255).astype(np.int16)
_beam2 = tuple(int(min(255, c * (0.84 + 0.22 * _pulse))) for c in (170, 255, 200))
for i in range(64):
    a_ = i / 64 * 2 * np.pi
    px(EX + 1 + round(5 * np.cos(a_)), EY + round(5 * np.sin(a_)), _beam2)

# ------------------------------------------------------------------ decay
def stain(x, y0, w, ln):
    for yy_ in range(y0, y0 + ln):
        f = (yy_ - y0) / ln
        ww = max(1, int(w * (1 - 0.5 * f)))
        for xx_ in range(x - ww, x + ww + 1):
            if 0 <= xx_ < W and 0 <= yy_ < H:
                e = abs(xx_ - x) / (ww + 0.5)
                k = 1 - 0.18 * (1 - f) * (1 - e * e)
                img[yy_, xx_] = (img[yy_, xx_] * np.array([k, k * 0.96, k * 0.84])).astype(np.int16)


stain(78, BY0, 4, 30)
stain(180, 0, 6, 14)
for _ in range(160):
    x, y = rnd.randrange(W), rnd.randrange(BY1 + 2, H)
    img[y, x] = np.clip(img[y, x] * rnd.uniform(0.78, 0.92), 0, 255)
for (x, y, w_, h_, col) in ((70, 132, 6, 2, (200, 196, 182)), (176, 136, 5, 2, (210, 206, 190)),
                            (150, 130, 2, 1, (240, 220, 80)), (60, 140, 3, 1, (120, 100, 60))):
    rect(x, y, x + w_, y + h_, col)
    rect(x, y + h_, x + w_, y + h_ + 1, (100, 96, 88))

out = np.clip(img, 0, 255).astype(np.uint8)
if PHASE:
    np.savez(os.environ["GODWIN_DUMP"], out=out, mask=_counter_mask)
    sys.exit(0)
q = np.array(Image.fromarray(out, "RGB").quantize(colors=112, method=Image.Quantize.MEDIANCUT,
                                                  dither=Image.Dither.NONE).convert("RGB"))
for x0_, y0_, x1_, y1_ in ((92, 70, 172, 104), (62, 72, 92, 104), (ST0, STT, ST1 + 1, STB + 1), (CB1 - 5, CBT, CB1 + 1, CBT + 8),
                           (62, 46, 86, 64), (170, 46, 195, 65), (SX0, SY0, SX1 + 4, SY1), (44, 72, 66, 126), (166, 72, 198, 120), (70, 108, 90, 127)):    # the goods keep their own colours
    q[y0_:y1_, x0_:x1_] = out[y0_:y1_, x0_:x1_]
q[:, :RX0] = 0
q[:, RX1:] = 0
dest = ROOT / "assets" / "gssm" / "bg_godwin_class.png"
Image.fromarray(q, "RGB").save(dest)
src = ROOT / "assets" / "gssm" / "source"
src.mkdir(exist_ok=True)
Image.fromarray(out, "RGB").save(src / "godwin_shop_src.png")
# the counter and what's on it, alone: drawn over Dr. Godwin (he stands behind it) but behind the party
# Its frames side by side, NPH of them: everything the phases change (the cradle, the beam, the globe, the
# spark) is in it too, so the experiments move while the rest of the room stays the still background.
phases = [(out, _counter_mask)]
for k in range(1, NPH):
    dump = f"/tmp/godwin_phase{k}.npz"
    subprocess.run([sys.executable, __file__], env={**os.environ, "GODWIN_PHASE": str(k), "GODWIN_DUMP": dump}, check=True)
    z = np.load(dump)
    phases.append((z["out"], z["mask"]))
moving = np.zeros((H, W), bool)
for o, m in phases:
    moving |= (o != out).any(-1)
strip = np.zeros((H, W * NPH, 4), np.uint8)
for k, (o, m) in enumerate(phases):
    fr = q.copy()
    fr[moving] = o[moving]
    a = (m | moving | _counter_mask)
    a[:, :RX0] = False
    a[:, RX1:] = False
    strip[:, k * W:(k + 1) * W, :3] = fr
    strip[:, k * W:(k + 1) * W, 3] = np.where(a, 255, 0)
Image.fromarray(strip, "RGBA").save(ROOT / "assets" / "gssm" / "godwin_counter_over.png")
print("moving pixels:", int(moving.sum()))
print("wrote", dest, "and godwin_counter_over.png")
