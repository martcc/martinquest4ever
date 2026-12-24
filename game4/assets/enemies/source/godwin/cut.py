import sys, numpy as np
from PIL import Image
from rembg import remove, new_session
src = Image.open('/mnt/project-files/godwin_shop/diffus/godwin_idle_take1.jpg').convert('RGB')
W, H = src.size
# the image area in the screenshot (white page, image letterboxed): find non-white columns
a = np.asarray(src).astype(int)
sess = new_session('isnet-general-use')
cut = remove(src, session=sess)
cut.save('cut_full.png')
al = np.asarray(cut)[..., 3]
cols = (al > 128).sum(0)
xs = np.where(cols > 0)[0]
# split into 4 figures by gaps
runs = []
start = None
for x in range(W):
    if cols[x] > 0 and start is None: start = x
    if cols[x] == 0 and start is not None:
        runs.append((start, x)); start = None
if start is not None: runs.append((start, W))
runs = [r for r in runs if r[1] - r[0] > 40]
print(runs)
for i, (x0, x1) in enumerate(runs):
    c = cut.crop((x0, 0, x1, H))
    bb = c.getbbox(); print(i, bb)
    c.crop(bb).save(f'fig{i}.png')
