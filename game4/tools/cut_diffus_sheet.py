"""Split the Diffus sheets (screenshot of the full-window viewer) into 8 cells and cut each out.
Cut: rembg isnet-general-use, keep the largest piece, fill holes (mirror glass / white shoes stay).
Outputs raw_<sheet>_<i>.png (uncut cell) and cut_<sheet>_<i>.png (RGBA, hard alpha) in ./cells/."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage
from rembg import remove, new_session

H = Path(__file__).parent
OUT = H / "cells"
OUT.mkdir(exist_ok=True)
sess = new_session("isnet-general-use")
for name in sys.argv[1:]:
    sh = Image.open(H / f"shot_{name}.jpg").convert("RGB").crop((92, 0, 1476, 772)).resize((1376, 768), Image.LANCZOS)
    for r in range(2):
        for c in range(4):
            i = r * 4 + c
            cell = sh.crop((c * 344, r * 384, (c + 1) * 344, (r + 1) * 384))
            big = cell.resize((688, 768), Image.LANCZOS)
            big.save(OUT / f"raw_{name}_{i}.png")
            m = np.asarray(remove(big, session=sess, only_mask=True)) >= 128
            lab, n = ndimage.label(m)
            if n:
                sizes = ndimage.sum(m, lab, range(1, n + 1))
                keep = np.zeros_like(m)
                for k, s in enumerate(sizes, 1):
                    if s >= sizes.max() * 0.04:   # the main body plus a detached hand/foot
                        keep |= lab == k
                m = ndimage.binary_fill_holes(keep)
            rgb = np.asarray(big)
            a = np.dstack([rgb, np.where(m, 255, 0).astype(np.uint8)])
            a[~m] = 0
            Image.fromarray(a, "RGBA").save(OUT / f"cut_{name}_{i}.png")
            print(name, i, int(m.sum()))
