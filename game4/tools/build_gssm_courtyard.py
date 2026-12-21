"""Courtyard background for chapter 1, made from a real photo of the front of the main building
(three brick floors, grey roof with arched dormers, the stone Center Lobby tower), pixelated and then
wrecked by hand at pixel level: long abandoned, part of the east end and a piece of the west roof
collapsed, windows blown out, rubble, weeds, stains. Nothing burning.

    python3 tools/build_gssm_courtyard.py <front photo>

Writes assets/gssm/bg_courtyard.png (1/4 size, shown 4x like every other background). The
level's courtyard things (data/gssm_level.json) are placed to match this picture: the lobby doors
are at LOBBY_X.
"""
import colorsys
import json
import random
import sys
from pathlib import Path

from PIL import Image, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_gssm_art as art  # noqa: E402  (shared palette, body pile, Canvas)

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "gssm" / "bg_courtyard.png"
H = art.H                      # 150
BASE = 108                     # where the building meets the ground
PHOTO_TOP, PHOTO_BASE = 88, 342   # rows of the photo to use: just above the gables to the ground
SKY0, SKY1 = (104, 106, 108), (150, 146, 136)   # flat, dusty overcast
DUST = (196, 186, 166)


def is_sky(c):
    r, g, b = c
    return b > 150 and b > r + 40


def is_plant(c):
    h, s, v = colorsys.rgb_to_hsv(*(x / 255 for x in c))
    return 0.15 < h < 0.45 and s > 0.3


def grade(c):
    """Faded and dusty: half the colour, a film of dust, a bit darker."""
    h, s, v = colorsys.rgb_to_hsv(*(x / 255 for x in c))
    v = min(1.0, max(0.0, (v - 0.5) * 1.25 + 0.47))     # a bit more contrast
    r, g, b = colorsys.hsv_to_rgb(h, s * 0.7, v)
    k = 0.08
    return tuple(int((x * (1 - k) + d / 255 * k) * 255) for x, d in zip((r, g, b), DUST))


