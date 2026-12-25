"""The floor 3 robot people (regular enemies, from Martin's tokens): Firbot, Irtijbot, Jakebot, Jamesbot,
Kimreybot. One Diffus sheet each (Nano Banana Pro, Edit Image, the token as the reference) in
assets/enemies/source/<bot>/: idle, wind-up, attack, knocked down; cut.py cuts them into cut/.

  assets/enemies/<bot>_<anim>.png   128 x 100 frames, feet on row 97, facing right (battle.gd mirrors)
    idle    pose 1, breathing (0,1,2,1); also its walk (they stomp up in their stance)
    attack  idle, wind-up, hit (Kimreybot: his eye laser, drawn here; rembg drops it)
    hurt    the idle pose knocked back a step
    down    pose 4, breathing

    python3 tools/build_floor3_bots.py      (from game4/)
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import numpy as np
from PIL import Image

import build_dera as bd

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "enemies"
bd.FW, bd.FH, bd.FOOT = 128, 100, 97
STAND = 68.0
BOTS = ["firbot", "irtijbot", "jakebot", "jamesbot", "kimreybot"]


def laser(fr):
    """A pixel eye beam from the face out to the frame edge (Kimreybot's attack)."""
    a = fr[..., 3] > 0
    ys = np.nonzero(a.any(1))[0]
    y = int(ys.min() + (ys.max() - ys.min()) * 0.085)
    x0 = int(np.nonzero(a[y - 1:y + 2].any(0))[0].max()) - 1
    fr[y - 1:y + 2, x0:] = (255, 60, 60, 255)
    fr[y, x0:] = (255, 210, 200, 255)
    fr[y - 2:y + 3, x0 - 1:x0 + 2] = (255, 90, 80, 255)


def hurt(f):
    h = np.zeros_like(f)
    h[:, :-3] = f[:, 3:]            # knocked back toward the left (he faces right)
    m = h[..., 3] > 0
    h[m, :3] = np.minimum(255, h[m, :3].astype(int) * [1.0, 0.92, 0.92] + [18, 0, 0]).astype(np.uint8)
    return h


for b in BOTS:
    bd.SRC = ROOT / "assets" / "enemies" / "source" / b / "cut"
    figs, boxes = bd.figures("sheet")
    k = STAND / (boxes[0][3] - boxes[0][1])
    attack = [bd.frame(f, k) for f in figs[:3]]
    if b == "kimreybot":
        laser(attack[2])
        dfig, dbox = bd.figures("sheetb")   # take 1's down pose (take 2's leans on a wall)
        kd = STAND / (dbox[0][3] - dbox[0][1])
        down = bd.frame(dfig[3], kd)
    else:
        down = bd.frame(figs[3], k)
    idle = bd.breathe(attack[0], 0.55, 0.3)
    anims = {"idle": idle, "attack": attack, "hurt": [hurt(attack[0])], "down": bd.breathe(down, 0.5, 0.3)}
    names = list(anims)
    allf = np.concatenate([f for n in names for f in anims[n]], 1)
    if b == "kimreybot":
        pass
    q = Image.fromarray(np.ascontiguousarray(allf[..., :3])).quantize(
        colors=40, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    allf[..., :3] = np.asarray(q)
    allf[allf[..., 3] == 0, :3] = 0
    i = 0
    for n in names:
        c = len(anims[n])
        Image.fromarray(allf[:, i * bd.FW:(i + c) * bd.FW], "RGBA").save(OUT / f"{b}_{n}.png")
        i += c
    print(b, {n: len(anims[n]) for n in names})
