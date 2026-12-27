# nock_ben.py ben_bow_in.png nocked.png out.png : put the pixelated realistic arrow on Ben's bow at
# full draw (frame 4 of ben_bow.png) in place of the old hand-drawn 1 px line.
import sys, numpy as np
from PIL import Image
b = Image.open(sys.argv[1]).convert('RGBA'); A = np.array(b)
FX = 4 * 96
orig = A.copy()
# old line: the light shaft colour and the white tip, rows 44-45, x 49-78 of the frame (bow at 65-69 kept)
for y in (44, 45):
    for x in range(49, 79):
        if 65 <= x <= 69:
            continue
        p = A[y, FX + x]
        if p[3] and min(p[:3]) > 165 and p[0] - p[2] < 70:
            A[y, FX + x] = 0
a = Image.open(sys.argv[2]).convert('RGBA')
arr = np.array(a); al = arr[..., 3] > 0
rows = np.where(al.any(1))[0]
# the shaft row = the row with the most pixels; put it on row 44, tip on x 77
shaft = int(np.argmax(al.sum(1)))
x0 = 77 - (a.width - 1); y0 = 44 - shaft
out = Image.fromarray(A); out.alpha_composite(a, (FX + x0, y0))
O = np.array(out)
# bow grip back in front of the arrow
for y in range(42, 48):
    for x in range(65, 70):
        if orig[y, FX + x, 3]:
            O[y, FX + x] = orig[y, FX + x]
Image.fromarray(O).save(sys.argv[3]); print('arrow at', x0, y0, a.size)
