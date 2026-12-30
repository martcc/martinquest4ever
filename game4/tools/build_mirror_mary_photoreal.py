"""Photoreal Mirror Mary for the Goodwill lair (Martín, 2026-12-29: real sprites after the pop, anime eyes).

Source: assets/brawler/mirror_mary/source/photoreal/sheet_v1.png (Diffus, Nano Banana Pro Edit Image, 16:9 1K;
refs: her photo, Martín's drawing, photoreal Titan's eyes), 2 rows x 4. cut_<n>.png are the full-res cuts
(rembg isnet-general-use, largest piece kept so the stray fist goes, holes filled so the mirror glass stays).
Cells: 0 front, 1 three-quarter right, 2 punched, 3 stumbling, 4 falling, 5 down, 6 out cold mirror cracked,
7 curled up being kicked. Martín: nobody walks, so walk is just her standing.

    python3 tools/build_mirror_mary_photoreal.py [PREVIEW_DIR]      (from game4/)
"""
import shutil
import sys
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
T = ROOT / "assets" / "brawler" / "mirror_mary"
S = T / "source" / "photoreal"
IDLE_H = 190
ANIMS = {"idle": [1], "walk": [1], "hurt": [2, 3], "down": [4, 5], "beaten": [6, 7]}

cuts = {i: np.asarray(Image.open(S / f"cut_{i}.png").convert("RGBA")) for i in range(8)}


def box(a):
    ys, xs = np.where(a[..., 3] > 0)
    y1 = ys.max()
    feet = xs[ys > y1 - 30]
    return ys.min(), y1, xs.min(), xs.max(), (xs.min() + xs.max()) / 2 if (y1 - ys.min()) < (xs.max() - xs.min()) else (feet.min() + feet.max()) / 2


y0, y1, *_ = box(cuts[1])
k = IDLE_H / (y1 - y0 + 1)
info = {i: box(a) for i, a in cuts.items()}
half = max(max(fx - x0, x1 - fx) for _, _, x0, x1, fx in info.values()) * k
CW = int(2 * half) + 4
CH = int(max(b[1] - b[0] for b in info.values()) * k) + 4
prev = Path(sys.argv[1]) if len(sys.argv) > 1 else None
for n, idx in ANIMS.items():
    d = T / n
    if d.exists():
        shutil.rmtree(d)
    d.mkdir(parents=True)
    out = []
    for j, i in enumerate(idx):
        a = cuts[i]
        _, by1, _, _, fx = info[i]
        im = Image.fromarray(a, "RGBA")
        w, h = round(a.shape[1] * k), round(a.shape[0] * k)
        rgb = im.convert("RGB").resize((w, h), Image.LANCZOS)
        al = np.asarray(im.split()[3].resize((w, h), Image.BOX)) >= 128
        sm = Image.fromarray(np.dstack([np.asarray(rgb), np.where(al, 255, 0).astype(np.uint8)]), "RGBA")
        c = Image.new("RGBA", (CW, CH))
        c.paste(sm, (round(CW / 2 - fx * k), round(CH - (by1 + 1) * k)), sm)
        q = np.asarray(c).copy()
        q[..., 3] = np.where(q[..., 3] >= 128, 255, 0)
        q[q[..., 3] == 0] = 0
        Image.fromarray(q, "RGBA").save(d / f"{j}.png")
        out.append(q)
    if prev:
        prev.mkdir(parents=True, exist_ok=True)
        s = Image.new("RGB", ((CW + 6) * len(out), CH * 2 + 6), (40, 40, 40))
        for j, q in enumerate(out):
            for r, col in enumerate([(255, 0, 255, 255), (0, 200, 0, 255)]):
                bg = Image.new("RGBA", (CW, CH), col)
                bg.alpha_composite(Image.fromarray(q, "RGBA"))
                s.paste(bg.convert("RGB"), (j * (CW + 6), r * (CH + 6)))
        s.save(prev / f"mary_{n}_check.png")
print(f"canvas {CW} x {CH}, k {k:.3f}")
