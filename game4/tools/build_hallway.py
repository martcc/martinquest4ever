"""Draws assets/gssm/source/bg_west_hall_704.png: the collapsed Vishnu hallway, 704 x 150 pixel art (shown 4x, 2816 wide).
Then run tools/join_hall_office.py, which joins it to the main office as one room (bg_west_hall.png, 1332 wide).
Built from the school's tour video ("The Candid GSSM": the hall at 0:21-0:25, the caf at 1:35-1:50, the
lobby at 2:14-2:22) and Martin's caf photos, all in
MartinQuest4Ever_Handoff/2_project_files/hallway/video_ref.

The hall as it was: glossy off-white tile with brown bands, white walls with a black baseboard, red-brick
pilasters every bay, mustard yellow and teal accent walls, a drop ceiling. Now the ceiling and the
walls have come down along the whole hall: rubble buries every room but one, the NURSE'S OFFICE (a door
with a little green cross and a paler patch where her name plate was). Near the end the hall opens into the CAF
(tan and maroon walls, black grid ceiling, brick half walls, grey tables), and past the last pilaster is
the MAIN OFFICE lobby (pale blue walls, navy band, front desk; modelled normally, darkened in the game
later). The gym is off the left edge (the level's edge glow). No text anywhere.

No power: every ceiling light is dead. The only light is daylight through the courtyard windows behind
the camera, so the window frames are cast onto the floor and up the wall and rubble in slanted panes.

Things in data/gssm_level.json line up with it (bg x = level x / 4): gym edge 17, loose
ceiling tile 250, nurse's office 400, Vishnu's spot 530 (his own sprite), caf opening 586, main office 670.
Run from game4/:  python tools/build_hallway.py
The torchlit version (normal light, shown in a circle round Sanjeev's torch):
  HALL_AMBIENT=1 HALL_SUN=1 HALL_DEST=assets/gssm/source/bg_west_hall_lit_704.png python tools/build_hallway.py
"""
import os
from pathlib import Path
import random
import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
W, H = 704, 150
CEIL, FLOOR_Y, FEET = 16, 112, 134
rnd = random.Random(21)
nrng = np.random.default_rng(21)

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


FONT = {
    "A": "010101111101101", "E": "111100110100111", "N": "110101101101101", "P": "110101110100100",
    "R": "110101110101101", "S": "011100010001110", "T": "111010010010010", "U": "101101101101111",
    "Y": "101101010010010",
}


