"""The cut frame (slash 3.5 s) has a motion-blurred blade that the cutout drops. Lend it the sharp blade
from the held-out frame (3.875 s): the gold guards line up (x 368-387), the blade is everything right of x 388.
    python3 blade_fix.py  -> slash_video/cut/s3500b.png"""
import numpy as np
from PIL import Image

cut = "slash_video/cut/"
a = np.array(Image.open(cut + "s3500.png").convert("RGBA"))
b = np.array(Image.open(cut + "s3875.png").convert("RGBA"))
dy = -2                      # s3500's guard sits 2 px higher
blade = b[:, 388:]
m = blade[..., 3] > 0
ys, xs = np.nonzero(m)
a[ys + dy, xs + 388] = blade[ys, xs]
Image.fromarray(a).save(cut + "s3500b.png")
