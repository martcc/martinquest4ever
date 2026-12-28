"""The Goodwill (Martin, 2026-12-28): the first location after Chapter 1. Draws, as pixel art in code:

  assets/goodwill/exterior.png        256 x 150, the picture shown with the GOODWILL title (shown 4x, full screen)
  assets/gssm/bg_goodwill_outside.png 384 x 150, the car park and the storefront (shown 4x, 1536 wide); the
                                      glass front doors are at bg x 278 (level x 1112)
  assets/gssm/bg_goodwill_inside.png  512 x 150, the shop floor: racks, shelves, the ceiling coming down, the
                                      front doors at bg x 44 (level x 176), the pile of clothes in the middle
                                      (bg x 300, its top at y 104 under the chair)
  assets/goodwill/chair_turn.png      5 frames 64 x 56: the office chair on top of the pile swivelling round,
                                      0 its back (the giant bulb sticking up behind it) ... 4 Dr. Lightbulb facing us
  assets/goodwill/chair_back.png, chair_front.png   frames 0 and 4 on their own (the level's decals)
  assets/goodwill/bulb_glow.png       64 x 60, the light round his bulb (drawn added on top)
  assets/party/portraits/lightbulb.png 320 x 320 talk portrait (80 x 80 shown 4x)
  assets/party/portraits/evie.png     her talk portrait (stand-in: her front idle frame's head, 4x)
  assets/goodwill/evie_cage.png       76 x 180, the human-sized bird cage on its chain with Evie crouched in it,
                                      at the cast's pixel size (shown 2.75x). Her frame is her crouch from
                                      assets/goodwill/source/evie_all_frames_preview.png (her strips, 3x, on grey)

Dr. Lightbulb: the villain of Martin's old comic The Masked Minion. A black bodysuit and a giant lightbulb
for a hat (the glass bulb, its metal screw base round his head). These are stand-ins drawn here until the
realistic Diffus renders (cut out and pixelated like the rest of the cast) replace them.
Everything here is drawn in code, so there are no high-res originals to keep for these files.
Run from game4/:  python3 tools/build_goodwill.py
"""
from pathlib import Path
import random

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
GW = ROOT / "assets" / "goodwill"
GW.mkdir(parents=True, exist_ok=True)
H = 150
FEET = 134
BLUE = (22, 78, 140)
BLUE_DK = (14, 48, 88)


def canvas(w, h=H, a=False):
    return np.zeros((h, w, 4 if a else 3), np.int16)


def rect(im, x0, y0, x1, y1, c):
    x0, x1 = max(0, int(x0)), min(im.shape[1], int(x1))
    y0, y1 = max(0, int(y0)), min(im.shape[0], int(y1))
    if x1 > x0 and y1 > y0:
        im[y0:y1, x0:x1, :len(c)] = c


def px(im, x, y, c):
    if 0 <= x < im.shape[1] and 0 <= y < im.shape[0]:
        im[int(y), int(x), :len(c)] = c


def noise(im, x0, y0, x1, y1, amt, rnd):
    for y in range(max(0, y0), min(im.shape[0], y1)):
        for x in range(max(0, x0), min(im.shape[1], x1)):
            d = rnd.randint(-amt, amt)
            im[y, x, :3] = np.clip(im[y, x, :3] + d, 0, 255)


def shade(c, k):
    return tuple(int(max(0, min(255, v * k))) for v in c)


def line(im, x0, y0, x1, y1, c):
    n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
    for i in range(n):
        t = i / max(1, n - 1)
        px(im, round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t), c)


def crack(im, x, y, n, rnd, c=(60, 56, 50)):
    for _ in range(n):
        px(im, x, y, c)
        x += rnd.choice([-1, 0, 1])
        y += rnd.choice([0, 1, 1])


# 5x7 letters for the sign (only what GOODWILL needs)
GLYPHS = {
    "G": ["01110", "10001", "10000", "10111", "10001", "10001", "01110"],
    "O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
    "D": ["11110", "10001", "10001", "10001", "10001", "10001", "11110"],
    "W": ["10001", "10001", "10001", "10101", "10101", "11011", "10001"],
    "I": ["111", "010", "010", "010", "010", "010", "111"],
    "L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
}


