"""fighter_cut_full.png (cut.py) -> fighter_0..7.png. The figures touch (dagger tips, the knocked-out one's
legs), so the mask is eroded until the thin contacts break, labelled, and every pixel goes to the nearest
label. Then the pieces are figures, left to right (big ones), small loose bits join their nearest figure."""
import json
import numpy as np
from PIL import Image
from scipy import ndimage
a = np.array(Image.open("fighter_cut_full.png"))
m = a[..., 3] > 40
for it in range(1, 12):
    lab, n = ndimage.label(ndimage.binary_erosion(m, iterations=it))
    sizes = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
    big = [i + 1 for i in range(n) if sizes[i] > 1500]
    if len(big) >= 8:
        break
print("erosion", it, "big", len(big))
keep = np.isin(lab, big)
lab2 = np.where(keep, lab, 0)
_, (iy, ix) = ndimage.distance_transform_edt(lab2 == 0, return_indices=True)
near = lab2[iy, ix]
near[~m] = 0
cx = {b: np.nonzero(lab2 == b)[1].mean() for b in big}
# thin parts (the daggers, pointing right) belong to the figure on their LEFT whose body is nearest
core = ndimage.binary_dilation(keep, iterations=it + 1) & m
rgb = a[..., :3].astype(int)
steel = (rgb.max(-1) - rgb.min(-1) < 28) & (rgb.mean(-1) > 70) & (np.mgrid[0:m.shape[0], 0:m.shape[1]][0] < 420)
thin = m & ~core & steel
xx = np.mgrid[0:m.shape[0], 0:m.shape[1]][1]
dist = {b: ndimage.distance_transform_edt(lab2 != b) for b in big}
best = np.full(m.shape, np.inf)
for b in big:
    d = np.where(xx >= cx[b], dist[b], np.inf)
    upd = thin & (d < best)
    near[upd] = b
    best[upd] = d[upd]
order = sorted(big, key=lambda b: cx[b])
boxes = []
for i, b in enumerate(order):
    o = a.copy()
    o[near != b] = 0
    o[o[..., 3] < 40] = 0
    pl, pn = ndimage.label(o[..., 3] > 0)
    ps = ndimage.sum(np.ones_like(pl), pl, range(1, pn + 1))
    o[np.isin(pl, [k + 1 for k in range(pn) if ps[k] < 400])] = 0
    ys, xs = np.nonzero(o[..., 3])
    Image.fromarray(o[ys.min():ys.max() + 1, xs.min():xs.max() + 1]).save(f"fighter_{i}.png")
    boxes.append([int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1])
json.dump(boxes, open("fighter_boxes.json", "w"))
