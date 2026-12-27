"""Kirtinator (Act I): Kirti rebuilt as a cyborg in Joseph's lab (Martin's token: the red visor, the black cyborg
suit, the blue THE NORTH FACE vest). Joseph's to command: he fights beside Joseph through the MAGIC menu, and on
the map he folds into a little RC car that follows Joseph. Strips from the Diffus sheets in
assets/enemies/source/kirtinator/ (Nano Banana Pro, Edit Image, 16:9, 1K, the token as image 1; cut.py cuts them
with rembg isnet-general-use into cut/; the jpgs are the untouched originals).

  assets/enemies/kirtinator_<anim>.png   128 x 100 frames, feet on row 97, facing right
    idle       fists up, breathing (0,1,2,1)                    battle_take2.png pose 1
    punch      guard, the rocket fist out (its booster lit), guard   pose 2
    laser      standing square, the visor lit (the beam is drawn in the game)   pose 3
    down       on one knee, sparking, breathing                 pose 4
    stand      at attention, smiling (the map, the vat)         transform_take2.png pose 1
    transform  stand, wheels out of his legs, curled up into a ball on wheels, the RC car   poses 1-4
    car        the RC car, idling (a one-pixel bounce)          pose 4

    python3 tools/build_kirtinator.py      (from game4/)
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import numpy as np
from PIL import Image, ImageEnhance

import build_dera as bd   # shrink / defringe / figures / frame / breathe

ROOT = Path(__file__).resolve().parent.parent
bd.SRC = ROOT / "assets" / "enemies" / "source" / "kirtinator" / "cut"
OUT = ROOT / "assets" / "enemies"
H = 78.0   # head to boots: a little taller than the cast

def glow(figs):
    """The visor and the rocket fist are a thin red line at full size: averaged down they'd go dull brown, so
    thicken and saturate them first (the lit reds only)."""
    out = []
    for f in figs:
        a = np.array(f).copy()
        r, g, b = (a[..., i].astype(int) for i in range(3))
        red = (r > 170) & (r - g > 80) & (r - b > 70) & (a[..., 3] > 0)
        big = red.copy()
        for _ in range(4):
            big[1:] |= big[:-1].copy()
            big[:-1] |= big[1:].copy()
        big &= a[..., 3] > 0
        a[big, :3] = (255, 40, 36)
        a[red & (r > 235) & (g > 150), :3] = (255, 200, 170)   # the hot centre of the fist
        out.append(Image.fromarray(a, "RGBA"))
    return out


bat, bb = bd.figures("battle")
bat = glow(bat)
k_b = H / (bb[0][3] - bb[0][1])
tr, tb = bd.figures("transform")
tr = glow(tr)
k_t = H / (tb[0][3] - tb[0][1])
stance = bd.frame(bat[0], k_b)
anims = {
    "idle": [stance, *bd.breathe(stance, 0.5, 0.25)[1:]],
    "punch": [stance, bd.frame(bat[1], k_b, cx=(bb[1][2] - bb[1][0]) * 0.33), stance],
    "laser": [bd.frame(bat[2], k_b)],
    "down": bd.breathe(bd.frame(bat[3], k_b), 0.5, 0.3),
    "stand": [bd.frame(tr[0], k_t)],
    "transform": [bd.frame(t, k_t) for t in tr],
    "car": [bd.frame(tr[3], k_t), bd.frame(tr[3], k_t, lift=1)],
}

names = list(anims)
allf = np.concatenate([f for n in names for f in anims[n]], 1)
rgb = ImageEnhance.Color(Image.fromarray(np.ascontiguousarray(allf[..., :3]))).enhance(1.25)
q = rgb.quantize(colors=96, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
allf[..., :3] = np.asarray(q)
allf[allf[..., 3] == 0, :3] = 0
i = 0
for n in names:
    c = len(anims[n])
    Image.fromarray(allf[:, i * bd.FW:(i + c) * bd.FW], "RGBA").save(OUT / f"kirtinator_{n}.png")
    i += c
    print(n, c, "frames")
