"""The way out of the MAIN OFFICE's right side (Martin, 2026-12-24): the east hall end of the lobby has
caved in, and a huge hole in the rubble opens onto a long dirt tunnel. The tunnel comes out in the
MAIN HALL (the tour video "The Candid GSSM" at 0:24-0:25: white walls, red-brick pilasters, a long row
of windows over a low wall with a navy ledge and trophies on it, wood doors, a teal accent wall), and at
the hall's right end an open doorway cuts off into the BLUE ROOM (Martin's two photos: pale blue walls,
a navy baseboard, a long whiteboard, small high pedestal tables, white speckled terrazzo, blue mats,
and the glass double doors on the right: the courtyard's front doors, with the pile of bodies pressed
against them from outside). No people from the photos, no sign, no text anywhere.

Draws, all 150 px tall, shown 4x like every GSSM background:
  assets/gssm/rotunda_cavein.png   608 x 150, transparent, laid over bg_rotunda.png (a decal)
  assets/gssm/bg_dirt_tunnel.png   800 x 150
  assets/gssm/bg_main_hall.png     512 x 150
  assets/gssm/bg_blue_room.png     320 x 150
Scale: the party stands ~52 bg px tall with their feet at y 134; the back walls meet the floor at y 112.
Things in data/gssm_level.json line up with it (level x = bg x * 4):
  rotunda: tunnel mouth 583.  dirt_tunnel: office end 30, hall end 770.
  main_hall: tunnel hole 36, doorway to the blue room 486.  blue_room: doorway 20, glass doors 276.
Run from game4/:  python tools/build_blue_wing.py
"""
from pathlib import Path
import random
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "gssm"
H, CEIL, FLOOR_Y = 150, 16, 112


class Canvas:
    def __init__(self, w, seed, alpha=False):
        self.W = w
        self.img = np.zeros((H, w, 3), np.int16)
        self.a = np.zeros((H, w), np.uint8) if alpha else None
        self.rnd = random.Random(seed)

    def rect(self, x0, y0, x1, y1, col):
        x0, x1 = max(0, int(x0)), min(self.W, int(x1))
        y0, y1 = max(0, int(y0)), min(H, int(y1))
        if x0 < x1 and y0 < y1:
            self.img[y0:y1, x0:x1] = col
            if self.a is not None:
                self.a[y0:y1, x0:x1] = 255

    def px(self, x, y, col):
        if 0 <= x < self.W and 0 <= y < H:
            self.img[int(y), int(x)] = col
            if self.a is not None:
                self.a[int(y), int(x)] = 255

    def line(self, x0, y0, x1, y1, col):
        n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
        for i in range(n):
            t = i / max(1, n - 1)
            self.px(round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t), col)

    def shade(self, x0, y0, x1, y1, k):
        x0, x1 = max(0, int(x0)), min(self.W, int(x1))
        y0, y1 = max(0, int(y0)), min(H, int(y1))
        if x0 < x1 and y0 < y1:
            self.img[y0:y1, x0:x1] = np.clip(self.img[y0:y1, x0:x1] * k, 0, 255)

    def save(self, name, light=None, colors=96):
        out = self.img.astype(np.float32)
        if light is not None:
            out = out * light[..., None]
        out = np.clip(out, 0, 255).astype(np.uint8)
        im = Image.fromarray(out, "RGB").quantize(colors=colors, method=Image.Quantize.MEDIANCUT,
                                                   dither=Image.Dither.NONE).convert("RGB")
        if self.a is not None:
            im.putalpha(Image.fromarray(self.a, "L"))
        im.save(OUT / name)
        print("wrote", OUT / name)


BRICK, MORTAR = (150, 72, 52), (178, 150, 130)
STONES = [(120, 120, 118), (100, 100, 98), (140, 138, 132), (84, 80, 76), (150, 150, 144), (70, 64, 58)]
EARTH = [(96, 74, 50), (86, 66, 46), (104, 80, 54), (80, 62, 42), (110, 86, 58)]


