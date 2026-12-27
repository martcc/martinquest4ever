"""Draws assets/gssm/bg_caf.png: the cafeteria, 384 x 150 pixel art (shown 4x, 1536 wide).
Built from the tour video (1:35-1:50, the caf and its back doors) and Martin's two caf photos, in
MartinQuest4Ever_Handoff/2_project_files/hallway/video_ref.

What it looked like: black open-grid ceiling with round white soffits, white round columns (one wrapped
in yellow), tan walls with a maroon accent wall, red-brick half walls and brick piers, rows of grey
tables with black chairs, the serving line (blue counter, sneeze guard, the kitchen behind), big windows
onto the trees, and the glass back doors to the outside with a navy mat.

Now: no power, and rubble is heaped outside the back doors and the windows up to their top fifth, so the
only light is the sliver of daylight over it. Some ceiling has
come down, chairs are knocked over, trays left where they were. The back doors are jammed (a "blocked"
thing in the level). No text anywhere.

Things in data/gssm_level.json line up with it (bg x = level x / 4): hallway edge 22, serving line
60-128 (the bananas on its counter, 74), back doors 270, the way out to the hallway is the right edge.
Run from game4/:  python tools/build_caf.py
"""
from pathlib import Path
import random
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
W, H = 384, 150
CEIL, FLOOR_Y = 22, 112
rnd = random.Random(35)
nrng = np.random.default_rng(35)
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


TAN = (200, 156, 104)
MAROON = (128, 44, 40)
BRICK = (150, 72, 52)
MORTAR = (178, 150, 130)
GREY_TOP = (150, 154, 158)
LEG = (40, 40, 44)
CHAIR = (28, 28, 32)
WIN = (232, 238, 226)

# ------------------------------------------------------------------ ceiling: black open grid
rect(0, 0, W, CEIL, (26, 26, 30))
for gx in range(0, W, 6):
    rect(gx, 0, gx + 1, CEIL, (62, 62, 66))
for gy in range(3, CEIL, 4):
    rect(0, gy, W, gy + 1, (62, 62, 66))
rect(0, CEIL - 1, W, CEIL, (14, 14, 16))

# ------------------------------------------------------------------ back wall
rect(0, CEIL, W, FLOOR_Y, TAN)
for _ in range(900):
    x, y = rnd.randrange(W), rnd.randrange(CEIL, FLOOR_Y)
    shade(x, y, x + 1, y + rnd.randrange(2, 6), rnd.uniform(0.94, 1.03))
rect(150, CEIL, 236, FLOOR_Y, MAROON)                                  # maroon accent wall
rect(0, FLOOR_Y - 3, W, FLOOR_Y, (60, 44, 34))                         # base


