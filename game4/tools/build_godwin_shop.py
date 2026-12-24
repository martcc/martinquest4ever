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
Run from game4/:  python tools/build_godwin_shop.py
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
rnd = random.Random(41)
img = np.zeros((H, W, 3), np.int16)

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
ST0, ST1, STT, STB = 74, 182, 46, 62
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
glyph(GLYPH["I"], ST0 + 5, TY, (20, 20, 24))
glyph(HEART, ST0 + 11, TY, (214, 28, 44))
px(ST0 + 13, TY + 1, (250, 150, 160)); px(ST0 + 12, TY + 2, (250, 150, 160))
x = ST0 + 26
for ch in "Physics!":
    g = GLYPH[ch]
    glyph(g, x, TY, (24, 64, 170), slant=0.3)
    glyph(g, x + 1, TY, (24, 64, 170), slant=0.3) if ch in "P!" else None
    x += len(g[0]) + (2 if ch in "Pi!" else 1)
# the corner peeling off
rect(ST1 - 4, STB - 3, ST1, STB, (178, 176, 160)); px(ST1 - 4, STB - 3, (250, 250, 248)); px(ST1 - 3, STB - 2, (236, 236, 230))

# ------------------------------------------------------------------ space posters on the side walls (the photo's NASA / telescope posters), pictures only
def side_poster(xa, xb, ya, yb, seed):
    prnd = random.Random(seed)
    side_quad(xa, xb, ya, yb, (24, 20, 34))
    for x in range(xa, xb):
        for y in range(int(wy(x, ya)) + 1, int(wy(x, yb)) - 1):
            r_ = prnd.random()
            if r_ < 0.06:
                px(x, y, (230, 226, 240))
            elif r_ < 0.2:
                px(x, y, prnd.choice([(120, 60, 90), (60, 90, 120), (150, 110, 60)]))
        px(x, int(wy(x, ya)), (190, 186, 176)); px(x, int(wy(x, yb)) - 1, (190, 186, 176))


side_poster(198, 214, 50, 74, 3)        # right wall: the nebula
side_poster(216, 226, 52, 74, 4)        # and the telescope one, past it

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
for x in range(66, 88, 4):                                             # top shelf: lab bottles of red potion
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
rect(170, L2[2] - 6, 180, L2[2], (170, 160, 140)); rect(182, L2[2] - 4, 192, L2[2], (100, 120, 140))   # boxes

# ------------------------------------------------------------------ the student desks, shoved into a heap against the left wall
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
LX, LY = 124, 88
rect(LX - 3, LY, LX + 3, LY + 1, (40, 60, 40))                          # lantern cap
rect(LX - 3, LY + 1, LX + 3, LY + 10, (252, 232, 170)); rect(LX - 2, LY + 2, LX + 2, LY + 9, (255, 248, 210))
rect(LX - 3, LY + 10, LX + 3, LY + 12, (40, 60, 40))
line(LX - 2, LY - 2, LX + 2, LY - 2, (60, 70, 60)); px(LX - 2, LY - 1, (60, 70, 60)); px(LX + 2, LY - 1, (60, 70, 60))
rect(110, 95, 120, 100, (110, 120, 130)); rect(110, 95, 120, 96, (150, 160, 170)); px(115, 97, (230, 210, 120))   # cash tin
for (bx, by) in ((97, 94), (101, 93), (99, 92), (104, 95), (96, 96)):   # bananas spilling over a crate
    line(bx, by, bx + 4, by + 1, (240, 210, 60)); px(bx, by - 1, (90, 70, 30))
rect(94, 96, 108, 100, (170, 130, 80)); line(94, 98, 108, 98, (130, 96, 56))
rect(150, 92, 156, 100, (110, 116, 120)); rect(150, 92, 156, 93, (150, 156, 160))   # the bucket of arrows
for ax in range(151, 156, 2):
    line(ax, 92, ax - 1 + (ax % 3), 82, (180, 150, 100)); px(ax - 1 + (ax % 3), 81, (200, 200, 200))
rect(158, 97, 164, 100, (210, 190, 100)); rect(160, 96, 162, 97, (230, 210, 120))   # a little service bell

# ------------------------------------------------------------------ a stool behind the counter for him
rect(122, 108, 134, 110, (70, 70, 76))

# ------------------------------------------------------------------ the light: the lantern in the middle, dark at the edges
yy, xx = np.mgrid[0:H, 0:W]
d = np.hypot((xx - LX) / 95.0, (yy - (LY + 6)) / 70.0)
lk = 0.42 + 0.72 * np.clip(1 - d, 0, 1) ** 1.3
warm = np.clip(1 - d, 0, 1)[..., None] * np.array([1.08, 1.0, 0.82]) + (1 - np.clip(1 - d, 0, 1))[..., None]
img[:] = np.clip(img * lk[..., None] * warm, 0, 255).astype(np.int16)
rect(LX - 2, LY + 2, LX + 2, LY + 9, (255, 250, 220))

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
q = np.array(Image.fromarray(out, "RGB").quantize(colors=112, method=Image.Quantize.MEDIANCUT,
                                                  dither=Image.Dither.NONE).convert("RGB"))
for x0_, y0_, x1_, y1_ in ((94, 80, 162, 101), (64, 60, 90, 104), (ST0, STT, ST1 + 1, STB + 1), (CB1 - 5, CBT, CB1 + 1, CBT + 8)):    # the goods keep their own colours
    q[y0_:y1_, x0_:x1_] = out[y0_:y1_, x0_:x1_]
q[:, :RX0] = 0
q[:, RX1:] = 0
dest = ROOT / "assets" / "gssm" / "bg_godwin_class.png"
Image.fromarray(q, "RGB").save(dest)
src = ROOT / "assets" / "gssm" / "source"
src.mkdir(exist_ok=True)
Image.fromarray(out, "RGB").save(src / "godwin_shop_src.png")
print("wrote", dest)