def pilaster(c, x, w=9, y_top=CEIL, y_bot=FLOOR_Y):
    c.rect(x - 1, y_top, x + w + 1, y_bot, (110, 52, 38))
    c.rect(x, y_top, x + w, y_bot, BRICK)
    for y in range(y_top, y_bot):
        if (y - y_top) % 3 == 2:
            c.rect(x, y, x + w, y + 1, MORTAR)
        else:
            jx = x + (4 if ((y - y_top) // 3) % 2 else 1)
            c.px(jx, y, MORTAR)
            if jx + 5 < x + w:
                c.px(jx + 5, y, MORTAR)
    for _ in range(30):
        bx, by = c.rnd.randrange(x, x + w - 2), c.rnd.randrange(y_top, y_bot - 2, 3)
        c.shade(bx, by, bx + 3, by + 2, c.rnd.uniform(0.82, 1.1))
    c.rect(x + w, y_top, x + w + 1, y_bot, (90, 42, 30))


def chunk(c, x, y, w, h, tone, k=1.0):
    col = tuple(int(v * k) for v in tone)
    c.rect(x, y, x + w, y + h, col)
    c.rect(x, y, x + w, y + 1, tuple(min(255, int(v * k) + 24) for v in tone))
    c.rect(x, y + h - 1, x + w, y + h, tuple(int(v * k * 0.45) for v in tone))
    c.rect(x + w - 1, y, x + w, y + h, tuple(int(v * k * 0.6) for v in tone))


# =================================================================== 1. the cave-in at the main office's right end
def cavein():
    W = 608
    c = Canvas(W, 41, alpha=True)
    r = c.rnd
    MX, MTOP, MW = 576, 34, 28          # the tunnel mouth: centre, top, half width at the floor
    X0 = 512                            # where the heap starts climbing

    def top_of_heap(x):                 # rubble surface height: climbs from X0 to the ceiling
        t = (x - X0) / 46.0
        if t <= 0:
            return H
        return int(max(0, FLOOR_Y + 2 - 116 * min(1.0, t) ** 0.7))

    surf = [top_of_heap(x) + r.randint(-2, 2) for x in range(W)]

    JAG = [r.choice([-2, -1, 0, 0, 1, 2]) for _ in range(H)]

    def in_mouth(x, y):
        if y < MTOP or y > FLOOR_Y + 4:
            return False
        t = (y - MTOP) / (FLOOR_Y - MTOP)
        half = MW * min(1.0, t * 1.15) ** 0.5 * (1 - 0.1 * t) + JAG[int(y) % len(JAG)]
        return abs(x - MX) < half

    # the mass: concrete chunks, ceiling tiles, cinder block, bits of the royal blue band and brick
    pieces = []
    for _ in range(2200):
        x = r.uniform(X0 - 4, W + 4)
        y = r.uniform(-6, FLOOR_Y + 6)
        pieces.append((y, x))
    pieces.sort()
    for y, x in pieces:
        xi = int(min(W - 1, max(0, x)))
        if y < surf[xi]:
            continue
        w, h = r.randint(6, 16), r.randint(4, 8)
        roll = r.random()
        if roll < 0.03:
            tone = (30, 52, 160)                     # the royal blue band
        elif roll < 0.08:
            tone = BRICK
        elif roll < 0.18:
            tone = (196, 196, 190)                   # ceiling tile
        elif roll < 0.24:
            tone = (140, 166, 188)                   # pale blue wall
        else:
            tone = r.choice(STONES)
        k = 0.9 - 0.25 * max(0.0, (y - 60) / 52) - 0.15 * (y < 24)
        chunk(c, int(x - w / 2), int(y), w, h, tone, k)
    # rebar and a bent ceiling grid hanging out of it
    for _ in range(14):
        x = r.randint(X0 + 10, W - 4)
        y = r.randint(max(2, surf[x]), FLOOR_Y)
        a = r.uniform(-2.6, -0.5)
        ln = r.randint(6, 16)
        c.line(x, y, x + int(ln * np.cos(a)), y + int(ln * np.sin(a)), (92, 62, 46))
    for i in range(3):
        y = 6 + i * 5
        c.line(X0 + 26 + i * 6, y, X0 + 60, y + 14, (150, 150, 146))
    # a broken slab leaning across the top left of the heap
    for k in range(6):
        c.line(X0 + 4, 66 + k, X0 + 50, 20 + k, (168, 166, 158) if k else (196, 194, 186))
    c.line(X0 + 4, 72, X0 + 50, 26, (90, 88, 84))
    # the mouth: a black hole, dirt walls inside it going back into the dark, timbers at the lip
    for y in range(MTOP - 3, FLOOR_Y + 5):
        for x in range(MX - MW - 4, MX + MW + 4):
            if in_mouth(x, y):
                t = (y - MTOP) / (FLOOR_Y - MTOP)
                dx = abs(x - MX) / MW
                base = np.array([70, 54, 38]) * (0.18 + 0.82 * dx ** 3)
                if t > 0.86:                          # dirt floor running in
                    base = np.array([86, 66, 46]) * (0.4 + 0.6 * (t - 0.86) / 0.14)
                c.px(x, y, tuple(int(v) for v in base))
            elif in_mouth(x + 2, y) or in_mouth(x - 2, y) or in_mouth(x, y + 2):
                c.px(x, y, (44, 40, 38))                  # the lip, in shadow
    for _ in range(160):                                   # clods in the dark walls of the mouth
        x, y = r.randint(MX - MW, MX + MW), r.randint(MTOP, FLOOR_Y)
        if in_mouth(x, y) and abs(x - MX) > MW * 0.45:
            c.rect(x, y, x + r.randint(1, 3), y + 1, (74, 56, 40))
    # a timber jammed across the hole, holding the top up (someone dug this on purpose)
    c.line(MX - MW + 4, MTOP + 30, MX + MW - 6, MTOP + 24, (104, 76, 46))
    c.line(MX - MW + 4, MTOP + 31, MX + MW - 6, MTOP + 25, (104, 76, 46))
    c.line(MX - MW + 4, MTOP + 32, MX + MW - 6, MTOP + 26, (50, 36, 22))
    # spill onto the lobby floor, in front of the heap
    for _ in range(420):
        x = r.uniform(X0 - 40, W)
        y = r.uniform(FLOOR_Y + 1, FLOOR_Y + 30)
        if r.random() > np.clip((x - X0 + 40) / 90, 0, 1):
            continue
        if MX - MW + 6 < x < MX + MW - 6 and y < FLOOR_Y + 22:
            col = r.choice([(96, 74, 52), (110, 86, 60)])    # dirt tracked out of the tunnel
        else:
            col = r.choice(STONES + [(200, 200, 194)])
        c.rect(int(x), int(y), int(x) + r.randint(1, 4), int(y) + r.randint(1, 2), col)
    c.save("rotunda_cavein.png", colors=64)


# =================================================================== 2. the long dirt tunnel
def dirt_tunnel():
    W = 800
    c = Canvas(W, 42)
    r = c.rnd
    # tall: the ceiling arches well over the party's heads (a big hole, not the gym crawl)
    ceil = np.zeros(W, int)
    v = 34.0
    for x in range(W):
        v += r.uniform(-0.9, 0.9)
        v = min(42, max(28, v))
        ceil[x] = int(v)
    # earth: packed dirt in layers, with stones, roots and lumps of the building near the office end
    for x in range(W):
        for y in range(H):
            b = int((y + 5 * np.sin(x / 41.0) + 3 * np.sin(x / 13.0 + y / 9.0)) // 11)
            c.img[y, x] = EARTH[b % len(EARTH)]
    for _ in range(9000):
        x, y = r.randrange(W), r.randrange(0, FLOOR_Y)
        c.shade(x, y, x + r.randrange(1, 5), y + 1, r.uniform(0.8, 1.18))
    for _ in range(380):                                  # stones in the dirt
        x, y = r.randrange(W), r.randrange(0, FLOOR_Y - 2)
        w, h = r.randint(2, 6), r.randint(2, 4)
        chunk(c, x, y, w, h, r.choice(STONES), 0.8)
    for _ in range(140):                                  # chunks of the building, thick at the office end
        x = int(abs(r.gauss(0, 140)))
        if x >= W:
            continue
        y = r.randrange(0, FLOOR_Y - 4)
        tone = r.choice([(150, 150, 144), (172, 170, 162), BRICK, (128, 126, 120)])
        chunk(c, x, y, r.randint(5, 14), r.randint(3, 7), tone)
    for _ in range(26):                                   # roots hanging out of the roof and walls
        x = r.randrange(W)
        y0 = r.randint(0, ceil[x])
        y, xx = y0, x
        for _ in range(r.randint(8, 30)):
            c.px(xx, y, (54, 40, 28))
            y += 1
            xx += r.choice([-1, 0, 0, 1])
    # the roof: dark overhang above the arch line
    for x in range(W):
        c.shade(x, 0, x + 1, ceil[x], 0.5)
        c.rect(x, ceil[x], x + 1, ceil[x] + 2, (40, 30, 22))
    # dirt floor, trampled, with a path worn down the middle
    for y in range(FLOOR_Y, H):
        k = 0.8 + 0.2 * (y - FLOOR_Y) / (H - FLOOR_Y)
        c.rect(0, y, W, y + 1, tuple(int(v * k) for v in (110, 86, 60)))
    for _ in range(4000):
        x, y = r.randrange(W), r.randrange(FLOOR_Y, H)
        c.shade(x, y, x + r.randrange(1, 4), y + 1, r.uniform(0.8, 1.15))
    for _ in range(360):
        x, y = r.randrange(W), r.randrange(FLOOR_Y + 1, H)
        c.rect(x, y, x + r.randrange(1, 4), y + r.randrange(1, 3), r.choice(STONES))
    c.rect(0, FLOOR_Y, W, FLOOR_Y + 1, (54, 40, 28))
    for x in range(0, W, 5):                               # footprints along the walking line
        c.px(x + r.randint(0, 2), 128 + r.randint(-1, 1), (80, 60, 42))
        c.px(x + r.randint(0, 2), 138 + r.randint(-1, 1), (80, 60, 42))
    # shoring frames: posts and a cap beam, every so often, some leaning or broken
    for i, x in enumerate(range(90, W - 60, 112)):
        x += r.randint(-8, 8)
        top = ceil[x] + 2
        lean = r.choice([0, 0, 2, -2])
        for px0 in (x - 22, x + 22):
            for k, col in enumerate(((132, 96, 58), (120, 86, 52), (120, 86, 52), (78, 54, 32))):
                c.line(px0 + k, top, px0 + k + lean, FLOOR_Y + 3, col)
        c.rect(x - 28, top - 2, x + 28, top + 3, (124, 88, 52))
        c.rect(x - 28, top + 2, x + 28, top + 4, (64, 44, 26))
        if i == 3:                                         # one cap beam cracked and sagging
            c.rect(x - 28, top - 2, x + 28, top + 4, (60, 46, 32))
            c.line(x - 28, top, x, top + 9, (124, 88, 52))
            c.line(x - 28, top + 1, x, top + 10, (64, 44, 26))
            c.line(x, top + 9, x + 28, top, (124, 88, 52))
            c.line(x, top + 10, x + 28, top + 1, (64, 44, 26))
            for k in range(4):
                c.px(x - 1 + k % 2, top + 7 + k, (200, 170, 120))
    # heaps of dirt and fallen roof slumped against the wall
    for hx in (120, 270, 470, 560, 700):
        hw, hh = r.randint(20, 34), r.randint(8, 16)
        for x in range(hx - hw, hx + hw):
            t = 1 - abs(x - hx) / hw
            top = int(FLOOR_Y + 3 - hh * np.sqrt(max(0.0, t)))
            for y in range(top, FLOOR_Y + 4):
                c.px(x, y, tuple(int(v * (0.85 + 0.25 * (y - top) / max(1, hh))) for v in r.choice(EARTH)))
        for _ in range(10):
            chunk(c, r.randint(hx - hw + 4, hx + hw - 8), r.randint(FLOOR_Y - hh + 4, FLOOR_Y), r.randint(3, 7), r.randint(2, 4), r.choice(STONES), 0.85)
    # a few things left behind: a shovel, a bucket, a pickaxe, a torn backpack, a dead flashlight
    c.line(150, FLOOR_Y - 28, 162, FLOOR_Y + 4, (120, 86, 52))
    c.rect(160, FLOOR_Y + 1, 168, FLOOR_Y + 6, (140, 144, 150))
    c.rect(330, FLOOR_Y - 6, 339, FLOOR_Y + 3, (110, 112, 116))
    c.rect(331, FLOOR_Y - 8, 338, FLOOR_Y - 6, (130, 128, 124))
    c.line(512, FLOOR_Y + 2, 528, FLOOR_Y - 10, (120, 86, 52))
    c.line(522, FLOOR_Y - 14, 534, FLOOR_Y - 6, (110, 110, 114))
    c.rect(600, FLOOR_Y - 5, 610, FLOOR_Y + 3, (70, 80, 60))
    c.rect(601, FLOOR_Y - 6, 609, FLOOR_Y - 5, (50, 58, 42))
    c.rect(450, FLOOR_Y + 10, 456, FLOOR_Y + 12, (40, 40, 44))
    # cracks to the surface: thin grey daylight falling through, the only light in the middle
    shafts = [200, 420, 640]
    for sx in shafts:
        for y in range(0, ceil[sx] + 2):
            c.rect(sx - 1, y, sx + 2, y + 1, (40, 36, 34))
    # the ends: the office cave-in (left, grey lobby light) and the break into the hall (right)
    for y in range(40, FLOOR_Y + 1):
        half = 16 + 10 * np.sin(min(1.0, (y - 40) / 50) * np.pi / 2) + r.uniform(-2, 2)
        c.rect(0, y, half, y + 1, (150, 178, 202) if y < FLOOR_Y - 8 else (200, 198, 190))
        c.rect(half, y, half + 2, y + 1, (60, 54, 48))
    c.rect(0, 52, 6, 58, (30, 52, 160))
    for y in range(38, FLOOR_Y + 1):
        t = (y - 38) / (FLOOR_Y - 38)
        half = 14 + 14 * np.sin(min(1.0, t * 1.4) * np.pi / 2) + r.uniform(-2, 2)
        cx = 772
        c.rect(cx - half, y, cx + half, y + 1, (226, 226, 220))   # the hall's white wall beyond
        c.rect(cx - half - 2, y, cx - half, y + 1, (60, 54, 48))
        c.rect(cx + half, y, cx + half + 2, y + 1, (60, 54, 48))
    pilaster(c, 778, 8, 46, FLOOR_Y - 8)
    c.rect(758, FLOOR_Y - 8, 800, FLOOR_Y + 1, (200, 198, 190))   # tile floor through the hole
    c.rect(756, 52, 768, 64, (120, 160, 120))                     # a bit of window, trees beyond
    # light: dark, lit from the two ends and the three cracks
    yy, xx = np.mgrid[0:H, 0:W]
    light = np.full((H, W), 0.58)
    for cx, rx, amt in ((6, 140, 0.75), (772, 140, 0.85)):
        g = np.clip(1 - np.hypot((xx - cx) / rx, (yy - 96) / 70), 0, 1)
        light += amt * g ** 1.3
    for sx in shafts:                                     # the falling light, and its pool on the floor
        beam = np.clip(1 - np.abs(xx - sx - (yy * 0.12)) / 9.0, 0, 1) * (yy < 134)
        pool = np.clip(1 - np.hypot((xx - sx - 15) / 30, (yy - 128) / 8), 0, 1)
        light += 0.35 * beam + 0.55 * pool
    light *= 0.8 + 0.2 * np.clip((yy - 20) / 80, 0, 1)
    c.save("bg_dirt_tunnel.png", light * np.ones((H, W)), colors=72)
    return c


# =================================================================== 3. the main hall (tour video 0:24-0:25)
WHITE = (234, 232, 226)
WOOD_D = (176, 124, 66)
NAVY_LEDGE = (40, 46, 96)
TEAL = (20, 150, 170)


def door(c, x, w=20, top=54, col=WOOD_D, frame=(150, 146, 140)):
    c.rect(x - 2, top - 2, x + w + 2, FLOOR_Y, frame)
    c.rect(x, top, x + w, FLOOR_Y, col)
    c.rect(x + w - 1, top, x + w, FLOOR_Y, tuple(int(v * 0.7) for v in col))
    for y in range(top + 2, FLOOR_Y, 3):                    # wood grain
        c.px(x + 3 + (y * 7) % (w - 6), y, tuple(int(v * 0.86) for v in col))
    c.rect(x + 3, top + 28, x + 5, top + 31, (200, 196, 180))   # handle
    c.rect(x + 3, top + 10, x + 6, top + 22, (60, 66, 70))      # the narrow window in it, dark


def main_hall():
    W = 512
    c = Canvas(W, 43)
    r = c.rnd
    PILS = [60, 132, 204, 276, 348, 420]
    # ceiling: drop tiles, dead panel lights, a few tiles down
    c.rect(0, 0, W, CEIL, (196, 196, 190))
    for x in range(0, W, 12):
        c.rect(x, 0, x + 1, CEIL, (150, 150, 146))
    for y in (5, 11):
        c.rect(0, y, W, y + 1, (150, 150, 146))
    c.rect(0, CEIL - 2, W, CEIL, (120, 120, 116))
    for x in range(30, W - 20, 48):
        c.rect(x, 5, x + 13, 11, (110, 112, 116))
        c.rect(x + 1, 6, x + 12, 7, (136, 138, 142))
    for x in (96, 252, 384):                                 # missing tiles: black holes, a hanging one
        c.rect(x, 0, x + 11, 5, (30, 30, 32))
    c.line(254, 5, 262, 22, (176, 176, 170))
    c.line(255, 5, 263, 22, (150, 150, 146))
    # back wall: white, black baseboard; the teal accent bay
    c.rect(0, CEIL, W, FLOOR_Y, WHITE)
    c.rect(PILS[1] + 10, CEIL, PILS[2], FLOOR_Y, TEAL)
    for _ in range(1200):
        x, y = r.randrange(W), r.randrange(CEIL, FLOOR_Y)
        c.shade(x, y, x + 1, y + r.randrange(2, 6), r.uniform(0.95, 1.03))
    c.rect(0, FLOOR_Y - 3, W, FLOOR_Y, (24, 24, 30))
    # the window bays: glass from y 38 to 78 over a low white wall with the navy ledge, trophies on it
    for a, b in ((PILS[2] + 10, PILS[4]), ):
        c.rect(a, 34, b, 80, (150, 152, 150))                # frame
        for y in range(36, 79):                              # outside: grey sky over trees
            t = (y - 36) / 43
            col = (176 - 30 * t, 184 - 26 * t, 186 - 40 * t) if y < 56 else (72, 100, 70)
            c.rect(a + 2, y, b - 2, y + 1, tuple(int(v) for v in col))
        for _ in range(240):                                 # leaves
            x, y = r.randint(a + 2, b - 3), r.randint(46, 76)
            c.rect(x, y, x + r.randint(2, 5), y + r.randint(1, 3), r.choice([(60, 90, 58), (88, 120, 76), (46, 70, 48)]))
        for x in range(a, b, 24):                            # mullions
            c.rect(x, 34, x + 2, 80, (150, 152, 150))
        c.rect(a, 56, b, 58, (150, 152, 150))
        for k in range(6):                                   # cracked panes
            x = r.randint(a + 6, b - 10)
            c.line(x, 40, x + r.randint(-6, 6), 54, (210, 214, 214))
        c.rect(a - 2, 80, b + 2, 84, NAVY_LEDGE)            # the ledge
        c.rect(a - 2, 84, b + 2, 85, (20, 24, 50))
        c.rect(a, 85, b, FLOOR_Y - 3, (226, 224, 218))      # the low wall under it
        for x in range(a + 8, b - 8, 19):                    # trophies, some knocked over
            if r.random() < 0.3:
                c.rect(x, 77, x + 8, 80, (200, 168, 70))
                continue
            hgt = r.randint(8, 16)
            c.rect(x + 1, 80 - 3, x + 6, 80, (60, 50, 40))
            c.rect(x + 3, 80 - hgt, x + 4, 77, (210, 178, 76))
            c.rect(x + 1, 80 - hgt - 3, x + 6, 80 - hgt, (220, 190, 90))
    # doors and picture frames on the plain walls
    door(c, 82, top=54)
    door(c, 146, top=54)                                      # in the teal bay
    door(c, 436, top=54)
    for x, y in ((100, 48), (110, 46), (360, 50), (372, 48), (384, 50)):
        c.rect(x, y, x + 8, y + 7, (40, 40, 44))
        c.rect(x + 1, y + 1, x + 7, y + 6, r.choice([(90, 110, 130), (140, 120, 90), (110, 130, 100)]))
    c.rect(186, 46, 194, 54, (200, 200, 196))                 # a blank plaque on the teal wall
    for x in PILS:
        pilaster(c, x)
    # the hole where the dirt tunnel broke through the left end of the wall
    for y in range(32, FLOOR_Y + 1):
        t = (y - 32) / (FLOOR_Y - 32)
        half = 14 + 12 * np.sin(min(1.0, t * 1.4) * np.pi / 2) + r.uniform(-2, 2)
        c.rect(30 - half, y, 30 + half, y + 1, (40, 30, 22))
        c.rect(30 - half - 2, y, 30 - half, y + 1, (130, 126, 120))
        c.rect(30 + half, y, 30 + half + 2, y + 1, (130, 126, 120))
    for _ in range(50):
        x, y = r.randint(10, 50), r.randint(40, FLOOR_Y)
        c.rect(x, y, x + 2, y + 1, (70, 54, 38))
    for _ in range(160):                                      # the broken wall and dirt spilled out of it
        x = r.uniform(0, 80)
        y = r.uniform(FLOOR_Y - 10, FLOOR_Y + 20)
        if y < FLOOR_Y - 10 + abs(x - 30) * 0.25:
            continue
        chunk(c, int(x), int(y), r.randint(2, 7), r.randint(2, 4), r.choice([(110, 86, 60), (96, 74, 52)] + STONES[:3] + [WHITE]))
    # the doorway at the right end, cut off into the blue room (wide, brown frame, pale blue beyond)
    D0, D1 = 466, 506
    c.rect(D0 - 3, 40, D1 + 3, FLOOR_Y, (120, 84, 50))
    c.rect(D0, 43, D1, FLOOR_Y, (150, 178, 202))
    c.rect(D0, 43, D1, 47, (200, 202, 200))                   # its ceiling
    c.rect(D0 + 10, 58, D1, 82, (236, 238, 236))              # the end of the whiteboard
    c.rect(D0 + 10, 82, D1, 83, (170, 172, 176))
    c.rect(D0, FLOOR_Y - 4, D1, FLOOR_Y, (40, 48, 90))        # navy baseboard
    c.rect(D0 + 2, 46, D0 + 5, FLOOR_Y, (100, 70, 42))        # the door, swung open against the jamb
    # floor: glossy off-white tile, brown bands at every pilaster, worn
    TILE = np.array([206, 206, 200])
    for y in range(FLOOR_Y, H):
        c.rect(0, y, W, y + 1, TILE * (0.9 + 0.1 * (y - FLOOR_Y) / (H - FLOOR_Y)))
    for _ in range(2400):
        x, y = r.randrange(W), r.randrange(FLOOR_Y, H)
        c.px(x, y, r.choice([(190, 190, 186), (214, 214, 208), (180, 180, 176)]))
    for y in (FLOOR_Y + 6, FLOOR_Y + 15, FLOOR_Y + 27):
        c.rect(0, y, W, y + 1, (184, 184, 178))
    c.rect(0, FLOOR_Y, W, FLOOR_Y + 3, (80, 80, 84))
    for x in PILS:
        for y in range(FLOOR_Y, H):
            k = (y - FLOOR_Y) * 0.22
            c.rect(x - k, y, x + 9 - k * 0.6, y + 1, (118, 74, 58))
    for y in range(FLOOR_Y, H):                               # the doorway's threshold band
        k = (y - FLOOR_Y) * 0.22
        c.rect(D0 - k, y, D1 - k * 0.6, y + 1, (150, 116, 84) if y < FLOOR_Y + 3 else (196, 198, 196))
    for _ in range(80):                                       # dirt tracked out of the tunnel
        x = int(abs(r.gauss(30, 70)))
        y = r.randrange(FLOOR_Y + 2, H)
        c.rect(x, y, x + r.randint(1, 3), y + 1, (110, 86, 60))
    for _ in range(120):                                      # ceiling dust and bits
        x, y = r.randrange(W), r.randrange(FLOOR_Y + 2, H)
        c.px(x, y, r.choice([(170, 170, 164), (150, 150, 146)]))
    # light: daylight through the window bay (behind the camera too), the rest dim
    yy, xx = np.mgrid[0:H, 0:W]
    light = np.full((H, W), 0.62)
    for bx in range(150, 420, 60):
        for y in range(46, H):
            sh = (H - y) * 0.32 + (6 if y < FLOOR_Y else 0)
            a, b = int(bx + sh), int(bx + 34 + sh)
            light[y, max(0, a):max(0, min(W, b))] = 1.0
    win = (xx > PILS[2] + 10) & (xx < PILS[4]) & (yy > 35) & (yy < 79)
    light[win] = 1.0
    soft = light.copy()
    soft[:, 1:-1] = (light[:, :-2] + 2 * light[:, 1:-1] + light[:, 2:]) / 4
    light = soft
    light[:, :70] *= np.clip(0.75 + 0.25 * xx[:, :70] / 70, 0, 1)   # darker at the tunnel hole
    c.save("bg_main_hall.png", light)
    return c


# =================================================================== 4. the blue room (Martin's photos)
BLUE = (150, 178, 202)


def high_table(c, x, top_y=80, w=22):
    c.rect(x - w // 2, top_y, x + w // 2, top_y + 2, (186, 150, 100))      # wood top, edge on
    c.rect(x - w // 2, top_y + 2, x + w // 2, top_y + 3, (120, 96, 66))
    c.rect(x - 1, top_y + 3, x + 1, 124, (176, 180, 184))                  # steel post
    c.rect(x - 3, top_y + 14, x + 3, top_y + 16, (150, 154, 160))
    c.line(x, 124, x - 9, 128, (150, 154, 160))                            # cross foot
    c.line(x, 124, x + 9, 128, (150, 154, 160))
    c.line(x, 124, x - 4, 126, (120, 124, 130))
    c.line(x, 124, x + 5, 125, (120, 124, 130))


def chair(c, x, facing=1):
    c.rect(x, 104, x + 10, 106, (30, 34, 60))                              # navy seat
    c.rect(x + (9 if facing > 0 else 0), 88, x + (10 if facing > 0 else 1), 106, (26, 26, 30))
    c.rect(x + (8 if facing > 0 else 0), 89, x + (11 if facing > 0 else 2), 100, (30, 30, 36))
    for lx in (x, x + 9):
        c.rect(lx, 106, lx + 1, 120, (26, 26, 30))


def blue_room():
    W = 320
    c = Canvas(W, 44)
    r = c.rnd
    # ceiling: white drop tiles, then a grey-blue bulkhead stepping down round the walls
    c.rect(0, 0, W, 10, (214, 214, 208))
    for x in range(0, W, 12):
        c.rect(x, 0, x + 1, 10, (176, 176, 170))
    c.rect(0, 5, W, 6, (176, 176, 170))
    for x in (40, 136, 232):
        c.rect(x, 0, x + 7, 3, (40, 40, 44))                               # missing tiles
    c.rect(0, 10, W, CEIL + 4, (126, 150, 172))                            # bulkhead face
    c.rect(0, CEIL + 4, W, CEIL + 5, (90, 110, 130))
    # back wall: pale blue, navy baseboard; a column steps the wall forward near the doors
    c.rect(0, CEIL + 5, W, FLOOR_Y, BLUE)
    for _ in range(900):
        x, y = r.randrange(W), r.randrange(CEIL + 5, FLOOR_Y)
        c.shade(x, y, x + 1, y + r.randrange(2, 6), r.uniform(0.95, 1.04))
    c.rect(0, FLOOR_Y - 4, W, FLOOR_Y, (32, 40, 86))
    COL0, COL1 = 238, 248
    c.rect(COL0, CEIL + 5, COL1, FLOOR_Y, (162, 188, 210))
    c.rect(COL1, CEIL + 5, COL1 + 1, FLOOR_Y, (118, 140, 162))
    c.rect(COL0, FLOOR_Y - 4, COL1, FLOOR_Y, (32, 40, 86))
    # the left edge: the doorway back to the main hall, seen from inside (white hall beyond)
    c.rect(0, 40, 26, FLOOR_Y, (120, 84, 50))
    c.rect(3, 43, 23, FLOOR_Y, (226, 226, 220))
    c.rect(3, 43, 23, 47, (196, 196, 190))
    c.rect(3, 47, 9, FLOOR_Y, BRICK)                                       # a pilaster's edge, across the hall
    c.rect(9, 47, 10, FLOOR_Y, (90, 42, 30))
    c.rect(13, 60, 23, FLOOR_Y, (176, 124, 66))                            # a wood door over there
    c.rect(3, FLOOR_Y - 3, 23, FLOOR_Y, (24, 24, 30))
    # the long whiteboard: aluminium frame, marker tray, old scribbles (no words)
    B0, B1, BT, BB = 34, 196, 44, 84
    c.rect(B0 - 2, BT - 2, B1 + 2, BB + 2, (176, 180, 186))
    c.rect(B0, BT, B1, BB, (238, 240, 238))
    c.rect(B0 - 2, BB + 2, B1 + 2, BB + 4, (150, 154, 160))
    for x, col in ((60, (30, 30, 34)), (64, (180, 40, 40)), (120, (30, 60, 160)), (126, (40, 40, 40))):
        c.rect(x, BB + 1, x + 4, BB + 2, col)                              # markers in the tray
    c.rect(150, BB, 156, BB + 2, (40, 40, 40))                             # the eraser
    for _ in range(8):                                                     # notes in rows, too small to read
        sx, sy = r.randint(B0 + 4, B1 - 30), r.randint(BT + 3, BB - 16)
        ink = r.choice([(90, 90, 96), (90, 90, 96), (170, 90, 90), (100, 120, 180)])
        for row in range(r.randint(2, 5)):
            y = sy + row * 3
            x = sx + r.randint(0, 3)
            for _ in range(r.randint(4, 9)):
                w = r.randint(1, 3)
                if y < BB - 2:
                    c.rect(x, y, x + w, y + 1, ink)
                    if r.random() < 0.4:
                        c.px(x + r.randint(0, w), y - 1, ink)
                x += w + 1
    for k in range(10):                                                    # a stick figure doodle
        pass
    c.line(110, 56, 110, 66, (90, 90, 96))
    c.rect(108, 52, 113, 56, (238, 240, 238))
    for k in range(8):
        a = k / 8 * 2 * np.pi
        c.px(110 + round(2 * np.cos(a)), 54 + round(2 * np.sin(a)), (90, 90, 96))
    c.line(110, 66, 107, 72, (90, 90, 96))
    c.line(110, 66, 113, 72, (90, 90, 96))
    c.line(106, 60, 114, 59, (90, 90, 96))
    for k in range(16):                                                    # a doodled circle, like the photo's
        a = k / 16 * 2 * np.pi
        c.px(178 + int(7 * np.cos(a)), 62 + int(6 * np.sin(a)), (70, 70, 76))
    for x0 in range(B0 + 20, B1 - 10, 37):                                 # streaks where it was wiped
        c.shade(x0, BT + 2, x0 + 14, BT + 6, 0.97)
    # wall bits: switch plates, outlets, a fire alarm pull, a thermostat
    for x, y, w, h, col in ((204, 66, 4, 6, (176, 176, 168)), (220, 62, 6, 6, (160, 160, 150)),
                            (172, 98, 4, 5, (196, 186, 150)), (182, 98, 3, 5, (196, 186, 150)),
                            (232, 66, 4, 6, (190, 40, 40)), (232, 84, 4, 4, (190, 40, 40)),
                            (296, 76, 4, 4, (60, 90, 200))):
        c.rect(x, y, x + w, y + h, col)
    # the glass double doors on the right: steel frame, transom, sidelight, push bars; the pile outside
    G0, G1, GT = 254, 316, 26
    c.rect(G0, GT, G1, FLOOR_Y, (196, 192, 180))                           # frame, warm grey
    c.rect(G0 - 2, GT - 4, G0 + 30, GT - 1, (200, 40, 40))                 # (exit light, dark, no letters)
    c.shade(G0 - 2, GT - 4, G0 + 30, GT - 1, 0.5)
    c.rect(G0 + 8, GT - 5, G0 + 20, GT - 1, (150, 40, 40))
    panes = [(G0 + 3, GT + 3, G1 - 3, GT + 18),                              # transom
             (G0 + 3, GT + 22, G0 + 21, FLOOR_Y - 3),                        # left door
             (G0 + 24, GT + 22, G0 + 42, FLOOR_Y - 3),                       # right door
             (G0 + 46, GT + 22, G1 - 3, FLOOR_Y - 3)]                        # sidelight
    for x0, y0, x1, y1 in panes:
        for y in range(y0, y1):                                            # dusk outside
            t = (y - GT) / (FLOOR_Y - GT)
            c.rect(x0, y, x1, y + 1, (int(150 - 70 * t), int(158 - 70 * t), int(170 - 60 * t)))
    c.rect(G0 + 3, GT + 4, G1 - 3, GT + 8, (120, 124, 136))               # a lamp post and the courtyard far off
    c.rect(G1 - 12, GT + 4, G1 - 11, GT + 18, (60, 62, 66))
    c.rect(G1 - 14, GT + 3, G1 - 9, GT + 5, (230, 226, 200))
    # the bodies, heaped against the glass: lower two thirds dark with limbs, a hand and a face pressed flat
    CLOTH = [(40, 44, 60), (70, 76, 96), (96, 70, 56), (60, 70, 50), (120, 116, 108), (30, 30, 34), (110, 40, 40)]
    SKIN = [(176, 136, 104), (140, 100, 72), (100, 70, 52), (196, 160, 130)]
    pile_top = lambda x: GT + 30 + int(6 * np.sin((x - G0) / 9.0))
    for x0, y0, x1, y1 in panes[1:]:
        for _ in range(60):
            bx, by = r.randint(x0 - 4, x1), r.randint(pile_top(x0), y1)
            w, h = r.randint(5, 12), r.randint(3, 6)
            col = tuple(int(v * 0.55) for v in r.choice(CLOTH + SKIN[:2]))
            for yy in range(by, min(y1, by + h)):
                for xx in range(max(x0, bx), min(x1, bx + w)):
                    c.px(xx, yy, col)
        for _ in range(3):                                                 # arms flattened on the glass
            ax, ay = r.randint(x0 + 2, x1 - 4), r.randint(pile_top(x0) - 4, y1 - 10)
            sk = r.choice(SKIN)
            ln = r.randint(6, 10)
            for k in range(ln):
                for xx in (ax + k // 3, ax + k // 3 + 1):
                    if x0 <= xx < x1 and y0 <= ay + k < y1:
                        c.px(xx, ay + k, sk)
            for f in range(4):                                             # fingers spread
                if x0 <= ax - 1 + f < x1 and y0 <= ay - 2 < y1:
                    c.px(ax - 1 + f, ay - 2 - (f % 2), sk)
        for _ in range(4):                                                 # smears
            sx, sy = r.randint(x0, x1 - 2), r.randint(pile_top(x0) - 8, y1 - 6)
            for k in range(r.randint(3, 8)):
                if y0 <= sy + k < y1:
                    c.px(sx, sy + k, (110, 30, 26))
    fx, fy = G0 + 30, GT + 40                                              # a face against the right door
    c.rect(fx, fy, fx + 6, fy + 7, (160, 122, 94))
    c.rect(fx, fy - 2, fx + 6, fy, (40, 30, 26))
    c.px(fx + 1, fy + 3, (40, 30, 30))
    c.px(fx + 4, fy + 3, (40, 30, 30))
    c.rect(fx + 2, fy + 5, fx + 4, fy + 6, (90, 40, 40))
    for x in (G0 + 21, G0 + 42):                                           # mullions between the leaves
        c.rect(x, GT + 18, x + 3, FLOOR_Y, (196, 192, 180))
    c.rect(G0, GT + 18, G1, GT + 22, (196, 192, 180))
    for x0 in (G0 + 3, G0 + 24):                                           # push bars and closers
        c.rect(x0, 72, x0 + 18, 75, (210, 210, 206))
        c.rect(x0, 75, x0 + 18, 76, (130, 130, 126))
        c.rect(x0 + 2, GT + 22, x0 + 8, GT + 25, (150, 150, 146))
    c.rect(G0 + 21, 60, G0 + 24, 90, (176, 176, 170))                      # the centre post, with the chain gone
    c.rect(G0, FLOOR_Y - 2, G1, FLOOR_Y, (150, 146, 136))
    for x0, y0, x1, y1 in panes:                                           # glass glare streaks
        for k in range(0, y1 - y0, 14):
            c.line(x0 + 2, y0 + k + 6, x0 + 6, y0 + k + 1, (210, 216, 222))
    # furniture: the long table and chairs on the left, high tables, the white bin
    c.rect(44, 96, 120, 98, (212, 200, 170))                               # long table top, pale
    c.rect(44, 98, 120, 99, (150, 140, 120))
    c.rect(80, 99, 83, 122, (150, 154, 160))
    c.rect(72, 122, 92, 124, (130, 134, 140))
    chair(c, 34, 1)
    chair(c, 100, -1)
    chair(c, 128, -1)
    c.line(126, 104, 136, 120, (26, 26, 30))                               # one knocked over
    high_table(c, 166)
    high_table(c, 222, 82)
    c.rect(206, 94, 216, 116, (226, 226, 220))                             # the bin, white box, liner sagging
    c.rect(206, 92, 216, 94, (30, 30, 34))
    c.rect(216, 94, 217, 116, (180, 180, 176))
    # floor: white speckled terrazzo, a dark band along the wall, blue mats at the doors, a crack
    for y in range(FLOOR_Y, H):
        k = 0.92 + 0.08 * (y - FLOOR_Y) / (H - FLOOR_Y)
        c.rect(0, y, W, y + 1, tuple(int(v * k) for v in (226, 224, 216)))
    for _ in range(2600):
        x, y = r.randrange(W), r.randrange(FLOOR_Y, H)
        c.px(x, y, r.choice([(196, 194, 186), (208, 204, 196), (180, 178, 172), (214, 210, 200)]))
    c.rect(0, FLOOR_Y, W, FLOOR_Y + 6, (64, 70, 90))                      # the dark border tiles
    for _ in range(300):
        x, y = r.randrange(W), r.randrange(FLOOR_Y, FLOOR_Y + 6)
        c.px(x, y, (92, 96, 110))
    c.rect(0, FLOOR_Y + 6, W, FLOOR_Y + 7, (110, 110, 112))
    for y in range(FLOOR_Y + 1, FLOOR_Y + 12):                             # the mat in front of the doors
        k = (y - FLOOR_Y) * 0.6
        c.rect(244 - k, y, 304 - k, y + 1, (40, 70, 150))
    c.rect(256, FLOOR_Y + 4, 274, FLOOR_Y + 7, (80, 110, 180))
    x, y = 0, 140                                                          # the long crack across the floor
    while x < W:
        c.px(x, y, (176, 172, 164))
        x += 1
        if r.random() < 0.3:
            y = min(H - 2, max(128, y + r.choice([-1, 1])))
    c.line(0, 133, W, 131, (186, 184, 178))                                # a seam line
    for y in range(FLOOR_Y, H):                                            # threshold to the hall
        c.rect(0, y, 26 - (y - FLOOR_Y) * 0.22, y + 1, (206, 206, 200))
    # light: grey daylight squeezing past the bodies at the doors, the rest dim
    yy, xx = np.mgrid[0:H, 0:W]
    light = np.full((H, W), 0.66)
    g = np.clip(1 - np.hypot((xx - 280) / 150, (yy - 110) / 80), 0, 1)
    light += 0.4 * g ** 1.3
    gl = np.clip(1 - np.hypot((xx - 10) / 70, (yy - 100) / 60), 0, 1)
    light += 0.25 * gl
    light[GT:FLOOR_Y, G0:G1] = np.maximum(light[GT:FLOOR_Y, G0:G1], 0.95)
    light *= 0.88 + 0.12 * np.clip((yy - 20) / 80, 0, 1)
    c.save("bg_blue_room.png", light)
    return c


if __name__ == "__main__":
    cavein()
    dirt_tunnel()
    main_hall()
    blue_room()
