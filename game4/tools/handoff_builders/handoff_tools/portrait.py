# portrait.py cutout.png out.png [headroom] : RGBA cut-out of a chest-up photo -> 320x320 talk-box portrait
# (80x80 pixel art, shown 4x). Hard alpha (0 or 255), one piece, bottom edge cut across the chest.
import sys, numpy as np
from PIL import Image, ImageEnhance
from scipy import ndimage
src, out = sys.argv[1], sys.argv[2]; head = float(sys.argv[3]) if len(sys.argv) > 3 else 0.06
N = 80
a = np.array(Image.open(src).convert('RGBA')); solid = a[..., 3] > 200
# colours for soft edge pixels come from the nearest solid pixel, so no backdrop bleeds in
core = ndimage.binary_erosion(solid, np.ones((3, 3)), iterations=2)
idx = ndimage.distance_transform_edt(~core, return_distances=False, return_indices=True)
rgb = Image.fromarray(a[..., :3][idx[0], idx[1]])
rgb = ImageEnhance.Contrast(ImageEnhance.Color(rgb).enhance(1.15)).enhance(1.08)
ys, xs = np.where(solid); top, bot = ys.min(), ys.max() + 1; cx = (xs.min() + xs.max() + 1) / 2
side = (bot - top) / (1 - head); box = tuple(int(round(v)) for v in (cx - side / 2, bot - side, cx + side / 2, bot))
small = np.array(rgb.crop(box).resize((N, N), Image.BOX))
al = np.array(Image.fromarray(np.where(solid, 255, 0).astype(np.uint8)).crop(box).resize((N, N), Image.BOX)) > 128
lab, n = ndimage.label(al, np.ones((3, 3)))
if n > 1: al = lab == 1 + int(np.argmax(ndimage.sum(al, lab, range(1, n + 1))))
q = np.array(Image.fromarray(small).quantize(64, method=Image.MEDIANCUT, dither=0).convert('RGB'))
q[~al] = 0
Image.fromarray(np.dstack([q, np.where(al, 255, 0).astype(np.uint8)])).resize((N * 4, N * 4), Image.NEAREST).save(out)
