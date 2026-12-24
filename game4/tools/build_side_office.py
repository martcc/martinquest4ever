"""Draws assets/gssm/bg_side_office.png: the small office on the boys' side of the main office lobby,
256 x 150 pixel art (shown 4x, 1024 wide). You walk in through the doorway in its right-hand wall.

Martin: it follows the lobby outside (pale blue walls, the royal-blue band, white ceiling panels, glossy white
tile, the same grime and decay), it's small, and it holds only a desk and a chair. Someone shot themself here:
their brain is splattered up the left wall, over the chair they were sitting in.

Drawn as a small box seen from its open front (one-point perspective), so the side walls close it in. The
party can't walk into the left end (area "min_x" in data/gssm_level.json).
No text anywhere.
Run from game4/:  python tools/build_side_office.py
"""
from pathlib import Path
import random
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
W, H = 256, 150
VX, VY = 128, 70                       # vanishing point
BX0, BX1, BY0, BY1 = 40, 216, 44, 112   # (Martin: a lower ceiling)  # the back wall
rnd = random.Random(61)
nrng = np.random.default_rng(61)
img = np.zeros((H, W, 3), np.int16)

BLUE = (150, 178, 202)
ROYAL = (30, 52, 160)
TILE = np.array([214, 214, 210])
STEEL = (150, 152, 156)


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


# ------------------------------------------------------------------ ceiling: white panels running back
for y in range(0, BY0):
    rect(0, y, W, y + 1, (220, 220, 214))
for i in range(-14, 26):                                               # the panel seams, running to the back
    bx = BX0 + i * 12
    line(VX + (bx - VX) * (VY - 0) / (VY - BY0), 0, bx, BY0, (196, 196, 190))
for yb in (BY0 - 1, 20, 10):                                           # and across
    rect(0, yb, W, yb + 1, (196, 196, 190))
for x0_, y0_ in ((92, 24), (148, 24)):                                 # panel lights, dead
    rect(x0_, y0_, x0_ + 16, y0_ + 4, (186, 190, 194))
    rect(x0_, y0_ + 4, x0_ + 16, y0_ + 5, (160, 164, 168))
rect(BX0, BY0 - 2, BX1, BY0, (176, 176, 170))

# ------------------------------------------------------------------ floor: the lobby's glossy white tile
for y in range(BY1, H):
    rect(0, y, W, y + 1, TILE * (0.92 + 0.08 * (y - BY1) / (H - BY1)))
for _ in range(700):
    px(rnd.randrange(W), rnd.randrange(BY1, H), rnd.choice([(200, 200, 196), (222, 222, 218), (190, 190, 186)]))
for i in range(-20, 32):                                               # grout, running to the back
    bx = BX0 + i * 11
    line(bx, BY1, VX + (bx - VX) * (H - VY) / (BY1 - VY), H, (198, 198, 194))
for yb in (BY1 + 5, BY1 + 13, BY1 + 26, BY1 + 46):                    # and across, wider as they come near
    rect(0, yb, W, yb + 1, (198, 198, 194))

# ------------------------------------------------------------------ walls: pale blue, the royal band along the top
for x in range(W):
    if side(x):
        top, bot = wy(x, BY0), wy(x, BY1)
        k = 0.86 if x < BX0 else 0.93                                  # the side walls catch less light
    else:
        top, bot, k = BY0, BY1, 1.0
    for y in range(max(0, int(top)), min(H, int(bot))):
        img[y, x] = [int(c * k) for c in BLUE]
    for y in range(max(0, int(top)), min(H, int(wy(x, BY0 + 14)) if side(x) else BY0 + 14)):
        img[y, x] = [int(c * k) for c in ROYAL]
    by = wy(x, BY0 + 14) if side(x) else BY0 + 14
    px(x, by, tuple(int(c * k) for c in (60, 80, 170)))
    sk0 = wy(x, BY1 - 3) if side(x) else BY1 - 3
    for y in range(max(0, int(sk0)), min(H, int(bot))):
        img[y, x] = [int(c * k) for c in (60, 64, 80)]
for x, c in ((BX0, (120, 140, 160)), (BX1 - 1, (170, 190, 210))):     # the back corners
    rect(x, BY0, x + 1, BY1, c)
