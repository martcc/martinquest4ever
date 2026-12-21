"""Paints the white Duke D off the FRONT of Sanjeev's robe. The D belongs on his back only, so
frames that show his back (side-on walk, crouch, leaning casts, falling down) keep it.

Run once on the finished strips (they are edited in place; git has the old ones):
    python3 tools/remove_sanjeev_front_d.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

PARTY = Path(__file__).resolve().parent.parent / "assets/party"
# strip -> (frame width, frames that show his front)
FRONT = {
    "sanjeev_anims.png": (96, [8, 9, 10, 11, 12, 13, 14]),   # front idle, start of the crouch
    "sanjeev_cast.png": (96, [0, 1]),
    "sanjeev_attack.png": (176, [0, 1, 2, 3]),
    "sanjeev_down.png": (176, [3, 4]),                        # lying flat on his back
}
# rows where the D can be, per strip (default: chest height when standing)
ROWS = {"sanjeev_down.png": (70, 90)}
# columns where the D can be (keeps his white shoes out of it)
COLS = {"sanjeev_down.png": (30, 70)}


def clean(f: np.ndarray, rows=(34, 66), cols=(0, 999)) -> np.ndarray:
    h = f.shape[0]
    rgb = f[:, :, :3].astype(int)
    a = f[:, :, 3] > 0
    yy, xx = np.mgrid[0:h, 0 : f.shape[1]]
    chest = (yy >= rows[0]) & (yy <= rows[1]) & (xx >= cols[0]) & (xx <= cols[1])
    r, g, b = rgb[:, :, 0], rgb[:, :, 1], rgb[:, :, 2]
    lum = (r + g + b) / 3
    # find the D by its white pixels, then take every white, beige or grey pixel in a box just
    # around it (skin on the face and hands lies outside that box)
    seeds = a & chest & (rgb.min(2) > 150)
    if not seeds.any():
        return f
    ys, xs = np.nonzero(seeds)
    box = np.zeros_like(a)
    box[max(0, ys.min() - 2) : ys.max() + 3, max(0, xs.min() - 4) : xs.max() + 5] = True
    todo = a & box & (lum > 60) & (b < r + 30) & (r - b < 60)
    out = f.copy()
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
    for name, (w, frames) in FRONT.items():
        path = PARTY / name
        img = np.array(Image.open(path).convert("RGBA"))
        for i in frames:
            img[:, i * w : (i + 1) * w] = clean(img[:, i * w : (i + 1) * w], ROWS.get(name, (34, 66)), COLS.get(name, (0, 999)))
        Image.fromarray(img, "RGBA").save(path)
        print(path.name, frames)


if __name__ == "__main__":
    main()
