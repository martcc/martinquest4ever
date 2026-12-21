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
WALL_X0, WALL_X1 = 244, 280          # the dividing wall, seen face on, with the door in it
DOOR_X0, DOOR_X1 = 250, 274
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
        "P": "110101110100100", "L": "100100100100111", "H": "101101111101101", "D": "110101101101110",
        "'": "010010000000000", ".": "000000000000010", " ": "000000000000000", "$": "011110010011110",
        "1": "010110010010111", "2": "110001010100111", "3": "110001010001110", "4": "101101111001001",
        "5": "111100110001110"}


def text(x, y, s, col, gap=1):
    for ch in s:
        for i, b in enumerate(FONT[ch]):
            if b == "1":
                px(x + i % 3, y + i // 3, col)
        x += 3 + gap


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
# the whiteboard (x ~160): Martin's cat cafe menu, still up
rect(140, 36, 196, 70, (160, 160, 164))
rect(142, 38, 194, 68, (232, 232, 226))
text(153, 41, "CAT CAFE", (40, 60, 150))
for k, y in enumerate(range(54, 66, 4)):
    for x in range(146, 180, 2):
        if rnd.random() < 0.8:
            px(x, y, (180, 50, 50) if k == 1 else (40, 40, 44))
    rect(184, y - 1, 190, y + 1, (40, 120, 60))
rect(144, 70, 192, 72, (140, 140, 144))                 # marker tray
rect(150, 69, 156, 70, (40, 60, 150))
# a desk with drawers (x ~212)
rect(198, 82, 232, FLOOR_Y, (122, 92, 62))
for k in range(3):
    y = 86 + k * 8
    rect(200, y, 230, y + 6, (140, 106, 72))
    rect(212, y + 2, 218, y + 3, (60, 50, 40))
rect(200, 102, 230, 108, (40, 30, 24))                  # the bottom one hangs open
rect(198, 80, 234, 83, (100, 74, 50))
rect(204, 74, 214, 80, (210, 200, 170))                 # a stack of folders
# posters, a clock stopped
rect(40, 30, 58, 50, (200, 190, 140))
rect(42, 32, 56, 40, (90, 120, 160))
for k in range(4):
    rect(42, 42 + k * 2, 56 - k * 3, 43 + k * 2, (110, 100, 80))
for a in range(0, 360, 20):
    px(124 + 5 * np.cos(np.radians(a)), 36 + 5 * np.sin(np.radians(a)), (40, 40, 44))
line(124, 36, 124, 32, (40, 40, 44))
line(124, 36, 127, 38, (40, 40, 44))

# ------------------------------------------------------------------ the dividing wall and its door
rect(WALL_X0, CEIL, WALL_X1, FLOOR_Y, (176, 168, 150))
rect(WALL_X0, CEIL, WALL_X0 + 1, FLOOR_Y, (130, 124, 110))
rect(WALL_X1 - 1, CEIL, WALL_X1, FLOOR_Y, (130, 124, 110))
rect(DOOR_X0 - 2, 56, DOOR_X1 + 2, FLOOR_Y, (90, 70, 52))      # frame
rect(DOOR_X0, 58, DOOR_X1, FLOOR_Y, (138, 100, 62))            # door
rect(DOOR_X0 + 3, 62, DOOR_X1 - 3, 78, (150, 112, 70))
rect(DOOR_X0 + 3, 84, DOOR_X1 - 3, 106, (150, 112, 70))
rect(DOOR_X1 - 5, 86, DOOR_X1 - 2, 88, (200, 190, 140))        # handle
rect(DOOR_X0 + 6, 64, DOOR_X1 - 6, 70, (220, 220, 214))         # name plate
text(DOOR_X0 + 7, 65, "DR. P", (40, 40, 44), gap=0)

# ------------------------------------------------------------------ right room
rect(296, 30, 360, 76, (170, 160, 130))                  # corkboard, stripped
rect(298, 32, 358, 74, (150, 112, 72))
for _ in range(18):
    x, y = rnd.randint(300, 352), rnd.randint(34, 68)
    rect(x, y, x + 6, y + 5, (226, 222, 206))
    px(x + 3, y, (200, 40, 40))
rect(372, 84, 472, 88, (150, 150, 154))                 # counter
rect(374, 88, 470, FLOOR_Y, (110, 112, 118))
for x in range(380, 470, 18):
    rect(x, 92, x + 14, 108, (126, 128, 134))
rect(482, 40, 506, FLOOR_Y, (90, 94, 100))               # metal cabinet
for y in range(46, FLOOR_Y - 4, 14):
    rect(484, y, 504, y + 12, (106, 110, 116))
rect(392, 30, 452, 60, (110, 140, 170))                  # window, boarded over
for y in (34, 44, 52):
    rect(388, y, 456, y + 5, (130, 96, 60))
    rect(388, y + 4, 456, y + 5, (90, 66, 40))

# ------------------------------------------------------------------ pages all over the floor, under the door
def page(x, y, col=(226, 220, 196)):
    w, h = rnd.randint(5, 8), rnd.randint(3, 4)
    rect(x, y, x + w, y + h, col)
    rect(x, y + h, x + w, y + h + 1, (60, 60, 66))
    for k in range(1, h, 2):
        rect(x + 1, y + k, x + w - 1, y + k + 1, (150, 146, 130))


for _ in range(26):
    x = int(nrng.normal(236, 14))
    page(x, rnd.randint(FLOOR_Y + 2, H - 8))
for _ in range(22):
    x = int(nrng.normal(292, 14))
    page(x, rnd.randint(FLOOR_Y + 2, H - 8))
for x in range(DOOR_X0, DOOR_X1, 5):                    # the ones slid under the door
    page(x, FLOOR_Y + 1)

# ------------------------------------------------------------------ wear
for _ in range(50):
    cx, cy = rnd.randrange(W), rnd.randrange(CEIL, FLOOR_Y - 10)
    for _ in range(60):
        x, y = int(nrng.normal(cx, 6)), int(nrng.normal(cy, 4))
        if CEIL <= y < FLOOR_Y:
            shade(x, y, x + 1, y + 1, 0.86)
for _ in range(30):
    x = rnd.randrange(W)
    shade(x, CEIL, x + 1, CEIL + rnd.randrange(10, 50), 0.88)
for sx, sy in ((120, 52), (330, 80), (470, 30)):
    x, y = sx, sy
    for _ in range(22):
        px(x, y, (120, 112, 98))
        x += rnd.choice([-1, 0, 1])
        y += 1

yy, xx = np.mgrid[0:H, 0:W]
light = np.full((H, W), 0.78)
light *= 0.7 + 0.3 * np.clip((yy - 4) / 50, 0, 1)
light += 0.25 * np.clip(1 - np.hypot((xx - 90) / 60, (yy - 76) / 40), 0, 1)   # monitor glow
light += 0.2 * np.clip(1 - np.hypot((xx - 420) / 70, (yy - 46) / 40), 0, 1)  # light through the boards
out = np.clip(img * light[..., None], 0, 255).astype(np.uint8)
im = Image.fromarray(out, "RGB").quantize(colors=64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
dest = ROOT / "assets" / "gssm" / "bg_parshall_office.png"
im.save(dest)
print("wrote", dest)

# ------------------------------------------------------------------ decals (full-size RGBA layers)
dark = np.zeros((H, W, 4), np.uint8)
dark[:, WALL_X1:] = (6, 6, 8, 255)                       # the other room: pitch black
# lock on the door
LX, LY = (DOOR_X0 + DOOR_X1) // 2 - 4, 76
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
rect(DOOR_X0, 58, DOOR_X1, FLOOR_Y, (26, 22, 22, 255), door)         # doorway
rect(DOOR_X0, 58, DOOR_X0 + 3, FLOOR_Y, (138, 100, 62, 255), door)   # the door swung in, edge on
rect(DOOR_X0 + 3, 60, DOOR_X1, 62, (60, 50, 44, 255), door)
for x in range(DOOR_X0 + 4, DOOR_X1 - 2, 6):                         # pages under it, now visible
    rect(x, FLOOR_Y - 3, x + 5, FLOOR_Y, (200, 196, 176, 255), door)
Image.fromarray(door, "RGBA").save(ROOT / "assets" / "gssm" / "office_door_open.png")

stash = np.zeros((H, W, 4), np.uint8)
# a quiver of arrows
rect(396, 70, 402, 84, (110, 70, 40, 255), stash)
rect(397, 71, 401, 84, (140, 90, 52, 255), stash)
for k in range(3):
    line(397 + k * 2, 64, 398 + k * 2, 70, (200, 190, 160, 255), stash)
    rect(396 + k * 2, 62, 399 + k * 2, 64, (200, 60, 50, 255), stash)
# silver
for cx, cy in ((418, 82), (421, 81), (424, 82)):
    rect(cx, cy, cx + 3, cy + 2, (200, 204, 210, 255), stash)
    px(cx + 1, cy, (240, 240, 244, 255), stash)
# a small potion
rect(440, 76, 446, 84, (40, 40, 44, 255), stash)
rect(441, 77, 445, 84, (200, 40, 60, 255), stash)
rect(442, 74, 444, 76, (160, 130, 90, 255), stash)
px(442, 79, (255, 160, 170, 255), stash)
Image.fromarray(stash, "RGBA").save(ROOT / "assets" / "gssm" / "office_stash.png")
print("wrote decals")
