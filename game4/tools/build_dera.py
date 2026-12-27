"""Dera, Joseph's pissed-off roommate, soaked in pickle brine, with a giant gold L chain (pickle room enemy).
Battle strips from the Diffus sheets in assets/enemies/source/dera/ (Nano Banana Pro, Edit Image, their design
render as the reference; cut.py makes the full-res transparent figures in cut/).

  assets/enemies/dera_<anim>.png   128 x 100 frames, feet on row 97, facing right (battle.gd mirrors)
    idle    fists-up stance, breathing (0,1,2,1)
    arms    standing with their arms crossed, breathing (arms_take2.png pose 1; the overworld npc)
    punch   stance, wind-up, straight punch, follow-through (punch_take1.png)
    throw   reach in the jar, pickle up, throw (the pickle leaves their hand) (throw_take1.png; its 4th pose faced away)
    walk    stomping walk, 4 frames (walk_take1.png)
    hurt    flinching, hands up (hurt_down_take2.png)
    down    sat in the juice, defeated, breathing (hurt_down_take2.png, last pose)

    python3 tools/build_dera.py      (from game4/)
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "enemies" / "source" / "dera" / "cut"
OUT = ROOT / "assets" / "enemies"
FW, FH, FOOT = 128, 100, 97
STAND = 72.0   # standing height in px (head to shoes), the party's size


def shrink(im, k):
    w, h = max(1, round(im.width * k)), max(1, round(im.height * k))
    a = np.asarray(im.convert("RGBA")).astype(np.float32)
    al = a[..., 3:4] / 255.0
    pre = np.concatenate([a[..., :3] * al, a[..., 3:4]], -1).astype(np.uint8)
    small = np.asarray(Image.fromarray(pre, "RGBA").resize((w, h), Image.BOX)).astype(np.float32)
    sa = small[..., 3:4] / 255.0
    rgb = np.where(sa > 1e-3, small[..., :3] / np.maximum(sa, 1e-3), 0)
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = np.clip(rgb, 0, 255)
    out[..., 3] = np.where(sa[..., 0] > 0.5, 255, 0)
    return out


def defringe(s, passes=2, keep=True):
    """Used to drop pale grey outline pixels the white studio background leaves (outline only).
    That also deleted real white/grey clothing and thin arms along the outline, so it is off by default now:
    the birefnet cuts carry no backdrop, and tools/polish/defringe_all.py recolours any pale rim instead."""
    if keep:
        return s
    for _ in range(passes):
        a = s[..., 3] > 0
        pad = np.pad(a, 1)
        edge = a & ~(pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:])
        rgb = s[..., :3].astype(int)
        mx, mn = rgb.max(-1), rgb.min(-1)
        s[edge & (((mx > 165) & (mx - mn < 55)) | (rgb.sum(-1) > 600))] = 0
    return s


def figures(name):
    boxes = json.load(open(SRC / f"{name}_boxes.json"))
    return [Image.open(SRC / f"{name}_{i}.png").convert("RGBA") for i in range(len(boxes))], boxes


def frame(fig, k, cx=None, lift=0):
    """One figure in a frame: feet (or cx, in figure px) centred, bottom on the foot row."""
    s = defringe(shrink(fig, k))
    h, w = s.shape[:2]
    ys, xs = np.nonzero(s[..., 3] > 0)
    if cx is None:
        feet = xs[ys >= ys.max() - max(2, h // 12)]
        c = int(round((feet.min() + feet.max()) / 2))
    else:
        c = int(round(cx * k))
    fr = np.zeros((FH, FW, 4), np.uint8)
    y, x = FOOT + 1 - (ys.max() + 1) - lift, FW // 2 - c
    x0, x1 = max(0, x), min(FW, x + w)
    y0, y1 = max(0, y), min(FH, y + h)
    fr[y0:y1, x0:x1] = s[y0 - y:y1 - y, x0 - x:x1 - x]
    if (s[..., 3] > 0).sum() != (fr[..., 3] > 0).sum():
        print("  warning: clipped", (s[..., 3] > 0).sum() - (fr[..., 3] > 0).sum(), "px")
    return fr


def breathe(f, waist_frac=0.55, shoulder_frac=0.3):
    m = f[..., 3] > 0
    ys = np.nonzero(m.any(1))[0]
    top, bot = ys.min(), ys.max()
    waist, sh = int(top + (bot - top) * waist_frac), int(top + (bot - top) * shoulder_frac)
    f1 = f.copy()
    f1[top - 1:waist] = f[top:waist + 1]
    f2 = f1.copy()
    f2[top - 2:sh] = f1[top - 1:sh + 1]
    return [f, f1, f2]


def throw_figs():
    """The flying pickle in pose 3 sits nearer pose 4's box, so re-split throw_full by blob."""
    full = np.array(Image.open(SRC / "throw_full.png").convert("RGBA"))
    lab, n = ndimage.label(full[..., 3] > 40)
    boxes = json.load(open(SRC / "throw_boxes.json"))
    owner = np.zeros(n + 1, int) - 1
    for i in range(1, n + 1):
        ys, xs = np.nonzero(lab == i)
        if len(ys) < 60:
            continue
        cx, cy = xs.mean(), ys.mean()
        if cy < 220 and 1000 < cx < 1100:   # the pickle in the air
            owner[i] = 2
        else:
            owner[i] = int(np.argmin([abs(cx - (b[0] + b[2]) / 2) for b in boxes]))
    figs, feet = [], []
    for k in range(4):
        m = owner[lab] == k
        o = full.copy()
        o[~m] = 0
        ys, xs = np.nonzero(m)
        b = boxes[k]
        figs.append(Image.fromarray(o[ys.min():ys.max() + 1, xs.min():xs.max() + 1]))
        body = (lab > 0) & m
        by, bx = np.nonzero(body)
        low = bx[by >= by.max() - 40]
        feet.append((low.min() + low.max()) / 2 - xs.min())
    return figs, feet


