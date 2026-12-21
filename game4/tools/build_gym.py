"""Draws assets/gssm/bg_gym.png: the ruined GSSM gym, 512 x 150 pixel art (shown 4x, 2048 wide).
Built from Martin's photos of the real gym: white cinder-block walls, the navy notched band high on
the wall, telescoping bleachers (grey planks on navy risers, black aisle rails, a wooden kick strip,
wheelchair signs), navy EAGLES championship banners (2019-2022), a volleyball net, honey wood floor
with navy lines and a navy band along the baseline. The bleachers face you square
on, in line with the side-scrolling view. Then everything is wrecked: grime, peeling paint, cracks,
holes in the roof letting light in, fallen banners and ceiling panels, broken planks, a torn net,
warped boards and debris.

Past the courtyard door, on the right (x 496-640), the way to the SAC: the ceiling has come down
in front of its doorway, leaving a heap of concrete, block and rebar. tools/build_gym.py also
writes assets/gssm/gym_rubble_hole.png, the crack dug through the bottom of the heap (a decal the
level lays on once it's found; HOLE_AT is where its top-left goes, in bg pixels).

Things in data/gssm_level.json line up with it (bg x = level x / 4): hallway door 35, weight racks
90, volleyball bin 190, the fight 337 (in front of the bleachers), courtyard door 470, rubble 592.
Run from game4/:  python tools/build_gym.py
"""
from pathlib import Path
import random
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
W, H = 640, 150
WALL_TOP, FLOOR_Y = 14, 112
rnd = random.Random(11)
nrng = np.random.default_rng(11)

img = np.zeros((H, W, 3), np.int16)


def rect(x0, y0, x1, y1, col):
    """Fill [x0, x1) x [y0, y1) clipped to the canvas."""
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
    """Multiply a box by k (darken < 1 < lighten)."""
    x0, x1 = max(0, int(x0)), min(W, int(x1))
    y0, y1 = max(0, int(y0)), min(H, int(y1))
    if x0 < x1 and y0 < y1:
        img[y0:y1, x0:x1] = np.clip(img[y0:y1, x0:x1] * k, 0, 255)


# 3x5 pixel font for the banners, signs and floor lettering
FONT = {
    "A": "010101111101101", "C": "011100100100011", "E": "111100110100111", "G": "011100101101011",
    "H": "101101111101101", "I": "111010010010111", "L": "100100100100111", "M": "101111111101101",
    "N": "110101101101101", "O": "010101101101010", "P": "110101110100100", "R": "110101110101101",
    "S": "011100010001110", "T": "111010010010010", "V": "101101101101010", "X": "101101010101101",
    "0": "111101101101111", "1": "010110010010111", "2": "110001010100111", "3": "110001010001110",
    "4": "101101111001001", "5": "111100110001110", "9": "111101111001111", " ": "000000000000000",
}