def main(photo):
    level = json.loads((ROOT / "data" / "gssm_level.json").read_text())
    cy = level["areas"]["courtyard"]
    things = {t["id"]: t for t in cy["things"]}
    w = art.lowx(cy["width"])
    r = random.Random(5)

    src = Image.open(photo).convert("RGB")
    sw = src.width
    band = src.crop((0, PHOTO_TOP, sw, PHOTO_BASE))
    bh = BASE - 10                                  # building band height on screen
    bw = int(sw * bh / band.height)
    band = band.resize((bw, bh), Image.LANCZOS).filter(ImageFilter.SHARPEN)
    off = (w - bw) // 2

    cv = art.Canvas(w, seed=7)
    cv.vgrad(0, 0, w - 1, BASE, [SKY0, SKY1, SKY1])
    px = cv.img.load()
    bp = band.load()
    lobby_x = art.lowx(things["front_doors"]["x"]) - off
    def light(c):
        h, s_, v = colorsys.rgb_to_hsv(*(q / 255 for q in c))
        return v > 0.78 and s_ < 0.2
    for y in range(bh):
        for x in range(bw):
            c = bp[x, y]
            # the white flowering trees in front of the wings (not the stone lobby): dead and brown
            if y > bh * 0.5 and abs(x - lobby_x) > 48 and light(c):
                n = sum(1 for dy in (-2, 0, 2) for dx in (-2, 0, 2)
                        if 0 <= x + dx < bw and 0 <= y + dy < bh and light(bp[x + dx, y + dy]))
                if n >= 7:
                    px[off + x, 10 + y] = (66, 58, 52) if r.random() < 0.4 else r.choice([(104, 92, 80), (92, 82, 72), (116, 104, 90)])
                    continue
            if is_sky(c):
                continue
            if is_plant(c):            # the young trees in front: dead now, bare grey twigs
                if r.random() < 0.35:
                    px[off + x, 10 + y] = r.choice([(88, 80, 72), (70, 64, 58), (104, 96, 84)])
                continue
            px[off + x, 10 + y] = grade(c)
    img = cv.img.quantize(colors=36, method=Image.MEDIANCUT, dither=Image.NONE).convert("RGB")
    cv.img = img
    cv.d = art.ImageDraw.Draw(img)
    px = img.load()

    def get(x, y):
        return px[min(w - 1, max(0, x)), min(H - 1, max(0, y))]

    def put(x, y, c):
        if 0 <= x < w and 0 <= y < H:
            px[x, y] = c

    def sky_at(y):
        t = min(1.0, y / BASE * 1.5)
        return tuple(int(a + (b - a) * t) for a, b in zip(SKY0, SKY1))

    # ---- windows blown out: glass goes dark, a few shards left in the frames
    for y in range(10, BASE):
        for x in range(w):
            c = get(x, y)
            h, s, v = colorsys.rgb_to_hsv(*(q / 255 for q in c))
            if (0.45 < h < 0.7 and s > 0.12) or (v < 0.25):
                put(x, y, (24, 22, 24) if r.random() > 0.06 else (120, 126, 130))
    # ---- water stains running down from the roof and the windows
    for _ in range(w // 3):
        x, y = r.randint(off, off + bw - 1), r.randint(30, 80)
        for k in range(r.randint(4, 14)):
            c = get(x, y + k)
            if c != (24, 22, 24):
                put(x, y + k, tuple(int(v * 0.78) for v in c))
    # ---- cracks through the walls
    for _ in range(26):
        x, y = r.randint(off, off + bw - 1), r.randint(30, 90)
        for _ in range(r.randint(6, 16)):
            put(x, y, (40, 34, 32))
            x += r.choice([-1, 0, 1])
            y += 1

    def collapse(x0, x1, depth, heap_h, inside=True):
        """The facade has fallen off here: the floors and rooms behind it are open to the air, the
        top has come down to the sky, and it all lies in a heap at the bottom."""
        mid = (x0 + x1) / 2
        half = (x1 - x0) / 2
        step_top = 0
        for x in range(x0, x1 + 1):
            k = max(0.0, 1 - abs(x - mid) / half)
            if x == x0 or r.random() < 0.3:          # broken in chunky steps, not a smooth curve
                step_top = 8 + int(depth * (k ** 0.7)) + r.randint(-4, 4)
            top = step_top
            for y in range(0, top):
                put(x, y, sky_at(y))
            if inside and k > 0.18:                  # facade gone: dark rooms behind
                bottom = BASE - 2
                top = max(top, 36)                   # under the old roofline only
                for y in range(top, bottom):
                    put(x, y, (52, 48, 46) if (y // 16 + x // 9) % 2 else (44, 40, 40))
                for fy in (44, 60, 76, 92):          # the floor slabs, sagging towards the middle
                    sag = int(k * 4) if r.random() < 0.9 else 0
                    yy = fy + sag
                    if yy > top:
                        put(x, yy, (168, 162, 150))
                        put(x, yy + 1, (176, 170, 158))
                        put(x, yy + 2, (34, 30, 30))
                if x % 9 == 0:                       # what's left of the walls between rooms
                    for y in range(top, bottom):
                        if r.random() < 0.85:
                            put(x, y, (120, 112, 102))
            put(x, top, (190, 184, 172))
        for _ in range(x1 - x0):                     # rebar sticking out of the broken slabs
            x = r.randint(x0, x1)
            y = r.choice((44, 60, 76))
            for i in range(r.randint(2, 4)):
                put(x + i, y - i // 2, (84, 60, 50))
        heap(mid, BASE + 2, half * 1.2, heap_h)

    def heap(cx, base, half, hgt):
        for x in range(int(cx - half), int(cx + half) + 1):
            k = max(0.0, 1 - abs(x - cx) / half)
            top = base - int(hgt * (k ** 0.8)) + r.randint(-2, 1)
            for y in range(top, base + 1):
                c = r.choice(art_rubble)
                shade = 1.05 if x < cx else 0.85     # light from the left
                if y == top:
                    shade += 0.15
                put(x, y, tuple(min(255, int(v * shade)) for v in c))
        for _ in range(int(half * 3)):             # chunks and slabs tumbled off it
            x = int(cx + r.uniform(-half * 1.3, half * 1.3))
            y = base - r.randint(0, 3)
            c = r.choice(art_rubble)
            cv.rect(x, y - 1, x + r.randint(1, 3), y, c)

    art_rubble = [(150, 142, 128), (122, 114, 104), (176, 166, 148), (96, 88, 82), (126, 100, 86), (108, 100, 92)]
    lobby = art.lowx(things["front_doors"]["x"])
    # the east end of the main building has come down; a bite out of the west roof; lobby gable cracked off
    collapse(off + int(bw * 0.76), off + int(bw * 0.93), 70, 30)
    collapse(off + int(bw * 0.12), off + int(bw * 0.20), 22, 12)
    collapse(lobby + 8, lobby + 22, 16, 6, inside=False)
    # ---- ground: dry overgrown lawn, the walk where you stand, weeds everywhere
    cv.rect(0, BASE, w - 1, H - 1, (118, 110, 82))
    cv.speckle(0, BASE, w - 1, H - 1, (102, 98, 70), 0.35)
    cv.speckle(0, BASE, w - 1, H - 1, (140, 128, 100), 0.18)
    cv.speckle(0, BASE, w - 1, H - 1, (84, 88, 60), 0.12)
    cv.rect(0, 126, w - 1, 141, (130, 124, 112))
    cv.speckle(0, 126, w - 1, 141, (146, 140, 128), 0.4)
    for x in range(0, w, 15):
        cv.rect(x, 126, x, 141, (96, 90, 82))
    for _ in range(w // 4):                        # weeds through the cracks of the walk
        x = r.randint(0, w - 1)
        for k in range(r.randint(1, 3)):
            put(x, 126 + r.randint(0, 15), (92, 96, 66))
    for _ in range(22):                            # cracks
        x, y = r.randint(0, w), 126
        for _ in range(16):
            put(x, y, (60, 56, 52))
            x += r.choice([-1, 0, 1])
            y += 1
    for _ in range(w // 3):                        # tall dry grass along the building
        x = r.randint(0, w - 1)
        for k in range(r.randint(2, 6)):
            put(x + (k // 3), BASE + 1 - k, r.choice([(126, 114, 80), (104, 100, 70), (140, 126, 90)]))
    for _ in range(60):                            # scattered rubble
        x = r.randint(0, w - 1)
        cv.rect(x, 118 + r.randint(0, 6), x + r.randint(1, 3), 124, r.choice(art_rubble))
    # the gym door: a doorway knocked through the glass on the ground floor, west end
    gym = art.lowx(things["gym_door"]["x"])
    cv.rect(gym - 12, BASE - 36, gym + 11, BASE, (62, 56, 50))
    cv.rect(gym - 10, BASE - 34, gym + 9, BASE, (22, 20, 22))
    cv.rect(gym - 10, BASE - 34, gym - 6, BASE, (70, 60, 50))           # door hanging open
    cv.rect(gym - 12, BASE - 44, gym + 11, BASE - 38, (178, 172, 158))
    art.sign_text(cv, gym, BASE - 43, "GYM", (40, 40, 44))
    # the teachers, piled against the lobby doors
    pile = art.lowx(things["pile"]["x"])
    art.body_pile(cv, (pile + lobby) // 2, 125, 110, 42)
    img.save(OUT)
    print("wrote", OUT, img.size, "photo band", bw, "wide at", off)


if __name__ == "__main__":
    main(sys.argv[1])
