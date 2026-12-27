"""Memory Unlock (the gym, Martin 2026-12-26): Mabel and Kevius drop to their knees and convulse while
the spell flows through them, collapse, and get back up. From the Diffus sheets in
assets/enemies/source/memory_unlock/ (Nano Banana Pro, Edit Image, 16:9, 1K; each one's portrait and
stand sprite as the reference; cut.py made the full-res transparent figures in cut/).

  assets/enemies/<who>_kneel.png     96 x 100 frames, feet on row 97: 0 arched back, head thrown back,
                                     1 hunched, hands clutching the head (the convulse alternates them)
  assets/enemies/<who>_collapse.png  one frame, lying on the floor, head to the right
  assets/enemies/<who>_getup.png     one frame, on one knee, a hand on the floor, looking up

The sheets have no standing pose, so the scale comes from the kneeling one: kneeling (pose 1) is
KNEEL x their standing height.
    python3 tools/build_memory_unlock.py      (from game4/)
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from build_dera import shrink, defringe  # noqa: E402

SRC = ROOT / "assets" / "enemies" / "source" / "memory_unlock" / "cut"
OUT = ROOT / "assets" / "enemies"
FW, FH, FOOT = 96, 100, 97
KNEEL = 0.74


def stand_height(who):
    st = Image.open(OUT / f"{who}_stand.png").convert("RGBA").crop((0, 0, 96, 100))
    bb = st.getbbox()
    return bb[3] - bb[1]


def place(s):
    """A shrunk figure into a frame: centred on its bbox, its lowest pixel on the foot row."""
    fr = np.zeros((FH, FW, 4), np.uint8)
    ys, xs = np.nonzero(s[..., 3] > 0)
    s = s[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    h, w = s.shape[:2]
    x0, y0 = (FW - w) // 2, FOOT + 1 - h
    sub = fr[max(0, y0):y0 + h, max(0, x0):x0 + w]
    src = s[max(0, -y0):max(0, -y0) + sub.shape[0], max(0, -x0):max(0, -x0) + sub.shape[1]]
    m = src[..., 3] > 0
    sub[m] = src[m]
    return fr


def main():
    for who in ("mabel", "kevius"):
        boxes = json.load(open(SRC / f"{who}_boxes.json"))
        figs = [Image.open(SRC / f"{who}_{i}.png").convert("RGBA") for i in range(len(boxes))]
        kh = figs[0].getbbox()
        k = KNEEL * stand_height(who) / (kh[3] - kh[1])
        frames = [place(defringe(shrink(f, k))) for f in figs]
        def strip(idx):
            return Image.fromarray(np.concatenate([frames[i] for i in idx], 1), "RGBA")
        strip([0, 1]).save(OUT / f"{who}_kneel.png")
        strip([2]).save(OUT / f"{who}_collapse.png")
        strip([3]).save(OUT / f"{who}_getup.png")
        print(who, "scale", round(k, 4), [f.shape for f in frames[:1]])


if __name__ == "__main__":
    main()
