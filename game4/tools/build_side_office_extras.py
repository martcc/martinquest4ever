"""Side office extras (Greyson's office):
  assets/gssm/side_office_fallen_door.png   the office door, bashed in, lying flat on the floor by the way out
                                            (a decal on bg_side_office, at bg x 146, y 126)
  assets/ui/note_page_clean.png             Greyson's note: a clean white sheet, folded in three, creased (300 x 260, shown 2x)
Run from game4/:  python3 tools/build_side_office_extras.py
"""
from pathlib import Path
import random
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
rnd = random.Random(31)
rng = np.random.default_rng(31)

# ------------------------------------------------------------------ the fallen door
# Lying flat, seen from the low camera: a long thin slab. Steel frame (the lobby's blue-grey), the
# glass panel smashed out (dark, a few shards left in the frame), a big dent where it was hit.
W, H = 64, 20
d = np.zeros((H, W, 4), np.uint8)
FRAME, FRAME_LT, FRAME_DK = (112, 122, 134), (150, 160, 172), (70, 76, 86)
EDGE = (52, 56, 64)
SHADOW = (34, 32, 28)
top, bot = 5, 15          # slab's far and near edges
def skew(y):              # the far edge sits a little to the right (perspective)
    return round((bot - y) * 0.6)
for y in range(top, bot + 1):
    x0, x1 = 3 + skew(y), 58 + skew(y)
    for x in range(x0, x1):
        c = FRAME
        if y == top:
            c = FRAME_LT
        elif y == bot:
            c = EDGE
        elif x in (x0, x1 - 1):
            c = FRAME_DK
        d[y, x] = (*c, 255)
    # the near face (thickness of the door), one pixel
for x in range(3, 58):
    d[bot + 1, x] = (*EDGE, 255)
for x in range(1, 60):     # shadow on the floor under it
    d[bot + 2, x] = (*SHADOW, 150)
# the window: an empty dark hole with jagged shards left in the frame
for y in range(top + 2, bot - 1):
    for x in range(18 + skew(y), 44 + skew(y)):
        d[y, x] = (40, 46, 54, 255)
for _ in range(14):
    y = rnd.randint(top + 2, bot - 2)
    side = rnd.choice((0, 1))
    x = (18 if side == 0 else 43) + skew(y) + (rnd.randint(0, 2) if side == 0 else -rnd.randint(0, 2))
    d[y, x] = (196, 208, 214, 255)
# the dent where it was broken in: a darker crumple near the lock end, a lit crease beside it
for y in range(top + 1, bot):
    x = 50 + skew(y) + (1 if y % 3 == 0 else 0)
    d[y, x] = (*FRAME_DK, 255)
    d[y, x + 1] = (*FRAME_LT, 255)
d[top + 4, 52 + skew(top + 4)] = (*EDGE, 255)
# hinges on the near edge, and the handle sticking up
for hx in (8, 30):
    d[bot, hx:hx + 3] = (168, 160, 120, 255)
d[top + 3, 54 + skew(top + 3)] = (180, 176, 150, 255)
d[top + 2, 54 + skew(top + 2)] = (120, 116, 100, 255)
# grime
for _ in range(40):
    y, x = rnd.randint(top + 1, bot - 1), rnd.randint(4, 57)
    if d[y, x, 3] and tuple(d[y, x, :3]) == FRAME:
        d[y, x, :3] = (100, 108, 118)
Image.fromarray(d, "RGBA").save(ROOT / "assets" / "gssm" / "side_office_fallen_door.png")
print("wrote side_office_fallen_door.png")

# ------------------------------------------------------------------ the clean note
W, H = 300, 260
yy, xx = np.mgrid[0:H, 0:W]
base = np.array([236, 234, 226], float)
noise = rng.normal(0, 1, (H // 4 + 1, W // 4 + 1))
noise = np.kron(noise, np.ones((4, 4)))[:H, :W]
col = base[None, None, :] * (1 + 0.012 * noise[..., None])
# folded in three: each panel tilts a touch differently, so its light differs a little
p = np.where(yy < H // 3, 0.985, np.where(yy < 2 * H // 3, 1.0, 0.975))
col *= p[..., None]
for cy in (H // 3, 2 * H // 3):            # the creases: a dark line, a lit line under it, a soft falloff
    col[cy - 1] *= 0.93
    col[cy] *= 0.86
    col[cy + 1] *= 1.04
    for k in range(2, 6):
        col[cy - k] *= 1 - 0.012 * (6 - k)
# a faint half-fold down the middle, and a couple of small wrinkles
col[:, W // 2] *= 0.96
col[:, W // 2 + 1] *= 1.02
for _ in range(3):
    x0, y0 = rnd.randint(30, W - 60), rnd.randint(20, H - 20)
    for i in range(rnd.randint(14, 30)):
        x, y = x0 + i, y0 + int(i * rnd.uniform(-0.3, 0.3))
        if 0 < y < H - 1 and x < W:
            col[y, x] *= 0.95
            col[y + 1, x] *= 1.02
edge = np.minimum.reduce([xx, yy, W - 1 - xx, H - 1 - yy]).astype(float)
col *= (0.94 + 0.06 * np.clip(edge / 10, 0, 1))[..., None]   # a slight grey at the edges
alpha = np.full((H, W), 255, np.uint8)
for k in range(9):                          # the top-right corner bent over a little
    alpha[k, W - 9 + k:] = 0
    col[k, W - 10 + k] *= 0.8
rgba = np.dstack([np.clip(col, 0, 255).astype(np.uint8), alpha])
im = Image.fromarray(rgba, "RGBA")
rgb = im.convert("RGB").quantize(colors=20, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
out = Image.merge("RGBA", (*rgb.split(), im.split()[3]))
out.save(ROOT / "assets" / "ui" / "note_page_clean.png")
print("wrote note_page_clean.png")
