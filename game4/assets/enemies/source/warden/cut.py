"""Cut the Warden's Diffus sheets (white background) with rembg and split each into its figures.
    python3 cut.py walk_take1.png walk [rows]  -> cut/walk_full.png, cut/walk_0..N.png, cut/walk_boxes.json
Figures are ordered row by row, left to right. Full-res transparent figures; the pngs are the originals."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from rembg import new_session, remove
from scipy import ndimage

src, name = sys.argv[1], sys.argv[2]
rows = int(sys.argv[3]) if len(sys.argv) > 3 else 1
model = sys.argv[4] if len(sys.argv) > 4 else "birefnet-general"
out = Path("cut")
out.mkdir(exist_ok=True)
im = Image.open(src).convert("RGB")
arr0 = np.array(im)
# a drawn ground line (thin dark row across the sheet) is not part of anyone
dark = (arr0.max(-1) < 90).mean(1)
for y in np.nonzero(dark > 0.6)[0]:
    arr0[max(0, y - 2):y + 3] = 255
im = Image.fromarray(arr0)
cut = remove(im, session=new_session(model))
arr = np.array(cut)
arr[..., 3] = np.where(arr[..., 3] >= 128, 255, 0)
Image.fromarray(arr).save(out / f"{name}_full.png")
a = arr[..., 3]
lab, n = ndimage.label(a > 0)
sizes = ndimage.sum(np.ones_like(a), lab, range(1, n + 1))
H = arr.shape[0]
info = []
for i in range(n):
    if sizes[i] < 150:
        continue
    ys, xs = np.nonzero(lab == i + 1)
    info.append((i + 1, xs.mean(), ys.mean(), sizes[i]))
anch = [t for t in info if t[3] > 8000]
anch.sort(key=lambda t: (int(t[2] // (H / rows)), t[1]))
own = {}
for t in info:
    k = int(np.argmin([abs(t[1] - c[1]) + 3 * abs(t[2] - c[2]) for c in anch]))
    own.setdefault(k, []).append(t[0])
boxes = []
for k in range(len(anch)):
    m = np.isin(lab, own[k])
    o = arr.copy()
    o[~m] = 0
    ys, xs = np.nonzero(m)
    Image.fromarray(o[ys.min():ys.max() + 1, xs.min():xs.max() + 1]).save(out / f"{name}_{k}.png")
    boxes.append([int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1])
json.dump(boxes, open(out / f"{name}_boxes.json", "w"))
print(name, "figures", len(boxes), boxes)
