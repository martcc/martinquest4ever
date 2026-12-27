"""The crater in the middle of the courtyard (end of Chapter 1: Martin comes down out of the sky where
the party woke up). Pixel art at the backgrounds' size (drawn x4 in the game), in the courtyard dirt's
own colours, seen from the side like the rest of the room: the far inner slope of the bowl rising
behind him (dark, scorched, cracked, a few embers), heaped rims of thrown-up earth and broken concrete
on both sides, and the near lip just below the floor line.

  assets/gssm/crater.png   150 x 36, its centre column at x 75; the floor line (feet, y 536 on screen)
                           is row 26
    python3 tools/build_crater.py      (from game4/)
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
W, H, GROUND = 150, 36, 26
DIRT = [(52, 45, 39), (70, 61, 52), (92, 81, 68), (116, 103, 87), (140, 126, 108)]
PIT = [(20, 16, 14), (30, 25, 21), (42, 35, 30), (56, 46, 38)]
CONCRETE = [(108, 106, 100), (134, 130, 122), (84, 82, 78)]
EMBER = [(150, 60, 22), (210, 110, 40)]


def main():
    rng = np.random.default_rng(9)
    im = np.zeros((H, W, 4), np.uint8)
    cx = W / 2
    xs = np.arange(W)
    # the far slope: the bowl's back wall, an arc rising out of the floor between the rims
    r = np.abs(xs + 0.5 - cx)
    back = np.where(r < 52, 9.0 * np.sqrt(np.clip(1 - (r / 52) ** 2, 0, 1)), 0) + rng.uniform(-0.6, 0.6, W)
    for x in range(W):
        h = int(round(back[x]))
        for dy in range(h):
            y = GROUND - dy
            t = dy / max(1, h)
            col = PIT[0] if t < 0.3 else PIT[1] if t < 0.6 else PIT[2]
            if dy == h - 1:
                col = PIT[3]
            im[y, x] = col + (255,)
    # cracks on the slope, running up from the bottom, and embers in them
    for _ in range(7):
        x = cx + rng.uniform(-38, 38)
        y = GROUND - 1
        for _ in range(int(rng.integers(3, 8))):
            xi, yi = int(x), int(y)
            if im[yi, xi, 3]:
                im[yi, xi] = PIT[0] + (255,)
            x += rng.uniform(-1.2, 1.2)
            y -= 1
    for _ in range(14):
        x, y = int(cx + rng.uniform(-40, 40)), int(GROUND - rng.uniform(0, 5))
        if im[y, x, 3]:
            im[y, x] = EMBER[int(rng.uniform() < 0.3)] + (255,)
    # the rims: heaps of thrown-up earth, highest just outside the bowl, jagged on top
    for x in range(W):
        rr = abs(x + 0.5 - cx)
        h = 13.0 * np.exp(-((rr - 55.0) / 10.0) ** 2) + rng.uniform(-1.4, 1.4)
        h = int(round(h))
        for dy in range(max(0, h)):
            y = GROUND + 1 - dy
            if dy == h - 1:
                col = DIRT[4] if rng.uniform() < 0.5 else DIRT[3]   # lit top
            elif dy > h - 4:
                col = DIRT[3]
            elif dy > 2:
                col = DIRT[2]
            else:
                col = DIRT[1]
            # the inner face of the rim (towards the bowl) in shadow
            if rr < 54 and dy < h - 1:
                col = tuple(int(c * 0.72) for c in col)
            im[y, x] = col + (255,)
    # broken concrete and rocks stuck in the rims and thrown about
    for _ in range(26):
        side = rng.choice([-1, 1])
        x = int(cx + side * rng.uniform(44, 70))
        y = int(GROUND + 1 - rng.uniform(0, 9))
        w = int(rng.integers(2, 5))
        col = CONCRETE[int(rng.integers(0, 3))] if rng.uniform() < 0.55 else DIRT[int(rng.integers(2, 5))]
        for dx in range(w):
            X = x + dx
            if 0 <= X < W and im[y, X, 3]:
                im[y, X] = col + (255,)
                if y + 1 < H:
                    im[y + 1, X] = CONCRETE[2] + (255,) if col in CONCRETE else DIRT[1] + (255,)
    # the near lip: a dark band just under the floor line across the bowl, and scorch spreading out
    for x in range(W):
        rr = abs(x + 0.5 - cx)
        if rr < 50:
            for y in range(GROUND + 1, GROUND + 4):
                if not im[y, x, 3] or im[y, x, 3] and y > GROUND + 1:
                    im[y, x] = (PIT[1] if y < GROUND + 3 else PIT[2]) + (255,)
        elif rr < 74 and rng.uniform() < 0.5:
            y = GROUND + 2 + int(rng.integers(0, 4))
            if y < H and not im[y, x, 3]:
                im[y, x] = PIT[2] + (170,)
    for _ in range(30):   # pebbles out on the floor
        x = int(cx + rng.choice([-1, 1]) * rng.uniform(58, 74))
        y = int(GROUND + rng.integers(0, 6))
        if 0 <= x < W and y < H:
            im[y, x] = (CONCRETE[int(rng.integers(0, 3))] if rng.uniform() < 0.5 else DIRT[3]) + (255,)
    im[..., 3] = np.where(im[..., 3] > 0, np.maximum(im[..., 3], 170), 0)
    Image.fromarray(im, "RGBA").save(ROOT / "assets/gssm/crater.png")


if __name__ == "__main__":
    main()
