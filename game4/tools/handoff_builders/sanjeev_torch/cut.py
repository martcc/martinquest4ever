"""cut.py NAME... : raw/NAME.png (2192x1072 Diffus sheet, 4 figures on white) -> cut/NAME_0..3.png
rembg isnet-general-use matte of the whole sheet (the final birefnet re-cut happens later on Brev).
Pieces within 25 px of each other are grouped (so a torch that the matte splits from the hand stays with
its figure); the 4 biggest groups, left to right, are the 4 figures. Alpha is kept soft here; pixelation
snaps it to 0/255 later."""
import sys
import numpy as np
from PIL import Image
from rembg import remove, new_session
from scipy import ndimage
sess = new_session('isnet-general-use')
for name in sys.argv[1:]:
    im = Image.open(f'raw/{name}.png').convert('RGB')
    m = np.array(remove(im, session=sess, only_mask=True))
    Image.fromarray(m).save(f'cut/_{name}_matte.png')
    b = m > 40
    grp, n = ndimage.label(ndimage.binary_dilation(b, iterations=12))
    sz = ndimage.sum(b, grp, range(1, n + 1))
    keep = np.argsort(sz)[::-1][:4] + 1
    objs = ndimage.find_objects(grp)
    keep = sorted(keep, key=lambda k: objs[k - 1][1].start)
    arr = np.array(im)
    for i, k in enumerate(keep):
        a = np.where((grp == k) & b, m, 0).astype(np.uint8)
        sl = objs[k - 1]
        out = np.dstack([arr, a])[sl[0].start:sl[0].stop, sl[1].start:sl[1].stop]
        Image.fromarray(out, 'RGBA').save(f'cut/{name}_{i}.png')
        print(name, i, int(sz[k - 1]), sl[1].start, sl[0].start, out.shape[1], out.shape[0])
