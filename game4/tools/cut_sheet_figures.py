"""Cut a 2 x 4 Diffus sprite sheet on white into one full-res RGBA figure per cell (rembg), the
largest piece only, for tools/build_mm_sprites.py: assets/masked_minion/source/cut/<name>/fig_NN.png.

    python3 tools/cut_sheet_figures.py SHEET.png NAME [WIDTH] [--single]    (from game4/; WIDTH:
    rescale first; --single: one figure, saved as fig_00)
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from rembg import new_session, remove
from scipy import ndimage

sheet, name = Path(sys.argv[1]), sys.argv[2]
ROWS, COLS = (1, 1) if "--single" in sys.argv else (2, 4)
sys.argv = [a for a in sys.argv if a != "--single"]
im = Image.open(sheet).convert("RGB")
if len(sys.argv) > 3:
    w = int(sys.argv[3])
    im = im.resize((w, round(im.height * w / im.width)), Image.LANCZOS)
out = Path("assets/masked_minion/source/cut") / name
out.mkdir(parents=True, exist_ok=True)
ses = new_session("isnet-general-use")
cw, ch = im.width / COLS, im.height / ROWS
for r in range(ROWS):
    for c in range(COLS):
        cell = im.crop((round(c * cw), round(r * ch), round((c + 1) * cw), round((r + 1) * ch)))
        a = np.array(remove(cell, session=ses))
        solid = a[..., 3] > 128
        lab, n = ndimage.label(solid)
        if n > 1:
            sz = ndimage.sum(solid, lab, range(1, n + 1))
            keep = np.isin(lab, 1 + np.where(sz > sz.max() * 0.08)[0])
            a[~keep] = 0
        Image.fromarray(a).save(out / f"fig_{r * COLS + c:02d}.png")
        print(name, r * COLS + c, a.shape)
