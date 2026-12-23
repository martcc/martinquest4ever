"""Swaps the volleyball drawn into the volleyball team's attack strips for the shaded, paneled
volleyball from build_volleyball.py (the one Mabel and Kevius pass in the gym).

Mabel's and Kevius's serves had a flat 9-px grey ball, STAR PLAYER's spike a 12-px blue/yellow
one. Each old ball is found by its colours inside its frame, cleared, and a new ball of the same
size is drawn on the same centre, spinning a little from frame to frame. Hard edges only.
Running it again finds the new balls by their position and just redraws them.
"""
import math
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage
import build_volleyball as vb

ENEMIES = Path(__file__).resolve().parent.parent / "assets" / "enemies"

# [frame, centre x, centre y, diameter] (frame px), from the old strips
BALLS = {
    "mabel_serve": (96, [(0, 32, 37, 10), (1, 30, 4, 10), (2, 44, 6, 10), (3, 39, 5, 10), (4, 8, 24, 10)]),
    "kevius_serve": (96, [(0, 32, 34, 10), (1, 37, 5, 10), (2, 58, 10, 10), (3, 30, 6, 10), (4, 8, 22, 10)]),
    "star_spike": (128, [(1, 81.5, 34, 13), (2, 80, 35.5, 13), (3, 102, 63, 13)]),
}


def clear_old(fr, cx, cy, d):
    """Clears what's left of the old ball: ball-coloured pixels within its circle (grey/white for
    the serves, blue/yellow for the spike), never skin, hair or clothes outside it."""
    h, w = fr.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    near = (xx - cx) ** 2 + (yy - cy) ** 2 <= (d / 2 + 0.8) ** 2
    r, g, b = (fr[..., i].astype(int) for i in range(3))
    mx = np.maximum(np.maximum(r, g), b); mn = np.minimum(np.minimum(r, g), b)
    grey = (mx - mn < 45) & (mn > 50)
    navy = (b > r + 15) & (b > g)
    gold = (r > 180) & (g > 120) & (b < 120)
    m = near & (fr[..., 3] > 0) & (grey | navy | gold)
    # keep only pieces of it that touch the circle's middle (so a hand passing by stays)
    lab, _ = ndimage.label(m)
    core = (xx - cx) ** 2 + (yy - cy) ** 2 <= (d / 2 - 1.5) ** 2
    keep = np.isin(lab, np.unique(lab[core & m]))
    fr[keep & m] = 0


def main():
    for name, (fw, balls) in BALLS.items():
        p = ENEMIES / f"{name}.png"
        a = np.array(Image.open(p).convert("RGBA"))
        for k, (i, cx, cy, d) in enumerate(balls):
            fr = a[:, i * fw:(i + 1) * fw]
            clear_old(fr, cx, cy, d)
            ball = vb.ball(d, spin=k * 1.1 + 0.3, tilt=0.5 + 0.2 * k)
            x0 = int(round(cx - d / 2)); y0 = int(round(cy - d / 2))
            sub = fr[max(y0, 0):y0 + d, x0:x0 + d]
            bb = ball[max(0, -y0):, :sub.shape[1]][:sub.shape[0]]
            m = bb[..., 3] > 0
            sub[m] = bb[m]
        Image.fromarray(a, "RGBA").save(p)
        print("redrew the ball in", p.name)


if __name__ == "__main__":
    main()