def brick(x0, y0, x1, y1):
    rect(x0, y0, x1, y1, BRICK)
    for y in range(y0, y1):
        if (y - y0) % 3 == 2:
            rect(x0, y, x1, y + 1, MORTAR)
        else:
            off = 1 if ((y - y0) // 3) % 2 else 4
            for x in range(x0 + off, x1, 6):
                px(x, y, MORTAR)
    for _ in range((x1 - x0) * (y1 - y0) // 40):
        bx, by = rnd.randrange(x0, max(x0 + 1, x1 - 2)), rnd.randrange(y0, max(y0 + 1, y1 - 2))
        shade(bx, by, bx + 3, by + 2, rnd.uniform(0.84, 1.1))
    rect(x1 - 1, y0, x1, y1, (100, 46, 32))


# the serving line, left: the kitchen doorway, steel hood, blue counter and the sneeze guard
rect(60, 44, 128, FLOOR_Y, (186, 150, 100))
rect(64, 50, 124, 74, (40, 40, 44))                                    # roll-down grille, half up
for y in range(50, 74, 2):
    rect(64, y, 124, y + 1, (70, 70, 74))
rect(64, 74, 124, FLOOR_Y, (18, 18, 20))                               # the dark kitchen below it
rect(60, 44, 128, 47, (150, 150, 146))
rect(58, 86, 130, 100, (34, 70, 150))                                  # blue counter
rect(58, 86, 130, 88, (80, 110, 180))
rect(58, 100, 130, FLOOR_Y, (40, 40, 46))
for x in range(62, 128, 12):                                           # the steam wells, cold
    rect(x, 83, x + 9, 86, (120, 124, 128))
rect(60, 72, 128, 73, (190, 200, 206))                                 # sneeze guard glass
for x in (62, 94, 126):
    rect(x, 72, x + 1, 86, (150, 152, 156))
rect(96, 73, 120, 76, (200, 210, 214))                                 # a cracked pane, hanging
line(96, 76, 106, 84, (190, 200, 206))
for x in (88, 112):                                                    # trays stacked on the counter
    for k in range(3):
        rect(x, 85 - k, x + 7, 86 - k, (120, 98, 60))

# brick piers and a half wall in the seating
brick(36, CEIL + 6, 46, FLOOR_Y)
brick(240, CEIL + 6, 250, FLOOR_Y)
brick(140, 90, 150, FLOOR_Y)

# The back doors (left) and the big windows (right), both glass, both buried from outside: rubble is
# heaped against them up to the top fifth, so only a sliver of daylight gets in over it.
RUB = [(84, 80, 76), (110, 104, 96), (64, 60, 58), (130, 122, 110), (96, 70, 56), (150, 72, 52), (46, 44, 44)]


def rubble_behind_glass(x0, x1, y_top, y1):
    """Rubble heaped against the glass from outside: a lumpy pile whose top rises and falls around
    y_top (a couple of mounds, a dip, chunks and slabs sticking up), never a straight line."""
    n = x1 - x0
    xs = np.arange(n)
    prof = np.zeros(n)
    for _ in range(3):                                                 # mounds
        c, w, hgt = rnd.uniform(0, n), rnd.uniform(n * 0.15, n * 0.4), rnd.uniform(3, 7)
        prof += hgt * np.exp(-((xs - c) / w) ** 2)
    prof = prof - prof.mean()
    top = np.round(y_top + 2 - prof + nrng.normal(0, 0.9, n)).astype(int)
    for i in range(n):
        if rnd.random() < 0.12:                                        # a chunk poking up
            h = rnd.randint(2, 5)
            for j in range(rnd.randint(1, 3)):
                if i + j < n:
                    top[i + j] = min(top[i + j], top[i] - h)
    for i, t in enumerate(top):
        rect(x0 + i, t, x0 + i + 1, y1, (40, 38, 38))
    for _ in range(n * (y1 - y_top) // 6):
        i = rnd.randrange(n)
        y = rnd.randrange(top[i], y1)
        rect(x0 + i, y, x0 + i + rnd.randrange(2, 6), y + rnd.randrange(1, 4), rnd.choice(RUB))
    for _ in range(max(1, n // 14)):                                   # a slab leaning against the glass
        i = rnd.randrange(2, n - 6)
        t = int(top[i])
        line(x0 + i, t + 6, x0 + i + rnd.randint(3, 6), t - rnd.randint(2, 4), (120, 116, 108))
        line(x0 + i + 1, t + 6, x0 + i + rnd.randint(4, 7), t - rnd.randint(1, 3), (90, 86, 80))

# the back doors to the outside: glass double doors, chained, rubble outside them
DX0, DX1, DY0 = 256, 284, 40
DSLIV = DY0 + (FLOOR_Y - DY0) // 5                                     # the daylight sliver ends here
rect(DX0 - 3, DY0 - 3, DX1 + 3, FLOOR_Y, (110, 112, 116))
rect(DX0, DY0, DX1, FLOOR_Y, (228, 234, 222))
rubble_behind_glass(DX0, DX1, DSLIV, FLOOR_Y)
for x0 in (DX0, (DX0 + DX1) // 2 - 1):
    rect(x0, DY0, x0 + 2, FLOOR_Y, (120, 122, 126))
rect(DX1 - 2, DY0, DX1, FLOOR_Y, (120, 122, 126))
rect(DX0, DY0 + 34, DX1, DY0 + 36, (120, 122, 126))
rect(DX0, 78, DX1, 81, (150, 152, 156))                                # push bars
for k in range(0, DX1 - DX0 - 2, 2):                                   # chain looped through them
    px(DX0 + 1 + k, 81 + (k // 2) % 2, (70, 70, 74))
rect((DX0 + DX1) // 2 - 2, 82, (DX0 + DX1) // 2 + 2, 87, (180, 150, 50))   # padlock
line(DX0 + 6, DY0 + 2, DX0 + 11, DY0 + 20, (160, 166, 160))            # cracks in the glass
line(DX0 + 11, DY0 + 20, DX0 + 7, DY0 + 28, (160, 166, 160))

for x in range(DX1 + 5, DX1 + 11):                                     # tinsel curtain, gone dull
    for y in range(36, FLOOR_Y - 4):
        if (x + y // 2) % 3:
            px(x, y, (196, 166, 70) if (x * 7 + y) % 5 else (150, 120, 50))

# big windows onto the trees, with the low white counter under them
WX0, WX1, WY0, WY1 = 296, 360, 36, 98
WSLIV = WY0 + (WY1 - WY0) // 5
rect(WX0 - 2, WY0 - 2, WX1 + 2, WY1 + 2, (90, 90, 94))
rect(WX0, WY0, WX1, WY1, WIN)
for _ in range(80):                                                    # treetops over the rubble
    x, y = rnd.randrange(WX0, WX1), rnd.randrange(WY0, WSLIV)
    rect(x, y, x + 2, y + 2, rnd.choice([(150, 180, 120), (120, 160, 100), (176, 200, 150)]))
rubble_behind_glass(WX0, WX1, WSLIV, WY1)
for x in range(WX0, WX1 + 1, 16):
    rect(x - 1, WY0, x + 1, WY1, (70, 70, 74))
rect(WX0, WY0 + 18, WX1, WY0 + 19, (70, 70, 74))
rect(WX0, FLOOR_Y - 14, WX1, FLOOR_Y - 3, (214, 212, 204))
# round white columns, one wrapped in yellow
for cx, wrap in ((26, False), (206, True), (370, False)):
    rect(cx - 5, 0, cx + 5, 4, (214, 212, 204))                        # soffit disc, edge on
    rect(cx - 12, 4, cx + 12, 6, (214, 212, 204))
    col = (198, 170, 60) if wrap else (210, 208, 200)
    rect(cx - 4, 6, cx + 4, FLOOR_Y, col)
    rect(cx + 2, 6, cx + 4, FLOOR_Y, tuple(int(c * 0.8) for c in col))
    rect(cx - 4, 6, cx - 3, FLOOR_Y, tuple(min(255, int(c * 1.08)) for c in col))
    if wrap:
        for y in range(10, FLOOR_Y, 9):
            rect(cx - 4, y, cx + 4, y + 1, (230, 200, 90))

# ------------------------------------------------------------------ floor: pale terrazzo
TILE = np.array([206, 204, 196])
for y in range(FLOOR_Y, H):
    rect(0, y, W, y + 1, TILE * (0.9 + 0.1 * (y - FLOOR_Y) / (H - FLOOR_Y)))
for _ in range(1600):
    x, y = rnd.randrange(W), rnd.randrange(FLOOR_Y, H)
    px(x, y, rnd.choice([(190, 188, 180), (214, 212, 204), (176, 174, 168)]))
for y in (FLOOR_Y + 8, FLOOR_Y + 19, FLOOR_Y + 32):
    rect(0, y, W, y + 1, (184, 182, 176))
for x in range(0, W + 40, 16):
    line(x, FLOOR_Y, x - 10, H, (188, 186, 180))
rect(0, FLOOR_Y, W, FLOOR_Y + 2, (90, 86, 80))
rect(DX0 - 6, FLOOR_Y + 4, DX1 + 8, FLOOR_Y + 14, (30, 44, 86))       # navy mat at the back doors
rect(DX0 - 6, FLOOR_Y + 4, DX1 + 8, FLOOR_Y + 5, (50, 66, 110))

# ------------------------------------------------------------------ tables and chairs


def table(tx, foot, w, legh, top=GREY_TOP, leg=LEG):
    ty = foot - legh - 2
    rect(tx, ty, tx + w, ty + 2, top)
    rect(tx, ty + 2, tx + w, ty + 3, tuple(int(c * 0.7) for c in top))
    rect(tx + 1, ty + 3, tx + 2, foot, leg)
    rect(tx + w - 2, ty + 3, tx + w - 1, foot, leg)


def chair(cx, foot, h=12, flip=False, col=CHAIR):
    d = -1 if flip else 1
    s = max(4, h * 2 // 5)                                             # seat depth
    rect(cx, foot - h, cx + 2, foot, col)                              # back post
    rect(cx, foot - h, cx + 3, foot - h + h // 3, col)                 # the backrest
    sx0, sx1 = (cx, cx + s + 2) if d > 0 else (cx - s, cx + 2)
    rect(sx0, foot - h // 2, sx1, foot - h // 2 + 2, col)              # seat
    lx = cx + s if d > 0 else cx - s
    rect(lx, foot - h // 2, lx + 1, foot, col)


def tipped_chair(cx, foot, col=CHAIR):
    rect(cx, foot - 3, cx + 18, foot, col)                             # back flat on the floor
    rect(cx + 9, foot - 10, cx + 11, foot - 3, col)                    # seat sticking up
    rect(cx + 9, foot - 10, cx + 17, foot - 8, col)


# back rows (smaller, higher, paler), then the front rows. Sized against the party (about 52 px tall):
# a front-row table comes up to their waist.
for tx in (150, 176, 262, 292):
    table(tx, FLOOR_Y + 1, 22, 9, (166, 168, 170), (66, 66, 70))
    chair(tx + 23, FLOOR_Y + 1, 12, True, (50, 50, 54))
for tx in (8, 136, 170, 214, 266, 304):
    table(tx, FLOOR_Y + 7, 30, 13, (158, 162, 166), (54, 54, 58))
    chair(tx - 5, FLOOR_Y + 7, 17, False, (40, 40, 44))
for tx, ch in ((48, 1), (146, 2), (190, 1), (244, 0), (306, 2)):
    table(tx, FLOOR_Y + 15, 40, 20)
    if ch == 2:
        chair(tx + 44, FLOOR_Y + 15, 22, True)
    elif ch:
        chair(tx - 7, FLOOR_Y + 15, 22)
# (the 2 bananas on the counter are their own sprite, assets/gssm/caf_bananas.png, a decal in the level file,
#  so they can go once picked up; the tray under them, bg x 62-84, y 84-85, was painted onto the
#  finished bg_caf.png in the caf's lit tray colours)
rect(116, FLOOR_Y + 31, 126, FLOOR_Y + 33, (128, 104, 62))             # a tray dropped on the floor
# ------------------------------------------------------------------ the damage
for hx0, hx1 in ((84, 120), (226, 252)):                               # ceiling come down
    for y in range(0, CEIL):
        j = rnd.randint(-1, 1)
        rect(hx0 + j + y // 5, y, hx1 - y // 5 + j, y + 1, (10, 10, 12))
    for _ in range(4):
        x = rnd.randrange(hx0, hx1)
        line(x, CEIL - 2, x + rnd.randint(-6, 6), CEIL + rnd.randrange(6, 16), (70, 70, 74))
    for _ in range(40):                                                # grid and plaster on the floor
        x = rnd.randrange(hx0 - 10, hx1 + 10)
        y = rnd.randrange(FLOOR_Y + 6, H - 2)
        rect(x, y, x + rnd.randrange(2, 6), y + rnd.randrange(1, 3),
             rnd.choice([(70, 70, 74), (150, 146, 140), (120, 118, 112), (40, 40, 44)]))
for _ in range(36):                                                    # grime blooms on the walls
    cx_, cy_ = rnd.randrange(W), rnd.randrange(CEIL, FLOOR_Y - 8)
    for _ in range(60):
        x, y = int(nrng.normal(cx_, 7)), int(nrng.normal(cy_, 4))
        if CEIL <= y < FLOOR_Y and not (WX0 <= x < WX1 and WY0 <= y < WY1) and not (DX0 <= x < DX1):
            shade(x, y, x + 1, y + 1, 0.82)
for _ in range(500):                                                   # dust and grit
    x, y = rnd.randrange(W), rnd.randrange(FLOOR_Y + 2, H)
    px(x, y, rnd.choice([(150, 146, 140), (120, 116, 110), (96, 92, 88)]))

# ------------------------------------------------------------------ light: only the windows and the back doors
yy, xx = np.mgrid[0:H, 0:W]
light = np.full((H, W), 0.36)
for a, b in ((WX0, WX1), (DX0, DX1)):                                  # a little daylight over the rubble
    c = (a + b) / 2
    hw = (b - a) / 2
    d = np.abs(xx - c) / (hw + 60)
    light += 0.26 * np.clip(1 - d, 0, 1) ** 1.6
    # it comes in high and falls well forward onto the floor, faint
    on = (yy >= FLOOR_Y + 10) & (np.abs(xx - c + 4) < hw * 0.8 + (yy - FLOOR_Y) * 0.5)
    light[on] = np.maximum(light[on], 0.5)
light = np.minimum(light, 1.0)
win = ((xx >= WX0) & (xx < WX1) & (yy >= WY0) & (yy < WSLIV)) | ((xx >= DX0) & (xx < DX1) & (yy >= DY0) & (yy < DSLIV))
light[win] = 1.0
soft = light.copy()
soft[:, 1:-1] = (light[:, :-2] + 2 * light[:, 1:-1] + light[:, 2:]) / 4
light = np.where(win, 1.0, soft)
light[:CEIL] *= 0.8
out = np.clip(img * light[..., None] * np.array([1.0, 0.98, 0.95]), 0, 255).astype(np.uint8)

im = Image.fromarray(out, "RGB").quantize(colors=96, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
dest = ROOT / "assets" / "gssm" / "bg_caf.png"
im.save(dest)
print("wrote", dest)
