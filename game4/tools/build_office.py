"""Draws Dr. Parshall's office (a first pass until Martin's photos come in): 512 x 150 pixel art,
shown 4x (2048 wide), in the same wrecked style as the gym. Two rooms split by a wall with a
door in it. Left room: the hole the tunnel comes in through, a workstation, the whiteboard, a
desk with drawers, diary pages all over the floor (some slid under the door). Right room: a
counter with someone's stash (a quiver, a little pile of silver, a small potion) and the rest
of the pages.
Also writes the decals the level lays over it (bg pixels; level x = bg x * 4):
  office_dark.png      the right room in darkness with a lock on the door (until it's opened)
  office_door_open.png the door standing open
  office_stash.png     the stash on the counter (gone once it's picked up)
Run from game4/:  python tools/build_office.py
"""
from pathlib import Path
import random
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
W, H = 512, 150
CEIL, FLOOR_Y = 18, 112
WALL_X0, WALL_X1 = 244, 280          # the dividing wall, seen side on: far end, near end
rnd = random.Random(41)
nrng = np.random.default_rng(41)
img = np.zeros((H, W, 3), np.int16)


def rect(x0, y0, x1, y1, col, a=None):
    a = img if a is None else a
    x0, x1 = max(0, int(x0)), min(a.shape[1], int(x1))
    y0, y1 = max(0, int(y0)), min(a.shape[0], int(y1))
    if x0 < x1 and y0 < y1:
        a[y0:y1, x0:x1] = col


def px(x, y, col, a=None):
    a = img if a is None else a
    if 0 <= x < a.shape[1] and 0 <= y < a.shape[0]:
        a[int(y), int(x)] = col


def line(x0, y0, x1, y1, col, a=None):
    n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
    for i in range(n):
        t = i / max(1, n - 1)
        px(round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t), col, a)


def shade(x0, y0, x1, y1, k):
    x0, x1 = max(0, int(x0)), min(W, int(x1))
    y0, y1 = max(0, int(y0)), min(H, int(y1))
    if x0 < x1 and y0 < y1:
        img[y0:y1, x0:x1] = np.clip(img[y0:y1, x0:x1] * k, 0, 255)


FONT = {"A": "010101111101101", "C": "011100100100011", "E": "111100110100111", "F": "111100110100100",
        "T": "111010010010010", "M": "101111111101101", "N": "110101101101101", "U": "101101101101111",
        "R": "110101110101101", "I": "111010010010111", "S": "011100010001110", "O": "010101101101010",
        "P": "110101110100100", "L": "100100100100111", "H": "101101111101101", "B": "110101110101110", "D": "110101101101110",
        "'": "010010000000000", ".": "000000000000010", " ": "000000000000000", "$": "011110010011110",
        "1": "010110010010111", "2": "110001010100111", "3": "110001010001110", "4": "101101111001001",
        "5": "111100110001110"}


