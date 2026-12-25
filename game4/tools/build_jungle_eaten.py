"""The jungle after Dr. Monkey's fight: her banana pile is gone (she ate it in the fight), only peels left.
Writes assets/gssm/jungle_pile_eaten.png, a patch laid over the background (decal, "if" monkey_jungle/dr_monkey)
at PATCH_XY: the forest and floor behind the pile, rebuilt from the background around it, plus peels.
    python3 tools/build_jungle_eaten.py"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
BG = ROOT / "assets/gssm/bg_monkey_jungle.png"
X0, X1, Y0, Y1 = 396, 500, 56, 132       # the pile's box on the background
GRASS = 101                              # rows above: forest and bushes; below: the floor
rng = np.random.default_rng(3)

im = np.array(Image.open(BG).convert("RGBA"))
sub = im[Y0:Y1, X0:X1, :3].astype(int)
r, g, b = sub[..., 0], sub[..., 1], sub[..., 2]
mask = (r > g * 0.9) & (r > b + 40)       # the pile's gold and brown (the forest is green)
# grow it 2 px so no gold edge is left
m = mask.copy()
for _ in range(2):
    p = np.pad(m, 1)
    m = m | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
mask = m
# every row from the pile's left edge to its right (its dark outline and shadow too)
for yy in range(mask.shape[0]):
    xs = np.nonzero(mask[yy])[0]
    if len(xs):
        mask[yy, max(0, xs.min() - 2):xs.max() + 3] = True
out = im[Y0:Y1, X0:X1].copy()
H, W = mask.shape
for yy in range(H):
    y = Y0 + yy
    if y < GRASS - 8:
        # forest: the same rows from further right, past the right tree (same depth, same light)
        src = im[y, X0 + 134:X1 + 134]
        out[yy][mask[yy]] = src[mask[yy]]
    else:
        # floor: speckles drawn from the same row on either side of the pile
        pool = np.concatenate([im[y, 388:X0], im[y, X1:X1 + 6]])
        pool = pool[(pool[:, 0].astype(int) <= pool[:, 1].astype(int) * 0.9 + 4)]   # no gold
        if len(pool) == 0:
            continue
        idx = rng.integers(0, len(pool), size=W)
        out[yy][mask[yy]] = pool[idx][mask[yy]]
# a few peels where the pile was
PEEL = [(255, 214, 64), (196, 150, 40), (110, 80, 30)]
def peel(x, y, flip):
    # a curved peel, 7x3, like the ones already on the floor
    pts = [(0, 2, 1), (1, 1, 0), (2, 0, 0), (3, 0, 0), (4, 0, 0), (5, 1, 0), (6, 2, 1),
           (1, 2, 2), (2, 1, 1), (3, 1, 1), (4, 1, 1), (5, 2, 2), (0, 1, 0), (6, 1, 0)]
    for dx, dy, c in pts:
        xx = x + (6 - dx if flip else dx)
        if 0 <= xx < W and 0 <= y + dy < H:
            out[y + dy, xx, :3] = PEEL[c]
            out[y + dy, xx, 3] = 255
for x, y, f in [(14, 64, 0), (36, 69, 1), (55, 66, 0), (70, 71, 1), (84, 65, 0)]:
    peel(x, y, f)
Image.fromarray(out, "RGBA").save(ROOT / "assets/gssm/jungle_pile_eaten.png")
print("patch at", X0, Y0, "size", W, H)
