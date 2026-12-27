"""slash1h_take1: poses 2, 3 and 4 came out of the cut joined (pose 2's blade tip touches pose 3's
shoulder, pose 3's blade crosses pose 4's cape). The two blades are lines (measured from the clear
part of each), so they're lifted out, the rest falls apart into the three figures, and each blade
goes back to its owner. Writes cut/slash_1..3.png (slash_0 from cut.py is pose 1)."""
import json
import numpy as np
from PIL import Image
from scipy import ndimage

full = np.array(Image.open("cut/slash_full.png"))
a = full[..., 3] > 0
Y, X = np.mgrid[0:a.shape[0], 0:a.shape[1]]
blade2 = a & (np.abs(Y - (181 - 0.417 * (X - 700))) <= 7) & (X >= 700) & (X <= 814)
blade3 = a & (np.abs(Y - (387.5 + 0.5875 * (X - 1060))) <= 7) & (X >= 1040) & (X <= 1122)
# pose 3's cape tip comes down over pose 2's front shin: split them along the cape's left edge
# (a line just outside it, from (798, 140) to (576, 665)); below the tip, pose 2's foot
edge = (X > 798 - (Y - 140) * (222 / 525)) & ~((Y > 665) & (X < 640))
body = a & ~blade2 & ~blade3 & (X >= 285)
lab, n = ndimage.label(body & ~((X > 560) & (X < 830) & (np.abs(X - (798 - (Y - 140) * (222 / 525))) <= 1)))
sz = ndimage.sum(np.ones(a.shape), lab, range(1, n + 1))
big = sorted([i + 1 for i in range(n) if sz[i] > 20000], key=lambda i: X[lab == i].mean())
print("figures", len(big), [int(sz[i - 1]) for i in big])
owner = np.zeros(n + 1, int) - 1
cents = [X[lab == i].mean() for i in big]
for i in range(1, n + 1):
    if sz[i - 1] < 30:
        continue
    owner[i] = big.index(i) if i in big else int(np.argmin([abs(X[lab == i].mean() - c) for c in cents]))
boxes = json.load(open("cut/slash_boxes.json"))[:1]
for k in range(3):
    m = (owner[lab] == k) & (lab > 0)
    seam = body & (lab == 0)   # the cut line itself goes to whichever side it's on
    shin = (Y > 560) & (X < 615)
    m |= seam & ((~shin & (k == 1)) | (shin & (k == 0)))
    if k == 0:
        m |= blade2
    if k == 1:
        m |= blade3
    l2, n2 = ndimage.label(m)
    s2 = ndimage.sum(np.ones(a.shape), l2, range(1, n2 + 1))
    m = np.isin(l2, [i + 1 for i in range(n2) if s2[i] > 600])   # crumbs from the split
    o = full.copy()
    o[~m] = 0
    ys, xs = np.nonzero(m)
    Image.fromarray(o[ys.min():ys.max() + 1, xs.min():xs.max() + 1]).save(f"cut/slash_{k + 1}.png")
    boxes.append([int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1])
json.dump(boxes, open("cut/slash_boxes.json", "w"))
print(boxes)