def word(im, text, x, y, c, skip=(), tilt=None):
    for i, ch in enumerate(text):
        g = GLYPHS[ch]
        if i not in skip:
            dy = 0
            for r, row in enumerate(g):
                for k, b in enumerate(row):
                    if b == "1":
                        ty = y + r + (int(k * 0.6) if tilt == i else 0)
                        px(im, x + k, ty, c)
        x += len(g[0]) + 1
    return x


# ------------------------------------------------------------------ outside

def outside(W=384, seed=7):
    rnd = random.Random(seed)
    im = canvas(W)
    # overcast dusk sky
    for y in range(80):
        t = y / 80
        c = (int(150 + 40 * t), int(140 + 30 * t), int(140 + 10 * t))
        rect(im, 0, y, W, y + 1, c)
    for _ in range(14):   # torn clouds
        cx, cy, r = rnd.randint(0, W), rnd.randint(4, 40), rnd.randint(10, 26)
        for y in range(cy - r // 3, cy + r // 3):
            for x in range(cx - r, cx + r):
                if ((x - cx) / r) ** 2 + ((y - cy) / (r / 3)) ** 2 < 1 and 0 <= x < W and 0 <= y < H:
                    im[y, x, :3] = np.clip(im[y, x, :3] - 18, 0, 255)
    # far off: other dead stores and bare trees
    for x0 in range(0, W, 46):
        h = rnd.randint(14, 26)
        rect(im, x0, 62 - h, x0 + rnd.randint(30, 44), 72, (104, 98, 96))
    for _ in range(7):
        x = rnd.randint(0, 110)
        line(im, x, 72, x + rnd.randint(-2, 2), 46, (58, 50, 44))
        for _ in range(5):
            yy = rnd.randint(48, 64)
            line(im, x, yy, x + rnd.randint(-7, 7), yy - rnd.randint(3, 7), (64, 56, 48))
    # the building: a big box store from x 150 to past the right edge
    BX0, TOP, SILL = 150, 26, 122
    rect(im, BX0, TOP, W, SILL, (182, 170, 150))   # tan stucco
    noise(im, BX0, TOP, W, SILL, 7, rnd)
    rect(im, BX0 - 4, TOP - 4, W, TOP + 18, BLUE)   # the blue fascia band
    rect(im, BX0 - 4, TOP + 18, W, TOP + 20, BLUE_DK)
    noise(im, BX0 - 4, TOP - 4, W, TOP + 18, 6, rnd)
    # GOODWILL across it, white letters, one fallen off and one hanging
    word(im, "GOODWILL", 236, TOP + 4, (236, 234, 226), skip=(4,), tilt=6)
    rect(im, 266, TOP + 22, 272, TOP + 24, (220, 218, 210))   # the W, down on the awning
    # the smiling-face logo beside it (a white circle, half gone)
    for a in range(0, 300, 6):
        import math
        x = 222 + round(7 * math.cos(math.radians(a)))
        y = TOP + 7 + round(7 * math.sin(math.radians(a)))
        px(im, x, y, (236, 234, 226))
    # big shop windows either side of the doors, smashed, boards over some
    for wx0, wx1 in [(162, 262), (296, W - 6)]:
        rect(im, wx0, 58, wx1, 118, (40, 46, 52))
        rect(im, wx0, 58, wx1, 60, (120, 124, 128))
        for x in range(wx0, wx1, 20):
            rect(im, x, 58, x + 2, 118, (120, 124, 128))
        rect(im, wx0, 116, wx1, 118, (120, 124, 128))
        noise(im, wx0, 60, wx1, 116, 6, rnd)
        for _ in range(4):   # plywood
            bx = rnd.randint(wx0, wx1 - 22)
            rect(im, bx, rnd.randint(62, 80), bx + 20, rnd.randint(96, 114), (150, 118, 80))
        for _ in range(6):   # shards and holes catching the light
            x, y = rnd.randint(wx0 + 2, wx1 - 4), rnd.randint(62, 112)
            line(im, x, y, x + rnd.randint(-5, 5), y + rnd.randint(-6, 6), (170, 176, 182))
    # the front doors: double glass doors under a little canopy, one hanging open
    DX = 278
    rect(im, DX - 18, 50, DX + 18, 56, BLUE_DK)
    rect(im, DX - 15, 60, DX + 15, 122, (90, 94, 98))
    rect(im, DX - 13, 62, DX - 1, 122, (26, 28, 32))
    rect(im, DX + 1, 62, DX + 13, 122, (52, 58, 64))
    rect(im, DX + 3, 64, DX + 11, 118, (34, 38, 44))
    rect(im, DX - 4, 88, DX - 2, 98, (160, 160, 160))
    rect(im, DX + 3, 88, DX + 5, 98, (160, 160, 160))
    # graffiti and grime
    for _ in range(5):
        x, y = rnd.randint(BX0 + 4, W - 20), rnd.randint(98, 116)
        c = rnd.choice([(170, 40, 50), (40, 120, 60), (60, 60, 160)])
        for k in range(rnd.randint(8, 16)):
            px(im, x + k, y + round(2 * np.sin(k)), c)
    for _ in range(10):
        crack(im, rnd.randint(BX0, W - 1), rnd.randint(TOP + 20, 60), rnd.randint(6, 16), rnd)
    # sidewalk and the car park
    rect(im, 0, SILL, W, 128, (150, 146, 138))
    rect(im, 0, 128, W, H, (70, 70, 72))
    noise(im, 0, SILL, W, H, 8, rnd)
    for x in range(10, W, 44):   # faded bay lines
        line(im, x, 132, x - 10, H - 1, (176, 160, 92))
    for _ in range(18):
        crack(im, rnd.randint(0, W - 1), rnd.randint(129, 140), rnd.randint(6, 12), rnd, (44, 44, 46))
    for _ in range(40):   # weeds in the cracks
        x, y = rnd.randint(0, W - 1), rnd.randint(124, H - 2)
        px(im, x, y, (88, 100, 54))
        px(im, x, y - 1, (100, 112, 60))
    # a donation drop box on the left, and an abandoned cart
    rect(im, 60, 96, 92, 128, (34, 74, 120))
    rect(im, 62, 98, 90, 104, (24, 50, 84))
    rect(im, 72, 108, 82, 110, (16, 18, 20))
    for x in range(120, 140, 3):
        line(im, x, 112, x + 2, 124, (150, 150, 150))
    line(im, 118, 112, 142, 112, (160, 160, 160))
    line(im, 120, 124, 140, 124, (150, 150, 150))
    px(im, 122, 127, (30, 30, 30))
    px(im, 138, 127, (30, 30, 30))
    return im


# ------------------------------------------------------------------ inside

def pile(im, cx, top, base, rnd):
    """A heap of clothes: a mound from base (y) up to top, made of little coloured bundles."""
    cols = [(150, 40, 46), (40, 70, 140), (200, 180, 120), (60, 120, 70), (90, 60, 110), (210, 120, 40),
            (120, 120, 126), (230, 220, 200), (30, 30, 36), (170, 90, 120), (80, 140, 170)]
    half = 62
    for y in range(top, base):
        t = (y - top) / (base - top)
        w = int(half * (0.22 + 0.78 * t ** 0.7))
        x = cx - w
        while x < cx + w:
            run = rnd.randint(2, 6)
            c = rnd.choice(cols)
            c = shade(c, 0.6 + 0.4 * (1 - t) * rnd.uniform(0.7, 1.0))
            rect(im, x, y, min(x + run, cx + w), y + 1, c)
            x += run
    # creases and sleeves hanging off it
    for _ in range(40):
        y = rnd.randint(top + 2, base - 1)
        t = (y - top) / (base - top)
        w = int(half * (0.22 + 0.78 * t ** 0.7))
        x = rnd.randint(cx - w, cx + w)
        line(im, x, y, x + rnd.randint(-4, 4), y + rnd.randint(1, 4), (20, 18, 22))


def inside(W=512, seed=3):
    rnd = random.Random(seed)
    im = canvas(W)
    # drop ceiling, some tiles gone
    rect(im, 0, 0, W, 16, (170, 166, 156))
    for x in range(0, W, 12):
        rect(im, x, 0, x + 1, 16, (120, 118, 112))
    rect(im, 0, 8, W, 9, (120, 118, 112))
    for _ in range(16):
        x = rnd.randrange(0, W, 12)
        rect(im, x + 1, rnd.choice([0, 9]), x + 12, rnd.choice([8, 16]), (24, 22, 24))
    # fluorescent fixtures, one hanging off its chain
    for x in range(30, W, 96):
        rect(im, x, 16, x + 26, 19, (210, 214, 200))
    line(im, 222, 16, 236, 34, (110, 110, 110))
    line(im, 236, 34, 256, 30, (200, 204, 190))
    # back wall: cream with the blue stripe, department panels
    rect(im, 0, 19, W, 112, (196, 188, 168))
    noise(im, 0, 19, W, 112, 6, rnd)
    rect(im, 0, 30, W, 36, BLUE)
    for x0, c in [(70, (190, 60, 70)), (150, (60, 120, 170)), (360, (80, 150, 80)), (440, (210, 150, 50))]:
        rect(im, x0, 40, x0 + 46, 50, c)
    for _ in range(12):
        crack(im, rnd.randint(0, W - 1), rnd.randint(20, 60), rnd.randint(8, 20), rnd, (120, 112, 98))
    for _ in range(8):   # water stains
        x, y = rnd.randint(0, W - 30), rnd.randint(20, 40)
        for k in range(rnd.randint(10, 26)):
            rect(im, x + k, y, x + k + 1, y + rnd.randint(4, 20), (170, 156, 126))
    # the front doors in the back wall on the left, daylight through them
    rect(im, 28, 52, 60, 112, (90, 94, 98))
    rect(im, 30, 54, 44, 112, (214, 210, 196))
    rect(im, 46, 54, 58, 112, (196, 194, 182))
    rect(im, 0, 54, 26, 106, (40, 46, 52))   # a front window, boarded
    rect(im, 4, 60, 22, 100, (150, 118, 80))
    # shelving along the wall: housewares
    for x0 in range(78, W, 120):
        if 250 < x0 < 360:
            continue
        rect(im, x0, 56, x0 + 70, 112, (120, 112, 100))
        for y in (66, 80, 94, 108):
            rect(im, x0, y, x0 + 70, y + 2, (90, 84, 76))
            x = x0 + 2
            while x < x0 + 66:
                w = rnd.randint(3, 7)
                if rnd.random() < 0.75:
                    rect(im, x, y - rnd.randint(4, 10), x + w, y, rnd.choice(
                        [(200, 200, 190), (140, 60, 50), (70, 110, 150), (180, 160, 90), (90, 130, 90)]))
                x += w + 1
    # the floor: grey tile, dirty
    rect(im, 0, 112, W, H, (138, 136, 130))
    for y in range(112, H, 6):
        rect(im, 0, y, W, y + 1, (118, 116, 110))
    for x in range(0, W, 9):
        rect(im, x, 112, x + 1, H, (124, 122, 116))
    noise(im, 0, 112, W, H, 8, rnd)
    # clothing racks (in front of the shelves, behind the walking line): rails of hanging clothes
    for x0 in (96, 400):
        rect(im, x0, 84, x0 + 70, 86, (150, 150, 156))
        rect(im, x0 + 2, 86, x0 + 4, 128, (150, 150, 156))
        rect(im, x0 + 66, 86, x0 + 68, 128, (150, 150, 156))
        x = x0 + 5
        while x < x0 + 64:
            c = shade(rnd.choice([(150, 40, 46), (40, 70, 140), (200, 180, 120), (60, 120, 70), (30, 30, 36),
                                  (170, 90, 120)]), rnd.uniform(0.7, 1.0))
            if rnd.random() < 0.8:
                rect(im, x, 86, x + 3, 86 + rnd.randint(18, 30), c)
            x += 3
    # a knocked-over mannequin by the right rack
    rect(im, 470, 124, 500, 128, (214, 196, 176))
    rect(im, 466, 122, 472, 128, (214, 196, 176))
    # the pile of clothes in the middle, up to the chair
    pile(im, 300, 104, 132, rnd)
    # junk on the floor
    for _ in range(26):
        x, y = rnd.randint(0, W - 4), rnd.randint(126, H - 2)
        rect(im, x, y, x + rnd.randint(2, 5), y + 1, shade(rnd.choice([(150, 40, 46), (40, 70, 140),
                                                                     (200, 200, 190)]), 0.8))
    return im


# ------------------------------------------------------------------ Dr. Lightbulb in his chair

CW, CH = 64, 56
SUIT, SUIT_HI = (18, 18, 24), (44, 44, 56)
SKIN = (208, 160, 124)
GLASS, GLASS_HI, GLASS_DK = (250, 240, 170), (255, 255, 236), (220, 196, 110)
METAL, METAL_DK = (170, 170, 176), (110, 110, 118)
CHAIR, CHAIR_DK = (52, 52, 60), (30, 30, 36)


def ell(im, cx, cy, rx, ry, c):
    for y in range(int(cy - ry), int(cy + ry) + 1):
        for x in range(int(cx - rx), int(cx + rx) + 1):
            if ((x - cx) / max(rx, 0.5)) ** 2 + ((y - cy) / max(ry, 0.5)) ** 2 <= 1.0:
                px(im, x, y, c)


def bulb(im, cx, top, lit):
    """The giant bulb hat: the glass globe on top, the ribbed screw base round his head."""
    g = GLASS if lit else (214, 214, 200)
    ell(im, cx, top + 9, 9, 9, g)
    rect(im, cx - 5, top + 15, cx + 6, top + 19, g)
    ell(im, cx - 3, top + 6, 2, 3, GLASS_HI)
    if lit:
        line(im, cx - 2, top + 12, cx, top + 8, (255, 200, 80))   # the filament
        line(im, cx, top + 8, cx + 2, top + 12, (255, 200, 80))
    for k in range(4):   # screw base
        rect(im, cx - 6, top + 19 + k * 2, cx + 7, top + 20 + k * 2, METAL)
        rect(im, cx - 6, top + 20 + k * 2, cx + 7, top + 21 + k * 2, METAL_DK)


def chair_frame(view):
    """view 0 = the chair's back to us ... 4 = facing us. 1-3 are the swivel in between."""
    im = canvas(CW, CH, True)
    cx = 32
    seat_y = 38
    # base: the star of legs and the column
    rect(im, cx - 12, 52, cx + 13, 54, CHAIR_DK)
    for x in (cx - 12, cx, cx + 12):
        rect(im, x - 1, 53, x + 2, 56, (20, 20, 20))
    rect(im, cx - 1, 42, cx + 2, 52, METAL_DK)
    # how far round he is: 0 back ... 1 front
    t = view / 4
    if view == 0:
        # only the bulb shows over the high chair back
        bulb(im, cx, 2, False)
        rect(im, cx - 11, 16, cx + 12, 42, CHAIR)
        rect(im, cx - 9, 18, cx + 10, 40, CHAIR_DK)
        rect(im, cx - 13, 38, cx + 14, 43, CHAIR)
        return im
    if view in (1, 3):
        # three-quarter: the chair back off to one side, him partly seen
        s = 1 if view == 1 else -1
        back_x = cx + s * 6
        if view == 1:
            bulb(im, cx - 2, 2, False)
            rect(im, cx - 8, 26, cx + 5, 40, SUIT)
            rect(im, back_x - 8, 16, back_x + 8, 42, CHAIR)
        else:
            rect(im, back_x - 8, 16, back_x + 6, 42, CHAIR)
            bulb(im, cx + 2, 2, True)
            rect(im, cx - 3, 25, cx + 8, 40, SUIT)
            rect(im, cx - 1, 27, cx + 5, 29, SKIN)   # chin under the base
            rect(im, cx - 6, 38, cx + 12, 42, SUIT)   # thighs
            rect(im, cx + 10, 42, cx + 13, 52, SUIT)   # shin
        rect(im, cx - 12, 38, cx + 13, 43, CHAIR)
        return im
    if view == 2:
        # side on: the chair in profile, him sitting sideways, bulb lit
        rect(im, cx - 12, 16, cx - 9, 42, CHAIR)
        rect(im, cx - 12, 38, cx + 10, 43, CHAIR)
        bulb(im, cx - 2, 2, True)
        rect(im, cx - 7, 27, cx + 3, 40, SUIT)
        rect(im, cx - 7, 34, cx + 12, 39, SUIT)
        rect(im, cx + 9, 39, cx + 13, 52, SUIT)
        rect(im, cx + 1, 29, cx + 5, 33, SKIN)
        return im
    # facing us: chair back behind him, black bodysuit, hands on the armrests, legs crossed
    rect(im, cx - 11, 16, cx + 12, 40, CHAIR_DK)
    rect(im, cx - 14, 34, cx - 10, 37, CHAIR)
    rect(im, cx + 11, 34, cx + 15, 37, CHAIR)
    bulb(im, cx, 0, True)
    # face under the base: a black mask over the eyes, a grin
    rect(im, cx - 4, 27, cx + 5, 33, SKIN)
    rect(im, cx - 4, 27, cx + 5, 29, SUIT)
    px(im, cx - 2, 28, (255, 255, 255))
    px(im, cx + 2, 28, (255, 255, 255))
    rect(im, cx - 2, 31, cx + 3, 32, (110, 40, 40))
    # body
    rect(im, cx - 7, 33, cx + 8, 42, SUIT)
    rect(im, cx - 5, 34, cx + 6, 35, SUIT_HI)
    rect(im, cx - 11, 34, cx - 7, 37, SUIT)   # arms out on the rests
    rect(im, cx + 8, 34, cx + 12, 37, SUIT)
    rect(im, cx - 13, 34, cx - 10, 36, SKIN)
    rect(im, cx + 11, 34, cx + 14, 36, SKIN)
    rect(im, cx - 12, 40, cx + 13, 44, CHAIR)
    rect(im, cx - 6, 41, cx + 7, 45, SUIT)   # lap
    rect(im, cx - 5, 45, cx - 1, 52, SUIT)   # legs
    rect(im, cx + 1, 45, cx + 5, 51, SUIT)
    rect(im, cx - 6, 51, cx - 1, 53, SUIT_HI)
    rect(im, cx + 1, 50, cx + 7, 52, SUIT_HI)
    return im


def to_img(a, mode):
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), mode)


