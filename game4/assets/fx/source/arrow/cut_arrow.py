# cut_arrow.py in.jpg out.png : cut-out of the arrow from the flat grey Diffus background.
# Background = smooth quadratic surface fitted to clear-bg pixels; foreground = colour/brightness
# difference from it, then holes filled and only the biggest piece kept. Alpha is 0/255.
import sys, numpy as np
from PIL import Image
from scipy import ndimage
im = np.array(Image.open(sys.argv[1]).convert('RGB')).astype(float)
H, W, _ = im.shape
yy, xx = np.mgrid[0:H, 0:W] / np.array([H, W])[:, None, None]
lum = im.mean(2); sat = im.max(2) - im.min(2)
bgmask = (sat < 12) & (np.abs(lum - np.median(lum)) < 25)
A = np.stack([np.ones_like(xx), xx, yy, xx*xx, yy*yy, xx*yy], -1)
fit = np.zeros_like(im)
for c in range(3):
    co, *_ = np.linalg.lstsq(A[bgmask], im[..., c][bgmask], rcond=None)
    fit[..., c] = A @ co
d = np.sqrt(((im - fit) ** 2).sum(2))
fg = d > float(sys.argv[3]) if len(sys.argv) > 3 else d > 22
fg = ndimage.binary_opening(fg, np.ones((2, 2)))
fg = ndimage.binary_closing(fg, np.ones((5, 5)))
fg = ndimage.binary_fill_holes(fg)
lab, n = ndimage.label(fg)
sz = ndimage.sum(fg, lab, range(1, n + 1))
fg = lab == (np.argmax(sz) + 1)
out = np.dstack([im.astype(np.uint8), np.where(fg, 255, 0).astype(np.uint8)])
Image.fromarray(out).save(sys.argv[2])
print('pieces', n, 'kept px', int(fg.sum()))
