"""The crater in the middle of the courtyard (end of Chapter 1: Martin falls out of the sky and lands
where the party woke up). Pixel art at the backgrounds' size (drawn x4 in the game), in the
courtyard dirt's own colours: a shallow scorched pit, broken earth and concrete heaped up round the
rim, and dark scorch streaks thrown out over the ground.

  assets/gssm/crater.png   120 x 26, its centre column at x 60; the ground line (feet, y 536 on
                           screen) is row 16
    python3 tools/build_crater.py      (from game4/)
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
W, H, GROUND = 120, 26, 16
DIRT = [(58, 50, 44), (78, 68, 58), (98, 86, 72), (120, 106, 90), (142, 128, 110)]
PIT = [(22, 18, 16), (34, 28, 24), (46, 38, 32)]
CONCRETE = [(112, 110, 104), (138, 134, 126), (86, 84, 80)]


def main():
    rng = np.random.default_rng(4)
    im = np.zeros((H, W, 4), np.uint8)
    yy, xx = np.mgrid[0:H, 0:W]
    cx = W / 2
    # scorch streaks on the ground round it
    for _ in range(26):
        side = rng.choice([-1, 1])
        x0 = cx + side * rng.uniform(34, 44)
        ln = rng.uniform(6, 16)
        y = GROUND + rng.integers(-1, 6)
        for t in range(int(ln)):
            x = int(x0 + side * t)
            if 0 <= x < W and 0 <= y < H and rng.uniform() < 0.8:
                im[y, x] = PIT[1] + (120 if t > ln * 0.6 else 200,)
    # the pit: a shallow bowl
    d = ((xx - cx) / 44.0) ** 2 + ((yy - (GROUND + 2)) / 7.0) ** 2
    noise = rng.uniform(-0.08, 0.08, d.shape)
    bowl = (d + noise <= 1.0) & (yy >= GROUND - 3)
    im[bowl] = DIRT[0] + (255,)
    im[bowl & (d + noise <= 0.8)] = PIT[2] + (255,)
    im[bowl & (d + noise <= 0.5)] = PIT[1] + (255,)
    im[bowl & (d + noise <= 0.22)] = PIT[0] + (255,)
    # glowing embers / cracks in the bottom
    for _ in range(9):
        x, y = int(cx + rng.uniform(-26, 26)), int(GROUND + 2 + rng.uniform(-2, 3))
        if bowl[y, x]:
            im[y, x] = (120, 52, 24, 255)
    # the rim: a mound of thrown-up earth on each side, jagged on top, with broken concrete in it
    for x in range(W):
        r = abs(x + 0.5 - cx)
        hgt = 10.0 * np.exp(-((r - 44.0) / 6.0) ** 2) + rng.uniform(-1.5, 1.5)
        hgt = int(round(hgt))
        for dy in range(max(0, hgt)):
            Y = GROUND + 1 - dy
            k = 1 + min(3, dy) if dy < hgt - 1 else 4
            col = DIRT[min(4, k)] if dy < hgt - 1 else DIRT[3]
            if dy == 0:
                col = DIRT[1]
            im[Y, x] = col + (255,)
    for _ in range(10):
        side = rng.choice([-1, 1])
        x = int(cx + side * rng.uniform(38, 48))
        y = GROUND - int(rng.integers(0, 4))
        col = CONCRETE[rng.integers(0, 3)]
        im[y, x:x + int(rng.integers(2, 4))] = col + (255,)
        im[y + 1, x:x + int(rng.integers(1, 3))] = CONCRETE[2] + (255,)
    # chunks thrown out on the ground
    for _ in range(18):
        x = int(cx + rng.choice([-1, 1]) * rng.uniform(46, 58))
        y = int(GROUND + rng.integers(-1, 4))
        if 0 <= x < W - 1:
            col = CONCRETE[rng.integers(0, 3)] if rng.uniform() < 0.4 else DIRT[rng.integers(0, 4)]
            im[y, x:x + int(rng.integers(1, 3))] = col + (255,)
    Image.fromarray(im, "RGBA").save(ROOT / "assets/gssm/crater.png")


if __name__ == "__main__":
    main()
