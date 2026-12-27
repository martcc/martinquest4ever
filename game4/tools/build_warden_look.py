"""The Warden looking round over the bodies (Chapter 1, after the cuts; Martin: a real look-around,
not a flip of the idle). One Diffus still sheet (Nano Banana Pro, edit from the v2 reference), four poses,
cut with rembg birefnet-general:
  assets/enemies/source/warden_look/look_take1.png        the original render
  assets/enemies/source/warden_look/cut/look_full.png     background removed

  assets/enemies/warden_look.png   176 x 130 frames, same scale, feet row and palette as warden_idle.png,
                                   facing right like the rest of his strips
    0  head bowed, looking down at the floor in front of him
    1  turned three-quarters to us, head down (on the way round)
    2  turned right round, looking down behind him
    3  standing straight again, head level

    python3 tools/build_warden_look.py      (from game4/)
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_warden import FH, FW, FOOT, STAND, defringe, dropspecks, height, shrink  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets/enemies/source/warden_look/cut/look_full.png"
OUT = ROOT / "assets/enemies/warden_look.png"
ORDER = [2, 0, 1, 3]   # sheet figures (left to right) -> frames


def figures(im):
    """The four figures. They touch on the sheet: the second one's blade crosses the first one's cape,
    and the third one's blade tip runs over towards the fourth, so they are split along the blades."""
    a = np.asarray(im)
    h, w = a.shape[:2]
    yy, xx = np.mgrid[:h, :w]
    rgb = a[..., :3].astype(int)
    grey = (rgb.max(-1) > 70) & (rgb.max(-1) - rgb.min(-1) < 34)
    on = a[..., 3] > 0
    # figure 2's blade, from the hilt (469, 446) down to the tip (323, 645): x = -0.772 y + 819
    near = (np.abs(xx - (-0.772 * yy + 819)) < 9) & (yy > 440) & (yy < 652)
    red = (rgb[..., 0] > rgb[..., 2] + 25) & (rgb[..., 0] > 60)
    b2 = near & (grey | (xx > 400) | (rgb.max(-1) > 45)) & ~red
    # above the first one's cape the blade and the gold hilt are all figure 2's
    b2 |= (np.abs(xx - (-0.772 * yy + 819)) < 16) & (yy > 380) & (yy < 560) & (xx > 395)
    b2 |= (xx > 430) & (xx < 520) & (yy > 380) & (yy < 470)
    f2 = (xx > 455) & (xx < 700) | b2
    f1 = (xx <= 455) & ~b2
    # figure 3's blade tip: x = 0.646 y + 570
    edge = np.where(yy >= 560, 0.646 * yy + 584, 1010)
    f3 = (xx >= 700) & (xx < edge)
    f4 = (xx >= edge)
    # where that blade lay over the first one's cape, the cape is filled in from just left of it
    a = a.copy()
    hole = b2 & (xx <= 455) & (yy >= 540) & on
    for y, x in zip(*np.nonzero(hole)):
        a[y, x] = a[y, max(0, x - 12)]
    f1 = f1 | hole
    out = []
    for m in (f1, f2, f3, f4):
        m = m & on
        lab, n = ndimage.label(m)          # drop crumbs of the neighbour left behind by the split
        if n > 1:
            sz = ndimage.sum(m, lab, range(1, n + 1))
            m = np.isin(lab, np.nonzero(sz >= 40)[0] + 1)
        ys, xs = np.nonzero(m)
        f = a.copy()
        f[~m] = 0
        out.append(Image.fromarray(f[ys.min():ys.max() + 1, xs.min():xs.max() + 1], "RGBA"))
    return out


def feet_mid(s, rows=5):
    m = s[..., 3] > 0
    ys = np.nonzero(m.any(1))[0]
    xs = np.nonzero(m[ys.max() - rows:ys.max() + 1].any(0))[0]
    return (xs.min() + xs.max()) / 2


def place(s, at_x):
    h, w = s.shape[:2]
    ys = np.nonzero(s[..., 3].any(1))[0]
    fr = np.zeros((FH, FW, 4), np.uint8)
    y, x = FOOT - ys.max(), int(round(at_x - feet_mid(s)))
    x0, x1, y0, y1 = max(0, x), min(FW, x + w), max(0, y), min(FH, y + h)
    fr[y0:y1, x0:x1] = s[y0 - y:y1 - y, x0 - x:x1 - x]
    lost = (s[..., 3] > 0).sum() - (fr[..., 3] > 0).sum()
    if lost:
        print("  warning: clipped", lost, "px")
    return fr


def main():
    figs = figures(Image.open(SRC).convert("RGBA"))
    k = STAND / height(figs[3])            # the one standing straight sets the scale for all four
    idle = np.asarray(Image.open(ROOT / "assets/enemies/warden_idle.png").convert("RGBA"))[:, :FW]
    at = feet_mid(idle)
    # a lower cover threshold than build_warden's 0.35, or the thin blades turn to dots
    frames = [place(dropspecks(defringe(shrink(figs[i], k, ath=0.22)), 6), at) for i in ORDER]
    allf = np.concatenate(frames, 1)
    rgb = Image.fromarray(np.ascontiguousarray(allf[..., :3]))
    rgb = ImageEnhance.Contrast(ImageEnhance.Color(rgb).enhance(1.1)).enhance(1.05)
    # his idle's own colours, so the look frames don't shift palette against the idle
    pal = Image.fromarray(np.ascontiguousarray(idle[..., :3])).quantize(colors=40, method=Image.Quantize.MEDIANCUT,
                                                                        dither=Image.Dither.NONE)
    allf[..., :3] = np.asarray(rgb.quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB"))
    allf[allf[..., 3] == 0, :3] = 0
    Image.fromarray(allf, "RGBA").save(OUT)
    print("look", len(frames), "frames")


if __name__ == "__main__":
    main()
