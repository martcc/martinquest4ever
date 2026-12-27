"""Robo Kirti (floor 3 boss): Kirti in a teal North Face hoodie, a white mask printed with a jagged grin, round
wire glasses, robot arms and six black scythe spider legs fanning out of his back (from Martin's token). Battle
strips from the Diffus sheets in assets/enemies/source/robo_kirti/ (Nano Banana Pro, Edit Image, the token as
the reference).

  assets/enemies/robo_kirti_<anim>.png   160 x 120 frames, feet on row 117, facing right (battle.gd mirrors)
    idle    standing, scythe legs fanned out behind him, breathing (0,1,2,1)
    walk    carried along on the spider legs (move sheet poses 1-2; the first is in the air)
    slash   stand, legs reared back, the scythes whip forward, follow-through (slash_take1.png)
    hurt    sparks off his mech arms (move_hurt_take1.png pose 3)
    down    sat on the floor, the legs broken and drooping, sparking, breathing

    python3 tools/build_robo_kirti.py      (from game4/)
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import json

import numpy as np
from PIL import Image, ImageEnhance

import build_dera as bd   # shrink / defringe / figures / breathe / frame

ROOT = Path(__file__).resolve().parent.parent
bd.SRC = ROOT / "assets" / "enemies" / "source" / "robo_kirti" / "cut"
OUT = ROOT / "assets" / "enemies"
bd.FW, bd.FH, bd.FOOT = 160, 120, 117
BODY = 76.0   # head to shoes (the scythe legs reach higher): a boss, bigger than the cast

sl, sb = bd.figures("slash")
k_s = BODY / (724 - 170)          # slash pose 1: hair top ~170, soles 724 in the sheet
mv, mb = bd.figures("move")
k_m = BODY / (654 - 155)          # move pose 2: hair top ~155, soles 654
ground = 656
anims = {
    "idle": bd.breathe(bd.frame(sl[0], k_s), 0.6, 0.35),
    "walk": [bd.frame(mv[0], k_m, lift=round((ground - mb[0][3]) * k_m * 0.5)), bd.frame(mv[1], k_m)],
    "slash": [bd.frame(f, k_s) for f in sl],
    "hurt": [bd.frame(mv[2], k_m)],
    "down": bd.breathe(bd.frame(mv[3], k_m), 0.5, 0.3),
}


def ink_edges(f):
    """The thin black scythe legs pick up the white studio light at their edges (grey halos at this size):
    greys on the outline are pushed back to near-black."""
    a = f[..., 3] > 0
    pad = np.pad(a, 1)
    edge = a & ~(pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:])
    rgb = f[..., :3].astype(int)
    grey = (rgb.max(-1) - rgb.min(-1) < 30) & (rgb.max(-1) > 60)
    m = edge & grey
    f[m, :3] = (f[m, :3] * 0.45).astype(np.uint8)
    return f


for n in anims:
    anims[n] = [ink_edges(f) for f in anims[n]]
names = list(anims)
allf = np.concatenate([f for n in names for f in anims[n]], 1)
rgb = ImageEnhance.Color(Image.fromarray(np.ascontiguousarray(allf[..., :3]))).enhance(1.0)
q = rgb.quantize(colors=64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
allf[..., :3] = np.asarray(q)
allf[allf[..., 3] == 0, :3] = 0
i = 0
for n in names:
    c = len(anims[n])
    Image.fromarray(allf[:, i * bd.FW:(i + c) * bd.FW], "RGBA").save(OUT / f"robo_kirti_{n}.png")
    i += c
    print(n, c, "frames")
