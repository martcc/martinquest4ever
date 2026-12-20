"""Opening shot for chapter 1: the real GSSM campus from above, restyled to ruined pixel art.

    python3 tools/build_gssm_intro.py <overhead photo>

Writes assets/gssm/intro/overhead.png (the campus, 256x150, shown 4x), fire.png (the burning spots on
their own layer so the game can make them flicker) and spots.json (where the fires are, for the
smoke, and where the camera zooms in). Positions below
are fractions of the photo, so another overhead shot of the same campus only needs them nudged.
"""
import colorsys
import json
import random
import sys
from pathlib import Path

from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "gssm" / "intro"
W, H = 256, 150

# Places on the photo (fractions of width, height).
LOBBY = (0.502, 0.345)          # the Center Lobby doors: the teachers are piled here
LAWN = (0.50, 0.66)             # where the party wakes up
FIRES = [(0.20, 0.25), (0.33, 0.22), (0.62, 0.23), (0.84, 0.25), (0.12, 0.52), (0.88, 0.58),
         (0.78, 0.82), (0.06, 0.80), (0.47, 0.20)]
ROOF_HOLES = [(0.33, 0.23, 9, 4), (0.62, 0.24, 7, 3), (0.12, 0.55, 6, 5), (0.88, 0.60, 5, 6)]
CARS = [(0.455, 0.92), (0.485, 0.92), (0.515, 0.92), (0.548, 0.92)]


def ruin(rgb, r):
    """Recolour one photo pixel to the burnt-out, dusk-lit version."""
    h, s, v = colorsys.rgb_to_hsv(*(c / 255 for c in rgb))
    hue = h * 360
    if 55 <= hue <= 175 and s > 0.18:            # plants
        if v < 0.34 and r.random() < 0.6:        # tree canopy: burnt to black sticks
            h, s, v = 0.04, 0.3, v * 0.42
        elif v < 0.34:                           # what's left of the leaves
            h, s, v = 0.10, 0.45, v * 0.85
        else:                                    # grass, hedges: dead and yellow
            h, s, v = 0.11 + r.uniform(-0.015, 0.015), 0.5, v * 0.78
    elif s < 0.15:                               # roofs, paving, concrete: cold slate
        h, s, v = 0.66, 0.12, v * 0.78
    else:                                        # brick
        h, s, v = 0.02, min(1, s * 1.1), v * 0.82
    cr, cg, cb = colorsys.hsv_to_rgb(h, min(1, s), min(1, v))
    cr, cg, cb = cr * 0.97 + 0.03, cg * 0.92, cb * 0.84 + 0.02   # a little fire light
    return tuple(int(max(0, min(1, c)) * 255) for c in (cr, cg, cb))


def at(f):
    return int(f[0] * W), int(f[1] * H)


