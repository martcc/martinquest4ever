"""Draws assets/gssm/bg_bunn_room.png: Mrs. Bunn's inn, the third door in the teacher hallway.
256 x 150 pixel art (shown 4x, 1024 wide), the same one-point-perspective box as Dr. Godwin's shop.

Martin (2026-12-24): "a classroom converted into a little inn and Mrs. Bunn is the inn keeper ... like a
grandma with cookies." Freestyled: she's papered the walls in a soft yellow floral, put up a wood chair rail,
laid a big braided rug over the tile and strung fairy lights across the drop ceiling. Her teacher's desk is the
front desk, with a lace runner, a plate of cookies, the cookie jar, a guest book, a brass bell and an oil lamp,
and a board of room keys on the wall behind it. The whiteboard is her sign: BUNN'S INN in marker, with a bed and a
cookie. The two "rooms" are cots with patchwork quilts on the right, each behind a bedsheet curtain on a rope.
A bunny in a wire cage in the corner. A rocking chair with a knitting basket by the door, a window with gingham curtains on the right wall, a kettle.
Warm and lived in: the cosiest room in the school, but still the school (cracks, a stain, dust).
The way out is the door in the left wall, the same wooden door with the navy frame as in Godwin's.
Also writes assets/gssm/bunn_desk_over.png: the desk alone, drawn over Mrs. Bunn (she stands behind it).
Run from game4/:  python tools/build_bunn_inn.py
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
rnd = random.Random(52)
img = np.zeros((H, W, 3), np.int16)
WALL = (236, 214, 150)                 # her soft yellow wallpaper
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


# ------------------------------------------------------------------ her wallpaper: little pink flowers and leaves on the yellow,
# a wood wainscot below a chair rail (on the back wall and carried along both side walls)
RAIL = 90
for x in range(RX0, RX1):
    top = wy(x, BY0) if side(x) else BY0
    rail = wy(x, RAIL) if side(x) else RAIL
    k = (0.84 if x < BX0 else 0.8) if side(x) else 1.0
    for y in range(max(0, int(top)), min(H, int(rail))):
        if (x % 6 == 0 and y % 7 == 3) or (x % 6 == 3 and y % 7 == 0):
            img[y, x] = [int(c * k) for c in (214, 140, 130)]
        elif (x % 6 == 1 and y % 7 == 3) or (x % 6 == 4 and y % 7 == 0):
            img[y, x] = [int(c * k) for c in (150, 170, 110)]
    bot = wy(x, BY1 - 3) if side(x) else BY1 - 3
    for y in range(int(rail), min(H, int(bot))):
        c = (150, 100, 60) if x % 5 else (118, 76, 44)
        img[y, x] = [int(v * k) for v in c]
    for y in range(int(rail) - 1, int(rail) + 1):
        if 0 <= y < H:
            img[y, x] = [int(v * k) for v in (100, 64, 36)]

# ------------------------------------------------------------------ the chalkboard: her sign
CX0, CX1, CY0, CY1 = 94, 150, 50, 80
CM = (CX0 + CX1) // 2
rect(CX0 - 1, CY0 - 1, CX1 + 1, CY1 + 1, (176, 178, 180))                  # a whiteboard (Martin): aluminium frame
rect(CX0, CY0, CX1, CY1, (240, 240, 236))
for _ in range(60):                                                   # ghosts of old lessons not quite wiped off
    x, y = rnd.randrange(CX0, CX1), rnd.randrange(CY0, CY1)
    px(x, y, (220, 222, 224))
F3 = {"B": ["110", "101", "110", "101", "110"], "U": ["101", "101", "101", "101", "111"], "N": ["1001", "1101", "1011", "1001", "1001"],
      "S": ["011", "100", "010", "001", "110"], "I": ["111", "010", "010", "010", "111"], "'": ["010", "010", "000", "000", "000"],
      "R": ["110", "101", "110", "101", "101"], "O": ["010", "101", "101", "101", "010"], "M": ["10001", "11011", "10101", "10001", "10001"],
      "C": ["011", "100", "100", "100", "011"], "K": ["101", "101", "110", "101", "101"], "E": ["111", "100", "110", "100", "111"],
      "F": ["111", "100", "110", "100", "100"], "5": ["111", "100", "110", "001", "110"], " ": ["000"] * 5, "!": ["010", "010", "010", "000", "010"]}
CHALK = (40, 60, 170)                  # marker: blue, black and red


def chalk_text(s, x, y, col=CHALK):
    for ch in s:
        g = F3[ch]
        for r_, row in enumerate(g):
            for c_, v in enumerate(row):
                if v == "1":
                    px(x + c_, y + r_, col)
        x += (2 if ch in "' " else len(g[0]) + 1)
    return x


def text_w(s):
    return sum(2 if ch in "' " else len(F3[ch][0]) + 1 for ch in s) - 1


title = "BUNN'S INN"
chalk_text(title, CM - text_w(title) // 2, CY0 + 3)
line(CM - text_w(title) // 2, CY0 + 9, CM + text_w(title) // 2, CY0 + 9, (200, 50, 60))
# a marker bed (a little four-poster with a pillow and zzz) and "ROOM 5", a chalk cookie and "COOKIES!"
bx_, by_ = 99, 66
line(bx_, by_ + 6, bx_ + 12, by_ + 6, CHALK); line(bx_, by_ + 2, bx_, by_ + 8, CHALK); line(bx_ + 12, by_ + 4, bx_ + 12, by_ + 8, CHALK)
rect(bx_ + 1, by_ + 3, bx_ + 4, by_ + 5, CHALK); line(bx_ + 4, by_ + 4, bx_ + 11, by_ + 4, (110, 130, 200))
px(bx_ + 6, by_ - 1, CHALK); px(bx_ + 8, by_ - 2, CHALK); px(bx_ + 10, by_ - 3, CHALK)
chalk_text("ROOM 5", 116, 67, (36, 36, 40))
for y in range(72, 79):                                               # the cookie, with chips
    for x in range(96, 103):
        if (x - 99) ** 2 + (y - 75) ** 2 <= 10:
            px(x, y, (150, 100, 50) if (x - 99) ** 2 + (y - 75) ** 2 > 4 else (200, 150, 90))
for (x, y) in ((98, 74), (100, 76), (99, 73)):
    px(x, y, (60, 36, 20))
chalk_text("COOKIES", 121, 74, (200, 50, 60))                      # (right of where her head comes up)
rect(CX0 + 2, CY1 + 1, CX1 - 2, CY1 + 3, (168, 170, 172))              # the marker tray: markers and an eraser
for mx_, mc in ((CX0 + 8, (40, 60, 170)), (CX0 + 13, (200, 50, 60)), (CX0 + 18, (36, 36, 40))):
    rect(mx_, CY1, mx_ + 4, CY1 + 1, (236, 236, 236)); px(mx_, CY1, mc)
rect(CX1 - 14, CY1, CX1 - 8, CY1 + 2, (44, 44, 46))

# ------------------------------------------------------------------ the key board behind the desk: room keys on hooks, a couple out
KB0, KB1 = 70, 90
rect(KB0, 56, KB1, 74, (150, 100, 58)); rect(KB0, 56, KB1, 57, (176, 124, 76)); rect(KB0, 73, KB1, 74, (110, 72, 40))
for r_, ky in enumerate((60, 67)):
    for i, kx in enumerate(range(KB0 + 3, KB1 - 2, 5)):
        px(kx, ky, (200, 200, 190))                                    # the hook
        if (r_, i) in ((0, 1), (1, 3)):
            continue                                                  # guests have those
        px(kx, ky + 1, (214, 176, 80)); px(kx, ky + 2, (214, 176, 80)); px(kx - 1, ky + 3, (190, 150, 60)); px(kx + 1, ky + 3, (190, 150, 60))
        px(kx, ky + 4, (240, 228, 200))                                # the paper number tag

# ------------------------------------------------------------------ right of the sign: a cross-stitch heart sampler and a clock
rect(166, 54, 184, 70, (140, 92, 54)); rect(167, 55, 183, 69, (240, 232, 214))
for y in range(58, 66):
    for x in range(169, 182):
        hx, hy = (x - 175) / 4.5, (y - 61) / 4.0
        if (hx * hx + hy * hy - 1) ** 3 - hx * hx * hy ** 3 * 2.2 < 0 and (x + y) % 2 == 0:
            px(x, y, (200, 50, 60))
for x in range(169, 182, 2):
    px(x, 67, (90, 130, 90))                                          # a stitched border
for y in range(48, 57):
    for x in range(186, 195):
        d2 = (x - 190) ** 2 + (y - 52) ** 2
        if d2 <= 17:
            px(x, y, (90, 60, 34) if d2 > 9 else (246, 240, 226))
line(190, 52, 190, 49, (30, 30, 30)); line(190, 52, 192, 53, (30, 30, 30))

# ------------------------------------------------------------------ the window on the right wall, gingham curtains, night outside
WX0, WX1 = 204, 222
for x in range(WX0, WX1):
    y0w, y1w = int(wy(x, 54)), int(wy(x, 82))
    rect(x, y0w, x + 1, y1w, (26, 34, 60))
    if (x - WX0) % 6 == 3:
        rect(x, y0w, x + 1, y1w, (60, 50, 40))                        # boards nailed over it outside
    if rnd.random() < 0.3:
        px(x, rnd.randint(y0w + 1, y1w - 2), (200, 210, 240))
    px(x, y0w - 1, (230, 224, 210)); px(x, y1w, (230, 224, 210)); px(x, y1w + 1, (200, 194, 180))
for x in list(range(WX0 - 3, WX0 + 3)) + list(range(WX1 - 3, WX1 + 3)):
    for y in range(int(wy(x, 52)), int(wy(x, 86))):
        px(x, y, (210, 60, 60) if ((x // 2) + (y // 2)) % 2 else (246, 240, 232))
for x in range(WX0 - 4, WX1 + 4):
    px(x, int(wy(x, 52)) - 1, (120, 80, 44))                           # the rod

# ------------------------------------------------------------------ the fairy lights strung across the ceiling (redrawn bright after the light)
BULBS = []
for (xa, ya, xb, yb, sag) in ((30, 12, 128, 6, 9), (128, 6, 226, 12, 9), (40, 30, 216, 30, 8)):
    n = int(abs(xb - xa))
    for i in range(n + 1):
        t = i / n
        x = xa + (xb - xa) * t
        y = ya + (yb - ya) * t + sag * 4 * t * (1 - t)
        px(x, y, (70, 60, 50))
        if i % 5 == 2:
            BULBS.append((int(x), int(y) + 1, [(255, 214, 120), (255, 150, 100), (250, 240, 170), (170, 220, 255)][(i // 5) % 4]))

# ------------------------------------------------------------------ the rooms: cots with patchwork quilts behind bedsheet curtains
QUILT = [(200, 80, 80), (236, 200, 120), (110, 150, 200), (240, 236, 220), (130, 170, 110), (220, 150, 170)]


def cot(x0, x1, top, h, seed):
    qr = random.Random(seed)
    rect(x0 + 1, top + h, x0 + 2, top + h + 5, (90, 90, 96)); rect(x1 - 2, top + h, x1 - 1, top + h + 5, (90, 90, 96))
    rect(x0, top, x1, top + 2, (240, 240, 236))                        # the sheet
    rect(x0 + 1, top - 2, x0 + 7, top + 1, (250, 250, 246)); rect(x0 + 1, top + 1, x0 + 7, top + 2, (210, 210, 206))   # pillow
    for qx in range(x0 + 8, x1, 4):
        for qy in range(top + 1, top + h, 3):
            rect(qx, qy, min(x1, qx + 4), min(top + h, qy + 3), QUILT[qr.randrange(len(QUILT))])
    rect(x0 + 8, top + h - 1, x1, top + h, (150, 110, 90))


cot(160, 194, 101, 8, 3)                                              # room 1, against the back wall
cot(200, 228, 106, 8, 8)                                              # room 2, along the right wall
# a wire pet cage in the front-right corner (Martin: "one cage in the corner"): a bunny in it, of course
GX0, GX1, GY0, GY1 = 198, 226, 116, 139
rect(GX0, GY1 - 3, GX1, GY1, (60, 60, 66))                             # the plastic tray base
rect(GX0 + 1, GY0 + 8, GX1 - 1, GY1 - 3, (92, 80, 70))                  # shadowy inside
for (hx, hy) in ((GX0 + 4, GY1 - 5), (GX0 + 9, GY1 - 4), (GX1 - 6, GY1 - 5)):
    line(hx, hy, hx + 4, hy - 1, (210, 190, 110))                       # hay
rect(GX0 + 8, GY1 - 11, GX0 + 18, GY1 - 4, (236, 232, 224)); rect(GX0 + 16, GY1 - 14, GX0 + 21, GY1 - 8, (236, 232, 224))   # the bunny
rect(GX0 + 17, GY1 - 19, GX0 + 18, GY1 - 14, (236, 232, 224)); rect(GX0 + 19, GY1 - 18, GX0 + 20, GY1 - 14, (226, 220, 212))  # ears
px(GX0 + 19, GY1 - 12, (200, 60, 80)); px(GX0 + 8, GY1 - 8, (250, 250, 250))
rect(GX1 - 8, GY1 - 6, GX1 - 4, GY1 - 3, (90, 150, 200))                 # water bowl
for x in range(GX0, GX1 + 1, 3):
    line(x, GY0 + 6, x, GY1 - 3, (176, 180, 186))                       # the wire bars
for y in (GY0 + 6, GY0 + 14, GY1 - 4):
    line(GX0, y, GX1, y, (176, 180, 186))
line(GX0 + 2, GY0 + 3, GX1 + 2, GY0 + 3, (150, 154, 160)); line(GX0, GY0 + 6, GX0 + 2, GY0 + 3, (150, 154, 160)); line(GX1, GY0 + 6, GX1 + 2, GY0 + 3, (150, 154, 160))   # top
line(GX0 + 12, GY0 + 3, GX0 + 16, GY0 + 1, (150, 154, 160)); line(GX0 + 16, GY0 + 1, GX0 + 20, GY0 + 3, (150, 154, 160))   # handle
# the rope and the sheets hung on it: one pulled back at the front of room 1, one between the rooms
line(152, 34, 228, 40, (150, 130, 100))
for (c0, c1, ytop, ybot, col) in ((153, 159, 34, 112, (196, 214, 236)), (191, 199, 37, 124, (236, 210, 214))):
    for x in range(c0, c1):
        fold = 0.86 + 0.14 * ((x - c0) % 3 == 1)
        rect(x, ytop + 1, x + 1, ybot, tuple(int(v * fold) for v in col))
    for x in range(c0, c1, 2):
        px(x, ytop, (220, 220, 220))                                   # clothes pegs
rect(159, 34, 161, 40, (196, 214, 236))                               # a fold of it caught on the rope

# ------------------------------------------------------------------ the braided rag rug over the tile, in the middle of the room
for y in range(BY1 + 6, H):
    for x in range(RX0, RX1):
        e = ((x - 118) / 74.0) ** 2 + ((y - 128) / 13.0) ** 2
        if e <= 1:
            ring = min(6, int(e * 7))
            col = [(170, 70, 60), (196, 150, 90), (90, 110, 150), (200, 176, 120), (150, 70, 60), (110, 130, 100), (196, 150, 90)][ring]
            if (x + 2 * y) % 4 == 0:
                col = tuple(int(v * 0.85) for v in col)
            img[y, x] = col

# ------------------------------------------------------------------ the rocking chair by the door, her knitting basket
RC = 52
line(RC - 6, 124, RC + 8, 124, (110, 70, 40)); line(RC - 7, 123, RC - 6, 124, (110, 70, 40)); line(RC + 8, 124, RC + 9, 123, (110, 70, 40))   # runner
line(RC - 4, 124, RC - 4, 112, (140, 92, 54)); line(RC + 6, 124, RC + 6, 113, (140, 92, 54))
rect(RC - 5, 111, RC + 7, 113, (160, 108, 64))                        # seat
rect(RC - 4, 108, RC + 4, 111, (200, 90, 90))                          # a cushion
for sx in (RC - 4, RC - 1, RC + 2):
    line(sx, 111, sx - 2, 96, (140, 92, 54))                           # the spindle back, leaning
line(RC - 6, 96, RC + 1, 96, (160, 108, 64))
rect(RC - 3, 100, RC + 1, 106, (120, 170, 210))                        # a shawl over the back
rect(RC + 10, 119, RC + 17, 125, (176, 136, 80)); line(RC + 10, 121, RC + 17, 121, (140, 100, 56))   # basket
for (yx, yy, yc) in ((RC + 12, 118, (200, 60, 70)), (RC + 15, 118, (90, 130, 200))):
    rect(yx - 1, yy - 1, yx + 2, yy + 1, yc)
line(RC + 13, 116, RC + 16, 112, (210, 210, 210))                       # a knitting needle

# ------------------------------------------------------------------ the little table by the desk: a kettle on a hot plate, teacups
rect(68, 104, 82, 106, (150, 100, 60)); rect(69, 106, 70, 118, (120, 76, 44)); rect(80, 106, 81, 118, (120, 76, 44))
rect(70, 102, 76, 104, (40, 40, 44))                                   # hot plate
rect(71, 96, 76, 102, (190, 196, 204)); rect(72, 95, 75, 96, (160, 166, 174)); line(76, 98, 78, 97, (160, 166, 174))   # kettle
px(70, 98, (160, 166, 174)); px(73, 94, (40, 40, 44))
rect(78, 102, 81, 104, (246, 246, 240)); px(81, 103, (246, 246, 240))   # a cup

# ------------------------------------------------------------------ the front desk: her teacher's desk, a lace runner, everything on it
_pre_desk = img.copy()
KX0, KX1, KT, KF, KB = 86, 140, 100, 103, 124
rect(KX0 - 1, KT, KX1 + 1, KF, (120, 76, 40)); rect(KX0 - 1, KT, KX1 + 1, KT + 1, (160, 108, 62))
rect(KX0, KF, KX1, KB, (150, 98, 54))
for cx in (KX0 + 3, KX1 - 15):                                         # drawers, both sides, brass pulls
    for dy in (KF + 3, KF + 10):
        rect(cx, dy, cx + 12, dy + 6, (166, 112, 66)); rect(cx + 5, dy + 2, cx + 7, dy + 3, (214, 176, 80))
rect(KX0 + 18, KF + 3, KX1 - 18, KB - 1, (110, 70, 38))                 # the kneehole, dark
rect(KX0 - 1, KB - 1, KX1 + 1, KB, (90, 58, 30))
for x in range(KX0 + 4, KX1 - 4):                                      # the lace runner hanging over the front
    drop = 3 if (x - KX0) % 4 in (1, 2) else 2
    rect(x, KT, x + 1, KF + drop, (246, 242, 232) if x % 2 else (226, 220, 206))
# on top: the cookie jar, a plate of cookies, the guest book, the bell, the oil lamp
# (all of it clear of where she stands, x 105..121, so nothing hides her hands)
rect(87, 88, 94, 100, (200, 220, 226)); rect(88, 89, 93, 99, (220, 236, 240)); rect(87, 86, 94, 88, (200, 90, 90)); px(90, 85, (200, 90, 90))
for (cx, cy) in ((89, 97), (91, 95), (90, 92), (92, 98)):
    rect(cx, cy, cx + 2, cy + 1, (170, 120, 70))
rect(95, 98, 104, 100, (246, 246, 246)); rect(96, 100, 103, 101, (200, 200, 204))   # plate
for (cx, cy) in ((95, 96), (98, 96), (101, 96), (97, 94), (100, 94)):
    rect(cx, cy, cx + 3, cy + 2, (120, 76, 44)); px(cx + 1, cy, (236, 220, 200))   # chocolate cookies, a drizzle on each
rect(122, 98, 130, 100, (246, 240, 224)); rect(126, 98, 127, 100, (180, 170, 150))   # the guest book, open
for gx in (123, 125, 128, 129):
    px(gx, 98, (90, 90, 110))
line(129, 97, 131, 95, (40, 40, 60))                                   # its pen
rect(131, 98, 134, 100, (214, 176, 80)); px(132, 97, (240, 210, 120))   # the bell
LX, LY = 137, 86                                                       # the oil lamp: the room's light
rect(LX - 2, 97, LX + 3, 100, (176, 140, 60)); rect(LX - 1, 95, LX + 2, 97, (196, 160, 70))
for y in range(86, 95):
    w_ = 2 if y in (86, 87, 94) else 3
    rect(LX - w_ + 1, y, LX + w_, y + 1, (250, 236, 200))
rect(LX, 89, LX + 1, 92, (255, 190, 80)); px(LX, 88, (255, 240, 170))
_desk_mask = (img != _pre_desk).any(-1)

# ------------------------------------------------------------------ the light: the oil lamp and the fairy lights, warm; dim at the edges
yy, xx = np.mgrid[0:H, 0:W]
d = np.hypot((xx - LX) / 110.0, (yy - (LY + 10)) / 80.0)
glow = np.clip(1 - d, 0, 1)
lk = 0.55 + 0.6 * glow ** 1.2
warm = glow[..., None] * np.array([1.1, 1.0, 0.8]) + (1 - glow)[..., None] * np.array([0.98, 0.95, 1.0])
img[:] = np.clip(img * lk[..., None] * warm, 0, 255).astype(np.int16)
for (x, y, c) in BULBS:                                                # each bulb a little warm halo
    for dy in range(-2, 3):
        for dx in range(-2, 3):
            if 0 <= x + dx < W and 0 <= y + dy < H and dx * dx + dy * dy <= 5:
                img[y + dy, x + dx] = np.clip(img[y + dy, x + dx] * 1.18 + 6, 0, 255)
for (x, y, c) in BULBS:
    px(x, y, c)
rect(LX, 89, LX + 1, 92, (255, 200, 90)); px(LX, 88, (255, 246, 190))

# ------------------------------------------------------------------ still the school: a stain, cracks in the tile, dust
for _ in range(120):
    x, y = rnd.randrange(W), rnd.randrange(BY1 + 2, H)
    img[y, x] = np.clip(img[y, x] * rnd.uniform(0.82, 0.94), 0, 255)
for y in range(0, 8):
    for x in range(176 - 7 + y // 2, 176 + 7 - y // 2):
        if rnd.random() < 0.7:
            img[y, x] = (img[y, x] * np.array([0.93, 0.91, 0.84])).astype(np.int16)
line(60, 140, 70, 134, (150, 150, 146)); line(70, 134, 74, 136, (150, 150, 146))

out = np.clip(img, 0, 255).astype(np.uint8)
q = np.array(Image.fromarray(out, "RGB").quantize(colors=112, method=Image.Quantize.MEDIANCUT,
                                                  dither=Image.Dither.NONE).convert("RGB"))
for x0_, y0_, x1_, y1_ in ((84, 82, 142, 126), (CX0 - 2, CY0 - 2, CX1 + 3, CY1 + 3), (64, 92, 84, 120)):   # keep their own colours
    q[y0_:y1_, x0_:x1_] = out[y0_:y1_, x0_:x1_]
for (x, y, c) in BULBS:
    q[y, x] = c
q[:, :RX0] = 0
q[:, RX1:] = 0
dest = ROOT / "assets" / "gssm" / "bg_bunn_room.png"
Image.fromarray(q, "RGB").save(dest)
src = ROOT / "assets" / "gssm" / "source"
src.mkdir(exist_ok=True)
Image.fromarray(out, "RGB").save(src / "bunn_inn_src.png")
over = np.zeros((H, W, 4), np.uint8)
over[..., :3] = q
over[..., 3] = np.where(_desk_mask, 255, 0)
Image.fromarray(over, "RGBA").save(ROOT / "assets" / "gssm" / "bunn_desk_over.png")
print("wrote", dest, "and bunn_desk_over.png")
