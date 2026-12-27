"""Martín comes to in the crater (the end of Chapter 1): standing, dazed, a hand pressed to his head,
looking round, then turning to face the party. From the Diffus sheet
assets/party/source/martin/dazed_take1.png (Nano Banana Pro, Edit Image, 16:9, 1K; martin_ref.png and
martin_ref_face.png as the references; the birefnet cut-outs in cut/dazed_*.png).

  assets/party/martin_dazed.png   96 x 100 frames, feet on row 98 (like his idle), facing right:
      0 facing us, hand on his head, wincing
      1 hand on his head, looking off to the right
      2 hand on his head, looking off to the left (pose 3 mirrored)
      3 side on, hand down, staring (the scene flips it to face the party)
    python3 tools/build_martin_dazed.py      (from game4/)
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from build_dera import shrink  # noqa: E402

SRC = ROOT / "assets" / "party" / "source" / "martin" / "cut"
FW, FH = 96, 100


def main():
    idle = Image.open(ROOT / "assets/party/martin_anims.png").convert("RGBA").crop((8 * 96, 0, 9 * 96, 100))
    ib = idle.getbbox()
    height, foot = ib[3] - ib[1], ib[3]
    figs = [Image.open(SRC / f"dazed_{i}.png").convert("RGBA") for i in range(4)]
    # one scale for the sheet, from the straight standing pose (4): his height as in his idle
    b = figs[3].getbbox()
    k = height / (b[3] - b[1])
    frames = []
    for i, f in enumerate(figs):
        s = shrink(f, k)  # no defringe: it deleted his white shirt and arms along the outline
        if i == 2:
            s = s[:, ::-1].copy()
        ys, xs = np.nonzero(s[..., 3] > 0)
        s = s[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        h, w = s.shape[:2]
        # centred on the feet (the bottom rows)
        a = s[..., 3] > 0
        fx = np.nonzero(a[-max(2, h // 12):].any(0))[0]
        cx = (fx.min() + fx.max()) // 2
        fr = np.zeros((FH, FW, 4), np.uint8)
        x0, y0 = FW // 2 - cx, foot - h
        m = a
        fr[y0:y0 + h, x0:x0 + w][m] = s[m]
        frames.append(fr)
    Image.fromarray(np.concatenate(frames, 1), "RGBA").save(ROOT / "assets/party/martin_dazed.png")
    print("scale", round(k, 4), "height", height)


if __name__ == "__main__":
    main()
