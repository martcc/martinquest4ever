"""Paints Mirror Mary's black blood onto the clean beating cuts (Diffus won't render blood).
assets/brawler/mirror_mary/source/photoreal/beat_cut_<i>.png -> beat_blood_<i>.png (run from game4/). Same seed every run, so the frames rebuild the same.
Spots are in cut pixels (688 x 768). Each entry: (x, y, kind, size, angle_deg)
  drip  : a blob that runs down (angle = run direction, 90 = straight down the picture)
  spray : droplets flung out from the spot toward angle
  smear : a flat smudge
  pool  : a wide flat puddle (lying frames)"""
import math
import random
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

H = Path(__file__).resolve().parent.parent / "assets" / "brawler" / "mirror_mary" / "source" / "photoreal"
BLOOD = (6, 6, 9)
SPOTS = {
    0: [(340, 104, "drip", 0.6, 95), (346, 124, "drip", 0.7, 92), (348, 120, "spray", 1.1, -50)],
    1: [(492, 226, "drip", 0.7, 90), (480, 243, "drip", 0.9, 90), (482, 246, "spray", 0.6, 100)],
    2: [(446, 356, "drip", 0.8, 90), (438, 368, "drip", 1.0, 90), (450, 395, "smear", 0.5, 0)],
    3: [(174, 228, "drip", 0.5, 110), (180, 242, "drip", 0.6, 105), (182, 242, "spray", 1.0, -150)],
    4: [(60, 630, "drip", 0.6, 100), (66, 642, "drip", 0.6, 95), (70, 690, "pool", 0.7, 0)],
    5: [(140, 633, "drip", 0.7, 95), (150, 676, "pool", 0.8, 0), (200, 660, "smear", 0.5, 0)],
    6: [(118, 702, "pool", 1.1, 0), (230, 700, "smear", 0.5, 0)],
    7: [(60, 628, "drip", 0.8, 100), (70, 645, "drip", 0.8, 100), (60, 694, "pool", 1.3, 0),
        (90, 650, "smear", 0.6, 0), (260, 630, "spray", 0.7, -90)],
}


def paint(img: Image.Image, spots, rng: random.Random) -> Image.Image:
    w, h = img.size
    lay = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(lay)
    for x, y, kind, s, ang in spots:
        a = math.radians(ang)
        if kind == "drip":
            r = 4.5 * s
            d.ellipse((x - r, y - r, x + r, y + r), fill=255)
            for _ in range(3):
                L = rng.uniform(20, 55) * s
                ox = rng.uniform(-4, 4) * s
                ex, ey = x + ox + math.cos(a) * L, y + math.sin(a) * L
                d.line((x + ox, y, ex, ey), fill=255, width=max(2, int(rng.uniform(2.0, 3.6) * s)))
                rr = rng.uniform(2.0, 3.4) * s
                d.ellipse((ex - rr, ey - rr, ex + rr, ey + rr), fill=255)
        elif kind == "spray":
            for _ in range(int(26 * s)):
                t = a + rng.uniform(-0.55, 0.55)
                L = rng.uniform(8, 80) * s
                ex, ey = x + math.cos(t) * L, y + math.sin(t) * L
                rr = rng.uniform(1.2, 4.0) * s * (1.2 - L / (90 * s))
                d.ellipse((ex - rr, ey - rr, ex + rr, ey + rr), fill=255)
        elif kind == "smear":
            for _ in range(5):
                ex, ey = x + rng.uniform(-18, 18) * s, y + rng.uniform(-6, 6) * s
                rx, ry = rng.uniform(8, 18) * s, rng.uniform(3, 7) * s
                d.ellipse((ex - rx, ey - ry, ex + rx, ey + ry), fill=255)
        elif kind == "pool":
            for _ in range(9):
                ex, ey = x + rng.uniform(-30, 30) * s, y + rng.uniform(-4, 8) * s
                rx, ry = rng.uniform(14, 30) * s, rng.uniform(4, 8) * s
                d.ellipse((ex - rx, ey - ry, ex + rx, ey + ry), fill=255)
    m = lay.filter(ImageFilter.GaussianBlur(1.2))
    m = np.asarray(m) >= 110
    q = np.asarray(img.convert("RGBA")).copy()
    # wet sheen: a faint light rim on the top edge of each blob
    top = m & ~np.roll(m, 3, axis=0)
    rgb = np.array(BLOOD, np.uint8)
    q[m, :3] = rgb
    q[top, :3] = (58, 58, 66)
    q[m, 3] = 255
    return Image.fromarray(q, "RGBA")


for i, spots in SPOTS.items():
    rng = random.Random(1000 + i)
    paint(Image.open(H / f"beat_cut_{i}.png"), spots, rng).save(H / f"beat_blood_{i}.png")
print("ok")
