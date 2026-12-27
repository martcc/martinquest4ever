"""The Warden: the black-armoured knight with the crimson-lined cape (Martin's second reference,
assets/enemies/source/warden/v2/reference_martin.png). Every frame comes from two Diffus videos (Seedance 2.6 Flash,
image to video, v2/start_frame.png as the first frame), pulled as stills (v2/*_video/frames, the originals) and
cut with rembg birefnet-general (v2/cut_frames.py -> v2/*_video/cut).

  assets/enemies/warden_<anim>.png   FW x FH frames, feet 3 px above the bottom, facing right
    idle    standing side-on, sword low in his right hand, breathing (slash video at 2.833 s)
    walk    one full stride of a normal relaxed walk, legs alternating, cape kept off the legs: 12 frames,
            every 3rd of the 36-frame cycle that starts 0.5 s into the second walk video (walk2_video,
            started from walk_video/start_side.png; the first walk_video hid his far leg behind the cape)
    slash   one-handed, one motion (Martin: no shoulder rest, whole blade in frame): sword low, point
            forward, rising, overhead, the cut, forward, held out (slash video 2.833 - 3.875 s; blade_fix.py
            gives the blurred cut frame a sharp blade)

He stands about 84 px, a head taller than the party (Kevius is 76).
    python3 tools/build_warden.py      (from game4/)
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "enemies" / "source" / "warden" / "v2"
OUT = ROOT / "assets" / "enemies"
FW, FH = 176, 130
FOOT = FH - 3          # last row with feet on it
STAND = 84.0
BODY_X = 72            # where his head sits across the frame (room in front for the blade)
WALK = [f"w{i:02d}" for i in range(12)]
SLASH = ["s3000", "s3125", "s3208", "s3333", "s3500b", "s3583", "s3875"]
IDLE = "s2833"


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


def fig(video, name):
    return Image.open(SRC / f"{video}_video" / "cut" / f"{name}.png").convert("RGBA")


def height(im):
    ys = np.nonzero(np.asarray(im)[..., 3].any(1))[0]
    return ys.max() - ys.min()


def px(im, k):
    return dropspecks(defringe(shrink(im, k, ath=0.35)))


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
    walk_src = [fig("walk2", n) for n in WALK]
    k_w = STAND / np.mean([height(im) for im in walk_src])
    idle_src = fig("slash", IDLE)
    k_s = STAND / height(idle_src)

    walk = []
    for im in walk_src:
        s = px(im, k_w)
        walk.append(place(s, head_x(s), BODY_X))
    idle = px(idle_src, k_s)
    hx = head_x(idle)
    idle_f = place(idle, hx, BODY_X)
    # slash: his back heel stays planted where it is in the idle
    heel = back_foot_x(idle_f)
    slash = [idle_f]
    for n in SLASH:
        s = px(fig("slash", n), k_s)
        slash.append(place(s, back_foot_x(s), heel))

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