def main():
    o = outside()
    to_img(o, "RGB").save(ROOT / "assets" / "gssm" / "bg_goodwill_outside.png")
    # the picture: the storefront, closer, darker at the edges
    pic = o[:, 128:384].astype(np.float32)
    yy, xx = np.mgrid[0:H, 0:256]
    vig = 1.0 - 0.45 * (((xx - 128) / 128) ** 2 + ((yy - 75) / 75) ** 2) ** 1.2
    pic = pic * vig[..., None]
    to_img(pic, "RGB").save(GW / "exterior.png")
    to_img(inside(), "RGB").save(ROOT / "assets" / "gssm" / "bg_goodwill_inside.png")
    frames = [chair_frame(v) for v in range(5)]
    for f in frames:   # hard alpha: drawn pixels are opaque, the rest clear
        drawn = f[..., :3].sum(-1) > 0
        f[..., 3] = np.where(drawn, 255, 0)
    strip = np.concatenate(frames, axis=1)
    to_img(strip, "RGBA").save(GW / "chair_turn.png")
    to_img(frames[0], "RGBA").save(GW / "chair_back.png")
    to_img(frames[4], "RGBA").save(GW / "chair_front.png")
    # glow: warm, strongest at the bulb (frame px (32, 9) -> 30 down from the glow's top? no: centre 32,30)
    yy, xx = np.mgrid[0:60, 0:64]
    r = np.sqrt((xx - 32) ** 2 + (yy - 27) ** 2) / 30
    k = np.clip(1 - r, 0, 1) ** 2
    g = np.zeros((60, 64, 4), np.float32)
    g[..., 0], g[..., 1], g[..., 2] = 255 * k * 0.55, 220 * k * 0.55, 120 * k * 0.55
    g[..., 3] = 255
    to_img(g, "RGBA").save(GW / "bulb_glow.png")
    # portrait: his front frame's head and shoulders, 4x, on clear
    head = Image.fromarray(frames[4].astype(np.uint8), "RGBA").crop((12, 0, 52, 40))
    head.resize((320, 320), Image.NEAREST).save(ROOT / "assets" / "party" / "portraits" / "lightbulb.png")
    build_cage()
    print("wrote the Goodwill stand-ins")


