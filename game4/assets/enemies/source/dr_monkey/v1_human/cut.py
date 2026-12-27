"""Cut Dr. Monkey's Diffus sheets (white background, screenshotted with black side bars) with rembg
isnet-general-use and split each into its figures (connected blobs, small ones join the nearest figure).
    python3 cut.py chest_take1.jpg chest [x0 x1]  -> cut/chest_full.png, cut/chest_0..N.png, cut/chest_boxes.json
Full-res transparent figures; the jpgs are the untouched originals."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from rembg import new_session, remove
from scipy import ndimage

src, name = sys.argv[1], sys.argv[2]
x0, x1 = (int(sys.argv[3]), int(sys.argv[4])) if len(sys.argv) > 4 else (142, 1426)
out = Path("cut")
out.mkdir(exist_ok=True)
im = Image.open(src).convert("RGB")
d = ImageDraw.Draw(im)
if name.startswith("hurt"):
    d.rectangle((872, 196, 898, 226), fill=(250, 250, 250))   # the mouse pointer caught in the screenshot
im = im.crop((x0, 0, x1, im.height))
cut = remove(im, session=new_session("isnet-general-use"))
cut.save(out / f"{name}_full.png")
arr = np.array(cut)
a = arr[..., 3]
lab, n = ndimage.label(a > 40)
sizes = ndimage.sum(np.ones_like(a), lab, range(1, n + 1))
info = []
for i in range(n):
    if sizes[i] < 400:
        continue
    ys, xs = np.nonzero(lab == i + 1)
    info.append((i + 1, xs.mean(), ys.max() - ys.min(), sizes[i]))
anch = sorted([t for t in info if t[3] > 15000], key=lambda t: t[1])
centers = [t[1] for t in anch]
own = {}
for t in info:
    k = int(np.argmin([abs(t[1] - c) for c in centers]))
    own.setdefault(k, []).append(t[0])
boxes = []
for k in sorted(own):
    m = np.isin(lab, own[k])
    o = arr.copy()
    o[~m] = 0
    ys, xs = np.nonzero(m)
    Image.fromarray(o[ys.min():ys.max() + 1, xs.min():xs.max() + 1]).save(out / f"{name}_{k}.png")
    boxes.append([int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1])
json.dump(boxes, open(out / f"{name}_boxes.json", "w"))
print(name, "figures", len(boxes), boxes)