for _ in range(600):
    x, y = rnd.randrange(W), rnd.randrange(0, H)
    if img[y, x, 2] > 100 and img[y, x, 0] < 170:
        shade(x, y, x + 1, y + rnd.randrange(2, 6), rnd.uniform(0.95, 1.03))

# ------------------------------------------------------------------ the desk: a steel office desk, bare but for some papers (no computer, Martin)
DX0, DX1, DT, DF, DB = 110, 176, 94, 100, 120                          # front face x, top back/front y, foot y
for y in range(DT, DF):                                                # its top, seen from a little above
    t = (y - DT) / (DF - DT)
    rect(DX0 + 4 - 4 * t, y, DX1 - 4 + 4 * t, y + 1, (176, 178, 180))
rect(DX0, DF, DX1, DF + 2, (110, 112, 116))                            # the lip
rect(DX0, DF + 2, DX1, DB, STEEL)                                      # the front panel
rect(DX0, DF + 2, DX0 + 22, DB, (138, 140, 144))                       # the drawer pedestal
for yy in (DF + 7, DF + 13):
    rect(DX0 + 1, yy, DX0 + 21, yy + 1, (100, 102, 106))
    rect(DX0 + 9, yy - 3, DX0 + 13, yy - 2, (90, 92, 96))              # drawer pulls
rect(DX0 + 9, DB - 4, DX0 + 13, DB - 3, (90, 92, 96))
rect(DX0 + 22, DF + 2, DX0 + 23, DB, (104, 106, 110))
rect(DX0, DB - 1, DX1, DB, (84, 86, 90))
rect(DX0 - 1, DB, DX1 + 1, DB + 2, (150, 150, 146))                    # its shadow on the tile
for x in range(DX0 - 1, DX1 + 1):
    px(x, DB + 2, (176, 176, 172))
rect(158, 96, 170, 99, (226, 222, 210))                                # papers, spattered
for x, y in ((160, 97), (165, 96), (168, 98)):
    px(x, y, (120, 16, 18))

# ------------------------------------------------------------------ the chair: rolled back from the desk toward the left wall
CX = 54
CY = 18                                                                # chair heights below are +CY
rect(CX - 2, 98 + CY, CX + 14, 101 + CY, (40, 44, 58))                           # the seat
rect(CX - 1, 97 + CY, CX + 13, 98 + CY, (56, 60, 76))
rect(CX + 9, 74 + CY, CX + 15, 98 + CY, (36, 40, 54))                            # its back, turned a little
rect(CX + 10, 75 + CY, CX + 14, 96 + CY, (48, 52, 68))
rect(CX + 5, 101 + CY, CX + 7, 108 + CY, (30, 30, 34))                           # the post
line(CX - 4, 110 + CY, CX + 6, 107 + CY, (30, 30, 34))                           # the star base
line(CX + 6, 107 + CY, CX + 16, 110 + CY, (30, 30, 34))
line(CX + 6, 107 + CY, CX + 6, 111 + CY, (30, 30, 34))
for wx_ in (CX - 4, CX + 6, CX + 16):
    rect(wx_ - 1, 110 + CY, wx_ + 1, 112 + CY, (22, 22, 24))
rect(CX - 3, 99 + CY, CX + 2, 100 + CY, (110, 12, 16))                           # blood run off the seat's edge

# ------------------------------------------------------------------ the brain, up the left wall
_pre_blood = img.copy()
BLOOD = [(120, 12, 16), (98, 8, 12), (140, 20, 22), (78, 6, 10)]
MATTER = [(186, 146, 142), (160, 118, 116), (204, 170, 160), (138, 96, 98)]
SX, SY = 20, int(wy(20, 76))                                                       # where it hit, about a seated head's height
on_wall = lambda x, y: x < BX0 and wy(x, BY0) <= y < wy(x, BY1 - 3)
for _ in range(240):                                                   # the spray: dense in the middle, flung out and up
    a = nrng.normal(-0.5, 1.4)
    r = abs(nrng.normal(0, 9)) + nrng.exponential(4)
    x, y = SX + r * np.cos(a) * 0.8, SY + r * np.sin(a)
    col = rnd.choice(BLOOD)
    n = 1 if r < 8 else rnd.randint(1, 3)                              # far drops streak outward
    for k in range(n):
        xx, yy = x + k * np.cos(a) * 0.8, y + k * np.sin(a)
        if on_wall(xx, yy):
            px(xx, yy, col)
