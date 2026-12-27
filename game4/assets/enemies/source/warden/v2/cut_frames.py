"""Cut video frames (white background) with rembg birefnet-general.
    python3 cut_frames.py walk_video/frames walk_video/cut f00 f01 ...   (names without .png; none = all)
Keeps the biggest blob plus anything touching it closely (sword); hard alpha."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from rembg import new_session, remove
from scipy import ndimage

src, dst = Path(sys.argv[1]), Path(sys.argv[2])
dst.mkdir(parents=True, exist_ok=True)
names = sys.argv[3:] or sorted(p.stem for p in src.glob("*.png"))
sess = new_session("birefnet-general")
for n in names:
    im = Image.open(src / f"{n}.png").convert("RGB")
    arr = np.array(remove(im, session=sess))
    a = arr[..., 3] >= 128
    lab, k = ndimage.label(ndimage.binary_dilation(a, iterations=3))
    if k > 1:
        sz = ndimage.sum(np.ones_like(lab), lab, range(1, k + 1))
        a &= lab == (1 + int(np.argmax(sz)))
    arr[..., 3] = np.where(a, 255, 0)
    arr[~a, :3] = 0
    Image.fromarray(arr).save(dst / f"{n}.png")
    print(n, flush=True)
