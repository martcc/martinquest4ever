"""Opening shot for chapter 1: the real GSSM campus from above, restyled to pixel art of a school that
has been abandoned for a long time: roofs caved in, the east end of the main building collapsed,
rubble, craters, dry overgrown lawn, rusted cars. Nothing burning: whatever happened, happened a
while ago.

    python3 tools/build_gssm_intro.py <overhead photo>

Writes assets/gssm/intro/overhead.png (256x150, shown 4x) and spots.json (where the camera sinks
in). Places below are fractions of the photo, so another overhead shot of the same campus only needs
them nudged.
"""
import colorsys
import json
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "gssm" / "intro"
W, H = 256, 150

LOBBY = (0.502, 0.345)          # the Center Lobby doors: the teachers are piled here
LAWN = (0.50, 0.66)             # where the party wakes up
# Roofs that fell in, showing the rooms underneath: (x0, y0, x1, y1) as fractions of the photo.
CAVED = [(0.26, 0.19, 0.37, 0.265), (0.58, 0.195, 0.64, 0.255), (0.05, 0.45, 0.17, 0.58),
         (0.03, 0.74, 0.12, 0.84), (0.86, 0.52, 0.95, 0.66), (0.78, 0.74, 0.85, 0.84)]
# Whole pieces of building that came down into a heap: (x0, y0, x1, y1).
COLLAPSED = [(0.72, 0.17, 0.86, 0.30), (0.17, 0.27, 0.23, 0.36)]
# Bare dirt patches in the lawn.
BARE = [(0.45, 0.60, 7, 4), (0.56, 0.70, 6, 3), (0.37, 0.80, 5, 3), (0.62, 0.52, 4, 3)]
CRATERS = [(0.40, 0.55, 5), (0.60, 0.78, 4), (0.30, 0.90, 6), (0.72, 0.45, 4), (0.53, 0.47, 3)]
CARS = [(0.455, 0.92), (0.485, 0.92), (0.515, 0.92), (0.548, 0.92)]

DUST = (196, 186, 166)
SHADOW = (36, 32, 30)
RUBBLE = [(150, 142, 128), (122, 114, 104), (176, 166, 148), (96, 88, 82), (128, 112, 98), (70, 64, 60)]


def ruin(rgb, r):
    """Recolour one photo pixel: faded, dusty, the plants dried out or gone wild."""
    h, s, v = colorsys.rgb_to_hsv(*(c / 255 for c in rgb))
    hue = h * 360
    if 55 <= hue <= 175 and s > 0.18:            # plants
        if v < 0.34:                             # tree canopy: half bare, grey-olive
            if r.random() < 0.45:
                h, s, v = 0.08, 0.12, v * 0.8 + 0.08
            else:
                h, s, v = 0.20, 0.30, v * 0.9
        else:                                    # lawn: dry, with weeds
            h, s, v = 0.13 + r.uniform(-0.02, 0.03), 0.30, v * 0.82
    elif s < 0.15:                               # roofs, paving: sun-bleached
        s, v = s * 0.5, v * 0.9 + 0.04
    else:                                        # brick: faded
        s, v = s * 0.6, v * 0.9
    cr, cg, cb = colorsys.hsv_to_rgb(h, min(1, s), min(1, v))
    k = 0.18                                     # a layer of dust over everything
    cr, cg, cb = (c * (1 - k) + d / 255 * k for c, d in zip((cr, cg, cb), DUST))
    return tuple(int(max(0, min(1, c)) * 255) for c in (cr, cg, cb))


def at(f):
    return int(f[0] * W), int(f[1] * H)


