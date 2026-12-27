"""Sanjeev's spirit following him around (scripts/actors/spirit_companion.gd): a longer floating idle and a
float_move glide for each of the three spirits. One Diffus sheet each (Nano Banana Pro, Edit Image, the spirit's
own fight sheet as the reference) in assets/enemies/source/spirit_<name>/float_take*.png: float, float up,
glide, glide more. cut.py cuts it (cut/float_full.png); the poses overlap (trails, spears), so they're split
here along slanted lines.

  assets/enemies/spirit_<name>_float_idle.png   4 frames 144 x 110: float, up a px, float up, up a px
  assets/enemies/spirit_<name>_float_move.png   4 frames: glide, glide more, each with a px of bob
  Same scale as spirit_<name>_idle.png (head to tail 76 px for pose 1), facing right, head kept in place.

    python3 tools/build_spirit_float.py      (from game4/)
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import numpy as np
from PIL import Image
from scipy import ndimage

import build_dera as bd

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "enemies"
FW, FH, FOOT = 144, 110, 107
HEAD_TO_TAIL = 76.0
# the three borders between the four poses: (x at the top, x at the bottom) of a straight line
SPLITS = {
    "imaan": [(350, 350), (668, 668), (985, 985)],
    "katherine": [(340, 340), (665, 600), (990, 880)],
    "magna_carta": [(338, 338), (640, 655), (1075, 890)],
}
TAKE = {"imaan": "float_take2", "katherine": "float_take2", "magna_carta": "float_take1"}


def poses(name):
    full = np.array(Image.open(ROOT / f"assets/enemies/source/spirit_{name}/cut/float_full.png").convert("RGBA"))
    full[full[..., 3] < 30] = 0
    H, W = full.shape[:2]
    yy, xx = np.mgrid[0:H, 0:W]
    bounds = [np.zeros(H)] + [a + (b - a) * np.arange(H) / (H - 1) for a, b in SPLITS[name]] + [np.full(H, W)]
    out = []
    for i in range(4):
        m = (xx >= bounds[i][:, None]) & (xx < bounds[i + 1][:, None])
        part = full.copy()
        part[~m] = 0
        ys, xs = np.nonzero(part[..., 3])
        out.append(part[ys.min():ys.max() + 1, xs.min():xs.max() + 1])
    return out


def place(fig, k, head_top, dy=0):
    """The figure scaled by k, its head's column centred and its top at row head_top + dy."""
    s = bd.defringe(bd.shrink(Image.fromarray(fig), k))
    lab, n = ndimage.label(s[..., 3] > 0)          # drop loose specks (a stray ember, the next pose's spear end)
    if n > 1:
        sizes = ndimage.sum(s[..., 3] > 0, lab, range(1, n + 1))
        s[np.isin(lab, 1 + np.nonzero(sizes < 8)[0])] = 0
    a = s[..., 3] > 0
    ys = np.nonzero(a.any(1))[0]
    top = ys.min()
    head = np.nonzero(a[top:top + max(3, int(len(ys) * 0.12))].any(0))[0]
    c = int(round(head.mean()))
    fr = np.zeros((FH, FW, 4), np.uint8)
    y, x = head_top + dy - top, FW // 2 + 6 - c
    h, w = s.shape[:2]
    x0, x1, y0, y1 = max(0, x), min(FW, x + w), max(0, y), min(FH, y + h)
    fr[y0:y1, x0:x1] = s[y0 - y:y1 - y, x0 - x:x1 - x]
    if (s[..., 3] > 0).sum() != (fr[..., 3] > 0).sum():
        print("  clipped", name, (s[..., 3] > 0).sum() - (fr[..., 3] > 0).sum(), "px")
    return fr


for name in SPLITS:
    ps = poses(name)
    k = HEAD_TO_TAIL / ps[0].shape[0]
    top = FOOT + 1 - int(round(ps[0].shape[0] * k))
    idle = [place(ps[0], k, top), place(ps[0], k, top, -1), place(ps[1], k, top, -2), place(ps[1], k, top, -1)]
    move = [place(ps[2], k, top + 2), place(ps[2], k, top + 2, -1), place(ps[3], k, top + 2, -1), place(ps[3], k, top + 2)]
    allf = np.concatenate(idle + move, 1)
    q = Image.fromarray(np.ascontiguousarray(allf[..., :3])).quantize(
        colors=64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    allf[..., :3] = np.asarray(q)
    allf[allf[..., 3] == 0, :3] = 0
    Image.fromarray(allf[:, :4 * FW], "RGBA").save(OUT / f"spirit_{name}_float_idle.png")
    Image.fromarray(allf[:, 4 * FW:], "RGBA").save(OUT / f"spirit_{name}_float_move.png")
    print(name, "ok")
