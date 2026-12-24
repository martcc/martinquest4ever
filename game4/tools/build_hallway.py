"""Draws assets/gssm/bg_west_hall.png: the ruined Vishnu hallway, 704 x 150 pixel art (shown 4x, 2816 wide).
Built from the school's tour video ("The Candid GSSM", 0:21-0:25, frames in
MartinQuest4Ever_Handoff/2_project_files/hallway/video_ref): a long hall of glossy off-white tile,
white walls with a black baseboard, red-brick pilasters every bay with a brown tile band running
across the floor under each one, painted accent walls (mustard yellow, teal with a sponsor sign),
rows of framed photos, plain wooden classroom doors with a narrow window, a steel water fountain,
a drop ceiling of white tiles and light panels, and the blue lobby (the rotunda) opening up at the
far end. The view looks square at the wall with the doors, like the gym.
Then it's wrecked: soot, scorch marks, peeled paint, fallen ceiling tiles, dead lights, crooked and
fallen frames, glass, blood where Tobin, Varun and Vishnu lie.

Things in data/gssm_level.json line up with it (bg x = level x / 4): gym door 37, locker room 130,
Tobin 195, computer lab 260, Varun 332, robotics 405, Vishnu 482, caf 565, loose ceiling tile 620,
rotunda 670.
Run from game4/:  python tools/build_hallway.py
"""
from pathlib import Path
import random
import numpy as np
from PIL import Image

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
    "A": "010101111101101", "B": "110101110101110", "C": "011100100100011", "D": "110101101101110",
    "E": "111100110100111", "F": "111100110100100", "G": "011100101101011", "H": "101101111101101",
    "I": "111010010010111", "K": "101101110101101", "L": "100100100100111", "M": "101111111101101",
    "N": "110101101101101", "O": "010101101101010", "P": "110101110100100", "R": "110101110101101",
    "S": "011100010001110", "T": "111010010010010", "U": "101101101101111", "V": "101101101101010",
    "X": "101101010101101", "Y": "101101010010010", "W": "101101111111101", "0": "111101101101111",
    "1": "010110010010111", "2": "110001010100111", " ": "000000000000000",
}


