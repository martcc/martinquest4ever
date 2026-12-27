"""slash_take1: pose 3's sword crosses in front of pose 4, so the cut joined them. Split them along the
blade: the blade is fitted from the part of it clear of pose 4 (x 1005-1045) and carried on to its tip;
pixels within a few px of it go to pose 3, the rest right of x 1045 to pose 4."""
import json
import numpy as np
from PIL import Image
from scipy import ndimage

full = np.array(Image.open("cut/slash_full.png"))
a = full[..., 3] > 0
lab, n = ndimage.label(a)
sizes = ndimage.sum(a, lab, range(1, n + 1))
big = lab == (int(np.argmax(sizes)) + 1)   # poses 3 and 4, joined
ys, xs = np.nonzero(big[:, 1005:1045]); xs = xs + 1005
k, b = np.polyfit(xs, ys, 1)
print("blade fit", k, b, len(xs))
Y, X = np.mgrid[0:full.shape[0], 0:full.shape[1]]
TIP = int(__import__("sys").argv[1]) if len(__import__("sys").argv) > 1 else 1170
near = (np.abs(Y - (k * X + b)) <= 5) & (X >= 1005) & (X <= TIP)
m3 = big & ((X < 1045) | near)
m4 = big & ~m3
for m, name in ((m3, "slash_2"), (m4, "slash_3")):
    lab2, n2 = ndimage.label(m)
    sz = ndimage.sum(np.ones_like(lab2), lab2, range(1, n2 + 1))
    keep = np.isin(lab2, [i + 1 for i in range(n2) if sz[i] > 200])
    o = full.copy(); o[~keep] = 0
    yy, xx = np.nonzero(keep)
    Image.fromarray(o[yy.min():yy.max() + 1, xx.min():xx.max() + 1]).save(f"cut/{name}.png")
    print(name, xx.min(), yy.min(), xx.max(), yy.max())
