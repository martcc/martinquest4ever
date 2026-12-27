"""The Warden: the silver-armoured knight with the purple cape (Martin's reference picture,
assets/enemies/source/warden/reference.png). Strips from the Diffus sheets in assets/enemies/source/warden/
(Nano Banana Pro, Edit Image, 16:9, the reference as image 1; cut.py cuts them with rembg birefnet-general
into cut/).

  assets/enemies/warden_<anim>.png   176 x 130 frames, feet 2 px above the bottom, facing right
    idle    standing tall, sword point-down, breathing (idle_take2.png pose 1, mirrored: it faced left)
    walk    a long marching stride, contact / passing / contact / passing, sword low in his right hand
            (walk3/walk3_take3.png, the legs alternate; walk_sword.py puts the sword back in the passing
            poses. walk2_take2 and walk1_* stepped with one leg only, unused)
    slash   one-handed and effortless (Martin): sword cocked on his shoulder, the cut straight out at
            chest height, the follow-through down, lowered to his side (slash1h_take1.png; split_slash.py
            pulls poses 2-4 apart, the 2-handed slash2h_* takes are unused)

He stands about 84 px, a head taller than the party (Kevius is 76).
    python3 tools/build_warden.py      (from game4/)
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "enemies" / "source" / "warden" / "cut"
OUT = ROOT / "assets" / "enemies"
FW, FH = 176, 130
FOOT = FH - 3          # last row with feet on it
STAND = 84.0
BODY_X = 72            # where his head/torso sits across the frame (room in front for the blade)


def shrink(im, k, ath=0.5):
    """Box-shrinks by k; a pixel is kept where at least ath of it was covered (lower keeps thin blades)."""
    w, h = max(1, round(im.width * k)), max(1, round(im.height * k))
    a = np.asarray(im.convert("RGBA")).astype(np.float32)
    al = a[..., 3:4] / 255.0
    pre = np.concatenate([a[..., :3] * al, a[..., 3:4]], -1).astype(np.uint8)
    small = np.asarray(Image.fromarray(pre, "RGBA").resize((w, h), Image.BOX)).astype(np.float32)
    sa = small[..., 3:4] / 255.0
    rgb = np.where(sa > 1e-3, small[..., :3] / np.maximum(sa, 1e-3), 0)
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = np.clip(rgb, 0, 255)
    out[..., 3] = np.where(sa[..., 0] > ath, 255, 0)
    return out


def defringe(s, passes=1):
    """Drops near-white outline pixels the white background leaves (outline only; the armour is
    silver, so only very pale and grey-neutral edge pixels go)."""
    for _ in range(passes):
        a = s[..., 3] > 0
        pad = np.pad(a, 1)
        edge = a & ~(pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:])
        rgb = s[..., :3].astype(int)
        mx, mn = rgb.max(-1), rgb.min(-1)
        s[edge & (mn > 225) & (mx - mn < 20)] = 0
    return s


def dropspecks(s, minpx=4):
    lab, n = ndimage.label(s[..., 3] > 0)
    if n > 1:
        sz = ndimage.sum(np.ones(lab.shape), lab, range(1, n + 1))
        for i in range(n):
            if sz[i] < minpx:
                s[lab == i + 1] = 0
    return s


## The slash blades, guard to tip, in slash1h_take1.png's pixels. At his size a blade is about one
## game pixel wide and the shrink loses it, so each is painted back over the render thick enough to
## survive (a darker edge under a pale steel core) before it's shrunk.
SLASH_BLADES = {0: ((236, 182), (52, 62)), 1: ((700, 181), (814, 133)), 2: ((1004, 356), (1121, 423))}


## The same for the walk (walk2_take2.png; poses 2 and 4 carry pose 1's sword, see walk_sword.py).
WALK_BLADES = {0: ((222, 462), (414, 650)), 1: ((562, 465), (754, 653)), 2: ((885, 460), (1062, 667)),
               3: ((1232, 464), (1424, 652))}


def with_blade(im, i, box, blades=SLASH_BLADES):
    if i not in blades:
        return im
    (x0, y0), (x1, y1) = blades[i]
    pts = [(x0 - box[0], y0 - box[1]), (x1 - box[0], y1 - box[1])]
    big = Image.new("RGBA", (im.width + 400, im.height + 400))
    big.alpha_composite(im, (200, 200))
    d = ImageDraw.Draw(big)
    pts = [(x + 200, y + 200) for x, y in pts]
    d.line(pts, fill=(96, 100, 112, 255), width=17)
    d.line(pts, fill=(206, 210, 222, 255), width=9)
    bb = big.getbbox()
    return big.crop(bb)


def fig(name, i, mirror=False):
    im = Image.open(SRC / f"{name}_{i}.png").convert("RGBA")
    return im.transpose(Image.FLIP_LEFT_RIGHT) if mirror else im


def place(s, x_anchor, at_x):
    """s (h, w, 4) into a frame with its anchor column at at_x and its lowest pixel on FOOT."""
    h, w = s.shape[:2]
    ys = np.nonzero(s[..., 3].any(1))[0]
    fr = np.zeros((FH, FW, 4), np.uint8)
    y, x = FOOT - ys.max(), int(round(at_x - x_anchor))
    x0, x1 = max(0, x), min(FW, x + w)
    y0, y1 = max(0, y), min(FH, y + h)
    fr[y0:y1, x0:x1] = s[y0 - y:y1 - y, x0 - x:x1 - x]
    lost = (s[..., 3] > 0).sum() - (fr[..., 3] > 0).sum()
    if lost:
        print("  warning: clipped", lost, "px")
    return fr


def head_x(s, top_rows=10):
    """Centre column of his helmet: the top rows of the figure (no sword above him)."""
    m = s[..., 3] > 0
    ys = np.nonzero(m.any(1))[0]
    xs = np.nonzero(m[ys.min():ys.min() + top_rows].any(0))[0]
    return (xs.min() + xs.max()) / 2


def back_foot_x(s, rows=6):
    m = s[..., 3] > 0
    ys = np.nonzero(m.any(1))[0]
    return np.nonzero(m[ys.max() - rows:ys.max() + 1].any(0))[0].min()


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


def main():
    ib = json.load(open(SRC / "idle_boxes.json"))
    k_i = STAND / (ib[0][3] - ib[0][1])
    wb = json.load(open(SRC / "walk_boxes.json"))
    k_w = STAND / np.mean([b[3] - b[1] for b in wb])
    # slash: pose 4 (sword lowered, nothing above his helmet) is his standing height
    sb = json.load(open(SRC / "slash_boxes.json"))
    k_s = STAND / (sb[3][3] - sb[3][1])

    idle = dropspecks(defringe(shrink(fig("idle", 0, mirror=True), k_i)))
    idle_f = place(idle, head_x(idle), BODY_X)
    walk = []
    for i in range(len(wb)):
        s = dropspecks(defringe(shrink(with_blade(fig("walk", i), i, wb[i], WALK_BLADES), k_w)))
        walk.append(place(s, head_x(s), BODY_X))
    # slash: the back foot stays planted where his back heel is in the idle
    heel = back_foot_x(idle_f)
    slash = []
    for i in range(4):
        s = dropspecks(defringe(shrink(with_blade(fig("slash", i), i, sb[i]), k_s)))
        slash.append(place(s, back_foot_x(s), heel - 4))

    anims = {"idle": breathe(idle_f), "walk": walk, "slash": slash}
    names = list(anims)
    allf = np.concatenate([f for n in names for f in anims[n]], 1)
    rgb = Image.fromarray(np.ascontiguousarray(allf[..., :3]))
    rgb = ImageEnhance.Contrast(ImageEnhance.Color(rgb).enhance(1.1)).enhance(1.05)
    q = rgb.quantize(colors=40, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    allf[..., :3] = np.asarray(q)
    allf[allf[..., 3] == 0, :3] = 0
    i = 0
    for n in names:
        c = len(anims[n])
        Image.fromarray(allf[:, i * FW:(i + c) * FW], "RGBA").save(OUT / f"warden_{n}.png")
        i += c
        print(n, c, "frames")


if __name__ == "__main__":
    main()
