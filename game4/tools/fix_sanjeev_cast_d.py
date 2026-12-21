"""Sanjeev's cast strip (frames 0-1) came from the rejected redraw with a drawn D on his chest.
In these side-on frames no D should show (it's on his back), so the chest patch is rebuilt from
the robe folds just below it. Run on the original strip (commit 84e5219); same result as the PC's
tools/clean_sanjeev_cast_chest.ps1.

    python3 tools/fix_sanjeev_cast_d.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

PARTY = Path(__file__).resolve().parent.parent / "assets/party"
PP = [0, 1, 2, 3, 4, 3, 2, 1, 0, 1, 2, 3, 4, 3]


def main() -> None:
    s = np.array(Image.open(PARTY / "sanjeev_cast.png").convert("RGBA"))
    out = s.copy()
    for f in (0, 1):
        ox, oy = 96 * f + 30, 24
        for r in range(14, 28):
            for c in range(13, 27):
                p = s[oy + r, ox + c]
                if p[3] == 0:
                    continue
                if not ((16 <= r <= 25 and 14 <= c <= 24) or (p[0] > 28 and r >= 15)):
                    continue
                sr = 28 + PP[27 - r]
                sc = min(c + 1 if r <= 21 else c, 24)
                while (s[oy + sr, ox + sc, 3] == 0 or s[oy + sr, ox + sc, 0] > 28) and sc > 14:
                    sc -= 1
                out[oy + r, ox + c, :3] = s[oy + sr, ox + sc, :3]
    Image.fromarray(out, "RGBA").save(PARTY / "sanjeev_cast.png")
    print("cast frames 0-1: chest rebuilt from the robe below")


if __name__ == "__main__":
    main()