def text(x, y, s, col, gap=1):
    for ch in s:
        bits = FONT[ch]
        for i, b in enumerate(bits):
            if b == "1":
                px(x + i % 3, y + i // 3, col)
        x += 3 + gap
    return x


def text_w(s, gap=1):
    return len(s) * (3 + gap) - gap


# ------------------------------------------------------------------ ceiling
rect(0, 0, W, WALL_TOP, (34, 34, 40))
for x in range(0, W, 32):                       # steel trusses
    line(x, 0, x + 16, WALL_TOP - 3, (52, 52, 60))
    line(x + 16, WALL_TOP - 3, x + 32, 0, (52, 52, 60))
rect(0, WALL_TOP - 3, W, WALL_TOP - 1, (60, 60, 68))
rect(0, 1, W, 2, (58, 58, 66))
for x in range(6, W, 42):                       # hanging acoustic panels, some gone
    if rnd.random() < 0.3:
        continue
    tilt = rnd.choice([0, 0, 1, 2])
    for k in range(5):
        rect(x, 3 + (k * tilt) // 4, x + 18, 4 + (k * tilt) // 4 + 6, (74, 74, 80) if k == 0 else (66, 66, 72))
# holes in the roof (grey sky shows through)
ROOF_HOLES = [(118, 12), (262, 16), (402, 10)]
for hx, hw in ROOF_HOLES:
    for y in range(0, WALL_TOP - 3):
        j = rnd.randint(-1, 1)
        rect(hx + j, y, hx + hw + rnd.randint(-1, 1), y + 1, (150, 152, 150))

# ------------------------------------------------------------------ cinder-block wall
WALL = np.array([188, 188, 182])
rect(0, WALL_TOP, W, FLOOR_Y, WALL)
for y in range(WALL_TOP, FLOOR_Y):
    row = (y - WALL_TOP) // 5
    if (y - WALL_TOP) % 5 == 4:
        rect(0, y, W, y + 1, (160, 160, 154))   # mortar
        continue
    off = 6 if row % 2 else 0
    for x in range(-off, W, 12):
        rect(x + 11, y, x + 12, y + 1, (164, 164, 158))
# block-to-block tone variation
for _ in range(500):
    x, y = rnd.randrange(0, W, 12) + (6 if rnd.random() < 0.5 else 0), rnd.randrange(WALL_TOP, FLOOR_Y - 4, 5)
    shade(x, y, x + 11, y + 4, rnd.uniform(0.93, 1.04))

# grey band behind the banners on the left (the far wall in the photos)
rect(0, 24, 150, 52, (150, 150, 152))
rect(0, 52, 150, 54, (120, 120, 124))

# navy notched band above the bleachers
NAVY = (30, 48, 92)
rect(150, 20, W, 27, NAVY)
for x in range(150, W, 26):
    rect(x, 27, x + 16, 42, NAVY)

# left doors to the hallway (wooden double doors, EXIT sign)
def double_door(x, w, wood=True):
    rect(x - 2, 70, x + w + 2, FLOOR_Y, (70, 70, 74))
    col = (128, 88, 46) if wood else (58, 76, 112)
    rect(x, 72, x + w, FLOOR_Y, col)
    rect(x + w // 2, 72, x + w // 2 + 1, FLOOR_Y, (40, 30, 20))
    for sx in (x + 3, x + w // 2 + 3):
        rect(sx, 78, sx + 3, 90, (190, 196, 200) if wood else (150, 170, 190))   # windows
    rect(x + w // 2 - 3, 92, x + w // 2 - 1, 93, (190, 190, 180))
    rect(x + w // 2 + 2, 92, x + w // 2 + 4, 93, (190, 190, 180))


double_door(22, 26)
rect(29, 62, 42, 68, (40, 20, 20))
text(30, 63, "EXIT", (220, 60, 50), gap=0)

# right doors out to the courtyard (metal, one hanging open, daylight)
double_door(458, 26, wood=False)
rect(471, 72, 484, FLOOR_Y, (214, 206, 176))   # daylight through the open leaf
for y in range(72, FLOOR_Y):
    rect(471, y, 471 + (y - 72) // 8, y + 1, (190, 180, 150))
rect(484, 72, 488, FLOOR_Y, (48, 64, 96))      # the open leaf, edge on

# championship banners on the grey band
BANNERS = [(6, "2019"), (30, "2020"), (54, "2020"), (78, "2021"), (102, "2021"), (126, "2022")]
for i, (bx, yr) in enumerate(BANNERS):
    if i == 2:
        continue                                 # this one is on the floor
    drop = 3 if i == 4 else 0
    rect(bx, 27 + drop, bx + 20, 49 + drop, (32, 52, 104))
    rect(bx, 27 + drop, bx + 20, 28 + drop, (200, 200, 206))
    text(bx + 1, 29 + drop, "EAGLES", (220, 222, 230), gap=0)
    text(bx + 3, 36 + drop, yr, (230, 230, 236), gap=1)
    rect(bx + 2, 43 + drop, bx + 17, 44 + drop, (150, 160, 190))
    rect(bx + 4, 45 + drop, bx + 15, 46 + drop, (150, 160, 190))
    for k in range(3):                           # ragged bottom
        px(bx + 3 + k * 6, 49 + drop, (188, 188, 182))
# one banner hangs by a corner
bx = 126
rect(bx, 27, bx + 19, 50, (150, 150, 152))
for k in range(22):
    rect(bx + 2 + k // 3, 28 + k, bx + 10 + k // 2, 29 + k, (32, 52, 104))
text(bx + 5, 34, "22", (220, 222, 230))

# VISITORS banner on the notched band, torn
rect(300, 9 + WALL_TOP - 6, 340, 26, (24, 40, 84))
text(302, 19, "VISITORS", (210, 216, 232), gap=0)
for k in range(8):
    px(330 + k, 25 - k // 3, (30, 48, 92) if k % 2 else (188, 188, 182))

# red spike target in the corner
for k in range(10):
    rect(434 + k // 2, 46 + k, 452 - k // 2, 47 + k, (180, 46, 40))
line(443, 56, 443, 64, (60, 60, 64))

# ------------------------------------------------------------------ bleachers, square on
BX0, BX1, ROWS, STEP = 152, 438, 9, 7
TOP = FLOOR_Y - 4 - ROWS * STEP
rect(BX0 - 2, TOP - 3, BX1 + 2, TOP - 1, NAVY)          # navy ledge along the top
for r in range(ROWS):
    y = FLOOR_Y - 4 - (r + 1) * STEP
    rect(BX0, y, BX1, y + 2, (176, 178, 182))            # seat top edge
    rect(BX0, y + 2, BX1, y + 5, (134, 136, 142))        # plank face
    rect(BX0, y + 5, BX1, y + STEP, (30, 44, 84))        # navy riser in the shadow
    for x in range(BX0 + 30, BX1, 46):                   # plank joints
        rect(x, y + 2, x + 1, y + 5, (110, 112, 118))
rect(BX0, FLOOR_Y - 4, BX1, FLOOR_Y, (150, 108, 58))     # wooden kick strip
for x in range(BX0, BX1, 9):
    rect(x, FLOOR_Y - 4, x + 1, FLOOR_Y, (120, 84, 44))

# aisles: half steps and black rails
for ax in (226, 300, 374):
    rect(ax, TOP, ax + 10, FLOOR_Y - 4, (96, 98, 106))
    for r in range(ROWS * 2):
        y = FLOOR_Y - 4 - (r + 1) * STEP // 2 - (1 if r % 2 else 0)
        rect(ax, y, ax + 10, y + 1, (158, 160, 166))
    rx = ax + 4
    rect(rx, TOP - 8, rx + 1, FLOOR_Y - 10, (20, 20, 24))
    rect(rx, TOP - 8, rx + 4, TOP - 7, (20, 20, 24))
    rect(rx + 3, TOP - 8, rx + 4, TOP - 2, (20, 20, 24))
# end railings, stepped down the sides
for side, x in ((-1, BX0 - 4), (1, BX1 + 1)):
    for r in range(ROWS):
        y = TOP + r * STEP
        rect(x, y - 6, x + 3, y - 5, (22, 22, 26))
        for k in range(0, 3, 2):
            rect(x + k, y - 6, x + k + 1, y + STEP, (22, 22, 26))

# wheelchair signs on the bottom row
for wx in (180, 404):
    rect(wx, FLOOR_Y - 10, wx + 5, FLOOR_Y - 5, (230, 230, 236))
    rect(wx + 1, FLOOR_Y - 9, wx + 4, FLOOR_Y - 6, (40, 70, 150))
    px(wx + 2, FLOOR_Y - 8, (230, 230, 236))

# ------------------------------------------------------------------ wrecking the bleachers
# collapsed section on the right: rows sag and break
for x in range(392, BX1):
    sag = int((x - 392) * 0.32)
    col = img[TOP - 3:FLOOR_Y - 4 - 2 * STEP, x].copy()
    img[TOP - 3 + sag:FLOOR_Y - 4 - 2 * STEP, x] = col[:len(col) - sag] if sag else col
    rect(x, TOP - 3, x + 1, TOP - 3 + sag, (188, 188, 182))
# missing planks (dark gaps into the frame)
for _ in range(16):
    r = rnd.randrange(1, ROWS)
    y = FLOOR_Y - 4 - (r + 1) * STEP
    x = rnd.randrange(BX0 + 4, 388)
    w = rnd.randrange(8, 22)
    rect(x, y, x + w, y + 5, (16, 16, 20))
    for k in range(0, w, 5):                              # support struts behind
        rect(x + k, y, x + k + 1, y + 5, (44, 44, 48))
# a plank snapped and hanging
line(268, 62, 286, 74, (150, 152, 156))
line(268, 63, 286, 75, (120, 122, 128))
line(269, 64, 287, 76, (100, 102, 108))

# ------------------------------------------------------------------ the net, torn
for x in (128, 246):
    rect(x, 56, x + 2, FLOOR_Y + 8, (190, 194, 198))
    rect(x - 1, FLOOR_Y + 6, x + 3, FLOOR_Y + 9, (70, 70, 74))
rect(130, 58, 196, 60, (230, 232, 236))                   # top band, snapped at 196
text(134, 58, "EAGLES", (30, 48, 92), gap=1) if False else None
for x in range(130, 196):
    if x % 9 < 5:
        px(x, 58, (30, 48, 92))
for x in range(130, 200):                                 # mesh, sagging toward the break
    sag = max(0, x - 170) // 3
    for y in range(60 + sag, 74 + sag * 2, 3):
        if rnd.random() < 0.85:
            px(x, y, (40, 40, 44))
    if x % 3 == 0:
        rect(x, 60 + sag, x + 1, 74 + sag * 2, (40, 40, 44))
for k in range(18):                                       # loose end hanging off the far post
    px(244 - k // 6, 58 + k * 2, (230, 232, 236))
    px(243 - k // 5, 59 + k * 2, (40, 40, 44))

# ------------------------------------------------------------------ props
# bent weight rack (x ~90)
rect(80, 72, 82, FLOOR_Y + 6, (90, 94, 100))
for y in range(72, FLOOR_Y + 6):
    bend = max(0, 90 - y) // 2
    px(98 + bend, y, (90, 94, 100))
    px(99 + bend, y, (70, 74, 80))
line(78, 104, 108, 96, (60, 62, 66))                      # bar, slid off the hooks
rect(74, 100, 77, 110, (30, 30, 34))                     # plates
rect(107, 92, 110, 102, (30, 30, 34))
for y in (80, 81):
    rect(78, y, 84, y + 1, (60, 62, 66))                 # hooks
rect(76, FLOOR_Y + 4, 104, FLOOR_Y + 7, (58, 60, 64))
# volleyball cart (x ~190)
rect(180, 96, 202, 98, (20, 20, 24))
rect(180, 98, 202, 110, (34, 34, 40))
for bx, by in ((182, 93), (188, 92), (194, 94), (186, 99), (196, 100)):
    rect(bx, by, bx + 5, by + 4, (214, 212, 204))
    px(bx + 2, by + 1, (40, 40, 44))
line(180, 110, 184, FLOOR_Y + 8, (20, 20, 24))
line(202, 110, 198, FLOOR_Y + 8, (20, 20, 24))
px(184, FLOOR_Y + 9, (10, 10, 12))
px(198, FLOOR_Y + 9, (10, 10, 12))

# ------------------------------------------------------------------ floor
WOOD = np.array([182, 132, 66])
rect(0, FLOOR_Y, W, H, WOOD)
for y in range(FLOOR_Y, H):
    rect(0, y, W, y + 1, WOOD * (0.84 + 0.16 * (y - FLOOR_Y) / (H - FLOOR_Y)))
    if (y - FLOOR_Y) % 3 == 2:
        rect(0, y, W, y + 1, (150, 104, 50))
    for x in range(rnd.randrange(0, 40), W, rnd.randrange(30, 60)):
        px(x, y, (140, 96, 46))
for _ in range(1800):                                     # grain
    x, y = rnd.randrange(W), rnd.randrange(FLOOR_Y, H)
    shade(x, y, x + rnd.randrange(2, 7), y + 1, rnd.uniform(0.9, 1.08))
# navy baseline band
rect(0, FLOOR_Y + 3, W, FLOOR_Y + 10, (34, 46, 78))
# court lines
rect(0, FLOOR_Y + 20, W, FLOOR_Y + 21, (226, 222, 206))
rect(0, FLOOR_Y + 33, W, FLOOR_Y + 34, (40, 52, 84))
for x in range(W):                                        # centre circle, squashed flat
    dx = (x - 337) / 60
    if abs(dx) <= 1:
        y = FLOOR_Y + 27 + int(round((1 - dx * dx) ** 0.5 * 6))
        px(x, y, (40, 52, 84))
        px(x, 2 * (FLOOR_Y + 27) - y, (40, 52, 84))

# ------------------------------------------------------------------ decay
# fallen banner on the floor
for k in range(20):
    rect(52 + k, FLOOR_Y + 14 + k // 6, 53 + k, FLOOR_Y + 19 + k // 6, (32, 52, 104))
text(56, FLOOR_Y + 15, "20", (200, 204, 216))
# warped boards: lifted ridges with shadows
for _ in range(14):
    x, y = rnd.randrange(0, W - 30), rnd.randrange(FLOOR_Y + 12, H - 3)
    w = rnd.randrange(10, 30)
    rect(x, y, x + w, y + 1, (214, 166, 96))
    rect(x + 2, y + 1, x + w + 2, y + 2, (90, 60, 30))
# holes and broken boards
for hx, hy, hw in ((290, 138, 14), (60, 132, 8), (420, 144, 18)):
    rect(hx, hy, hx + hw, hy + 3, (24, 16, 10))
    rect(hx - 2, hy - 1, hx + hw + 2, hy, (120, 84, 40))
    line(hx + 2, hy - 3, hx + 6, hy, (200, 150, 80))
# rubble, ceiling tiles and glass on the floor
for _ in range(140):
    x, y = rnd.randrange(W), rnd.randrange(FLOOR_Y + 2, H)
    c = rnd.choice([(110, 110, 112), (150, 150, 150), (70, 70, 74), (190, 190, 184), (60, 44, 30)])
    rect(x, y, x + rnd.randrange(1, 4), y + rnd.randrange(1, 3), c)
for fx, fy in ((140, FLOOR_Y + 22), (360, FLOOR_Y + 30), (450, FLOOR_Y + 16)):   # fallen panels
    rect(fx, fy, fx + 16, fy + 3, (74, 74, 80))
    rect(fx, fy + 3, fx + 16, fy + 4, (40, 40, 44))
# a dark stain spreading under the bleachers
for _ in range(400):
    x = int(nrng.normal(330, 40))
    y = int(abs(nrng.normal(0, 5))) + FLOOR_Y + 1
    shade(x, y, x + 2, y + 1, 0.72)

# wall decay: soot, water streaks, peeling paint, cracks, holes
for _ in range(60):                                      # soot blooms
    cx, cy = rnd.randrange(W), rnd.randrange(WALL_TOP, FLOOR_Y - 10)
    for _ in range(90):
        x = int(nrng.normal(cx, 7))
        y = int(nrng.normal(cy, 5))
        if WALL_TOP <= y < FLOOR_Y:
            shade(x, y, x + 1, y + 1, 0.82)
for _ in range(40):                                      # water streaks from the roof
    x = rnd.randrange(W)
    y1 = WALL_TOP + rnd.randrange(20, 80)
    shade(x, WALL_TOP, x + 1, y1, 0.86)
    shade(x + 1, WALL_TOP, x + 2, y1 - 8, 0.92)
for _ in range(60):                                      # paint peeled off the navy band
    x, y = rnd.randrange(150, W), rnd.randrange(20, 42)
    if tuple(img[y, x]) == NAVY:
        rect(x, y, x + rnd.randrange(2, 6), y + rnd.randrange(1, 4), (160, 160, 158))
for sx, sy in ((60, 58), (212, 34), (350, 46), (494, 40), (452, 70)):   # cracks
    x, y = sx, sy
    for _ in range(26):
        px(x, y, (90, 90, 92))
        x += rnd.choice([-1, 0, 1])
        y += 1
for hx, hy in ((480, 56), (112, 66)):                    # holes punched through the block
    rect(hx, hy, hx + 9, hy + 6, (30, 28, 30))
    rect(hx - 1, hy + 6, hx + 10, hy + 7, (120, 120, 116))


# ------------------------------------------------------------------ the way to the SAC, caved in
# A plain single doorway with a SAC sign, the roof above it fallen in, and the rubble burying it
# completely: only slivers of black peek out at the top corners until it's dug.
SAC_X0, SAC_X1, SAC_TOP = 576, 610, 72
rect(SAC_X0 - 3, SAC_TOP - 3, SAC_X1 + 3, FLOOR_Y, (84, 84, 88))  # frame
rect(SAC_X0, SAC_TOP, SAC_X1, FLOOR_Y, (22, 20, 24))              # dark beyond
rect(SAC_X0 + 6, SAC_TOP - 13, SAC_X0 + 28, SAC_TOP - 5, (24, 40, 84))   # sign
text(SAC_X0 + 11, SAC_TOP - 11, "SAC", (220, 222, 230))
line(SAC_X0 + 6, SAC_TOP - 5, SAC_X0 + 10, SAC_TOP - 2, (60, 60, 64))    # hanging off one screw
# the roof over it, gone: sky, and slabs of ceiling hanging down
for y in range(0, WALL_TOP + 6):
    j = rnd.randint(-2, 2)
    rect(536 + j + y // 3, y, 632 + rnd.randint(-2, 2) - y // 4, y + 1, (148, 150, 150))
for sx, sw, drop in ((538, 20, 18), (566, 14, 26), (604, 22, 14)):
    for k in range(drop):
        rect(sx + k // 3, WALL_TOP - 2 + k, sx + sw - k // 4, WALL_TOP - 1 + k, (96, 96, 100) if k % 4 else (120, 120, 124))
    rect(sx + drop // 3, WALL_TOP - 2 + drop, sx + sw - drop // 4, WALL_TOP + drop, (60, 60, 64))
for k in range(30):                                               # rebar poking out
    px(580 + k // 2, WALL_TOP + 2 + k, (120, 70, 40))
    px(612 - k // 3, WALL_TOP + 4 + k, (110, 64, 36))
# the heap: chunks piled back to front, tallest in front of the doorway
def heap_h(x):
    return max(0.0, 52 * (1 - ((x - 592) / 64) ** 2))
chunks = []
# packed rubble filling the doorway itself, up to just under the lintel; the two top corners
# are left open a few pixels so a little black shows
for _ in range(260):
    x = rnd.uniform(SAC_X0 + 2, SAC_X1 - 2)
    edge = min(x - SAC_X0, SAC_X1 - x)
    lift = 0 if edge > 7 else (7 - edge) * 0.9
    chunks.append((rnd.uniform(SAC_TOP + 1 + lift, FLOOR_Y - 2), x))
for _ in range(420):
    x = rnd.uniform(522, 640)
    top = FLOOR_Y + 8 - heap_h(x) * rnd.uniform(0.15, 1.0)
    chunks.append((top, x))
chunks.sort()
for top, x in chunks:
    inside = SAC_X0 < x < SAC_X1 and top < 92
    w = rnd.randint(3, 6) if inside else rnd.randint(4, 12)
    h = rnd.randint(3, 8)
    tone = rnd.choice([(150, 150, 148), (128, 128, 128), (170, 168, 160), (110, 108, 104), (188, 188, 182), (96, 90, 84)])
    x0, y0 = int(x - w / 2), int(top)
    rect(x0, y0, x0 + w, y0 + h, tone)
    rect(x0, y0, x0 + w, y0 + 1, tuple(min(255, c + 30) for c in tone))      # lit top
    rect(x0, y0 + h - 1, x0 + w, y0 + h, (40, 40, 44))                         # shadow under
    if tone == (188, 188, 182) and rnd.random() < 0.6:                       # a chunk of block wall
        rect(x0 + w // 2, y0 + 1, x0 + w // 2 + 1, y0 + h - 1, (160, 160, 154))
for _ in range(10):                                               # rebar and a bent pipe
    x = rnd.randint(540, 636)
    y = int(FLOOR_Y + 6 - heap_h(x) * rnd.uniform(0.3, 0.9))
    line(x, y, x + rnd.randint(-8, 8), y - rnd.randint(4, 10), (118, 68, 38))
line(560, 100, 600, 74, (90, 94, 100))
line(560, 101, 600, 75, (64, 68, 74))
for _ in range(160):                                              # grit spilling over the floor
    x = int(nrng.normal(592, 40))
    y = rnd.randrange(FLOOR_Y + 2, H)
    rect(x, y, x + rnd.randint(1, 3), y + 1, rnd.choice([(140, 140, 138), (110, 108, 104), (170, 168, 160)]))

# ------------------------------------------------------------------ light
light = np.full((H, W), 0.8)
yy, xx = np.mgrid[0:H, 0:W]
light *= 0.62 + 0.38 * np.clip((yy - 4) / 60, 0, 1)                  # darker up top
light *= 0.78 + 0.22 * np.cos((xx - 300) / W * 2.2) ** 2              # darker toward the ends
for hx, hw in ROOF_HOLES:                                             # shafts of daylight
    cx = hx + hw / 2
    beam = np.clip(1 - np.abs(xx - (cx + (yy - 10) * 0.35)) / (hw * 0.9 + yy * 0.05), 0, 1)
    light += 0.32 * beam * (yy > WALL_TOP - 4)
door = np.clip(1 - np.hypot((xx - 478) / 50, (yy - 118) / 26), 0, 1)  # spill from the open door
light += 0.4 * door
out = np.clip(img * light[..., None] * np.array([0.96, 0.96, 1.0]), 0, 255).astype(np.uint8)

im = Image.fromarray(out, "RGB").quantize(colors=64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
dest = ROOT / "assets" / "gssm" / "bg_gym.png"
im.save(dest)
print("wrote", dest)

# The crack dug through the bottom of the heap: dark, ragged, a few stones pushed out to the sides.
HOLE_AT = (580, 92)
hw, hh = 26, 22
hole = np.zeros((hh, hw, 4), np.uint8)
hr = random.Random(5)
for y in range(hh):
    t = y / (hh - 1)
    half = 3 + 7 * min(1.0, t * 1.6) + hr.uniform(-1, 1)
    cx = hw / 2 + hr.uniform(-0.6, 0.6)
    for x in range(hw):
        d = abs(x - cx)
        if d <= half:
            k = 1 - d / (half + 1)
            hole[y, x] = (int(10 + 10 * (1 - k)), int(8 + 8 * (1 - k)), int(12 + 8 * (1 - k)), 255)
        elif d <= half + 1.5:
            hole[y, x] = (70, 70, 72, 255)                     # broken edge
for sx, sy in ((1, 14), (20, 15), (3, 18), (22, 18)):          # stones shoved aside
    hole[sy:sy + 2, sx:sx + 3] = (160, 160, 156, 255)
    hole[sy + 2, sx:sx + 3] = (50, 50, 54, 255)
hdest = ROOT / "assets" / "gssm" / "gym_rubble_hole.png"
Image.fromarray(hole, "RGBA").save(hdest)
print("wrote", hdest, "at", HOLE_AT)