# ------------------------------------------------------------------ Evie in the bird cage

def evie_crouch():
    """Evie's crouch frame (her native 96 x 100 frame, from the 3x preview sheet of her strips, on flat grey):
    the grey is flood-filled away from the edges so none of her white armour goes with it."""
    from scipy import ndimage
    sheet = np.asarray(Image.open(GW / "source" / "evie_all_frames_preview.png").convert("RGB"))
    f = sheet[300:600, 864:1152][::3, ::3].astype(np.int16)   # row 2, 4th frame: the full crouch
    bg = np.abs(f - np.array([235, 235, 235])).sum(-1) <= 6
    lab, _ = ndimage.label(bg)
    edge = set(lab[0]) | set(lab[-1]) | set(lab[:, 0]) | set(lab[:, -1])
    clear = np.isin(lab, [e for e in edge if e != 0])
    out = np.zeros((100, 96, 4), np.int16)
    out[..., :3] = f
    out[..., 3] = np.where(clear, 0, 255)
    return out[:, ::-1]   # facing left, towards the party at the door


def cage():
    """A human-sized bird cage hanging on a chain from the ceiling, Evie crouched inside (her wings are why).
    Drawn at the cast's pixel size (shown at 2.75). The chain runs up off the top of the picture."""
    W2, CHAIN, CAGE_H = 76, 80, 100
    im = np.zeros((CHAIN + CAGE_H, W2, 4), np.int16)
    gold, gold_dk, gold_hi = (176, 136, 56), (112, 84, 34), (224, 190, 104)
    cx = W2 // 2
    for y in range(0, CHAIN + 8, 4):   # chain links
        rect(im, cx - 1, y, cx + 2, y + 3, (120, 120, 126, 255))
        px(im, cx, y + 1, (40, 40, 44, 255))
    top = CHAIN
    ev = evie_crouch()
    # Evie, crouched on the cage floor
    ys, xs = np.nonzero(ev[..., 3])
    fy0, fy1, fx0, fx1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    fig = ev[fy0:fy1, fx0:fx1]
    floor = top + CAGE_H - 6
    oy, ox = floor - fig.shape[0], cx - fig.shape[1] // 2
    region = im[oy:oy + fig.shape[0], ox:ox + fig.shape[1]]
    m = fig[..., 3] > 0
    region[m] = fig[m]
    # the dome: an arc from rim to rim, every bar running up into it
    R = cx - 6

    def arc(x):
        return top + 24 - int(round(19 * np.sqrt(max(0.0, 1 - ((x - cx) / R) ** 2))))

    prev = None
    for x in range(cx - R, cx + R + 1):
        y = arc(x)
        if prev is not None:
            line(im, x - 1, prev, x, y, gold + (255,))
        px(im, x, y + 1, gold_dk + (255,))
        prev = y
    rect(im, cx - 3, top, cx + 4, top + 5, gold_dk + (255,))   # the hook ring
    # the bars, the rings round it, the floor tray
    for k in range(-5, 6):
        x = cx + k * 6
        rect(im, x, arc(x), x + 1, top + CAGE_H - 4, gold + (255,))
        px(im, x, arc(x) + 3, gold_hi + (255,))
    for y in (top + 24, top + 60):
        rect(im, 6, y, W2 - 6, y + 2, gold_dk + (255,))
        rect(im, 6, y, W2 - 6, y + 1, gold_hi + (255,))
    rect(im, 4, top + CAGE_H - 6, W2 - 4, top + CAGE_H, gold_dk + (255,))
    rect(im, 4, top + CAGE_H - 6, W2 - 4, top + CAGE_H - 5, gold_hi + (255,))
    return im


def build_cage():
    to_img(cage(), "RGBA").save(GW / "evie_cage.png")
    # her talk portrait (a stand-in): head and shoulders from her front idle frame, 4x
    sheet = np.asarray(Image.open(GW / "source" / "evie_all_frames_preview.png").convert("RGB"))
    f = sheet[900:1200, 0:288][::3, ::3].astype(np.int16)
    out = np.zeros((100, 96, 4), np.int16)
    out[..., :3] = f
    out[..., 3] = np.where(np.abs(f - 235).sum(-1) <= 6, 0, 255)
    ys, xs = np.nonzero(out[..., 3])
    top, mid = ys.min(), int(np.nonzero(out[ys.min():ys.min() + 6, :, 3].sum(0))[0].mean())
    head = Image.fromarray(out.astype(np.uint8), "RGBA").crop((mid - 13, top - 2, mid + 13, top + 24))
    head.resize((320, 320), Image.NEAREST).save(ROOT / "assets" / "party" / "portraits" / "evie.png")


if __name__ == "__main__":
    build_cage()