def main(photo):
    r = random.Random(11)
    src = Image.open(photo).convert("RGB")
    sw, sh = src.size
    ch = int(sw * H / W)
    if ch <= sh:
        top = (sh - ch) // 2
        src = src.crop((0, top, sw, top + ch))
    img = src.resize((W, H), Image.LANCZOS).filter(ImageFilter.SHARPEN)
    px = img.load()
    for y in range(H):
        for x in range(W):
            px[x, y] = ruin(px[x, y], r)
    img = img.quantize(colors=40, method=Image.MEDIANCUT, dither=Image.NONE).convert("RGB")
    px = img.load()

    def put(x, y, c):
        if 0 <= x < W and 0 <= y < H:
            px[x, y] = c

    def get(x, y):
        return px[min(W - 1, max(0, x)), min(H - 1, max(0, y))]

    def blob(cx, cy, hw, hh, rough=0.35):
        """Points inside a ragged ellipse."""
        out = []
        for y in range(int(cy - hh - 2), int(cy + hh + 3)):
            for x in range(int(cx - hw - 2), int(cx + hw + 3)):
                d = ((x - cx) / max(1, hw)) ** 2 + ((y - cy) / max(1, hh)) ** 2
                if d < 1 - rough + r.random() * rough * 2:
                    out.append((x, y))
        return out

    def clump(x, y, c):
        """A 2x2-ish lump of rubble, lit from the top left."""
        put(x, y, c)
        put(x + 1, y, c)
        put(x, y + 1, tuple(int(v * 0.75) for v in c))
        put(x + 1, y + 1, tuple(int(v * 0.6) for v in c))

    # bare dirt and weeds in the lawn
    for (fx, fy, hw, hh) in BARE:
        cx, cy = at((fx, fy))
        for (x, y) in blob(cx, cy, hw, hh, 0.5):
            put(x, y, r.choice([(150, 136, 112), (138, 124, 102), (160, 146, 120)]))
    for _ in range(140):
        x, y = r.randint(0, W - 1), r.randint(int(H * 0.3), H - 1)
        c = get(x, y)
        if c[0] > 120 and abs(c[0] - c[1]) < 30:          # weeds pushing through light ground
            put(x, y, (96, 100, 70))
            put(x + 1, y, (84, 90, 62))
    # craters: dark scooped centre, a ring of thrown-out dirt
    for (fx, fy, rad) in CRATERS:
        cx, cy = at((fx, fy))
        for (x, y) in blob(cx, cy, rad + 2, rad + 1, 0.15):
            put(x, y, (150, 136, 112) if (x + y) % 3 else (130, 118, 96))
        for (x, y) in blob(cx, cy, rad, rad * 0.7, 0.1):
            put(x, y, (82, 72, 62) if x - cx > -rad * 0.3 else (60, 52, 46))
    # roofs caved in: the rooms show underneath, walls standing, floors full of rubble
    for (fx0, fy0, fx1, fy1) in CAVED:
        x0, y0, x1, y1 = int(fx0 * W), int(fy0 * H), int(fx1 * W), int(fy1 * H)
        inside = set()
        for y in range(y0, y1 + 1):
            # chipped, stepped edges instead of a clean rectangle
            a0 = x0 + (r.randint(0, 2) if r.random() < 0.5 else 0)
            a1 = x1 - (r.randint(0, 2) if r.random() < 0.5 else 0)
            for x in range(a0, a1 + 1):
                inside.add((x, y))
                put(x, y, (84, 76, 68))
        rw, rh = r.randint(5, 7), r.randint(4, 6)
        for (x, y) in inside:
            if (x - x0) % rw == 0 or (y - y0) % rh == 0:       # walls between the rooms
                put(x, y, (150, 144, 132))
                if (x, y + 1) in inside and (y + 1 - y0) % rh != 0:
                    put(x, y + 1, (40, 36, 34))
        for _ in range(len(inside) // 10):
            x, y = r.choice(list(inside))
            clump(x, y, r.choice(RUBBLE))
        for (x, y) in inside:                               # broken roof edge catching light
            if (x, y - 1) not in inside or (x - 1, y) not in inside:
                put(x, y, (196, 190, 178))
    # whole sections down: a heap of rubble, lit from the top left, spilling out the front
    for (fx0, fy0, fx1, fy1) in COLLAPSED:
        x0, y0, x1, y1 = fx0 * W, fy0 * H, fx1 * W, fy1 * H
        cx, cy, hw, hh = (x0 + x1) / 2, (y0 + y1) / 2 + (y1 - y0) * 0.15, (x1 - x0) / 2 * 1.1, (y1 - y0) / 2 * 1.15
        for y in range(int(cy - hh - 2), int(cy + hh + 3)):
            for x in range(int(cx - hw - 2), int(cx + hw + 3)):
                d = ((x - cx) / hw) ** 2 + ((y - cy) / hh) ** 2
                if d > 1 + r.uniform(-0.15, 0.15):
                    continue
                light = 1.0 - 0.45 * ((x - cx) / hw * 0.5 + (y - cy) / hh * 0.8 + 0.6) - 0.25 * d
                base = r.choice(RUBBLE)
                put(x, y, tuple(max(0, min(255, int(c * (0.75 + light * 0.5)))) for c in base))
        for _ in range(int(hw * hh * 0.5)):
            x, y = int(cx + r.uniform(-hw, hw) * 0.8), int(cy + r.uniform(-hh, hh) * 0.8)
            clump(x, y, r.choice(RUBBLE))
        for _ in range(int(hw)):                       # floor slabs tilted in the heap
            x, y = int(cx + r.uniform(-hw, hw) * 0.7), int(cy + r.uniform(-hh, hh) * 0.6)
            for i in range(r.randint(3, 6)):
                put(x + i, y + i // 3, (170, 164, 150))
                put(x + i, y + i // 3 + 1, (70, 64, 60))
        for _ in range(int(hw)):                       # bent rebar
            x, y = int(cx + r.uniform(-hw, hw) * 0.7), int(cy + r.uniform(-hh, hh) * 0.7)
            for i in range(r.randint(2, 4)):
                put(x + i, y - i // 2, (60, 44, 40))
    # rubble lumps along the bottoms of the walls and on the paths
    for _ in range(70):
        x, y = r.randint(0, W - 2), r.randint(int(H * 0.15), H - 2)
        if r.random() < 0.6:
            clump(x, y, r.choice(RUBBLE))
    # cars: long dead, rusted out
    for c in CARS:
        x, y = at(c)
        for yy in range(-2, 3):
            put(x, y + yy, (92, 60, 44))
            put(x + 1, y + yy, (120, 78, 52))
        put(x, y - 1, (50, 40, 36))
        put(x + 1, y + 1, (50, 40, 36))
    # the pile of teachers at the Center Lobby
    lx, ly = at(LOBBY)
    cloth = [(84, 80, 88), (104, 88, 76), (126, 122, 124), (70, 88, 110), (66, 84, 68), (170, 164, 150)]
    for i in range(140):
        t = r.random()
        x = lx + int(r.uniform(-7, 7) * (1 - t * 0.5))
        y = ly + 3 + int(r.uniform(-3, 3) * (1 - t * 0.5))
        put(x, y, r.choice(cloth + [(150, 128, 110), (122, 104, 92)]))
    for _ in range(24):
        put(lx + int(r.gauss(0, 7)), ly + 7 + r.randint(0, 3), r.choice([(96, 40, 36), (74, 34, 32)]))
    # the three of you, out cold on the lawn (Joseph, Sanjeev, Ben)
    wx, wy = at(LAWN)
    for k, col in enumerate([(206, 70, 60), (70, 140, 210), (200, 170, 60)]):
        x, y = wx - 7 + k * 6, wy - 2 + (k % 2) * 3
        put(x - 1, y - 1, (30, 22, 20))
        for i in range(5):
            put(x + i, y - 1, (30, 22, 20))
            put(x + i, y + 2, (30, 22, 20))
        put(x, y, (220, 186, 160))
        put(x, y + 1, (60, 40, 30))
        for i in range(1, 4):
            put(x + i, y, col)
            put(x + i, y + 1, col)
        put(x + 4, y, (40, 40, 60))
        put(x + 4, y + 1, (40, 40, 60))
    img.save(OUT / "overhead.png")
    (OUT / "spots.json").write_text(json.dumps({"lobby": list(at(LOBBY)), "lawn": list(at(LAWN))}))
    print("wrote", OUT)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    main(sys.argv[1])