def text(x, y, s, col, gap=1):
    for ch in s:
        for i, b in enumerate(FONT[ch]):
            if b == "1":
                px(x + i % 3, y + i // 3, col)
        x += 3 + gap


SRC = ROOT / "assets" / "gssm" / "source"


def cutout(path, height, crop=None, colors=32, sat=1.5, holes=0):
    """A Diffus render on white -> a small RGBA sprite `height` px tall with no background left.
    Flood-fills the white from the borders, eats one more pixel of edge, shrinks premultiplied and
    snaps alpha hard so nothing half-white survives."""
    from PIL import ImageFilter, ImageEnhance
    src = Image.open(path).convert("RGB")
    if crop:
        src = src.crop(crop)
    src = ImageEnhance.Contrast(ImageEnhance.Color(src).enhance(sat)).enhance(1.15)
    a = np.asarray(src).astype(np.int16)
    h, w = a.shape[:2]
    bgish = (a.min(2) > 205) & ((a.max(2) - a.min(2)) < 20)
    seen = np.zeros((h, w), bool)
    stack = [(y, x) for x in range(w) for y in (0, h - 1)] + [(y, x) for y in range(h) for x in (0, w - 1)]
    while stack:
        y, x = stack.pop()
        if 0 <= y < h and 0 <= x < w and not seen[y, x] and bgish[y, x]:
            seen[y, x] = True
            stack += [(y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)]
    if holes:                                  # white showing through gaps (a strap loop), cleaner than any ink
        clean = (a.min(2) > 238) & ((a.max(2) - a.min(2)) < 10) & ~seen
        done = np.zeros((h, w), bool)
        for y0, x0 in zip(*np.nonzero(clean)):
            if done[y0, x0]:
                continue
            blob, stack = [], [(y0, x0)]
            while stack:
                y, x = stack.pop()
                if 0 <= y < h and 0 <= x < w and clean[y, x] and not done[y, x]:
                    done[y, x] = True
                    blob.append((y, x))
                    stack += [(y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)]
            if len(blob) > holes:
                ys, xs = zip(*blob)
                seen[list(ys), list(xs)] = True
    alpha = Image.fromarray(np.where(seen, 0, 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3))
    ys, xs = np.nonzero(np.asarray(alpha))
    box = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
    rgba = src.convert("RGBA")
    rgba.putalpha(alpha)
    rgba = rgba.crop(box)
    tw = max(1, round(rgba.width * height / rgba.height))
    pm = np.asarray(rgba).astype(np.float32)
    pm[..., :3] *= pm[..., 3:4] / 255
    small = np.stack([np.asarray(Image.fromarray(pm[..., c].astype(np.uint8)).resize((tw, height), Image.BOX)).astype(np.float32)
                      for c in range(4)], -1)
    al = small[..., 3]
    rgb = np.where(al[..., None] > 0, small[..., :3] * 255 / np.maximum(al, 1)[..., None], 0)
    keep = al >= 128
    pal = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)).quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    out = np.zeros((height, tw, 4), np.uint8)
    out[..., :3] = np.asarray(pal)
    out[..., 3] = np.where(keep, 255, 0)
    out[~keep, :3] = 0
    return out


def outline(spr, col=(34, 22, 16)):
    """Adds a 1 px dark edge so a tiny sprite reads against the bench."""
    a = spr[..., 3] > 0
    grown = a.copy()
    grown[1:] |= a[:-1]; grown[:-1] |= a[1:]; grown[:, 1:] |= a[:, :-1]; grown[:, :-1] |= a[:, 1:]
    out = np.pad(spr, ((1, 1), (1, 1), (0, 0)))
    edge = np.pad(grown & ~a, 1)
    edge[1:-1, 1:-1] = grown & ~a
    out[edge] = (*col, 255)
    return out


def paste(dst, spr, x, y):
    """Lays an RGBA sprite on an RGBA layer (bottom-left at x, y)."""
    h, w = spr.shape[:2]
    y0 = y - h
    m = spr[..., 3] > 0
    dst[y0:y, x:x + w][m] = spr[m]


# ------------------------------------------------------------------ room shell
rect(0, 0, W, CEIL, (58, 58, 62))                      # drop ceiling
for x in range(0, W, 24):
    rect(x, 0, x + 1, CEIL, (40, 40, 44))
for y in range(0, CEIL, 8):
    rect(0, y, W, y + 1, (40, 40, 44))
for tx in (48, 168, 336, 432):                          # tiles fallen out: dark gaps
    rect(tx + 1, 1, tx + 23, 8, (18, 18, 20))
for fx in (60, 180, 330, 450):                          # dead fluorescent fixtures
    rect(fx, CEIL - 3, fx + 34, CEIL, (180, 180, 172))
    rect(fx + 2, CEIL - 2, fx + 32, CEIL - 1, (120, 124, 120))