for _ in range(130):                                                   # the wet core
    x, y = SX + nrng.normal(0, 2.6), SY + nrng.normal(0, 2.2)
    if on_wall(x, y):
        px(x, y, rnd.choice(BLOOD[:2] + [(60, 4, 8)]))
for _ in range(30):                                                    # pieces of brain stuck to it
    a = nrng.normal(-0.4, 1.1)
    r = abs(nrng.normal(0, 6)) + 1
    x, y = int(SX + r * np.cos(a)), int(SY + r * np.sin(a))
    w, h = rnd.randint(2, 4), rnd.randint(1, 3)
    if on_wall(x, y) and on_wall(x + w, y + h):
        col = rnd.choice(MATTER)
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                if rnd.random() < 0.85:
                    px(xx, yy, col)
        px(x + rnd.randrange(w), y, (214, 186, 176))                  # wet highlight
        px(x + rnd.randrange(w), y + h, (92, 8, 12))                  # blood under it
for _ in range(5):                                                     # bits of bone
    x, y = SX + nrng.normal(0, 5), SY + nrng.normal(0, 4)
    if on_wall(x, y):
        px(x, y, (226, 216, 200))
px(SX - 1, SY, (24, 10, 10))                                           # the bullet hole
for _ in range(11):                                                    # running down the wall
    x = int(SX + nrng.normal(0, 4.5))
    y = int(SY + abs(nrng.normal(0, 3)))
    ln = rnd.randint(6, 34)
    col = rnd.choice(BLOOD[:2])
    for k in range(ln):
        if on_wall(x, y + k):
            px(x, y + k, col)
    if on_wall(x, y + ln):
        px(x, y + ln, (70, 4, 8))
        px(x, y + ln + 1, (70, 4, 8))
# the pool under the chair, and a smear where something was dragged out the door
for y in range(122, 133):
    for x in range(26, 76):
        d = ((x - 50) / 23) ** 2 + ((y - 127) / 5.5) ** 2
        if d < 1 - nrng.uniform(0, 0.25):
            px(x, y, (86, 6, 10) if d > 0.55 else (70, 4, 8))
for i in range(60):
    x = 72 + i * 2
    y = 128 + int(3 * np.sin(i / 7))
    if rnd.random() < 0.7:
        rect(x, y, x + 2, y + 1 + (i % 5 == 0), (96, 14, 16) if i % 3 else (110, 26, 26))
# the gun, where it fell
rect(24, 134, 31, 136, (34, 34, 38)); rect(24, 136, 26, 138, (34, 34, 38)); px(30, 134, (70, 70, 74))

_blood = np.any(img != _pre_blood, axis=2)                             # kept out of the palette squeeze
# ------------------------------------------------------------------ the way out: a short wall standing in at the party's depth on the right,
# its doorway onto the lobby the party's own size, its sill on their floor line (Martin)
NW0, NWT, NWB = 220, int(VY + (BY0 - VY) * 1.43), 132                  # the wall's left edge, its top (the ceiling there), its foot
DO0, DO1, DOT = 228, 246, 80                                           # the doorway
rect(NW0, NWT, W, NWB, (148, 174, 198))
rect(NW0, NWT, W, NWT + 20, ROYAL)
rect(NW0, NWT + 20, W, NWT + 21, (60, 80, 170))
rect(NW0, NWB - 4, W, NWB, (60, 64, 80))
rect(NW0, NWT, NW0 + 2, NWB, (108, 128, 148))                          # its edge, the wall's thickness
rect(NW0 + 2, NWT, NW0 + 3, NWB, (128, 150, 172))
rect(NW0, NWT - 1, W, NWT, (176, 176, 170))
rect(DO0 - 2, DOT - 2, DO1 + 2, NWB, (112, 116, 122))                  # the steel frame
rect(DO0, DOT, DO1, NWB, (176, 196, 214))                              # the lobby, lit, beyond
rect(DO0, DOT + 4, DO1, DOT + 10, (40, 62, 166))                       # its royal band, across the way
rect(DO0, NWB - 10, DO1, NWB, (214, 214, 210))                         # its floor
rect(DO0, DOT, DO1, DOT + 1, (90, 94, 100))
rect(DO0 - 3, NWB, DO1 + 3, NWB + 2, (150, 150, 146))                  # the sill's shadow on the tile
for _ in range(80):
    x, y = rnd.randrange(NW0, W), rnd.randrange(NWT, NWB)
    if not (DO0 - 2 <= x < DO1 + 2 and y >= DOT - 2):
        shade(x, y, x + 1, y + rnd.randrange(2, 6), rnd.uniform(0.93, 1.02))

