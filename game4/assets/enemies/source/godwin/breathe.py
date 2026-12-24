"""Godwin's breathing idle from Diffus frame 0 (pix.py output godwin_stand.png, first frame):
chest up 1 px, then shoulders and head up 1 px more. Writes godwin_stand_breath.png (4 frames: 0, 1, 2, 1)."""
import numpy as np
from PIL import Image
im = np.asarray(Image.open('godwin_stand.png'))
f0 = im[:, 0:96].copy()
ys = np.where(f0[..., 3].any(1))[0]
top, bot = ys.min(), ys.max()
h = bot - top
arm, waist = top + int(h * 0.27), top + int(h * 0.46)


def lift(src, b, k):
    out = src.copy()
    out[:b - k] = src[k:b]
    return out


f1 = lift(f0, waist, 1)
f2 = lift(f1, arm, 1)
Image.fromarray(np.concatenate([f0, f1, f2, f1], 1), 'RGBA').save('godwin_stand_breath.png')
