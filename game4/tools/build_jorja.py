"""Jorja, as Martín drew her (assets/brawler/jorja/source/jorja_drawing_v1.png, pencil on lined paper):
"just use this cutout for her". The sketch is cut out like a paper cut-out: the pencil strokes
(dark grey, not the blue rules or the red pen), closed and filled into one shape, with a few px of
paper round it; the blue rules inside are painted out with the paper's own colour.
Writes assets/brawler/jorja/cutout.png (and source/jorja_cut_full.png, full size).
    python3 tools/build_jorja.py     (from game4/)"""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd

D = Path(__file__).resolve().parent.parent / "assets" / "brawler" / "jorja"
im = np.asarray(Image.open(D / "source" / "jorja_drawing_v1.png").convert("RGB")).astype(int)
# the sketch's area (the red writing and "i love among us" left out)
y0, y1, x0, x1 = 300, 1150, 150, 1240
a = im[y0:y1, x0:x1]
r, g, b = a[..., 0], a[..., 1], a[..., 2]
lum = a.mean(2)
grey = (np.abs(r - g) < 22) & (np.abs(g - b) < 26) & (lum < 150)      # pencil
blue = (b > r + 18) & (lum < 215)                                       # the ruled lines
# the ruled lines are long and flat: anything that survives an opening with a long horizontal bar is a
# rule, not pencil (with a little vertical grow so their soft edges go too)
rules = nd.binary_opening(grey | blue, structure=np.ones((1, 90)))
rules = nd.binary_dilation(rules, structure=np.ones((5, 1)))
blue = blue | rules
pencil = nd.binary_opening(grey & ~rules, iterations=1)
lab, n = nd.label(nd.binary_dilation(pencil, iterations=6))
sz = nd.sum(pencil, lab, range(1, n + 1))
keep = np.isin(lab, 1 + np.where(sz > sz.max() * 0.05)[0])
# cut round her like scissors would: the strokes' convex outline, a little paper margin past it
from scipy.spatial import ConvexHull
from PIL import ImageDraw
pts = np.argwhere(keep)[:, ::-1]
hull = pts[ConvexHull(pts).vertices]
m = Image.new("L", (keep.shape[1], keep.shape[0]), 0)
ImageDraw.Draw(m).polygon([tuple(p) for p in hull], fill=255)
shape = nd.binary_erosion(np.asarray(m) > 0, iterations=4)                         # paper margin round her
# paper colour where the blue rules run
paper = np.median(a[shape & ~grey & ~blue & (lum > 150)], axis=0)
out = a.copy()
out[nd.binary_dilation(blue, iterations=1) & ~pencil] = paper
out = np.clip(out * 1.0, 0, 255).astype(np.uint8)
ys, xs = np.where(shape)
sl = (slice(ys.min(), ys.max() + 1), slice(xs.min(), xs.max() + 1))
rgba = np.dstack([out, np.where(shape, 255, 0).astype(np.uint8)])[sl]
Image.fromarray(rgba, "RGBA").save(D / "source" / "jorja_cut_full.png")
small = Image.fromarray(rgba, "RGBA")
H = 190
w = round(small.width * H / small.height)
rgb = small.convert("RGB").resize((w, H), Image.LANCZOS)
al = np.asarray(small.split()[3].resize((w, H), Image.BOX)) >= 128
res = np.dstack([np.asarray(rgb), np.where(al, 255, 0).astype(np.uint8)])
res[~al] = 0
Image.fromarray(res, "RGBA").save(D / "cutout.png")
bg = Image.new("RGBA", (w, H), (40, 160, 60, 255)); bg.alpha_composite(Image.fromarray(res, "RGBA")); bg.resize((w * 2, H * 2)).save("/tmp/jc.png")
print("cutout", (w, H))
