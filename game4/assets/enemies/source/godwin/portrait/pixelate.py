"""Run from this folder: python pixelate.py  (writes ../../../../gssm/godwin_portrait.png)"""
from PIL import Image, ImageFilter, ImageEnhance
import numpy as np
raw = Image.open("raw_crop.png").convert("RGB")
m = Image.open("mask_isnet.png").convert("L")
W, H = 180, 119
box = (92, 40, 92 + 786, 40 + 520)
small = raw.crop(box).resize((W, H), Image.LANCZOS).filter(ImageFilter.UnsharpMask(1.2, 90, 2))
small = ImageEnhance.Contrast(small).enhance(1.08)
a = np.array(small.quantize(colors=96, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB"))
ms = np.array(m.crop(box).resize((W, H), Image.BILINEAR)) > 128


def lift(src, mask, ymax):
    out, nm = src.copy(), mask.copy()
    for y in range(ymax):
        sel = mask[y + 1]
        out[y][sel] = src[y + 1][sel]
        nm[y] = mask[y] | mask[y + 1]
    return out, nm


f1, m1 = lift(a, ms, 100)
f2, _ = lift(f1, m1, 62)
Image.fromarray(np.concatenate([a, f1, f2, f1], 1)).save("../../../../gssm/godwin_portrait.png")
