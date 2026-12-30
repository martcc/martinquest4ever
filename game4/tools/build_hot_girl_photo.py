"""The hot girl's photoreal idle and walk (Martín, 2026-12-30): once her drawing comes alive she's a real
woman made from Martín's drawing as a loose reference (cute anime eyes, the mark of every comic-style
enemy). Her drawing (assets/goodwill/hot_girl.png) is untouched: she's the drawing before and after.

Sources in assets/goodwill/source/hot_girl/photo/:
  photo_sheet_idle.png, photo_sheet_walk.png   Diffus renders as kept (Nano Banana Pro Edit Image,
                                               1376 x 768, 2 rows x 4; the walk is one 8-frame cycle)
  cut_idle.png, cut_walk.png                   background removed (rembg birefnet-general-lite)

Writes assets/goodwill/hot_girl_idle/0..7.png (138 x 203) and hot_girl_walk/0..7.png (125 x 203), the
same canvases as before so the Goodwill decal and the brawler stage place her as they did: one scale
for all frames (the idle is H px tall), feet's middle at the bottom centre, alpha 0 or 255 only.

    python3 tools/build_hot_girl_photo.py [PREVIEW_DIR]      (from game4/)
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parent.parent
G = ROOT / "assets" / "goodwill"
SRC = G / "source" / "hot_girl" / "photo"
H = 198
CANVAS = {"idle": (138, 203), "walk": (125, 203)}


def figures(name):
    a = np.asarray(Image.open(SRC / f"cut_{name}.png").convert("RGBA")).copy()
    al = a[..., 3] >= 128
    lab, n = nd.label(al)
    sizes = nd.sum(al, lab, range(1, n + 1))
    big = [i + 1 for i in range(n) if sizes[i] > sizes.max() * 0.15]
    rows = [[], []]
    for i in big:
        ys, xs = np.where(lab == i)
        rows[0 if ys.mean() < a.shape[0] / 2 else 1].append((xs.mean(), i))
    out = []
    for r in rows:
        for _, i in sorted(r):
            # keep stray hair wisps that sit inside the figure's box
            ys, xs = np.where(lab == i)
            y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
            f = a[y0:y1, x0:x1].copy()
            f[..., 3] = np.where(al[y0:y1, x0:x1], 255, 0)
            f[f[..., 3] == 0] = 0
            out.append(f)
    assert len(out) == 8, (name, len(out))
    return out


anims = {n: figures(n) for n in CANVAS}
K = H / np.mean([f.shape[0] for f in anims["idle"]])
prev = Path(sys.argv[1]) if len(sys.argv) > 1 else None
for n, fr in anims.items():
    CW, CH = CANVAS[n]
    d = G / f"hot_girl_{n}"
    out = []
    for i, a in enumerate(fr):
        ys, xs = np.where(a[..., 3] > 0)
        y1 = ys.max()
        feet = xs[ys > y1 - 40]
        fx = (feet.min() + feet.max()) / 2
        im = Image.fromarray(a, "RGBA")
        w, h = round(a.shape[1] * K), round(a.shape[0] * K)
        rgb = im.convert("RGB").resize((w, h), Image.LANCZOS)
        al = np.asarray(im.split()[3].resize((w, h), Image.BOX)) >= 128
        sm = Image.fromarray(np.dstack([np.asarray(rgb), np.where(al, 255, 0).astype(np.uint8)]), "RGBA")
        c = Image.new("RGBA", (CW, CH))
        c.paste(sm, (round(CW / 2 - fx * K), round(CH - (y1 + 1) * K)), sm)
        q = np.asarray(c).copy()
        q[..., 3] = np.where(q[..., 3] >= 128, 255, 0)
        q[q[..., 3] == 0] = 0
        Image.fromarray(q, "RGBA").save(d / f"{i}.png")
        out.append(Image.fromarray(q, "RGBA"))
    if prev:
        prev.mkdir(parents=True, exist_ok=True)
        s = Image.new("RGB", ((CW + 4) * 8, CH * 2 + 4), (40, 40, 40))
        for i, c in enumerate(out):
            for j, col in enumerate([(255, 0, 255, 255), (0, 200, 0, 255)]):
                bg = Image.new("RGBA", c.size, col)
                bg.alpha_composite(c)
                s.paste(bg.convert("RGB"), (i * (CW + 4), j * (CH + 4)))
        s.save(prev / f"hot_girl_{n}_check.png")
print("scale", round(K, 3))
