"""Draws the three floppy disks for the character select (assets/ui/floppy_<id>.png).

Each disk is 48 x 48 pixels (shown at about 2.7x in the game): a coloured 3.5" disk with the metal
shutter at the top and a white label with a tiny pixel avatar of the character on it. The avatar
is the character's own front idle frame from assets/party/<id>_anims.png, shrunk to a few pixels
tall, with a hard edge (no see-through pixels) and a dark outline.
Run from game4/:  python tools/build_floppies.py
"""
from pathlib import Path
from PIL import Image, ImageEnhance

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "ui"

# Front idle frame of each character: strip, frame width, height, frame index.
SOURCE = {
    "ben": ("ben_anims.png", 96, 100, 6),
    "joseph": ("joseph_anims.png", 96, 120, 4),
    "sanjeev": ("sanjeev_anims.png", 96, 100, 8),
}
# Disk colour per character: Ben's green cloak, Joseph's hot dog, Sanjeev's blue robe.
BODY = {"ben": (74, 96, 44), "joseph": (176, 48, 40), "sanjeev": (40, 66, 150)}

N = 48
AVATAR_H = 24
OUTLINE = (20, 18, 24, 255)
LABEL = (236, 232, 218, 255)


def shade(c, f):
    return tuple(max(0, min(255, int(v * f))) for v in c[:3]) + (255,)


def avatar(who: str) -> Image.Image:
    name, w, h, f = SOURCE[who]
    im = Image.open(ROOT / "assets" / "party" / name).convert("RGBA").crop((f * w, 0, f * w + w, h))
    im = im.crop(im.getbbox())
    aw = max(1, round(im.width * AVATAR_H / im.height))
    small = im.resize((aw, AVATAR_H), Image.LANCZOS)
    # A little more colour and contrast so it still reads at this size.
    rgb = ImageEnhance.Contrast(ImageEnhance.Color(small.convert("RGB")).enhance(1.15)).enhance(1.1)
    small = Image.merge("RGBA", (*rgb.split(), small.getchannel("A")))
    px = small.load()
    for y in range(small.height):
        for x in range(small.width):
            r, g, b, a = px[x, y]
            px[x, y] = (r, g, b, 255) if a >= 110 else (0, 0, 0, 0)
    return small


def disk(who: str) -> Image.Image:
    im = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    px = im.load()
    body = BODY[who]
    cut = 4  # the angled top-right corner
    last = N - 1
    for y in range(N):
        for x in range(N):
            d = x - (last - cut) - y  # > 0 means outside the cut corner
            if d > 0:
                continue
            if x in (0, last) or y in (0, last) or d == 0:
                px[x, y] = OUTLINE
            else:
                f = 1.3 if (x == 1 or y == 1) else (0.7 if (x == last - 1 or y == last - 1) else 1.0)
                px[x, y] = shade(body, f)
    # metal shutter with its slot
    for y in range(1, 16):
        for x in range(12, 36):
            f = 1.2 if y == 1 else (0.72 if (y == 15 or x == 35) else 1.0)
            px[x, y] = shade((176, 180, 190), f)
    for y in range(4, 13):
        for x in range(26, 31):
            px[x, y] = shade((50, 52, 60), 1.0)
    # write-protect hole
    for y in (42, 43):
        for x in (3, 4):
            px[x, y] = OUTLINE
    # label
    lx0, lx1, ly0, ly1 = 6, 42, 19, 46
    for y in range(ly0, ly1 + 1):
        for x in range(lx0, lx1 + 1):
            px[x, y] = LABEL if y > ly0 else (205, 200, 186, 255)
    for y in (26, 31, 36):
        for x in range(26, 40 if y != 36 else 34):
            px[x, y] = (150, 150, 170, 255)
    # avatar, bottom of the label, left side, with an outline
    a = avatar(who)
    ox = 7 + max(0, (16 - a.width) // 2)
    oy = ly1 - 1 - a.height
    apx = a.load()
    filled = {(x, y) for y in range(a.height) for x in range(a.width) if apx[x, y][3]}
    for (x, y) in filled:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if (x + dx, y + dy) not in filled:
                X, Y = ox + x + dx, oy + y + dy
                if lx0 <= X <= lx1 and ly0 < Y <= ly1:
                    px[X, Y] = OUTLINE
    for (x, y) in filled:
        X, Y = ox + x, oy + y
        if lx0 <= X <= lx1 and ly0 < Y <= ly1:
            px[X, Y] = apx[x, y]
    return im


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for who in SOURCE:
        disk(who).save(OUT / f"floppy_{who}.png")
        print("wrote", OUT / f"floppy_{who}.png")
