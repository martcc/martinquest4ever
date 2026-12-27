# check_frames.py strip.png FW [out.png] : frame-by-frame check. Prints alpha values, pieces, box and pale edge pixels
# for every frame, and saves every frame blown up 4x on magenta (top) and green (bottom) to look at.
import sys, numpy as np
from PIL import Image
from scipy import ndimage
im = Image.open(sys.argv[1]).convert('RGBA'); FW = int(sys.argv[2]); a = np.array(im); bad = 0
for k in range(im.width // FW):
    f = a[:, k * FW:(k + 1) * FW]; m = f[..., 3] > 0; vals = sorted(set(np.unique(f[..., 3]).tolist()))
    if not m.any(): print(k, 'EMPTY'); bad += 1; continue
    ys, xs = np.where(m); rgb = f[..., :3].astype(int)
    edge = m & ndimage.binary_dilation(~m, np.ones((3, 3)))
    pale = (edge & (rgb.min(2) > 140) & (rgb.max(2) - rgb.min(2) < 45)).sum()
    hard = set(vals) <= {0, 255}; side = m[:, 0].any() or m[:, -1].any() or m[0].any()
    bad += (not hard) + bool(side)
    print(k, 'alpha', 'ok' if hard else vals, 'pieces', ndimage.label(m, np.ones((3, 3)))[1], 'rows', ys.min(), ys.max(),
          'cols', xs.min(), xs.max(), 'pale edge px', int(pale), 'TOUCHES EDGE' if side else '')
if len(sys.argv) > 3:
    W = Image.new('RGBA', (im.width, im.height * 2))
    for j, c in enumerate([(255, 0, 255, 255), (0, 200, 0, 255)]):
        b = Image.new('RGBA', im.size, c); b.alpha_composite(im); W.paste(b, (0, j * im.height))
    W.resize((W.width * 4, W.height * 4), Image.NEAREST).save(sys.argv[3])
print('problems:', bad)