def main():
    punch, pb = figures("punch")
    k_p = STAND / (pb[1][3] - pb[1][1])          # wind-up pose stands tallest and straight
    throw, tfeet = throw_figs()
    tb = json.load(open(SRC / "throw_boxes.json"))
    k_t = STAND / (tb[0][3] - tb[0][1])
    walk, wb = figures("walk")
    k_w = STAND / (wb[1][3] - wb[1][1])          # passing pose, legs together
    arms, ab = figures("arms")
    k_a = STAND / (ab[0][3] - ab[0][1])          # arms crossed, standing (Martin's Dera scene)
    hurt, hb = figures("hurt")
    k_h = STAND / (hb[0][3] - hb[0][1]) * 1.02   # flinch leans back a little

    anims = {
        "idle": breathe(frame(punch[0], k_p)),
        "punch": [frame(f, k_p) for f in punch],
        "throw": [frame(f, k_t, cx) for f, cx in list(zip(throw, tfeet))[:3]],   # pose 4 turned away, dropped
        "walk": [frame(f, k_w) for f in walk],
        "hurt": [frame(hurt[0], k_h)],
        "down": breathe(frame(hurt[3], k_h), 0.5, 0.3),
        "arms": breathe(frame(arms[0], k_a)),
    }
    names = list(anims)
    allf = np.concatenate([f for n in names for f in anims[n]], 1)
    rgb = Image.fromarray(np.ascontiguousarray(allf[..., :3]))
    rgb = ImageEnhance.Color(rgb).enhance(1.1)
    q = rgb.quantize(colors=40, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    allf[..., :3] = np.asarray(q)
    allf[allf[..., 3] == 0, :3] = 0
    i = 0
    for n in names:
        c = len(anims[n])
        Image.fromarray(allf[:, i * FW:(i + c) * FW], "RGBA").save(OUT / f"dera_{n}.png")
        i += c
        print(n, c, "frames")



if __name__ == "__main__":
    main()
