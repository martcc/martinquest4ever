"""Cut a Diffus sheet (white background) with rembg isnet-general-use, split into figures by empty columns.
    python3 cut.py dance_take1.jpg dance   -> dance_cut_full.png, dance_0..N.png (full res, transparent)"""
import sys
import numpy as np
from PIL import Image
from rembg import new_session, remove

src, name = sys.argv[1], sys.argv[2]
im = Image.open(src).convert("RGB")
x1 = int(sys.argv[3]) if len(sys.argv) > 3 else im.width
im = im.crop((0, 0, x1, im.height))
cut = remove(im, session=new_session("isnet-general-use"))
cut.save(f"{name}_cut_full.png")
a = np.array(cut)[..., 3]
from scipy import ndimage
lab, n = ndimage.label(a > 40)
sizes = ndimage.sum(np.ones_like(a), lab, range(1, n + 1))
big = [i + 1 for i in range(n) if sizes[i] > 3000]
# each big blob's x-centre; blobs that are figures (tall) are the anchors, smaller ones (a hand, a foot that
# touches nothing) join the anchor whose centre is closest
info = []
for i in big:
    ys, xs = np.nonzero(lab == i)
    info.append((i, xs.mean(), ys.max() - ys.min(), xs.min(), xs.max()))
anch = sorted([t for t in info if t[2] > 0.5 * a.shape[0] * 0.6], key=lambda t: t[1])
centers = [float(c) for c in sys.argv[4].split(",")] if len(sys.argv) > 4 else None
print("blobs", [(round(t[1]), t[2]) for t in info])
arr = np.array(cut)
if centers is None:
    centers = [t[1] for t in anch]
own = {}
boxes = {}
for t in info:
    k = int(np.argmin([abs(t[1] - c) for c in centers]))
    own.setdefault(k, []).append(t[0])
for k in sorted(own):
    m = np.isin(lab, own[k])
    out = arr.copy()
    out[~m] = 0
    ys, xs = np.nonzero(m)
    Image.fromarray(out[ys.min():ys.max() + 1, xs.min():xs.max() + 1]).save(f"{name}_{k}.png")
    boxes[k] = [int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1]
print("figures", len(own))
import json
json.dump([boxes[k] for k in sorted(boxes)], open(f"{name}_boxes.json", "w"))