line(180, CEIL, 192, CEIL + 14, (180, 180, 172))        # one hanging by a wire
WALL = np.array([196, 188, 168])
rect(0, CEIL, W, FLOOR_Y, WALL)
rect(0, CEIL, W, CEIL + 2, (150, 144, 128))
for y in range(CEIL + 6, FLOOR_Y - 6, 7):               # cinder block, like the real school
    rect(0, y, W, y + 1, (178, 170, 150))
    off = 0 if (y // 7) % 2 else 8
    for x in range(off, W, 16):
        rect(x, y, x + 1, y + 7, (178, 170, 150))
rect(0, FLOOR_Y - 6, W, FLOOR_Y, (90, 70, 52))           # baseboard
rect(0, FLOOR_Y - 6, W, FLOOR_Y - 5, (120, 96, 70))
CARPET = np.array([92, 96, 106])
for y in range(FLOOR_Y, H):
    rect(0, y, W, y + 1, CARPET * (0.85 + 0.15 * (y - FLOOR_Y) / (H - FLOOR_Y)))
for _ in range(2600):
    x, y = rnd.randrange(W), rnd.randrange(FLOOR_Y, H)
    shade(x, y, x + 1, y + 1, rnd.uniform(0.85, 1.12))

# ------------------------------------------------------------------ left room
# the hole the tunnel comes in through, punched through the left wall
for y in range(40, FLOOR_Y + 1):
    t = (y - 40) / (FLOOR_Y - 40)
    half = 9 + 9 * min(1.0, t * 1.5) + rnd.uniform(-1.5, 1.5)
    rect(26 - half - 2, y, 26 + half + 2, y + 1, (120, 114, 100))
    rect(26 - half, y, 26 + half, y + 1, (20, 18, 20))
for _ in range(40):
    x, y = rnd.randint(2, 56), rnd.randint(FLOOR_Y + 1, FLOOR_Y + 12)
    rect(x, y, x + rnd.randint(1, 4), y + rnd.randint(1, 3), rnd.choice([(150, 148, 140), (110, 106, 100), (196, 188, 168)]))
# boarded-up windows: one behind the computer, one over the robotics bench
def boarded_window(WX0, WX1, WY0, WY1):
    rect(WX0 - 2, WY0 - 2, WX1 + 2, WY1 + 2, (150, 150, 152))          # metal frame
    rect(WX0, WY0, WX1, WY1, (34, 40, 52))                             # dark glass behind
    rect((WX0 + WX1) // 2, WY0, (WX0 + WX1) // 2 + 1, WY1, (120, 120, 124))
    rect(WX0, (WY0 + WY1) // 2, WX1, (WY0 + WY1) // 2 + 1, (120, 120, 124))
    line(WX0 + 6, WY0 + 2, WX0 + 18, WY0 + 16, (70, 80, 96))            # a crack in the glass
    line(WX0 + 18, WY0 + 16, WX0 + 14, WY0 + 26, (70, 80, 96))
    n = max(2, round((WY1 - WY0 - 4) / 11))
    for k in range(n):
        y, tilt = WY0 + 3 + k * 11, (0, 1, -1, 0)[k % 4]
        col = (132 + 8 * (k % 2), 98 + 6 * (k % 2), 62)
        for x in range(WX0 - 5, WX1 + 5):
            yy = y + round(tilt * (x - WX0) / 22)
            rect(x, yy, x + 1, yy + 6, col)
            px(x, yy + 6, (82, 60, 38))
            if rnd.random() < 0.08:
                px(x, yy + rnd.randint(1, 4), (104, 76, 48))
        for nx in (WX0 - 3, WX1 + 2):                                     # nails
            px(nx, y + round(tilt * (nx - WX0) / 22) + 2, (60, 60, 64))
    for x in range(WX0, WX1, 3):                                          # light leaking between boards
        for k in range(n - 1):
            if rnd.random() < 0.5:
                px(x, WY0 + 10 + k * 11, (226, 226, 210))


boarded_window(64, 120, 28, 74)
# workstation: a desk with an old computer, chair tipped over (x ~90)
rect(66, 86, 118, 89, (120, 90, 60))
rect(66, 89, 70, FLOOR_Y, (90, 66, 44))
rect(114, 89, 118, FLOOR_Y, (90, 66, 44))
rect(76, 66, 98, 84, (196, 192, 176))                   # monitor
rect(78, 68, 96, 80, (24, 30, 28))
for k in range(6):
    px(80 + k * 2, 70 + k % 3, (60, 90, 70))
rect(84, 84, 90, 86, (170, 166, 150))
rect(100, 72, 112, 86, (186, 182, 166))                 # tower
rect(102, 74, 110, 75, (120, 118, 110))
px(108, 83, (60, 200, 80))                              # a light still on
rect(76, 85, 96, 86, (60, 60, 64))                      # keyboard
line(122, FLOOR_Y - 2, 132, FLOOR_Y - 14, (40, 40, 44))  # tipped chair
rect(126, FLOOR_Y - 4, 140, FLOOR_Y - 1, (40, 40, 44))
# a clock, stopped
for a in range(0, 360, 20):
    px(128 + 5 * np.cos(np.radians(a)), 34 + 5 * np.sin(np.radians(a)), (40, 40, 44))
line(128, 34, 128, 30, (40, 40, 44))
line(128, 34, 131, 36, (40, 40, 44))
# posters
rect(40, 30, 58, 50, (200, 190, 140))
rect(42, 32, 56, 40, (90, 120, 160))
for k in range(4):
    rect(42, 42 + k * 2, 56 - k * 3, 43 + k * 2, (110, 100, 80))
# the whiteboard (x ~168): the real cat cafe menu. Pasted after the colour
# reduction so the marker colours survive; here only the frame and the tray.
BX0, BY0, BW, BH = 143, 26, 50, 68
rect(BX0 - 3, BY0 - 3, BX0 + BW + 3, BY0 + BH + 3, (24, 24, 26))      # black frame
rect(BX0 - 1, BY0 - 1, BX0 + BW + 1, BY0 + BH + 1, (170, 172, 174))  # silver trim
rect(BX0, BY0, BX0 + BW, BY0 + BH, (236, 236, 232))
for cx, cy in ((BX0 - 3, BY0 + 20), (BX0 + BW + 2, BY0 + 44), (BX0 + 30, BY0 - 3), (BX0 + 12, BY0 + BH + 2)):
    rect(cx, cy, cx + 1, cy + 3 if cx in (BX0 - 3, BX0 + BW + 2) else cy + 1, WALL)   # frame chipped
rect(BX0 + BW + 2, BY0 + BH - 10, BX0 + BW + 3, BY0 + BH + 3, WALL)            # a strip of frame gone
rect(BX0 + 2, BY0 + BH + 3, BX0 + BW - 2, BY0 + BH + 5, (140, 140, 144))   # marker tray
rect(BX0 + 8, BY0 + BH + 2, BX0 + 14, BY0 + BH + 3, (40, 60, 150))
rect(BX0 + 16, BY0 + BH + 2, BX0 + 21, BY0 + BH + 3, (190, 50, 50))
# a rolling tool chest, the engineering kind (x ~216)
TC0, TC1 = 198, 236
rect(TC0 + 2, 66, TC1 - 2, 78, (176, 40, 36))           # top box
rect(TC0 + 2, 66, TC1 - 2, 68, (200, 60, 52))
for k in range(2):
    rect(TC0 + 4, 70 + k * 4, TC1 - 4, 73 + k * 4, (150, 32, 30))
    rect(TC0 + 14, 71 + k * 4, TC1 - 14, 72 + k * 4, (200, 200, 206))
rect(TC0, 78, TC1, 80, (60, 60, 66))                    # seam
rect(TC0, 80, TC1, FLOOR_Y - 4, (168, 36, 34))          # cabinet
for k, (y, hgt) in enumerate(((82, 4), (87, 4), (92, 4), (97, 6))):
    rect(TC0 + 2, y, TC1 - 2, y + hgt, (150, 30, 28))
    rect(TC0 + 2, y, TC1 - 2, y + 1, (190, 54, 48))
    rect(TC0 + 10, y + hgt - 2, TC1 - 10, y + hgt - 1, (200, 200, 206))
rect(TC0 + 1, 103, TC1 - 1, 107, (120, 24, 22))         # the bottom drawer hangs open
rect(TC0 + 3, 103, TC1 - 3, 104, (40, 30, 30))
rect(TC0 + 6, 102, TC0 + 12, 103, (170, 170, 176))     # a wrench sticking out
for cx in (TC0 + 3, TC1 - 5):                            # casters
    rect(cx, FLOOR_Y - 4, cx + 3, FLOOR_Y, (30, 30, 32))
line(TC0 + 6, 64, TC0 + 16, 64, (170, 170, 176))         # a wrench on top
rect(TC0 + 4, 63, TC0 + 7, 66, (170, 170, 176))
rect(TC0 + 22, 61, TC0 + 30, 66, (60, 60, 66))           # a socket case
rect(TC0 + 23, 62, TC0 + 29, 63, (150, 150, 156))

# ------------------------------------------------------------------ the dividing wall, seen side on
# Its far end meets the back wall at WALL_X0; its near end comes out to WALL_X1 at the screen's
# full height, so the door in it is seen at an angle.
def wall_y(x):
    u = (x - WALL_X0) / (WALL_X1 - WALL_X0)
    return CEIL * (1 - u), FLOOR_Y + (H - FLOOR_Y) * u


DOOR_U0, DOOR_U1, DOOR_HT = 0.2, 0.74, 0.62
for x in range(WALL_X0, WALL_X1):
    top, bot = wall_y(x)
    rect(x, top, x + 1, bot, (170, 162, 144))
    rect(x, bot - 6 * (1 + (x - WALL_X0) / 36), x + 1, bot, (84, 64, 46))   # baseboard, in perspective
rect(WALL_X1, 0, WALL_X1 + 4, H, (132, 126, 110))       # the wall's end, its thickness
rect(WALL_X1 + 3, 0, WALL_X1 + 4, H, (100, 96, 84))


def door_rows(inset=0.0):
    """Column-by-column span (x, top, bottom) of the doorway on the side wall."""
    x0 = WALL_X0 + (WALL_X1 - WALL_X0) * DOOR_U0
    x1 = WALL_X0 + (WALL_X1 - WALL_X0) * DOOR_U1
    for x in range(round(x0 + inset), round(x1 - inset)):
        top, bot = wall_y(x)
        dt = bot - DOOR_HT * (bot - top)
        yield x, dt + inset * 1.4, bot - inset * 0.3


for x, t, b in door_rows(-1.5):
    rect(x, t, x + 1, b, (86, 66, 48))                    # frame
for x, t, b in door_rows():
    rect(x, t, x + 1, b, (138, 100, 62))                  # door
    hgt = b - t
    rect(x, t + hgt * 0.1, x + 1, t + hgt * 0.38, (152, 112, 70))   # panels
    rect(x, t + hgt * 0.48, x + 1, t + hgt * 0.92, (152, 112, 70))
xs = [x for x, _, _ in door_rows()]
for x, t, b in door_rows():
    if x == xs[-3]:                                       # the handle, near the hinge-free edge
        rect(x, t + (b - t) * 0.5, x + 2, t + (b - t) * 0.5 + 2, (210, 196, 140))
    if xs[3] <= x <= xs[9]:                               # a name plate
        rect(x, t + (b - t) * 0.16, x + 1, t + (b - t) * 0.16 + 3, (222, 222, 214))

# ------------------------------------------------------------------ right room: the robotics add-on
RX = WALL_X1 + 4
rect(296, 40, 362, 80, (176, 138, 96))                   # pegboard full of tools
for y in range(42, 80, 3):
    for x in range(298, 362, 3):
        px(x, y, (132, 100, 66))
for k, x in enumerate(range(300, 358, 7)):                # wrenches, smallest to biggest, two missing
    if k in (3, 6):
        rect(x, 44, x + 2, 52 + k, (150, 116, 80))       # outline where one used to hang
        continue
    rect(x, 44, x + 2, 52 + k, (176, 178, 184))
    rect(x - 1, 43, x + 3, 45, (176, 178, 184))
for k, x in enumerate(range(302, 356, 9)):                # screwdrivers
    col = ((200, 50, 40), (240, 200, 40), (40, 90, 200))[k % 3]
    rect(x, 62, x + 2, 68, col)
    rect(x + 0.5, 68, x + 1.5, 76, (190, 190, 196))
rect(344, 58, 358, 64, (60, 60, 64))                     # a coil of wire
for y in (59, 61, 63):
    rect(345, y, 357, y + 1, (200, 120, 50))
# a half built competition robot on a cart, wheels off
rect(298, 100, 360, 104, (90, 90, 96))                   # cart top
for cx in (302, 354):
    rect(cx, 104, cx + 2, FLOOR_Y - 2, (60, 60, 66))
    rect(cx - 1, FLOOR_Y - 3, cx + 3, FLOOR_Y, (30, 30, 32))
rect(306, 88, 352, 100, (180, 184, 190))                 # aluminium chassis
rect(308, 90, 350, 98, (60, 64, 72))
for x in range(310, 350, 8):
    rect(x, 88, x + 1, 100, (150, 154, 160))
rect(312, 91, 322, 97, (40, 120, 60))                    # a circuit board
rect(326, 91, 334, 97, (200, 170, 40))                   # battery
rect(338, 92, 346, 96, (200, 60, 40))
for cx in (306, 346):                                    # the wheels it still has
    rect(cx, 96, cx + 8, 104, (30, 30, 32))
    rect(cx + 3, 99, cx + 5, 101, (150, 150, 156))
rect(328, 64, 331, 88, (176, 180, 186))                  # an arm going up
line(331, 66, 342, 58, (176, 180, 186))
line(331, 67, 342, 59, (176, 180, 186))
rect(341, 55, 346, 60, (60, 60, 66))                     # its gripper
for k in range(5):
    line(316 + k * 6, 90, 314 + k * 7, 82 - k, rnd.choice([(200, 50, 40), (40, 40, 44), (220, 200, 60)]))
# metal shelf of parts bins over the left end of the bench
rect(374, 34, 412, 36, (120, 124, 130))
rect(374, 54, 412, 56, (120, 124, 130))
rect(374, 34, 376, 60, (100, 104, 110))
rect(410, 34, 412, 60, (100, 104, 110))
for row, y in enumerate((26, 46)):
    for k, x in enumerate(range(378, 406, 11)):
        col = ((40, 80, 170), (210, 170, 40), (190, 50, 40), (40, 130, 70))[(k + row) % 4]
        rect(x, y, x + 9, y + 8, col)
        rect(x + 2, y + 3, x + 7, y + 5, (230, 230, 226))
boarded_window(420, 470, 28, 72)
# the workbench the stash sits on, with a vise
rect(370, 82, 474, 86, (150, 112, 70))
rect(370, 86, 474, 87, (100, 74, 46))
rect(372, 87, 376, FLOOR_Y, (90, 94, 100))
rect(468, 87, 472, FLOOR_Y, (90, 94, 100))
rect(376, 98, 468, 100, (90, 94, 100))                   # lower shelf with parts tubs
for x in range(380, 464, 14):
    rect(x, 90, x + 12, 98, (60, 64, 72))
    rect(x + 1, 90, x + 11, 91, (120, 124, 130))
for k in range(4):
    rect(386 + k * 20, 101, 398 + k * 20, 106, ((40, 40, 44), (200, 120, 50), (150, 150, 156), (40, 80, 170))[k])
rect(456, 74, 470, 82, (60, 70, 120))                    # a bench vise
rect(458, 70, 468, 74, (60, 70, 120))
rect(450, 72, 458, 74, (160, 160, 166))
# a tall red tool cabinet in the corner
rect(480, 36, 508, FLOOR_Y - 3, (168, 36, 34))
for y in range(40, FLOOR_Y - 8, 6):
    rect(482, y, 506, y + 5, (150, 30, 28))
    rect(482, y, 506, y + 1, (190, 54, 48))
    rect(488, y + 3, 500, y + 4, (200, 200, 206))
for cx in (482, 503):
    rect(cx, FLOOR_Y - 3, cx + 3, FLOOR_Y, (30, 30, 32))
for cx in range(380, 470, 30):                           # cables hanging from the ceiling
    line(cx, CEIL, cx + rnd.randint(-4, 4), CEIL + rnd.randint(4, 9), (40, 40, 44))

# ------------------------------------------------------------------ pages all over the floor, parts in the back
def page(x, y, col=(226, 220, 196)):
    w, h = rnd.randint(5, 8), rnd.randint(3, 4)
    rect(x, y, x + w, y + h, col)
    rect(x, y + h, x + w, y + h + 1, (60, 60, 66))
    for k in range(1, h, 2):
        rect(x + 1, y + k, x + w - 1, y + k + 1, (150, 146, 130))


for _ in range(26):
    x = int(nrng.normal(226, 14))
    page(x, rnd.randint(FLOOR_Y + 2, H - 8))
for _ in range(22):
    x = int(nrng.normal(300, 14))
    page(x, rnd.randint(FLOOR_Y + 6, H - 8))
for x, t, b in list(door_rows())[::5]:                  # the ones slid under the door
    page(x - 3, b - 1)
for _ in range(30):                                      # screws, nuts and a lost wheel
    x, y = rnd.randint(RX + 10, W - 4), rnd.randint(FLOOR_Y + 2, H - 4)
    rect(x, y, x + rnd.randint(1, 2), y + 1, rnd.choice([(170, 170, 176), (120, 120, 126), (200, 160, 60)]))
rect(420, 128, 428, 136, (30, 30, 32))
rect(423, 131, 425, 133, (150, 150, 156))

# ------------------------------------------------------------------ wear
for _ in range(50):
    cx, cy = rnd.randrange(W), rnd.randrange(CEIL, FLOOR_Y - 10)
    for _ in range(60):
        x, y = int(nrng.normal(cx, 6)), int(nrng.normal(cy, 4))
        if CEIL <= y < FLOOR_Y and not (BX0 <= x < BX0 + BW and BY0 <= y < BY0 + BH):
            shade(x, y, x + 1, y + 1, 0.86)
for _ in range(30):
    x = rnd.randrange(W)
    if not BX0 - 4 <= x < BX0 + BW + 4:
        shade(x, CEIL, x + 1, CEIL + rnd.randrange(10, 50), 0.88)
for sx, sy in ((126, 52), (366, 70), (476, 30)):
    x, y = sx, sy
    for _ in range(22):
        px(x, y, (120, 112, 98))
        x += rnd.choice([-1, 0, 1])
        y += 1

yy, xx = np.mgrid[0:H, 0:W]
light = np.full((H, W), 0.78)
light *= 0.7 + 0.3 * np.clip((yy - 4) / 50, 0, 1)
light += 0.25 * np.clip(1 - np.hypot((xx - 90) / 60, (yy - 76) / 40), 0, 1)   # monitor glow
light += 0.2 * np.clip(1 - np.hypot((xx - 92) / 50, (yy - 50) / 36), 0, 1)   # light through the boards
light += 0.18 * np.clip(1 - np.hypot((xx - 445) / 80, (yy - 56) / 46), 0, 1)   # light through the second window
out = np.clip(img * light[..., None], 0, 255).astype(np.uint8)
im = Image.fromarray(out, "RGB").quantize(colors=64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")

# the whiteboard: Martin's MENU board as small pixel art with rough outlines (tools/build_whiteboard.py)
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_whiteboard import whiteboard_small
board = np.asarray(whiteboard_small(BW, BH)).astype(np.float32)
board = np.clip(board * light[BY0:BY0 + BH, BX0:BX0 + BW, None] / 0.8, 0, 255).astype(np.uint8)
board = Image.fromarray(board).quantize(colors=32, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
im.paste(board, (BX0, BY0))
dest = ROOT / "assets" / "gssm" / "bg_parshall_office.png"
im.save(dest)
print("wrote", dest)

# ------------------------------------------------------------------ decals (full-size RGBA layers)
dark = np.zeros((H, W, 4), np.uint8)
dark[:, WALL_X1 + 4:] = (6, 6, 8, 255)                   # the other room: pitch black
# lock on the door
rows = list(door_rows())
LX, _, _ = rows[len(rows) // 2 - 3]
_, t, b = rows[len(rows) // 2]
LY = round(t + (b - t) * 0.42)
rect(LX + 1, LY, LX + 7, LY + 2, (40, 40, 44, 255), dark)
rect(LX + 1, LY, LX + 2, LY + 5, (40, 40, 44, 255), dark)
rect(LX + 6, LY, LX + 7, LY + 5, (40, 40, 44, 255), dark)
rect(LX + 2, LY + 1, LX + 6, LY + 2, (190, 190, 196, 255), dark)
rect(LX + 2, LY + 1, LX + 3, LY + 5, (190, 190, 196, 255), dark)
rect(LX + 5, LY + 1, LX + 6, LY + 5, (190, 190, 196, 255), dark)
rect(LX, LY + 5, LX + 8, LY + 12, (40, 40, 44, 255), dark)
rect(LX + 1, LY + 6, LX + 7, LY + 11, (214, 176, 60, 255), dark)
rect(LX + 3, LY + 7, LX + 5, LY + 10, (60, 44, 20, 255), dark)
Image.fromarray(dark, "RGBA").save(ROOT / "assets" / "gssm" / "office_dark.png")

door = np.zeros((H, W, 4), np.uint8)
for x, t, b in door_rows():
    rect(x, t, x + 1, b, (26, 22, 22, 255), door)        # doorway, dark beyond
for x, t, b in rows[:3]:                                  # the door swung away, its edge at the hinge
    rect(x, t, x + 1, b, (138, 100, 62, 255), door)
for x, t, b in rows[4::5]:                                # pages under it, now visible
    rect(x, b - 3, x + 4, b, (200, 196, 176, 255), door)
Image.fromarray(door, "RGBA").save(ROOT / "assets" / "gssm" / "office_door_open.png")

stash = np.zeros((H, W, 4), np.uint8)
quiver = cutout(SRC / "quiver_flat.png", 12, sat=1.8, holes=400)   # lying on its side, strap up
quiver = outline(quiver)
qh, qw = quiver.shape[:2]
body = max(np.nonzero(quiver[:, :qw // 2, 3].any(1))[0])  # lowest row of the leather body (left half)
drop = 83 + (qh - 1 - body)                               # body rests on the wood; feathers droop over the edge
paste(stash, quiver, 382, drop)
for x in range(qw // 2 + 2):                              # its shadow on the wood under the body
    if quiver[body, x, 3]:
        stash[83, 382 + x] = (78, 56, 34, 255)
for cx, cy in ((424, 82), (427, 81), (430, 82)):           # silver
    rect(cx, cy, cx + 3, cy + 2, (200, 204, 210, 255), stash)
    px(cx + 1, cy, (240, 240, 244, 255), stash)
potion = cutout(SRC / "potion.png", 10, crop=(180, 80, 580, 662))
paste(stash, potion, 440, 83)
Image.fromarray(stash, "RGBA").save(ROOT / "assets" / "gssm" / "office_stash.png")
Image.fromarray(np.concatenate([np.pad(quiver, ((0, 0), (0, 4), (0, 0))), np.pad(potion, ((quiver.shape[0] - potion.shape[0], 0), (0, 0), (0, 0)))], 1), "RGBA").save("/tmp/office_sprites.png")
print("wrote decals")
