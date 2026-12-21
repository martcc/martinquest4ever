"""Sanjeev's cast strip (frames 0-1) was built from the rejected redraw with a drawn serif D on his
chest. This paints that D out and puts the signed-off Duke D from his front idle (sanjeev_anims
frame 11) in its place, centred where the drawn one was.

    python3 tools/fix_sanjeev_cast_d.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

PARTY = Path(__file__).resolve().parent.parent / "assets/party"


def logo_mask(f: np.ndarray, rows=(34, 66)) -> np.ndarray:
    rgb = f[:, :, :3].astype(int)
    a = f[:, :, 3] > 0
    r, g, b = rgb[:, :, 0], rgb[:, :, 1], rgb[:, :, 2]
    lum = (r + g + b) / 3
    yy = np.mgrid[0 : f.shape[0], 0 : f.shape[1]][0]
    chest = (yy >= rows[0]) & (yy <= rows[1])
    seeds = a & chest & (rgb.min(2) > 150)
    ys, xs = np.nonzero(seeds)
    box = np.zeros_like(a)
    box[ys.min() - 2 : ys.max() + 3, xs.min() - 4 : xs.max() + 5] = True
    return a & box & (lum > 60) & (b < r + 30) & (r - b < 60)


def paint_out(f: np.ndarray, todo: np.ndarray) -> np.ndarray:
    a = f[:, :, 3] > 0
    out = f.copy()
    todo = todo.copy()
    while todo.any():
        moved = False
        for y, x in zip(*np.nonzero(todo)):
            cols = [out[y + dy, x + dx, :3] for dy, dx in ((0, -1), (0, 1), (-1, 0), (1, 0), (-1, -1), (1, 1), (-1, 1), (1, -1))
                    if a[y + dy, x + dx] and not todo[y + dy, x + dx]]
            if cols:
                out[y, x, :3] = cols[(x * 7 + y * 3) % len(cols)]
                todo[y, x] = False
                moved = True
        if not moved:
            break
    return out


def main() -> None:
    anims = np.array(Image.open(PARTY / "sanjeev_anims.png").convert("RGBA"))
    idle = anims[:, 11 * 96 : 12 * 96]
    dm = logo_mask(idle)
    ys, xs = np.nonzero(dm)
    dcy, dcx = (ys.min() + ys.max()) / 2, (xs.min() + xs.max()) / 2
    cast = np.array(Image.open(PARTY / "sanjeev_cast.png").convert("RGBA"))
    for i in (0, 1):
        f = cast[:, i * 96 : (i + 1) * 96]
        m = logo_mask(f)
        my, mx = np.nonzero(m)
        cy, cx = (my.min() + my.max()) / 2, (mx.min() + mx.max()) / 2
        f = paint_out(f, m)
        # the fill can pull in a brown pixel from the book; inside the D it must be robe blue
        rgb = f[:, :, :3].astype(int)
        box = np.zeros(f.shape[:2], bool)
        box[my.min() : my.max() + 1, mx.min() : mx.max() + 1] = True
        brown = box & (f[:, :, 3] > 0) & (rgb[:, :, 0] > rgb[:, :, 2] + 15)
        f = paint_out(f, brown)
        oy, ox = int(round(cy - dcy)), int(round(cx - dcx))
        for y, x in zip(ys, xs):
            ty, tx = y + oy, x + ox
            if f[ty, tx, 3] > 0:
                f[ty, tx, :3] = idle[y, x, :3]
        cast[:, i * 96 : (i + 1) * 96] = f
    Image.fromarray(cast, "RGBA").save(PARTY / "sanjeev_cast.png")
    print("cast frames 0-1: Duke D from idle frame 11")


if __name__ == "__main__":
    main()
