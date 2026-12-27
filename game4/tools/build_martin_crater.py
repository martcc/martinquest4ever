"""Martín in the crater at the end of Chapter 1 (Martin's notes, 2026-12-27: not flat and side-on; on his
back with the crow on his stomach, getting up holding his head, ending turned towards the party). From
the Diffus sheet assets/party/source/martin/crater_take1.png (Nano Banana Pro, Edit Image, 16:9, 1K;
martin_ref.png and martin_ref_face.png as the references), cut with rembg birefnet-general into
cut/crater_full.png.

  assets/party/martin_crater.png   160 x 100 frames, feet (or back) on row 98 like his idle, same scale,
                                   mirrored to face right like all his strips (in the scene he faces
                                   left, towards the party, with face(-1)):
      0 flat on his back, out cold
      1 sitting up, legs out, a hand to his head
      2 up on one knee, hand on his head
      3 standing, turned three-quarters towards the party, hand still at his head
    python3 tools/build_martin_crater.py      (from game4/)
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from build_dera import shrink  # noqa: E402

SRC = ROOT / "assets/party/source/martin/cut/crater_full.png"
FW, FH = 160, 100


def figures(a):
    m = a[..., 3] > 30
    lab, n = ndimage.label(ndimage.binary_dilation(m, iterations=3))
    sz = ndimage.sum(m, lab, range(1, n + 1))
    keep = sorted(np.argsort(-sz)[:4] + 1, key=lambda i: np.nonzero(lab == i)[1].min())
    out = []
    for i in keep:
        mm = (lab == i) & m
        ys, xs = np.nonzero(mm)
        f = a.copy()
        f[~mm] = 0
        out.append(Image.fromarray(f[ys.min():ys.max() + 1, xs.min():xs.max() + 1], "RGBA"))
    return out


def main():
    idle = Image.open(ROOT / "assets/party/martin_anims.png").convert("RGBA").crop((8 * 96, 0, 9 * 96, 100))
    ib = idle.getbbox()
    height, foot = ib[3] - ib[1], ib[3]
    figs = figures(np.asarray(Image.open(SRC).convert("RGBA")))
    k = height / figs[3].height          # the standing pose sets the scale: his idle height
    frames = []
    for f in figs:
        s = shrink(f, k)[:, ::-1].copy()   # no defringe (it deleted his white shirt and arms); his strips face right, the scene turns him with face(-1)
        ys, xs = np.nonzero(s[..., 3] > 0)
        s = s[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        h, w = s.shape[:2]
        fr = np.zeros((FH, FW, 4), np.uint8)
        x0, y0 = (FW - w) // 2, foot - h   # centred in the frame, resting on his feet row
        a = s[..., 3] > 0
        fr[y0:y0 + h, x0:x0 + w][a] = s[a]
        frames.append(fr)
    Image.fromarray(np.concatenate(frames, 1), "RGBA").save(ROOT / "assets/party/martin_crater.png")
    print("scale", round(k, 4), "height", height, "widths", [f.width for f in figs])


if __name__ == "__main__":
    main()
