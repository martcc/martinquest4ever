# pix_arrow.py cut.png out.png length : pixelate the arrow cut-out to `length` game px long
# (same look as tools/pix.py: colour bled past the edge, BOX downscale, SAT 1.3 / contrast 1.12 /
# brightness 1.08, hard 0/255 alpha, small shared palette).
import sys, numpy as np
from PIL import Image, ImageEnhance
from scipy import ndimage
im = Image.open(sys.argv[1]).convert('RGBA'); im = im.crop(im.getbbox())
L = int(sys.argv[3]); sc = L / im.width
arr = np.array(im); solid = arr[..., 3] > 200
idx = ndimage.distance_transform_edt(~solid, return_distances=False, return_indices=True)
rgb = Image.fromarray(arr[..., :3][idx[0], idx[1]])
rgb = ImageEnhance.Color(rgb).enhance(1.3); rgb = ImageEnhance.Contrast(rgb).enhance(1.12); rgb = ImageEnhance.Brightness(rgb).enhance(1.08)
w, h = L, max(1, round(im.height * sc))
srgb = np.array(rgb.resize((w, h), Image.BOX))
al = np.array(im.getchannel('A').resize((w, h), Image.BOX)).astype(int)
alpha = np.where(al > int(sys.argv[4]) if len(sys.argv) > 4 else al > 90, 255, 0)
small = Image.fromarray(np.dstack([srgb, alpha]).astype(np.uint8))
q = small.convert('RGB').quantize(int(__import__("os").environ.get("NC",16)), method=Image.MEDIANCUT, dither=0).convert('RGB')
small = Image.merge('RGBA', (*q.split(), small.getchannel('A')))
small.save(sys.argv[2]); print(small.size)
