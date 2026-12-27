"""Martín, 2026-12-25: the crown on the treasure pile was way too big; make it the size it was on her head.
On her idle sprite the crown is ~8 art px across (side view, head ~18 px). In the Diffus render it was ~37 art px
once pixelated. This takes it off the full-res cut (assets/items/source/treasure_pile/treasure_cut.png), fills where
it stood with coins from lower down the heap -> treasure_cut_small_crown.png,
treasure_cut_no_crown.png + treasure_crown_cut.png, which tools/build_treasure_pile.py pixelates.
    python3 tools/shrink_treasure_crown.py      (from game4/)"""
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "items" / "source" / "treasure_pile"
X0, X1 = 742, 1298      # the crown's columns in the render
PILE_TOP = 486          # the heap's top line behind the crown
DROP = 175              # where the coins that fill in come from (that many px further down)
a = np.array(Image.open(SRC / "treasure_cut.png").convert("RGBA"))
H, W = a.shape[:2]
# the crown's bottom edge, column by column (a little under it, so no iron is left behind)
bx = [742, 800, 1000, 1100, 1298]
by = [615, 622, 642, 630, 598]
yy, xx = np.mgrid[0:H, 0:W]
bottom = np.interp(xx, bx, by)
region = (xx >= X0) & (xx <= X1) & (yy <= bottom)
crown = np.where(region[..., None], a, 0).astype(np.uint8)
out = a.copy()
out[region] = 0
# fill: coins from further down the heap, only below the heap's top line (with a little unevenness)
rng = np.random.default_rng(3)
bump = np.interp(np.arange(W), np.arange(0, W, 24), rng.integers(-10, 8, len(range(0, W, 24))))
fill = region & (yy >= PILE_TOP + bump[xx])
src_y = np.clip(yy + DROP, 0, H - 1)
out[fill] = a[src_y[fill], xx[fill]]
# the heap without its crown, and the crown on its own (build_treasure_pile.py pixelates both and sets the
# crown back on top at CROWN_W art px, so it stays crisp)
Image.fromarray(out).save(SRC / "treasure_cut_no_crown.png")
ys, xs = np.nonzero(crown[..., 3] > 0)
Image.fromarray(crown[ys.min():ys.max() + 1, xs.min():xs.max() + 1]).save(SRC / "treasure_crown_cut.png")
print("crown off", xs.max() - xs.min() + 1, "px")