def main(photo):
    r = random.Random(7)
    src = Image.open(photo).convert("RGB")
    # crop to the screen's shape around the middle of the campus, then shrink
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
    img = img.quantize(colors=40, method=Image.MEDIANCUT, dither=Image.NONE).convert("RGBA")
    px = img.load()

    def put(x, y, c):
        if 0 <= x < W and 0 <= y < H:
            px[x, y] = c + (255,) if len(c) == 3 else c

    # scorch marks across the lawn and paths
    for _ in range(26):
        cx, cy = r.randint(0, W - 1), r.randint(int(H * 0.35), H - 1)
        for _ in range(30):
            x, y = cx + int(r.gauss(0, 3)), cy + int(r.gauss(0, 2))
            if 0 <= x < W and 0 <= y < H:
                c = px[x, y]
                put(x, y, (c[0] // 2, c[1] // 2, c[2] // 2))
    # holes burnt through the roofs
    for (fx, fy, w, h) in ROOF_HOLES:
        x0, y0 = at((fx, fy))
        for y in range(y0 - h // 2, y0 + h // 2 + 1):
            for x in range(x0 - w // 2, x0 + w // 2 + 1):
                if r.random() < 0.85:
                    put(x, y, (22, 14, 16))
    # burnt-out cars in the turnaround
    for c in CARS:
        x, y = at(c)
        for yy in range(-2, 3):
            put(x, y + yy, (26, 20, 20))
            put(x + 1, y + yy, (40, 30, 28))
        put(x, y - 1, (150, 70, 30))
    # the pile of teachers at the Center Lobby
    lx, ly = at(LOBBY)
    cloth = [(70, 64, 76), (96, 76, 64), (120, 116, 120), (56, 80, 110), (50, 76, 58), (170, 164, 150)]
    for i in range(140):
        t = r.random()
        x = lx + int(r.uniform(-7, 7) * (1 - t * 0.5))
        y = ly + 3 + int(r.uniform(-3, 3) * (1 - t * 0.5))
        put(x, y, r.choice(cloth + [(150, 124, 104), (120, 98, 86)]))
    for _ in range(40):
        put(lx + int(r.gauss(0, 7)), ly + 7 + r.randint(0, 3), r.choice([(110, 20, 22), (74, 14, 18)]))
    # a few more bodies dropped around the courtyard
    for _ in range(9):
        x, y = lx + r.randint(-40, 40), ly + r.randint(14, 60)
        put(x, y, r.choice(cloth))
        put(x + 1, y, r.choice(cloth))
        put(x + 2, y, (150, 124, 104))
        put(x, y + 1, (90, 16, 18))
    # the three of you, out cold on the lawn (Joseph, Sanjeev, Ben)
    wx, wy = at(LAWN)
    for k, col in enumerate([(206, 70, 60), (70, 140, 210), (200, 170, 60)]):
        x, y = wx - 7 + k * 6, wy - 2 + (k % 2) * 3
        put(x - 1, y - 1, (30, 22, 20))          # shadow outline so they read from up high
        for i in range(5):
            put(x + i, y - 1, (30, 22, 20))
            put(x + i, y + 2, (30, 22, 20))
        put(x, y, (220, 186, 160))               # head
        put(x, y + 1, (60, 40, 30))
        for i in range(1, 4):                    # body
            put(x + i, y, col)
            put(x + i, y + 1, col)
        put(x + 4, y, (40, 40, 60))              # legs
        put(x + 4, y + 1, (40, 40, 60))
    img.save(OUT / "overhead.png")

    # fire layer: glow pools with flames licking up, flickered by the game
    fire = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    fp = fire.load()

    def over(x, y, c):
        if 0 <= x < W and 0 <= y < H and fp[x, y][3] < c[3]:
            fp[x, y] = c

    for f in FIRES:
        x0, y0 = at(f)
        for y in range(y0 - 8, y0 + 6):          # glow on the roof around it
            for x in range(x0 - 9, x0 + 10):
                d = ((x - x0) ** 2 + ((y - y0) * 1.4) ** 2) ** 0.5
                if d < 9 and (x + y) % 2 == 0 or d < 6:
                    over(x, y, (230, 110, 40, int(110 * (1 - d / 9))))
        for k in range(-4, 5):                   # flame tongues
            hgt = r.randint(4, 9) - abs(k)
            for j in range(max(1, hgt)):
                c = (255, 230, 120, 255) if j < hgt // 3 and abs(k) < 2 else (250, 150, 50, 255) if j < hgt * 2 // 3 else (200, 70, 30, 255)
                over(x0 + k + (1 if j > 2 and k > 0 else 0), y0 - j, c)
        over(x0, y0 + 1, (255, 240, 170, 255))
    fire.save(OUT / "fire.png")

    # where the fires and the lobby are, for the game to put smoke and the camera on
    (OUT / "spots.json").write_text(json.dumps({
        "fires": [list(at(f)) for f in FIRES], "lobby": list(at(LOBBY)), "lawn": list(at(LAWN))}))
    print("wrote", OUT)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    main(sys.argv[1])
