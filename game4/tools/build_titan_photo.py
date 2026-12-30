"""Titan's photoreal beat 'em up animations (Martín, 2026-12-30): once his drawing pops to life he's a
real guy, made from Martín's drawing as a loose reference (huge chest and arms, tiny legs, ginger, white
spandex suit, red T, cute anime eyes; the anime eyes are the mark of every comic-style enemy).

Sources in assets/brawler/titan/source/photo/:
  photo_sheet_*.png   Diffus renders as kept (Nano Banana Pro Edit Image, 1376 x 768, 2 rows x 4)
  cut_*.png           the same sheets with the background removed (rembg birefnet-general-lite)
The drawn still (assets/brawler/titan/cutout.png) is untouched: he starts and ends as the drawing.

Every frame of every animation gets one scale (his idle is IDLE_H px tall) and one canvas, feet's
middle on the bottom centre, so nothing jumps between animations. Alpha is 0 or 255 only.
Writes assets/brawler/titan/<anim>/0.png ... and prints the canvas height (brawler.json "drawn_height").

    python3 tools/build_titan_photo.py [PREVIEW_DIR]      (from game4/)
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parent.parent
T = ROOT / "assets" / "brawler" / "titan"
SRC = T / "source" / "photo"
IDLE_H = 230
# sheet -> (row 0 anims, row 1 anims): (anim, [figure numbers in the row, left to right])
SHEETS = {
    "idle_walk": ([("idle", [0, 1, 2, 3])], [("walk", [0, 1, 2, 3])]),
    "jab_slamA": ([("punch", [0, 1, 2, 3])], []),
    "jab_slamB": ([], [("slam", [0, 1, 2, 3])]),
    # flex: Martín dropped the pointing frame (figure 3, the scrapped "you mad bro" taunt)
    "charge_flex": ([("charge", [0, 1, 2, 3])], [("flex", [0, 1, 2])]),
    "hurt_down": ([("hurt", [0, 1]), ("getup", [2, 3])], [("down", [0, 1, 2, 3])]),
}


def figures(name):
    """The sheet's figures by row, left to right: connected parts of the cut-out, debris dropped."""
    a = np.asarray(Image.open(SRC / f"cut_{name}.png").convert("RGBA")).copy()
    al = a[..., 3] >= 128
    lab, n = nd.label(al)
    sizes = nd.sum(al, lab, range(1, n + 1))
    big = [i + 1 for i in range(n) if sizes[i] > sizes.max() * 0.08]
    rows = [[], []]
    for i in big:
        ys, xs = np.where(lab == i)
        rows[0 if ys.mean() < a.shape[0] / 2 else 1].append((xs.mean(), i))
    out = []
    for r in rows:
        figs = []
        for _, i in sorted(r):
            m = lab == i
            ys, xs = np.where(m)
            f = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1].copy()
            f[..., 3] = np.where(m[ys.min():ys.max() + 1, xs.min():xs.max() + 1], 255, 0)
            f[f[..., 3] == 0] = 0
            figs.append(f)
        out.append(figs)
    return out


anims: dict = {}
for sheet, rows in SHEETS.items():
    figs = figures(sheet)
    for r, parts in enumerate(rows):
        assert not parts or len(figs[r]) == 4, (sheet, r, len(figs[r]))
        for anim, idx in parts:
            anims[anim] = [figs[r][i] for i in idx]

# one scale for all: every sheet is the same render size, so the idle's height sets it
K = IDLE_H / np.mean([f.shape[0] for f in anims["idle"]])
# ...but the renders didn't keep him one size: in some poses he came out slimmer and shorter, so he
# shrank whenever he got hit or knocked down (Martín, 2026-12-30). Those frames get bigger to match his
# idle bulk (chest, arms, body length lying down), measured side by side. anim -> factor, or
# anim -> {frame: factor} (frames left out stay 1.0).
FIX = {
    "hurt": 1.08,
    "getup": 1.08,
    "down": 1.15,
    "charge": {1: 1.15, 2: 1.15, 3: 1.15},   # frame 0 is the wind-up, already his idle size
    "punch": {1: 1.05, 2: 1.05},
}


def fix(n, i):
    f = FIX.get(n, 1.0)
    return float(f.get(i, 1.0) if isinstance(f, dict) else f)


def box(a):
    ys, xs = np.where(a[..., 3] > 0)
    y1 = ys.max()
    feet = xs[ys > y1 - 30]
    return ys.min(), y1, xs.min(), xs.max(), (feet.min() + feet.max()) / 2


info = {n: [box(a) for a in fr] for n, fr in anims.items()}
half = max(max(fx - x0, x1 - fx) * K * fix(n, i) for n, v in info.items() for i, (_, _, x0, x1, fx) in enumerate(v))
CW = int(2 * half) + 4
CH = int(max((y1 - y0) * K * fix(n, i) for n, v in info.items() for i, (y0, y1, _, _, _) in enumerate(v))) + 4
prev = Path(sys.argv[1]) if len(sys.argv) > 1 else None
for n, fr in anims.items():
    d = T / n
    d.mkdir(parents=True, exist_ok=True)
    for p in list(d.glob("*.png")) + list(d.glob("*.png.import")):
        if int(p.name.split(".")[0]) >= len(fr):
            p.unlink()   # frames past the new count go; the rest keep their .import (Godot uids)
    out = []
    for i, (a, (y0, y1, x0, x1, fx)) in enumerate(zip(fr, info[n])):
        im = Image.fromarray(a, "RGBA")
        k = K * fix(n, i)
        w, h = round(a.shape[1] * k), round(a.shape[0] * k)
        rgb = im.convert("RGB").resize((w, h), Image.LANCZOS)
        al = np.asarray(im.split()[3].resize((w, h), Image.BOX)) >= 128
        sm = Image.fromarray(np.dstack([np.asarray(rgb), np.where(al, 255, 0).astype(np.uint8)]), "RGBA")
        c = Image.new("RGBA", (CW, CH))
        c.paste(sm, (round(CW / 2 - fx * k), round(CH - (y1 + 1) * k)), sm)
        q = np.asarray(c).copy()
        q[..., 3] = np.where(q[..., 3] >= 128, 255, 0)
        q[q[..., 3] == 0] = 0
        Image.fromarray(q, "RGBA").save(d / f"{i}.png")
        out.append(Image.fromarray(q, "RGBA"))
    if prev:
        prev.mkdir(parents=True, exist_ok=True)
        s = Image.new("RGB", ((CW + 6) * len(out), CH * 2 + 6), (40, 40, 40))
        gif = []
        for i, c in enumerate(out):
            for j, col in enumerate([(255, 0, 255, 255), (0, 200, 0, 255)]):
                bg = Image.new("RGBA", c.size, col)
                bg.alpha_composite(c)
                s.paste(bg.convert("RGB"), (i * (CW + 6), j * (CH + 6)))
            wb = Image.new("RGBA", c.size, (90, 80, 70, 255))
            wb.alpha_composite(c)
            gif.append(wb.convert("RGB"))
        s.save(prev / f"titan_{n}_check.png")
        gif[0].save(prev / f"titan_{n}.gif", save_all=True, append_images=gif[1:], duration=150, loop=0)
print(f"canvas {CW} x {CH}: drawn_height {CH}, scale {K:.3f}")
