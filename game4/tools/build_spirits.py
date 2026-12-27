"""Sanjeev's three guardian spirits (he picks one; from Martin's tokens): the red horned one with the sword
(imaan), the forest one (katherine), Magna Carta. One Diffus sheet each (Nano Banana Pro, Edit Image, the token
as the reference) in assets/enemies/source/spirit_<name>/: float, float up, wind-up, cast. cut.py cuts the
sheet (cut/sheet_full.png); the figures are split here by columns, since their mist trails touch.

  assets/enemies/spirit_<name>_<anim>.png   144 x 110 frames, the mist's tail on row 107, facing right
    idle    floating, bobbing between poses 1 and 2
    cast    float, wind-up, cast (the sword's fire / the leaves / the golden beam)

    python3 tools/build_spirits.py      (from game4/)
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import numpy as np
from PIL import Image

import build_dera as bd

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "enemies"
bd.FW, bd.FH, bd.FOOT = 144, 110, 107
HEAD_TO_TAIL = 76.0
COLS = {   # x splits between the four poses in each 1376-wide sheet
    "imaan": [0, 345, 665, 955, 1376],
    "katherine": [0, 335, 633, 893, 1376],
    "magna_carta": [0, 330, 630, 900, 1376],
}


def column_figs(name):
    full = np.array(Image.open(ROOT / "assets" / "enemies" / "source" / f"spirit_{name}" / "cut" / "sheet_full.png").convert("RGBA"))
    full[full[..., 3] < 30] = 0
    c = COLS[name]
    figs = []
    for i in range(4):
        part = np.zeros_like(full)
        part[:, c[i]:c[i + 1]] = full[:, c[i]:c[i + 1]]
        ys, xs = np.nonzero(part[..., 3])
        figs.append((Image.fromarray(part[ys.min():ys.max() + 1, xs.min():xs.max() + 1]),
                     (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)))
    return figs


def tip(fr, rows):
    """The right-most opaque pixel within a band of rows (a raised hand, a spear tip)."""
    a = fr[..., 3] > 0
    best = None
    for y in rows:
        xs = np.nonzero(a[y])[0]
        if len(xs) and (best is None or xs.max() > best[0]):
            best = (int(xs.max()), y)
    return best


def fx(name, frames):
    """The light effects rembg reads as background, drawn back in pixels."""
    rng = np.random.default_rng(5)
    if name == "magna_carta":
        f = frames[2]                               # the Magna Carta raised, shining
        a = f[..., 3] > 0
        ys = np.nonzero(a.any(1))[0]
        x, y = tip(f, range(ys.min() + 4, ys.min() + 24))
        for r, col in ((9, (255, 236, 150)), (6, (255, 248, 210))):
            for dy in range(-r, r + 1):
                for dx in range(-r, r + 1):
                    if abs(dx) + abs(dy) <= r and (dx == 0 or dy == 0 or abs(dx) + abs(dy) < r - 2):
                        yy, xx = y - 6 + dy, x + 2 + dx
                        if 0 <= yy < bd.FH and 0 <= xx < bd.FW and not a[yy, xx]:
                            f[yy, xx] = (*col, 255)
        f[y - 11:y - 1, x - 2:x + 6] = (236, 222, 184, 255)        # the parchment
        for ly in range(y - 9, y - 2, 2):
            f[ly, x - 1:x + 5] = (150, 120, 80, 255)
        f = frames[3]                               # the golden beam off the spear point
        a = f[..., 3] > 0
        ys = np.nonzero(a.any(1))[0]
        x, y = tip(f, range(ys.min() + 10, ys.min() + 40))
        f[y - 1:y + 2, x + 1:] = (255, 214, 90, 255)
        f[y, x + 1:] = (255, 250, 220, 255)
    if name == "katherine":
        f = frames[3]                               # a burst of leaves and light off her hands
        a = f[..., 3] > 0
        ys = np.nonzero(a.any(1))[0]
        x, y = tip(f, range(ys.min() + 8, ys.min() + 30))
        for _ in range(70):
            d = rng.uniform(2, 34)
            ang = rng.uniform(-0.6, 0.6)
            xx, yy = int(x + 2 + d * np.cos(ang)), int(y + d * np.sin(ang) * 0.8)
            if 0 <= yy < bd.FH - 1 and 0 <= xx < bd.FW - 1:
                col = [(120, 200, 90), (70, 150, 60), (190, 250, 170)][rng.integers(0, 3)]
                f[yy, xx] = (*col, 255)
                if rng.random() < 0.5:
                    f[yy, xx + 1] = (*col, 255)
        f = frames[2]                               # light gathering over her raised hands
        a = f[..., 3] > 0
        ys = np.nonzero(a.any(1))[0]
        top = ys.min()
        xs = np.nonzero(a[top + 2])[0]
        cx = int(xs.mean())
        for _ in range(30):
            xx, yy = cx + int(rng.normal(0, 6)), top + int(rng.normal(2, 4))
            if 0 <= yy < bd.FH and 0 <= xx < bd.FW and not a[yy, xx]:
                f[yy, xx] = (190, 250, 170, 255)


for name in COLS:
    figs = column_figs(name)
    b0 = figs[0][1]
    k = HEAD_TO_TAIL / (b0[3] - b0[1])
    base = max(b[3] for _, b in figs)
    frames = []
    for f, b in figs:
        # keep each pose's height in the air (they float): lift by how far its bottom is above the lowest
        cx = None if name != "magna_carta" else None
        frames.append(bd.frame(f, k, lift=round((base - b[3]) * k)))
    fx(name, frames)
    # keep the body in place across poses: centre on the head's column, not the (drifting) mist
    anims = {"idle": [frames[0], frames[1]], "cast": frames}
    names = list(anims)
    allf = np.concatenate([fr for n in names for fr in anims[n]], 1)
    q = Image.fromarray(np.ascontiguousarray(allf[..., :3])).quantize(
        colors=64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    allf[..., :3] = np.asarray(q)
    allf[allf[..., 3] == 0, :3] = 0
    i = 0
    for n in names:
        cnt = len(anims[n])
        Image.fromarray(allf[:, i * bd.FW:(i + cnt) * bd.FW], "RGBA").save(OUT / f"spirit_{name}_{n}.png")
        i += cnt
    print(name, "ok")
