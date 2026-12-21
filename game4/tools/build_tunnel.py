"""Draws assets/gssm/bg_tunnel.png: the hidden tunnel dug through the rubble from the gym to
Dr. Parshall's office. 600 x 150 pixel art (shown 4x, 2400 wide), same look as the gym: chunky
blocks of concrete and cinder block for walls and roof, propped up with scavenged boards,
lockers and a bleacher plank, a dirt floor, one dim work light, and a jagged opening at the far
right where it breaks into the office (grey light spilling out).
Level x = bg x * 4: way back to the gym 40, the rumble ~200 (a third of the way), office 560.
Run from game4/:  python tools/build_tunnel.py
"""
from pathlib import Path
import random
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
W, H = 300, 150   # half length (Martin: crouching the whole way gets annoying)
FLOOR_Y = 112
rnd = random.Random(23)
nrng = np.random.default_rng(23)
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


# the hollow: a low, uneven opening through the rubble (ceiling line wanders, floor is packed dirt)
ceil = np.zeros(W, int)
c = 86.0   # low: a crouched head nearly touches it (Martin: "more claustrophobic")
for x in range(W):
    c += rnd.uniform(-1.2, 1.2)
    c = min(88, max(84, c))
    ceil[x] = int(c)
rect(0, 0, W, H, (18, 16, 18))
# rubble mass above and behind: packed chunks, darker the further back
chunks = []
for _ in range(2600):
    x = rnd.uniform(-6, W + 6)
    y = rnd.uniform(-6, FLOOR_Y)
    chunks.append((y, x))
for y, x in chunks:
    xi = int(min(W - 1, max(0, x)))
    inside = ceil[xi] + 4 < y < FLOOR_Y - 2
    w, h = rnd.randint(5, 14), rnd.randint(3, 8)
    tone = rnd.choice([(120, 120, 118), (100, 100, 98), (140, 138, 132), (84, 80, 76), (150, 150, 144), (70, 64, 58)])
    k = 0.34 if inside else 1.15                      # the back wall of the hollow is in shadow
    col = tuple(int(c * k) for c in tone)
    x0, y0 = int(x - w / 2), int(y)
    rect(x0, y0, x0 + w, y0 + h, col)
    rect(x0, y0, x0 + w, y0 + 1, tuple(min(255, int(c * k) + 22) for c in tone))
    rect(x0, y0 + h - 1, x0 + w, y0 + h, tuple(int(c * k * 0.45) for c in tone))
# the ceiling edge itself: slabs and blocks jutting down out of the roof, lit from below
for x in range(W):
    rect(x, ceil[x] - 2, x + 1, ceil[x], (156, 154, 148))
    rect(x, ceil[x], x + 1, ceil[x] + 2, (46, 44, 44))
