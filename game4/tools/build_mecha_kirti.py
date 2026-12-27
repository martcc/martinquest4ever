"""Mecha Kirti (floor 3 boss): Kirti in his suit, blue shirt and tie, gunmetal mech arms and pauldrons, an arm
cannon on his right forearm, tank treads for legs (from Martin's token). Battle strips from the Diffus sheets in
assets/enemies/source/mecha_kirti/ (Nano Banana Pro, Edit Image, his token as the reference).

  assets/enemies/mecha_kirti_<anim>.png   160 x 120 frames, treads on row 117, facing right (battle.gd mirrors)
    idle    upright on his treads, breathing (0,1,2,1)
    walk    rolling (move sheet poses 1-2)
    cannon  idle, aim (barrel glowing), FIRE (muzzle blast), smoke (cannon_take1.png)
    hurt    sparks off his chest (move_hurt_take2.png pose 3)
    down    slumped over his treads, smoking (pose 4), breathing

    python3 tools/build_mecha_kirti.py      (from game4/)
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import numpy as np
from PIL import Image, ImageEnhance

import build_dera as bd   # shrink / defringe / figures / breathe

ROOT = Path(__file__).resolve().parent.parent
bd.SRC = ROOT / "assets" / "enemies" / "source" / "mecha_kirti" / "cut"
OUT = ROOT / "assets" / "enemies"
bd.FW, bd.FH, bd.FOOT = 160, 120, 117
H = 84.0   # head to treads: a boss, bigger than the cast

can, cb = bd.figures("cannon")
k_c = H / (cb[0][3] - cb[0][1])
mv, mb = bd.figures("move")
k_m = H / (mb[0][3] - mb[0][1])
anims = {
    "idle": bd.breathe(bd.frame(can[0], k_c), 0.5, 0.25),
    "walk": [bd.frame(mv[0], k_m), bd.frame(mv[1], k_m)],
    "cannon": [bd.frame(f, k_c) for f in can],
    "hurt": [bd.frame(mv[2], k_m)],
    "down": bd.breathe(bd.frame(mv[3], k_m), 0.5, 0.3),
}
def blast(fr, size, glow_only=False):
    """The muzzle flash rembg drops (it reads it as background): a pixel fireball off the barrel tip."""
    a = fr[..., 3] > 0
    rows = np.nonzero(a[30:70].any(1))[0] + 30
    best = max(rows, key=lambda y: np.nonzero(a[y])[0].max())
    tx, ty = int(np.nonzero(a[best])[0].max()), int(best)
    yy, xx = np.mgrid[0:bd.FH, 0:bd.FW]
    if glow_only:
        d = np.hypot((xx - tx) / 1.0, (yy - ty) / 1.0)
        m = (d <= 2.5) & ~a
        fr[m] = (255, 170, 60, 255)
        return
    dx, dy = xx - tx, yy - ty
    d = np.hypot(dx / 1.6, dy)
    rng = np.random.default_rng(3)
    jag = rng.integers(0, 2, d.shape)
    for r, col in ((size, (230, 90, 30)), (size * 0.72, (255, 160, 40)), (size * 0.42, (255, 235, 140))):
        m = (d + jag * 0.8 <= r) & (dx >= -1)
        fr[m] = (*col, 255)




names = list(anims)
allf = np.concatenate([f for n in names for f in anims[n]], 1)
rgb = ImageEnhance.Color(Image.fromarray(np.ascontiguousarray(allf[..., :3]))).enhance(1.05)
q = rgb.quantize(colors=48, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
allf[..., :3] = np.asarray(q)
allf[allf[..., 3] == 0, :3] = 0
c0 = sum(len(anims[n]) for n in names[:names.index("cannon")])   # fire drawn after the palette, full colour
blast(allf[:, (c0 + 1) * bd.FW:(c0 + 2) * bd.FW], 0, glow_only=True)
blast(allf[:, (c0 + 2) * bd.FW:(c0 + 3) * bd.FW], 10)

i = 0
for n in names:
    c = len(anims[n])
    Image.fromarray(allf[:, i * bd.FW:(i + c) * bd.FW], "RGBA").save(OUT / f"mecha_kirti_{n}.png")
    i += c
    print(n, c, "frames")
