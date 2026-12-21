"""Sanjeev's cast strip (frames 0-1) came from the rejected redraw with a drawn D on his chest.
In these side-on frames no D should show, so this covers it with his own robe: every robe pixel
in a box round the D is replaced with robe from the same column just below the box.

    python3 tools/fix_sanjeev_cast_d.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

PARTY = Path(__file__).resolve().parent.parent / "assets/party"


def is_robe(px) -> bool:
    r, g, b = int(px[0]), int(px[1]), int(px[2])
    return px[3] > 0 and b > r + 25 and max(r, g, b) < 140


def main() -> None:
    cast = np.array(Image.open(PARTY / "sanjeev_cast.png").convert("RGBA"))
    for i in (0, 1):
        f = cast[:, i * 96 : (i + 1) * 96].copy()
        rgb = f[:, :, :3].astype(int)
        a = f[:, :, 3] > 0
        white = a & (rgb.min(2) > 150)
        white[:34] = False
        white[66:] = False
        ys, xs = np.nonzero(white)
        y0, y1, x0, x1 = ys.min() - 2, ys.max() + 3, xs.min() - 2, xs.max() + 3
        src = f.copy()
        for y in range(y0, y1):
            for x in range(x0, x1):
                if not a[y, x]:
                    continue
                r, g, b = rgb[y, x]
                skin_or_book = r > b + 15
                lone = all(is_robe(src[y + dy, x + dx]) for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dy or dx)
                if skin_or_book and not lone:
                    continue
                # robe from straight below the box (robe folds run up and down), else above
                for k in list(range(y1 - y, y1 - y + 12)) + list(range(-(y - y0) - 1, -(y - y0) - 10, -1)):
                    yy = y + k
                    if 0 <= yy < f.shape[0] and is_robe(src[yy, x]):
                        f[y, x, :3] = src[yy, x, :3]
                        break
        cast[:, i * 96 : (i + 1) * 96] = f
    Image.fromarray(cast, "RGBA").save(PARTY / "sanjeev_cast.png")
    print("cast frames 0-1: covered with robe")


if __name__ == "__main__":
    main()