x = 0
while x < W:
    w = rnd.randint(6, 16)
    d = rnd.randint(1, 6)
    xc = min(W - 1, x + w // 2)
    tone = rnd.choice([(150, 150, 144), (128, 126, 120), (172, 170, 162), (110, 104, 98)])
    rect(x, ceil[xc] - 3, x + w, ceil[xc] + d, tone)
    rect(x, ceil[xc] + d - 1, x + w, ceil[xc] + d + 1, (36, 34, 34))
    rect(x, ceil[xc] - 3, x + 1, ceil[xc] + d, (70, 68, 66))
    x += w + rnd.randint(0, 3)
# dirt floor
DIRT = np.array([104, 82, 58])
for y in range(FLOOR_Y, H):
    rect(0, y, W, y + 1, DIRT * (0.8 + 0.2 * (y - FLOOR_Y) / (H - FLOOR_Y)))
for _ in range(2400):
    x, y = rnd.randrange(W), rnd.randrange(FLOOR_Y, H)
    shade(x, y, x + rnd.randrange(1, 4), y + 1, rnd.uniform(0.8, 1.15))
for _ in range(260):                                     # loose rocks and grit
    x, y = rnd.randrange(W), rnd.randrange(FLOOR_Y + 1, H)
    c = rnd.choice([(130, 128, 124), (90, 88, 84), (160, 158, 150)])
    rect(x, y, x + rnd.randrange(1, 4), y + rnd.randrange(1, 3), c)
rect(0, FLOOR_Y, W, FLOOR_Y + 1, (60, 46, 32))
for x in range(0, W, 7):                                 # drag marks: someone hauled things through
    px(x + rnd.randint(0, 3), FLOOR_Y + 14 + rnd.randint(-1, 1), (78, 60, 42))
    px(x + rnd.randint(0, 3), FLOOR_Y + 22 + rnd.randint(-1, 1), (78, 60, 42))

# supports: posts and cross beams made of whatever was lying around
def post(x, kind):
    top = ceil[min(W - 1, x)] - 1
    if kind == "wood":
        rect(x - 1, top, x + 5, FLOOR_Y + 3, (120, 86, 52))
        rect(x + 3, top, x + 5, FLOOR_Y + 3, (78, 54, 32))
        for y in range(top + 6, FLOOR_Y, 11):
            px(x + 1, y, (70, 50, 30))
    elif kind == "locker":                               # a dented locker stood on end
        rect(x - 2, top, x + 8, FLOOR_Y + 3, (52, 72, 110))
        rect(x - 2, top, x - 1, FLOOR_Y + 3, (34, 48, 78))
        for y in range(top + 4, top + 14, 2):
            rect(x, y, x + 6, y + 1, (30, 40, 64))
        rect(x + 5, top + 26, x + 6, top + 30, (160, 160, 168))
    elif kind == "plank":                                # a bleacher plank, grey
        rect(x, top, x + 5, FLOOR_Y + 3, (140, 142, 148))
        rect(x + 4, top, x + 5, FLOOR_Y + 3, (100, 102, 108))
    beam_w = 34
    rect(x - beam_w // 2, top - 1, x + beam_w // 2, top + 4, (124, 88, 52))
    rect(x - beam_w // 2, top + 3, x + beam_w // 2, top + 5, (64, 44, 26))
    for bx in (x - beam_w // 2 + 2, x + beam_w // 2 - 3):
        line(bx, top + 4, x + 1, top + 12, (100, 70, 40))


for x, kind in ((56, "wood"), (126, "locker"), (190, "plank"), (240, "wood")):
    post(x, kind)
# a cracked post that leans (where it rumbles)
line(96, ceil[96] - 1, 106, FLOOR_Y + 2, (120, 86, 52))
line(97, ceil[97] - 1, 107, FLOOR_Y + 2, (90, 64, 38))
line(98, ceil[98] - 1, 108, FLOOR_Y + 2, (78, 54, 32))
for k in range(5):
    px(101 + k % 2, 94 + k * 2, (200, 170, 120))         # splintered
# a work lamp hung from a nail, cable running along the roof
lamp_x = 160
line(lamp_x, ceil[lamp_x], lamp_x, ceil[lamp_x] + 3, (20, 20, 22))
rect(lamp_x - 3, ceil[lamp_x] + 3, lamp_x + 4, ceil[lamp_x] + 6, (60, 60, 64))
rect(lamp_x - 2, ceil[lamp_x] + 6, lamp_x + 3, ceil[lamp_x] + 8, (255, 236, 170))
for x in range(20, W - 30):
    if x % 23 < 15:
        px(x, ceil[x] + 3 + (x % 23) // 6, (24, 24, 26))
# junk: a backpack, a bucket of rubble, a shovel
rect(70, FLOOR_Y - 6, 80, FLOOR_Y + 2, (90, 40, 40))
rect(71, FLOOR_Y - 7, 79, FLOOR_Y - 6, (60, 26, 26))
rect(206, FLOOR_Y - 7, 215, FLOOR_Y + 2, (110, 112, 116))
rect(207, FLOOR_Y - 9, 214, FLOOR_Y - 7, (130, 128, 124))
line(220, FLOOR_Y - 24, 232, FLOOR_Y + 3, (120, 86, 52))
rect(230, FLOOR_Y, 238, FLOOR_Y + 4, (140, 144, 150))

# the far end: a jagged hole into the office, grey light coming through
for y in range(86, FLOOR_Y + 1):
    t = (y - 86) / (FLOOR_Y - 86)
    half = 8 + 10 * np.sin(min(1.0, t * 1.4) * np.pi / 2) + rnd.uniform(-2, 2)
    rect(274 - half, y, 274 + half, y + 1, (120, 122, 126))
    rect(274 - half - 2, y, 274 - half, y + 1, (60, 60, 62))
    rect(274 + half, y, 274 + half + 2, y + 1, (60, 60, 62))
rect(264, 90, 286, FLOOR_Y, (150, 148, 140))             # glimpse of an office wall
rect(266, 92, 276, 99, (196, 196, 190))                  # a notice still pinned to it
rect(262, 104, 288, FLOOR_Y + 1, (96, 86, 74))           # carpet

# the near end: the way back out to the gym, light from the gym floor
for y in range(88, FLOOR_Y + 1):
    half = 10 + rnd.uniform(-2, 2)
    rect(0, y, 18 + half, y + 1, (130, 104, 66) if y > 96 else (150, 150, 146))

# ------------------------------------------------------------------ light
yy, xx = np.mgrid[0:H, 0:W]
light = np.full((H, W), 0.72)
lamp = np.clip(1 - np.hypot((xx - lamp_x) / 110, (yy - 92) / 50), 0, 1)
light += 0.7 * lamp ** 1.4
end_r = np.clip(1 - np.hypot((xx - 274) / 90, (yy - 96) / 50), 0, 1)
light += 0.6 * end_r ** 1.2
end_l = np.clip(1 - np.hypot((xx - 4) / 80, (yy - 96) / 50), 0, 1)
light += 0.5 * end_l ** 1.2
light *= 0.75 + 0.25 * np.clip((yy - 20) / 80, 0, 1)
out = np.clip(img * light[..., None] * np.array([1.0, 0.97, 0.95]), 0, 255).astype(np.uint8)
im = Image.fromarray(out, "RGB").quantize(colors=64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
dest = ROOT / "assets" / "gssm" / "bg_tunnel.png"
im.save(dest)
print("wrote", dest)