# ------------------------------------------------------------------ decay, as in the lobby
drnd = random.Random(404)
gk = np.ones((H, W), np.float32)                                       # grime
for _ in range(26):
    cx_, cy_ = drnd.randrange(W), drnd.randrange(0, BY1 + 10)
    r = drnd.randint(5, 14)
    y0_, y1_, x0_, x1_ = max(0, cy_ - r), min(H, cy_ + r), max(0, cx_ - 2 * r), min(W, cx_ + 2 * r)
    yy, xx = np.mgrid[y0_:y1_, x0_:x1_]
    d = ((xx - cx_) / (2.0 * r)) ** 2 + ((yy - cy_) / float(r)) ** 2
    gk[y0_:y1_, x0_:x1_] *= 1 - 0.08 * np.clip(1 - d, 0, 1)
img[:] = (img * (0.93 * gk)[..., None]).astype(np.int16)
for y in range(BY1 - 6, BY1):                                          # dirt along the back wall's foot
    img[y, BX0:BX1] = (img[y, BX0:BX1] * (0.97 - 0.012 * (y - BY1 + 6))).astype(np.int16)


def stain(x, y0, w, ln):
    for yy in range(y0, y0 + ln):
        f = (yy - y0) / ln
        ww = max(1, int(w * (1 - 0.5 * f)))
        for xx in range(x - ww, x + ww + 1):
            if 0 <= xx < W and 0 <= yy < H:
                e = abs(xx - x) / (ww + 0.5)
                k = 1 - 0.16 * (1 - f) * (1 - e * e)
                img[yy, xx] = (img[yy, xx] * np.array([k, k * 0.96, k * 0.86])).astype(np.int16)


stain(180, BY0, 4, 40)                                                 # a leak down the back wall
stain(238, NWT, 4, 30)
for x in range(160, 182):                                              # a hole in the ceiling, cables hanging out
    top_ = drnd.randint(2, 4); bot_ = 14 - drnd.randint(0, 3)
    rect(x, top_, x + 1, bot_, (40, 38, 36))
    if drnd.random() < 0.5:
        px(x, bot_, (150, 148, 140))
rect(163, 4, 179, 6, (80, 82, 84))
for c, (x0c, ln) in enumerate(((164, 14), (176, 22))):
    for i in range(ln):
        px(x0c + int(2 * np.sin(i / 4.0 + c)), 12 + i, (34, 34, 38))
for _ in range(70):                                                    # bits of ceiling and plaster on the floor
    x = int(drnd.gauss(172, 18)); y = int(drnd.gauss(BY1 + 10, 4))
    if BY1 + 1 <= y < H - 10 and x < NW0 - 2 and not (DX0 - 2 <= x < DX1 + 2 and y < DB + 3):
        w, h = drnd.randint(1, 3), 1
        rect(x, y, x + w, y + h, drnd.choice([(204, 202, 194), (184, 182, 174), (150, 146, 140), (110, 108, 104)]))
        rect(x, y + h, x + w, y + h + 1, (96, 94, 90))
for _ in range(120):
    x, y = rnd.randrange(W), rnd.randrange(BY1 + 2, H)
    if img[y, x, 0] > 150:
        px(x, y, rnd.choice([(170, 168, 162), (140, 138, 132)]))

out = np.clip(img * 0.92 * np.array([1.0, 0.98, 0.95]), 0, 255).astype(np.uint8)
_nob = out.copy()                                                      # the palette is picked without the blood,
_nob[_blood] = np.clip(_pre_blood[_blood] * 0.92, 0, 255).astype(np.uint8)   # so dark greys never turn red
q = np.array(Image.fromarray(_nob, "RGB").quantize(colors=96, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB"))
q[_blood] = out[_blood]
im = Image.fromarray(q, "RGB")
dest = ROOT / "assets" / "gssm" / "bg_side_office.png"
im.save(dest)
print("wrote", dest)