def text(x, y, s, col, gap=1):
    for ch in s:
        for i, b in enumerate(FONT[ch]):
            if b == "1":
                px(x + i % 3, y + i // 3, col)
        x += 3 + gap
    return x


# ------------------------------------------------------------------ layout
NURSE_X = 400
CAF0, CAF1, CAF_TOP = 556, 616, 34            # the opening into the cafeteria
LOBBY_X = 628                                 # the hall ends; the main office lobby from here
PILASTERS = [70, 150, 230, 304, 366, 446, 520, CAF0 - 9, CAF1, LOBBY_X - 9]
PIL_W = 9
YELLOW = (196, 160, 52)
TEAL = (30, 150, 162)
ACCENT = {(230, 304): YELLOW, (446, 520): TEAL}
WHITE = (222, 220, 210)
BRICK = (150, 72, 52)

# ------------------------------------------------------------------ ceiling: drop tiles, all dark
rect(0, 0, W, CEIL, (186, 186, 180))
for x in range(0, W, 12):
    rect(x, 0, x + 1, CEIL, (140, 140, 136))
for y in (5, 11):
    rect(0, y, W, y + 1, (140, 140, 136))
rect(0, CEIL - 2, W, CEIL, (112, 112, 108))
for x in range(20, LOBBY_X - 10, 48):          # dead light panels, some hanging by a wire
    rect(x, 5, x + 13, 11, (96, 98, 102))
    rect(x + 1, 6, x + 12, 7, (120, 122, 126))
    if rnd.random() < 0.35:
        line(x + 2, 11, x + 4, 20, (60, 60, 64))
        line(x + 4, 20, x + 14, 24, (96, 98, 102))
        line(x + 4, 21, x + 14, 25, (70, 72, 76))

# ------------------------------------------------------------------ walls (what still stands behind the rubble)
rect(0, CEIL, LOBBY_X, FLOOR_Y, WHITE)
for (a, b), col in ACCENT.items():
    rect(a + PIL_W, CEIL, b, FLOOR_Y, col)
for _ in range(1200):
    x, y = rnd.randrange(LOBBY_X), rnd.randrange(CEIL, FLOOR_Y)
    shade(x, y, x + 1, y + rnd.randrange(2, 6), rnd.uniform(0.95, 1.03))
rect(0, FLOOR_Y - 3, LOBBY_X, FLOOR_Y, (24, 24, 26))


def pilaster(x, y_top=CEIL):
    rect(x - 1, y_top, x + PIL_W + 1, FLOOR_Y, (110, 52, 38))
    rect(x, y_top, x + PIL_W, FLOOR_Y, BRICK)
    for y in range(y_top, FLOOR_Y):
        r = (y - CEIL) // 3
        if (y - CEIL) % 3 == 2:
            rect(x, y, x + PIL_W, y + 1, (178, 150, 130))
        else:
            jx = x + (4 if r % 2 else 1)
            px(jx, y, (178, 150, 130))
            px(jx + 5 if jx + 5 < x + PIL_W else jx - 3, y, (178, 150, 130))
    for _ in range(30):
        bx, by = rnd.randrange(x, x + PIL_W - 2), rnd.randrange(y_top, FLOOR_Y - 2, 3)
        shade(bx, by, bx + 3, by + 2, rnd.uniform(0.82, 1.1))
    rect(x + PIL_W, y_top, x + PIL_W + 1, FLOOR_Y, (90, 42, 30))


for x in PILASTERS:
    pilaster(x)

# ------------------------------------------------------------------ the cafeteria, through the opening
def cafeteria():
    x0, x1 = CAF0, CAF1
    rect(x0, CAF_TOP, x1, FLOOR_Y + 2, (196, 150, 100))                # tan back wall
    rect(x0, CAF_TOP, x1, CAF_TOP + 12, (30, 30, 34))                  # black grid ceiling
    for gx in range(x0, x1, 6):
        rect(gx, CAF_TOP, gx + 1, CAF_TOP + 12, (70, 70, 74))
    for gy in range(CAF_TOP + 3, CAF_TOP + 12, 4):
        rect(x0, gy, x1, gy + 1, (70, 70, 74))
    rect(x0 + 18, CAF_TOP + 9, x0 + 44, CAF_TOP + 13, (214, 212, 204))  # round soffit, edge on
    rect(x0 + 34, CAF_TOP + 12, x1, FLOOR_Y - 20, (128, 44, 40))       # maroon accent wall
    rect(x0 + 6, CAF_TOP + 22, x0 + 30, FLOOR_Y - 26, (96, 104, 110))  # the caf's own far windows, dim (it's lit from the hall)
    for wx in range(x0 + 6, x0 + 31, 8):
        rect(wx, CAF_TOP + 22, wx + 1, FLOOR_Y - 26, (60, 60, 64))
    rect(x0 + 6, CAF_TOP + 36, x0 + 30, CAF_TOP + 37, (60, 60, 64))
    rect(x0 + 26, CAF_TOP + 13, x0 + 33, FLOOR_Y - 4, (210, 208, 200)) # white round column
    rect(x0 + 31, CAF_TOP + 13, x0 + 33, FLOOR_Y - 4, (170, 168, 160))
    rect(x0, FLOOR_Y - 4, x1, FLOOR_Y + 2, (200, 196, 186))            # terrazzo floor inside
    # rows of grey tables (Martin: "it's a cafeteria"). Back rows are smaller, higher and a touch
    # paler; the front one with its single chair is the one he liked, kept as it was.
    def table(tx, foot, w, legh, top, leg):
        ty = foot - legh - 2
        rect(tx, ty, tx + w, ty + 2, top)
        rect(tx + 1, ty + 2, tx + 2, foot, leg)
        rect(tx + w - 2, ty + 2, tx + w - 1, foot, leg)
    for tx in (x0 + 4, x0 + 17):                                        # far row
        table(tx, FLOOR_Y - 3, 11, 5, (168, 170, 172), (70, 70, 74))
    for tx in (x0 + 10,):                                               # middle row
        table(tx, FLOOR_Y - 1, 14, 6, (158, 162, 166), (54, 54, 58))
    for tx, foot, lh in ((x0 + 46, FLOOR_Y - 5, 7), (x0 + 36, FLOOR_Y - 4, 6)):   # right side, behind his table
        table(tx, foot, 12, lh, (166, 168, 170), (66, 66, 70))
    table(x0 + 41, FLOOR_Y - 2, 14, 5, (158, 162, 166), (54, 54, 58))
    table(x0 + 1, FLOOR_Y + 2, 18, 8, (150, 154, 158), (40, 40, 44))    # front row
    tx, ty = x0 + 36, FLOOR_Y - 10                                      # the front table he liked
    rect(tx, ty, tx + 20, ty + 2, (150, 154, 158))
    rect(tx + 2, ty + 2, tx + 3, ty + 10, (40, 40, 44))
    rect(tx + 17, ty + 2, tx + 18, ty + 10, (40, 40, 44))
    cx = tx + 22                                                        # one chair (the left one removed, Martin)
    rect(cx, ty - 4, cx + 2, ty + 10, (28, 28, 32))
    rect(cx, ty + 3, cx + 5, ty + 4, (28, 28, 32))
    rect(x0 - 1, CAF_TOP - 3, x1 + 1, CAF_TOP, (84, 84, 88))           # the opening's frame


cafeteria()

# ------------------------------------------------------------------ the main office lobby (modelled normally)
LOBBY_BLUE = (150, 178, 202)
rect(LOBBY_X, 0, W, CEIL, (214, 214, 208))
rect(LOBBY_X, CEIL - 1, W, CEIL, (170, 170, 166))
for x in range(LOBBY_X + 6, W, 16):
    rect(x, 6, x + 4, 9, (150, 150, 146))                             # can lights, off
rect(LOBBY_X, CEIL, W, FLOOR_Y, LOBBY_BLUE)
rect(LOBBY_X, CEIL, W, CEIL + 9, (30, 48, 120))                       # navy band
rect(LOBBY_X, FLOOR_Y - 3, W, FLOOR_Y, (50, 56, 74))
pilaster(662)                                                          # the brick column
rect(670, CEIL + 13, 698, CEIL + 24, (24, 128, 140))                  # the teal banner, blank now
rect(670, CEIL + 13, 698, CEIL + 14, (60, 170, 180))
for k in range(6):
    px(696 - k % 2, CEIL + 24 + k, (24, 128, 140))
# the office doorway (0:20 in the tour): a glass-panelled door standing open on a yellow room
rect(632, 48, 658, FLOOR_Y, (84, 84, 88))                             # frame
rect(634, 50, 656, FLOOR_Y, (214, 196, 96))                           # the yellow office inside
rect(634, 50, 640, FLOOR_Y, (150, 160, 150))                          # the door, swung open, edge on
rect(635, 56, 639, 80, (170, 190, 196))
rect(646, 96, 656, 104, (60, 60, 66))                                 # a chair in there
rect(646, 104, 647, FLOOR_Y, (40, 40, 44))
rect(655, 104, 656, FLOOR_Y, (40, 40, 44))
rect(680, 84, 704, FLOOR_Y, (92, 64, 40))                             # front desk
rect(680, 82, 704, 85, (36, 44, 70))
for x in range(684, 704, 8):
    rect(x, 88, x + 1, FLOOR_Y - 3, (70, 48, 30))

# ------------------------------------------------------------------ the nurse's office door (the one room left)
DOOR_W, DOOR_TOP = 24, 50
nx0 = NURSE_X - DOOR_W // 2
rect(nx0 - 2, DOOR_TOP - 2, nx0 + DOOR_W + 2, FLOOR_Y, (84, 84, 88))
rect(nx0, DOOR_TOP, nx0 + DOOR_W, FLOOR_Y, (156, 108, 58))
for gx in range(nx0 + 2, nx0 + DOOR_W, 4):
    rect(gx, DOOR_TOP + 1, gx + 1, FLOOR_Y - 1, (140, 96, 50))
rect(nx0 + 4, DOOR_TOP + 6, nx0 + 8, DOOR_TOP + 30, (24, 26, 30))     # narrow window, dark inside
rect(nx0 + 4, DOOR_TOP + 6, nx0 + 8, DOOR_TOP + 7, (150, 160, 170))
rect(nx0 + DOOR_W - 6, 84, nx0 + DOOR_W - 2, 86, (190, 190, 182))     # lever handle
cx, cy = nx0 + 15, DOOR_TOP + 9                                       # the little green cross
rect(cx - 1, cy - 3, cx + 2, cy + 4, (40, 160, 70))
rect(cx - 3, cy - 1, cx + 4, cy + 2, (40, 160, 70))
rect(nx0 + 11, DOOR_TOP + 14, nx0 + 20, DOOR_TOP + 19, (166, 120, 70))  # cleaner patch where the plate was
for sx, sy in ((nx0 + 12, DOOR_TOP + 16), (nx0 + 18, DOOR_TOP + 16)):  # its screw holes
    px(sx, sy, (60, 44, 30))

# ------------------------------------------------------------------ floor: glossy tile
TILE = np.array([196, 196, 190])
rect(0, FLOOR_Y, LOBBY_X, H, TILE)
for y in range(FLOOR_Y, H):
    rect(0, y, LOBBY_X, y + 1, TILE * (0.9 + 0.1 * (y - FLOOR_Y) / (H - FLOOR_Y)))
for _ in range(2400):
    x, y = rnd.randrange(LOBBY_X), rnd.randrange(FLOOR_Y, H)
    px(x, y, rnd.choice([(182, 182, 178), (206, 206, 200), (172, 172, 168)]))
for y in (FLOOR_Y + 6, FLOOR_Y + 15, FLOOR_Y + 27):
    rect(0, y, LOBBY_X, y + 1, (176, 176, 170))
for x in range(0, LOBBY_X, 14):
    line(x, FLOOR_Y, x - 6, H, (182, 182, 176))
rect(0, FLOOR_Y, LOBBY_X, FLOOR_Y + 3, (70, 70, 72))
for x in PILASTERS[:-1]:
    if CAF0 - 10 <= x <= CAF1:
        continue
    for y in range(FLOOR_Y, H):
        k = (y - FLOOR_Y) * 0.22
        rect(x - k, y, x + PIL_W - k * 0.6, y + 1, (118, 74, 58))
rect(LOBBY_X, FLOOR_Y, W, H, (214, 214, 210))                          # lobby floor
rect(LOBBY_X, FLOOR_Y + 14, W, FLOOR_Y + 19, (60, 64, 72))

# ------------------------------------------------------------------ wall and ceiling decay (under the rubble)
for _ in range(60):
    cx_, cy_ = rnd.randrange(LOBBY_X), rnd.randrange(0, FLOOR_Y - 10)
    for _ in range(80):
        x = int(nrng.normal(cx_, 8))
        y = int(nrng.normal(cy_, 5))
        if 0 <= y < FLOOR_Y and x < LOBBY_X:
            shade(x, y, x + 1, y + 1, 0.8)
for _ in range(40):
    x = rnd.randrange(LOBBY_X)
    shade(x, CEIL, x + 1, CEIL + rnd.randrange(10, 70), 0.86)
for _ in range(34):
    (a, b), col = rnd.choice(list(ACCENT.items()))
    x, y = rnd.randrange(a + PIL_W, b - 4), rnd.randrange(CEIL, FLOOR_Y - 6)
    rect(x, y, x + rnd.randrange(2, 7), y + rnd.randrange(1, 3), (176, 172, 160))

# ------------------------------------------------------------------ the collapse
# Where the ceiling has come down: holes into the dark plenum above, slabs and grid hanging.
HOLES = [(20, 60), (96, 140), (176, 224), (262, 300), (318, 362), (430, 470), (500, 548)]
for hx0, hx1 in HOLES:
    for y in range(0, CEIL + 4):
        j0, j1 = rnd.randint(-2, 2), rnd.randint(-2, 2)
        rect(hx0 + j0 + y // 4, y, hx1 + j1 - y // 4, y + 1, (20, 18, 20))
    for _ in range(3):                                                 # ducts and pipes up there
        dy = rnd.randrange(2, 9)
        rect(hx0 + 4, dy, hx1 - 4, dy + 2, (70, 72, 76))
    for _ in range(rnd.randint(2, 4)):                                 # slabs and T-bar hanging down
        sx = rnd.randrange(hx0, hx1 - 8)
        drop = rnd.randrange(8, 22)
        tone = rnd.choice([(150, 150, 144), (176, 176, 170), (120, 120, 116)])
        for k in range(drop):
            rect(sx + k // 4, CEIL - 3 + k, sx + 8 + k // 3, CEIL - 2 + k, tone)
        line(sx - 2, CEIL - 1, sx + 10, CEIL + drop + 2, (150, 150, 150))
        rect(sx + drop // 4, CEIL - 3 + drop, sx + 8 + drop // 3, CEIL - 1 + drop, (60, 60, 62))
    for _ in range(3):                                                 # wires
        wx = rnd.randrange(hx0, hx1)
        for k in range(rnd.randrange(10, 26)):
            px(wx + int(2 * np.sin(k / 3)), CEIL + k, (30, 30, 34))


def heap_h(x):
    """How high the rubble stands against the wall at x (0 = clear floor)."""
    h = 70 + 14 * np.sin(x / 23.0) + 10 * np.sin(x / 9.0 + 1.3)
    if x >= LOBBY_X - 8:
        return 0.0
    for c0, c1, slope in ((NURSE_X - 16, NURSE_X + 16, 26), (CAF0, CAF1, 22)):
        if c0 <= x <= c1:
            return 0.0
        d = min(abs(x - c0), abs(x - c1))
        if d < slope:
            h *= d / slope
    if x < 30:                                                         # thins out toward the gym
        h *= 0.55 + 0.45 * x / 30
    return max(0.0, h)


TONES = [(206, 204, 194), (190, 188, 180), (160, 158, 152), (138, 136, 130), (112, 110, 106),
         (150, 72, 52), (178, 176, 168), (96, 94, 92), (170, 168, 160), (124, 122, 118)]
chunks = []
for _ in range(1900):
    x = rnd.uniform(0, LOBBY_X)
    hh = heap_h(x)
    if hh <= 0:
        continue
    top = FLOOR_Y + 4 - hh * rnd.uniform(0.0, 1.0) ** 0.7
    chunks.append((top, x))
chunks.sort()
for top, x in chunks:
    w, h = rnd.randint(6, 16), rnd.randint(4, 10)
    tone = rnd.choice(TONES)
    for (a, b), col in ACCENT.items():                                 # painted chunks from those walls
        if a <= x <= b + 6 and rnd.random() < 0.35:
            tone = col
    x0, y0 = int(x - w / 2), int(top)
    rect(x0, y0, x0 + w, y0 + h, tone)
    rect(x0, y0, x0 + w, y0 + 1, tuple(min(255, c + 26) for c in tone))
    rect(x0, y0 + h - 1, x0 + w, y0 + h, (34, 34, 36))
    if tone in ((150, 72, 52), (128, 62, 46)) and w > 5:              # brick courses
        rect(x0, y0 + h // 2, x0 + w, y0 + h // 2 + 1, (178, 150, 130))
    if rnd.random() < 0.08:                                            # dark gaps between chunks
        rect(x0 + 1, y0 + h, x0 + w - 1, y0 + h + 2, (24, 22, 24))
# slabs of wall and ceiling leaning out of the heap, rebar and bent T-bar
for _ in range(26):
    x = rnd.uniform(10, LOBBY_X - 20)
    hh = heap_h(x)
    if hh < 20:
        continue
    y = FLOOR_Y + 2 - hh * rnd.uniform(0.3, 0.8)
    ln, ang = rnd.randint(12, 26), rnd.uniform(-1.0, 1.0)
    tone = rnd.choice([(196, 194, 186), (160, 158, 152), (176, 176, 170)])
    for k in range(ln):
        xx, yy = x + k * np.cos(ang), y - k * np.sin(ang) * 0.6
        rect(xx, yy, xx + 2, yy + 5, tone)
        px(xx, yy + 5, (40, 40, 42))
for _ in range(40):
    x = rnd.uniform(0, LOBBY_X)
    hh = heap_h(x)
    if hh < 10:
        continue
    y = int(FLOOR_Y + 4 - hh * rnd.uniform(0.2, 0.9))
    line(x, y, x + rnd.randint(-9, 9), y - rnd.randint(4, 12), rnd.choice([(118, 68, 38), (150, 150, 150)]))
# grit and small bits spilling onto the floor in front of the heaps
for _ in range(900):
    x = rnd.uniform(0, LOBBY_X)
    if heap_h(x) <= 0 and rnd.random() < 0.8:
        continue
    y = FLOOR_Y + 3 + int(abs(nrng.normal(0, 5)))
    rect(x, y, x + rnd.randint(1, 3), y + 1, rnd.choice([(150, 150, 146), (110, 108, 104), (190, 188, 180), (130, 64, 48)]))

# floor mess along the walking line
for _ in range(160):
    x, y = rnd.randrange(LOBBY_X), rnd.randrange(FLOOR_Y + 8, H)
    c = rnd.choice([(120, 120, 118), (160, 160, 156), (80, 76, 74), (210, 210, 204), (130, 64, 48)])
    rect(x, y, x + rnd.randrange(1, 4), y + rnd.randrange(1, 3), c)
for _ in range(10):                                                    # fallen ceiling tiles
    x, y = rnd.randrange(LOBBY_X - 12), rnd.randrange(FLOOR_Y + 10, H - 5)
    rect(x, y, x + 12, y + 3, (176, 176, 170))
    rect(x, y + 3, x + 12, y + 4, (100, 100, 98))
for _ in range(1600):                                                  # grime
    x = rnd.randrange(LOBBY_X)
    y = FLOOR_Y + int(abs(nrng.normal(0, 10)))
    shade(x, y, x + rnd.randrange(1, 4), y + 1, rnd.uniform(0.78, 0.94))

# ------------------------------------------------------------------ the bodies (stand-ins; the real corpses are being designed separately)
SKIN = {"tobin": (206, 160, 124), "varun": (140, 92, 60), "vishnu": (120, 80, 52)}
CLOTHES = {"tobin": ((60, 90, 140), (50, 50, 60)), "varun": ((150, 40, 40), (70, 72, 90)),
           "vishnu": ((70, 120, 70), (40, 40, 50))}


def body(x, who, head_left=True):
    """A body lying on its back, side on, about 50 px long (the party stands about 52 px tall), with a
    pool of blood under it. Round shapes and a dark outline like the sprites; mirrored for head-right."""
    skin = SKIN[who]
    shirt, pants = CLOTHES[who]
    s = -1 if head_left else 1
    y = FEET - 1
    for _ in range(520):
        bx = int(nrng.normal(x + s * 10, 15))
        by = int(abs(nrng.normal(0, 2.6))) + y
        px(bx, by, rnd.choice([(110, 16, 16), (90, 10, 12), (128, 24, 20)]))
    lite = lambda c, k: tuple(min(255, v + k) for v in c)
    dark = lambda c, k=0.62: tuple(int(v * k) for v in c)
    CW, CH, OX, OY = 64, 26, 30, 22
    cv = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
    d = ImageDraw.Draw(cv)
    P = lambda a, b: (OX + a, OY + b)
    d.line([P(0, -3), P(19, -2)], fill=dark(pants, 0.75) + (255,), width=4)
    d.rectangle([P(19, -5), P(22, -1)], fill=(30, 28, 28, 255))
    d.line([P(0, -4), P(9, -10), P(17, -3)], fill=pants + (255,), width=5, joint="curve")
    d.rectangle([P(16, -6), P(20, -1)], fill=(30, 28, 28, 255))
    d.line([P(16, -1), P(20, -1)], fill=(196, 196, 190, 255))
    d.rounded_rectangle([P(-17, -9), P(1, -1)], radius=3, fill=shirt + (255,))
    d.line([P(-17, -8), P(0, -8)], fill=lite(shirt, 38) + (255,))
    d.line([P(-12, -6), P(-4, -4), P(1, -6)], fill=dark(shirt, 0.8) + (255,), width=2)
    d.ellipse([P(0, -8), P(3, -5)], fill=skin + (255,))
    d.line([P(-14, -2), P(-24, 0), P(-31, -1)], fill=shirt + (255,), width=3)
    d.ellipse([P(-30, -2), P(-27, 1)], fill=skin + (255,))
    d.rectangle([P(-20, -6), P(-17, -3)], fill=dark(skin, 0.85) + (255,))
    d.ellipse([P(-27, -11), P(-18, -2)], fill=skin + (255,))
    d.pieslice([P(-28, -12), P(-17, -1)], 150, 300, fill=(28, 22, 20, 255))
    d.point([P(-21, -7)], fill=(40, 26, 22, 255))
    d.line([P(-22, -4), P(-20, -4)], fill=dark(skin) + (255,))
    a = np.array(cv)
    m = a[..., 3] > 0
    grow = m.copy()
    grow[1:] |= m[:-1]; grow[:-1] |= m[1:]; grow[:, 1:] |= m[:, :-1]; grow[:, :-1] |= m[:, 1:]
    a[grow & ~m] = (34, 22, 22, 255)
    ox = OX
    if not head_left:
        a = a[:, ::-1]
        ox = CW - 1 - OX
    for yy in range(CH):
        for xx in range(CW):
            if a[yy, xx, 3]:
                px(x - ox + xx, y - OY + yy, tuple(int(v) for v in a[yy, xx, :3]))
    for _ in range(30):
        bx = x + s * rnd.randint(2, 14)
        by = y - rnd.randint(1, 4)
        if tuple(img[by, bx]) == shirt:
            px(bx, by, (110, 20, 18))


# Only Vishnu lies in this hall now, just before the caf opening (level x 2120). His corpse is its own
# sprite, made separately, so the floor there is left clear. body() stays for stand-ins.

# ------------------------------------------------------------------ the main office, seen from the hall
# The hall's last stretch IS the start of the main office: copy its first columns from bg_rotunda.png
# (tools/build_main_office.py; build that first) so the two line up when you walk through.
_office = np.array(Image.open(ROOT / "assets" / "gssm" / "bg_rotunda.png").convert("RGB"), np.int16)
img[:, LOBBY_X:] = _office[:, :W - LOBBY_X]
# the hall's last pier and the office's first pillar are one brick pillar: one front, flush with the office
# blocks (same top and foot), and its side face turned toward the hall so it reads as solid
_OT, _OBB, _OCEIL = 11, FLOOR_Y + 10, 16
PF0 = LOBBY_X - 9                                                      # the pillar's front runs PF0 .. LOBBY_X + 10
img[_OT:_OBB, PF0:LOBBY_X] = _office[_OT:_OBB, 1:10]
for x in range(PF0 - 8, PF0):                                          # its side face, running back to the wall
    f = (PF0 - x) / 8
    top = int(_OT + (_OCEIL - _OT) * f)
    bot = int(_OBB + (FLOOR_Y - _OBB) * f)
    ncour = (_OBB - _OT) / 3.0                                         # the same brick courses as the front, in perspective
    k = PF0 - 1 - x
    for y in range(top, bot):
        v = (y - top) / max(1, bot - top) * ncour
        course, frac = int(v), v - int(v)
        if frac > 0.68:
            col = (163, 135, 113)                                      # mortar course
        elif (k + 2 * (course % 2)) % 4 == 0:
            col = (163, 135, 113)                                      # staggered head joint
        else:
            col = (139, 64, 45) if (course * 7 + k // 4) % 5 else (112, 52, 36)
        img[y, x] = tuple(int(cc * 0.62) for cc in col)
# ------------------------------------------------------------------ light: daylight from the courtyard windows behind the camera
# Ambient is dark (no power). Each window bay casts one clean slanted patch of light onto the floor and
# up the wall and the rubble (no frame bars in it, Martin's call), with dark gaps between the bays.
AMBIENT = float(os.environ.get("HALL_AMBIENT", 0.10))   # how dark the hall is outside the window light
SUN = float(os.environ.get("HALL_SUN", 0.8))            # how bright the window light is
light = np.full((H, W), AMBIENT)
yy, xx = np.mgrid[0:H, 0:W]
SLANT = 0.32                                  # the patches lean right as they climb
WIN_TOP = 46                                  # how far up the wall the light reaches
BAY, PATCH = 104, 55                          # bay spacing; width of each window's light
# The bays are set so the LAST window's light falls square on the caf opening (that's why you can see
# into the caf); nothing reaches past it, so the main office end stays in the dark.
LAST_BAY = CAF0 - 30                          # mid-height of the opening is ~30 px right of the floor foot
for bx in range(LAST_BAY - 6 * BAY, LAST_BAY + 1, BAY):
    width = PATCH + (CAF1 - CAF0 - PATCH + 4 if bx == LAST_BAY else 0)
    for y in range(WIN_TOP, H):
        sh = (H - y) * SLANT
        if y < FLOOR_Y:                       # up on the wall the patch jumps where the plane turns
            sh += 6
        a, b = int(bx + sh), int(bx + width + sh)
        light[y, max(0, a):max(0, min(LOBBY_X, b))] = SUN
soft = light.copy()
soft[:, 1:-1] = (light[:, :-2] + 2 * light[:, 1:-1] + light[:, 2:]) / 4
light = soft
light *= 0.86 + 0.14 * np.clip((yy - WIN_TOP) / 60, 0, 1)           # dimmer up high
light[:WIN_TOP] *= 0.85
light[:, LOBBY_X:] = AMBIENT * 0.9                                     # the office end: no windows, dark
PILLAR = min(1.0, AMBIENT * 1.3)                                                 # the shared pillar: in the shade like the hall end, no glow
light[_OT:_OBB, PF0:LOBBY_X + 10] = PILLAR
for x in range(PF0 - 8, PF0):
    f = (PF0 - x) / 8
    light[int(_OT + (_OCEIL - _OT) * f):int(_OBB + (FLOOR_Y - _OBB) * f), x] = PILLAR
out = np.clip(img * light[..., None] * np.array([1.0, 0.98, 0.95]), 0, 255).astype(np.uint8)

im = Image.fromarray(out, "RGB").quantize(colors=96, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
dest = Path(os.environ.get("HALL_DEST", ROOT / "assets" / "gssm" / "source" / "bg_west_hall_704.png"))
np.save(os.environ.get("HALL_LIGHT_OUT", "/tmp/hall_light.npy"), light) if os.environ.get("HALL_LIGHT_OUT") else None
im.save(dest)
print("wrote", dest)
