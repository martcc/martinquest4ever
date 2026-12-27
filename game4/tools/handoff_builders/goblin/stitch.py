"""Stitch 1:1 screenshot tiles (1568x726, 1 image px = 1 screenshot px) of each Diffus render back together.
Renders are 2816x1584. Overlaps are checked (mean abs diff) so a misplaced tile shows up."""
import numpy as np, glob
from PIL import Image
T = r'C:/Users/marti/.claude/projects/C--Users-marti-Documents-MartinQuest4Ever/87840dba-10b1-493c-9ec2-f8ee14f4fee4/tool-results/'
SETS = {
 'sheet1_rummage_startled': ((0, 0, 2816, 1584), [('gw3wyz',0,0),('hcsax8',1248,0),('yyfx2r',0,726),('4vliim',1248,726),('1wo8dk',0,858),('te7cfn',1248,858)]),
 'sheet2_run':              ((0, 0, 2816, 1452), [('bd8b9k',0,0),('p3xdpm',1248,0),('umt813',0,726),('9i2cqf',1248,726)]),
 'sheet3_startled_crop':    ((400, 80, 1968, 1584), [('33digw',400,80),('cldb42',400,580),('hh60q4',400,858)]),
}
for name, ((X0,Y0,X1,Y1), tiles) in SETS.items():
    im = np.zeros((Y1-Y0, X1-X0, 3), np.float32); cnt = np.zeros((Y1-Y0, X1-X0, 1), np.float32)
    first = None
    for bid, x, y in tiles:
        f = glob.glob(T + f'mcp-claude-in-chrome-blob-*-{bid}.jpg')[0]
        Image.open(f).save(f'raw/tiles/{name}_{x}_{y}.jpg', quality=100)
        t = np.asarray(Image.open(f).convert('RGB')).astype(np.float32)
        h, w = min(726, Y1-y), min(1568, X1-x)
        t = t[:h, :w]
        sl = (slice(y-Y0, y-Y0+h), slice(x-X0, x-X0+w))
        ov = cnt[sl][..., 0] > 0
        if ov.any():
            print(name, bid, 'overlap diff', np.abs(im[sl][ov] / cnt[sl][ov] - t[ov]).mean().round(2))
        im[sl] += t; cnt[sl] += 1
    assert (cnt > 0).all(), name
    Image.fromarray((im / cnt).clip(0, 255).astype(np.uint8)).save(f'raw/{name}.png')
    print('wrote', name, im.shape)