def text(x, y, s, col, gap=1):
    for ch in s:
        for i, b in enumerate(FONT[ch]):
            if b == "1":
                px(x + i % 3, y + i // 3, col)
        x += 3 + gap
    return x


def text_w(s, gap=1):
    return len(s) * (3 + gap) - gap


# ------------------------------------------------------------------ layout
DOORS = {"gym": 37, "locker": 130, "lab": 260, "robotics": 405, "caf": 565}
ROTUNDA_X = 652                 # the hall opens into the lobby from here on
PILASTERS = [84, 178, 304, 366, 446, 520, 610, ROTUNDA_X - 6]
PIL_W = 9
YELLOW = (196, 160, 52)
TEAL = (30, 150, 162)
ACCENT = {(178, 304): YELLOW, (366, 446): TEAL}      # bays painted an accent colour
WHITE = (222, 220, 210)

# ------------------------------------------------------------------ ceiling: drop tiles and light panels
rect(0, 0, W, CEIL, (196, 196, 190))
for x in range(0, W, 12):                           # tile grid
    rect(x, 0, x + 1, CEIL, (150, 150, 146))
for y in (5, 11):
    rect(0, y, W, y + 1, (150, 150, 146))
rect(0, CEIL - 2, W, CEIL, (120, 120, 116))         # where the ceiling meets the wall
LIGHTS = []
for x in range(20, ROTUNDA_X - 10, 48):
    dead = rnd.random() < 0.45
    LIGHTS.append((x + 6, dead))
    rect(x, 5, x + 13, 11, (90, 92, 96) if dead else (250, 250, 240))
    rect(x, 5, x + 13, 6, (130, 132, 136))
    if dead and rnd.random() < 0.5:                 # cover hanging open
        line(x, 11, x + 5, 15, (150, 150, 146))
# missing ceiling tiles: dark plenum, wires and duct
MISSING = [(48, 0), (156, 6), (288, 0), (420, 6), (492, 0), (588, 0)]
for mx, my in MISSING:
    rect(mx + 1, my + 1, mx + 12, my + 5, (26, 24, 26))
    line(mx + 4, my + 4, mx + 6, my + 11, (40, 40, 44))
# the loose tile over the hidden Power Cell (x 620): pushed up and skewed, a dark crack around it
LT = 614
rect(LT, 6, LT + 12, 11, (40, 38, 40))
rect(LT + 1, 6, LT + 12, 10, (170, 170, 164))
line(LT + 1, 10, LT + 12, 9, (110, 110, 106))
rect(LT + 2, 11, LT + 4, 12, (60, 58, 60))

# ------------------------------------------------------------------ walls
rect(0, CEIL, W, FLOOR_Y, WHITE)
for (a, b), col in ACCENT.items():
    rect(a + PIL_W, CEIL, b, FLOOR_Y, col)
# faint vertical plaster texture
for _ in range(1400):
    x, y = rnd.randrange(W), rnd.randrange(CEIL, FLOOR_Y)
    shade(x, y, x + 1, y + rnd.randrange(2, 6), rnd.uniform(0.95, 1.03))
rect(0, FLOOR_Y - 3, W, FLOOR_Y, (24, 24, 26))     # black rubber baseboard

# the lobby at the far end: pale blue walls, the navy band, brighter
LOBBY_BLUE = (150, 178, 202)
rect(ROTUNDA_X, CEIL, W, FLOOR_Y, LOBBY_BLUE)
rect(ROTUNDA_X, CEIL, W, CEIL + 9, (30, 48, 120))   # navy band
rect(ROTUNDA_X, 0, W, CEIL, (214, 214, 208))       # higher, lighter ceiling
rect(ROTUNDA_X, CEIL - 1, W, CEIL, (170, 170, 166))
for x in range(ROTUNDA_X + 6, W, 16):
    rect(x, 6, x + 4, 9, (255, 255, 240))           # recessed can lights
rect(ROTUNDA_X, FLOOR_Y - 3, W, FLOOR_Y, (50, 56, 74))
# the teal banner hanging in the lobby (torn), and a glimpse of the front desk
rect(670, CEIL + 12, 698, CEIL + 22, (24, 128, 140))
text(673, CEIL + 14, "SMART", (230, 240, 240), gap=1)
for k in range(5):
    px(694 + k % 2, CEIL + 22 + k, (24, 128, 140))
rect(676, 86, 704, FLOOR_Y, (92, 64, 40))           # front desk, wood
rect(676, 84, 704, 87, (36, 44, 70))                # navy counter top
for x in range(680, 704, 8):
    rect(x, 90, x + 1, FLOOR_Y - 3, (70, 48, 30))

# ------------------------------------------------------------------ brick pilasters
BRICK = (150, 72, 52)


def pilaster(x):
    rect(x - 1, CEIL, x + PIL_W + 1, FLOOR_Y, (110, 52, 38))     # shadow edges
    rect(x, CEIL, x + PIL_W, FLOOR_Y, BRICK)
    for y in range(CEIL, FLOOR_Y):
        r = (y - CEIL) // 3
        if (y - CEIL) % 3 == 2:
            rect(x, y, x + PIL_W, y + 1, (178, 150, 130))          # mortar
        else:
            jx = x + (4 if r % 2 else 1)
            px(jx, y, (178, 150, 130))
            px(jx + 5 if jx + 5 < x + PIL_W else jx - 3, y, (178, 150, 130))
    for _ in range(30):                                            # brick-to-brick tone
        bx, by = rnd.randrange(x, x + PIL_W - 2), rnd.randrange(CEIL, FLOOR_Y - 2, 3)
        shade(bx, by, bx + 3, by + 2, rnd.uniform(0.82, 1.1))
    rect(x + PIL_W, CEIL, x + PIL_W + 1, FLOOR_Y, (90, 42, 30))    # side in shadow


for x in PILASTERS:
    pilaster(x)

# ------------------------------------------------------------------ framed photos and plaques
def frame(x, y, w, h, crooked=0):
    for k in range(h):
        off = (k * crooked) // max(1, h)
        rect(x + off, y + k, x + w + off, y + k + 1, (40, 36, 34))
    for k in range(1, h - 1):
        off = (k * crooked) // max(1, h)
        rect(x + 1 + off, y + k, x + w - 1 + off, y + k + 1, (210, 206, 196))
    for k in range(3, h - 3):
        off = (k * crooked) // max(1, h)
        tone = rnd.choice([(80, 110, 120), (120, 100, 70), (90, 120, 80), (70, 70, 90)])
        rect(x + 3 + off, y + k, x + w - 3 + off, y + k + 1, tone)


# the long rows of framed photos on the yellow and white walls (like the tour)
for x in range(192, 244, 13):
    frame(x, 40 + (2 if x % 2 else 0), 10, 9, crooked=rnd.choice([0, 0, 1, -1]))
for x in range(456, 508, 13):
    frame(x, 40, 10, 9, crooked=rnd.choice([0, 0, 1]))
for x in (96, 112):
    frame(x, 34, 11, 13)
frame(318, 38, 12, 15, crooked=2)                   # big one, knocked crooked
frame(534, 40, 10, 9)
frame(586, 40, 9, 12, crooked=-1)

# the sponsor sign on the teal wall
rect(382, 38, 402, 50, (230, 230, 224))
rect(382, 38, 402, 39, (120, 120, 120))
text(385, 42, "DUKE", (40, 70, 140), gap=1)


# ------------------------------------------------------------------ doors
DOOR_W, DOOR_TOP = 24, 50
SIGNS = []


def door(x, label, open_=False):
    x0 = x - DOOR_W // 2
    rect(x0 - 2, DOOR_TOP - 2, x0 + DOOR_W + 2, FLOOR_Y, (84, 84, 88))      # steel frame
    if open_:
        rect(x0, DOOR_TOP, x0 + DOOR_W, FLOOR_Y, (22, 20, 24))
        rect(x0 + DOOR_W - 4, DOOR_TOP, x0 + DOOR_W, FLOOR_Y, (120, 84, 50))  # the leaf, swung in
    else:
        rect(x0, DOOR_TOP, x0 + DOOR_W, FLOOR_Y, (156, 108, 58))              # wood veneer
        for gx in range(x0 + 2, x0 + DOOR_W, 4):
            rect(gx, DOOR_TOP + 1, gx + 1, FLOOR_Y - 1, (140, 96, 50))
        rect(x0 + 4, DOOR_TOP + 6, x0 + 8, DOOR_TOP + 30, (24, 26, 30))      # narrow window, dark inside
        rect(x0 + 4, DOOR_TOP + 6, x0 + 8, DOOR_TOP + 7, (150, 160, 170))
        rect(x0 + DOOR_W - 6, 84, x0 + DOOR_W - 2, 86, (190, 190, 182))       # lever handle
    SIGNS.append((x0 + DOOR_W + 4, label))          # drawn after the decay, so they stay legible


door(DOORS["locker"], "LOCKER")
door(DOORS["lab"], "LAB", open_=True)
door(DOORS["robotics"], "ROBOT")
door(DOORS["caf"], "CAF", open_=True)

# the gym's wooden double doors (the far side of the chained ones), EXIT sign over them
gx = DOORS["gym"] - 18
rect(gx - 2, 46, gx + 38, FLOOR_Y, (70, 70, 74))
rect(gx, 48, gx + 36, FLOOR_Y, (128, 88, 46))
rect(gx + 18, 48, gx + 19, FLOOR_Y, (40, 30, 20))
for sx in (gx + 5, gx + 23):
    rect(sx, 56, sx + 4, 76, (190, 196, 200))
rect(gx + 12, 38, gx + 24, 44, (40, 20, 20))
text(gx + 13, 39, "EXIT", (220, 60, 50), gap=0)

# the opening into the lobby (rotunda): no door, just the end of the hall
rect(ROTUNDA_X - 6, CEIL, ROTUNDA_X, FLOOR_Y, BRICK)

# ------------------------------------------------------------------ props on the wall
# steel water fountain (two heights), x ~ 148
fx = 148
rect(fx, 82, fx + 12, 86, (176, 180, 184))
rect(fx, 86, fx + 12, 88, (110, 114, 118))
rect(fx + 13, 88, fx + 22, 92, (176, 180, 184))
rect(fx + 13, 92, fx + 22, 94, (110, 114, 118))
rect(fx + 3, 88, fx + 9, 100, (140, 144, 148))
px(fx + 6, 83, (60, 60, 64))
line(fx + 2, 86, fx + 4, 110, (60, 50, 40))         # a rusty drip line
# fire alarm pull box
rect(352, 70, 357, 77, (180, 40, 36))
rect(353, 72, 356, 74, (230, 230, 230))
# bulletin board on the white wall, papers torn
rect(528, 58, 552, 80, (150, 112, 70))
rect(528, 58, 552, 59, (90, 70, 46))
for _ in range(9):
    bx, by = rnd.randrange(529, 547), rnd.randrange(59, 76)
    rect(bx, by, bx + rnd.randrange(3, 6), by + rnd.randrange(3, 6), rnd.choice([(230, 228, 216), (220, 200, 120), (200, 220, 230)]))
# a grey trash can, knocked over, at the bottom of the wall (x ~ 300)
rect(282, 104, 296, 112, (78, 80, 86))
rect(296, 103, 298, 113, (56, 58, 62))
rect(280, 106, 282, 112, (28, 28, 30))

# ------------------------------------------------------------------ floor: glossy tile
TILE = np.array([196, 196, 190])
rect(0, FLOOR_Y, W, H, TILE)
for y in range(FLOOR_Y, H):
    rect(0, y, W, y + 1, TILE * (0.9 + 0.1 * (y - FLOOR_Y) / (H - FLOOR_Y)))
for _ in range(2600):                               # terrazzo-like fleck
    x, y = rnd.randrange(W), rnd.randrange(FLOOR_Y, H)
    px(x, y, rnd.choice([(182, 182, 178), (206, 206, 200), (172, 172, 168)]))
# tile seams, receding
for y in (FLOOR_Y + 6, FLOOR_Y + 15, FLOOR_Y + 27):
    rect(0, y, W, y + 1, (176, 176, 170))
for x in range(0, W, 14):
    line(x, FLOOR_Y, x - 6, H, (182, 182, 176))
# dark border stripe along the wall
rect(0, FLOOR_Y, ROTUNDA_X, FLOOR_Y + 3, (70, 70, 72))
# the brown tile band across the hall under every pilaster
for x in PILASTERS[:-1]:
    for y in range(FLOOR_Y, H):
        k = (y - FLOOR_Y) * 0.22
        rect(x - k, y, x + PIL_W - k * 0.6, y + 1, (118, 74, 58))
# lobby floor: white with the charcoal stripe
rect(ROTUNDA_X, FLOOR_Y, W, H, (214, 214, 210))
rect(ROTUNDA_X, FLOOR_Y + 14, W, FLOOR_Y + 19, (60, 64, 72))
# ceiling lights reflected in the shine
for lx, dead in LIGHTS:
    if not dead:
        for y in range(FLOOR_Y + 2, FLOOR_Y + 30):
            a = 1 - (y - FLOOR_Y) / 30
            shade(lx - 3, y, lx + 4, y + 1, 1 + 0.18 * a)

# ------------------------------------------------------------------ the bodies
SKIN = {"tobin": (206, 160, 124), "varun": (140, 92, 60), "vishnu": (120, 80, 52)}
CLOTHES = {"tobin": ((60, 90, 140), (50, 50, 60)), "varun": ((150, 40, 40), (70, 72, 90)),
           "vishnu": ((70, 110, 70), (40, 40, 50))}


def body(x, who, head_left=True):
    """A body lying on its back, side on, about 50 px long (the party stands about 52 px tall), with
    a pool of blood under it. Drawn head-left on its own little canvas with round shapes and a dark
    outline like the sprites, mirrored for head-right, then laid on the floor."""
    from PIL import ImageDraw
    skin = SKIN[who]
    shirt, pants = CLOTHES[who]
    s = -1 if head_left else 1
    y = FEET - 1
    for _ in range(520):                            # blood pool, mostly under the torso
        bx = int(nrng.normal(x + s * 10, 15))
        by = int(abs(nrng.normal(0, 2.6))) + y
        px(bx, by, rnd.choice([(110, 16, 16), (90, 10, 12), (128, 24, 20)]))
    lite = lambda c, k: tuple(min(255, v + k) for v in c)
    dark = lambda c, k=0.62: tuple(int(v * k) for v in c)
    CW, CH, OX, OY = 64, 26, 30, 22                # canvas, and where (x, y) sits on it
    cv = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
    d = ImageDraw.Draw(cv)
    P = lambda a, b: (OX + a, OY + b)
    # the far leg, straight, a little darker
    d.line([P(0, -3), P(19, -2)], fill=dark(pants, 0.75) + (255,), width=4)
    d.rectangle([P(19, -5), P(22, -1)], fill=(30, 28, 28, 255))
    # the near leg, knee bent up
    d.line([P(0, -4), P(9, -10), P(17, -3)], fill=pants + (255,), width=5, joint="curve")
    d.rectangle([P(16, -6), P(20, -1)], fill=(30, 28, 28, 255))
    d.line([P(16, -1), P(20, -1)], fill=(196, 196, 190, 255))       # sole
    # torso and the arm across it
    d.rounded_rectangle([P(-17, -9), P(1, -1)], radius=3, fill=shirt + (255,))
    d.line([P(-17, -8), P(0, -8)], fill=lite(shirt, 38) + (255,))
    d.line([P(-12, -6), P(-4, -4), P(1, -6)], fill=dark(shirt, 0.8) + (255,), width=2)
    d.ellipse([P(0, -8), P(3, -5)], fill=skin + (255,))               # hand on the hip
    # the other arm flung out over the head
    d.line([P(-14, -2), P(-24, 0), P(-31, -1)], fill=shirt + (255,), width=3)
    d.ellipse([P(-30, -2), P(-27, 1)], fill=skin + (255,))
    # neck, head and hair
    d.rectangle([P(-20, -6), P(-17, -3)], fill=dark(skin, 0.85) + (255,))
    d.ellipse([P(-27, -11), P(-18, -2)], fill=skin + (255,))
    d.pieslice([P(-28, -12), P(-17, -1)], 150, 300, fill=(28, 22, 20, 255))  # hair at the back
    d.point([P(-21, -7)], fill=(40, 26, 22, 255))                    # closed eye
    d.line([P(-22, -4), P(-20, -4)], fill=dark(skin) + (255,))       # mouth
    # 1 px dark outline all round, like the sprites
    a = np.array(cv)
    m = a[..., 3] > 0
    grow = m.copy()
    grow[1:] |= m[:-1]; grow[:-1] |= m[1:]; grow[:, 1:] |= m[:, :-1]; grow[:, :-1] |= m[:, 1:]
    edge = grow & ~m
    a[edge] = (34, 22, 22, 255)
    if not head_left:
        a = a[:, ::-1]
        ox = CW - 1 - OX
    else:
        ox = OX
    for yy in range(CH):
        for xx in range(CW):
            if a[yy, xx, 3]:
                px(x - ox + xx, y - OY + yy, tuple(int(v) for v in a[yy, xx, :3]))
    # blood soaked into the shirt
    for _ in range(30):
        bx = x + s * rnd.randint(2, 14)
        by = y - rnd.randint(1, 4)
        if tuple(img[by, bx]) == shirt:
            px(bx, by, (110, 20, 18))
    # smear of blood up the wall behind where they fell
    for k in range(8):
        shade(x - 2 + rnd.randint(-1, 1), FLOOR_Y - 4 - k * 3, x + 1, FLOOR_Y - 2 - k * 3, 0.75)
        px(x + rnd.randint(-2, 2), FLOOR_Y - 4 - k * 3, (120, 20, 18))



# ------------------------------------------------------------------ decay
for _ in range(70):                                 # soot blooms on the walls and ceiling
    cx, cy = rnd.randrange(W), rnd.randrange(0, FLOOR_Y - 10)
    for _ in range(80):
        x = int(nrng.normal(cx, 8))
        y = int(nrng.normal(cy, 5))
        if 0 <= y < FLOOR_Y:
            shade(x, y, x + 1, y + 1, 0.8)
for sx in (60, 250, 470, 600):                      # scorch climbing from the floor
    for _ in range(500):
        x = int(nrng.normal(sx, 10))
        y = FLOOR_Y - int(abs(nrng.normal(0, 26)))
        shade(x, y, x + 1, y + 1, 0.7)
for _ in range(50):                                 # water streaks from the ceiling
    x = rnd.randrange(W)
    y1 = CEIL + rnd.randrange(10, 70)
    shade(x, CEIL, x + 1, y1, 0.86)
for _ in range(34):                                 # peeled paint on the accent walls
    (a, b), col = rnd.choice(list(ACCENT.items()))
    x, y = rnd.randrange(a + PIL_W, b - 4), rnd.randrange(CEIL, FLOOR_Y - 6)
    rect(x, y, x + rnd.randrange(2, 7), y + rnd.randrange(1, 3), (176, 172, 160))
for sx, sy in ((30, 30), (126, 24), (224, 70), (396, 60), (556, 28), (640, 40)):   # cracks
    x, y = sx, sy
    for _ in range(30):
        px(x, y, (90, 90, 92))
        x += rnd.choice([-1, 0, 1])
        y += 1
# a fallen frame and its glass on the floor under the photo rows
for fx in (210, 470):
    rect(fx, FLOOR_Y + 4, fx + 10, FLOOR_Y + 7, (40, 36, 34))
    rect(fx + 1, FLOOR_Y + 5, fx + 9, FLOOR_Y + 6, (120, 100, 70))
    for _ in range(14):
        px(fx + rnd.randint(-6, 16), FLOOR_Y + rnd.randint(3, 12), (230, 236, 240))
# fallen ceiling tiles and debris on the floor
for mx, _ in MISSING:
    fy = rnd.randrange(FLOOR_Y + 8, H - 6)
    rect(mx - 2, fy, mx + 11, fy + 3, (180, 180, 174))
    rect(mx - 2, fy + 3, mx + 11, fy + 4, (100, 100, 98))
for _ in range(220):
    x, y = rnd.randrange(W), rnd.randrange(FLOOR_Y + 2, H)
    c = rnd.choice([(120, 120, 118), (160, 160, 156), (80, 76, 74), (210, 210, 204), (70, 50, 36)])
    rect(x, y, x + rnd.randrange(1, 4), y + rnd.randrange(1, 3), c)
for _ in range(18):                                 # loose papers
    x, y = rnd.randrange(W - 6), rnd.randrange(FLOOR_Y + 4, H - 3)
    rect(x, y, x + 5, y + 3, (226, 224, 214))
    rect(x, y + 3, x + 5, y + 4, (150, 150, 144))
# grime ground into the floor, heaviest along the wall and the walking line
for _ in range(1800):
    x = rnd.randrange(W)
    y = FLOOR_Y + int(abs(nrng.normal(0, 10)))
    shade(x, y, x + rnd.randrange(1, 4), y + 1, rnd.uniform(0.78, 0.94))
# drag marks of blood between the bodies
for x0, x1 in ((205, 318), (346, 470)):
    for x in range(x0, x1):
        if rnd.random() < 0.55:
            y = FEET + 1 + int(1.5 * np.sin(x / 7))
            px(x, y, (100, 18, 16))

# ------------------------------------------------------------------ the bodies and the room signs, on top of the decay
body(195, "tobin", head_left=True)
body(332, "varun", head_left=False)
body(482, "vishnu", head_left=True)
for sx, label in SIGNS:
    sw = text_w(label, gap=1) + 4
    rect(sx, 58, sx + sw, 66, (36, 54, 110))
    text(sx + 2, 60, label, (226, 230, 240), gap=1)

# ------------------------------------------------------------------ light
light = np.full((H, W), 0.66)
yy, xx = np.mgrid[0:H, 0:W]
light *= 0.7 + 0.3 * np.clip((yy - 2) / 50, 0, 1)                 # darker up top
for lx, dead in LIGHTS:                                             # pools under the working lights
    if not dead:
        pool = np.clip(1 - np.hypot((xx - lx) / 46, (yy - 60) / 120), 0, 1)
        light += 0.32 * pool
lobby = np.clip((xx - (ROTUNDA_X - 30)) / 50, 0, 1)                # daylight from the lobby
light += 0.3 * lobby
out = np.clip(img * light[..., None] * np.array([0.97, 0.97, 1.0]), 0, 255).astype(np.uint8)

im = Image.fromarray(out, "RGB").quantize(colors=96, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
dest = ROOT / "assets" / "gssm" / "bg_west_hall.png"
im.save(dest)
print("wrote", dest)
