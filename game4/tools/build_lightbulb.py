"""Dr. Lightbulb in his office chair, from the Diffus renders (Seedream 5.0 Pro) in assets/goodwill/source:

  lightbulb_back_take1.png    the chair's back to us, only his bulb showing over it
  lightbulb_side_take1.png    side on, facing right
  lightbulb_front_take1.png   facing us (the text-to-image render the other two were edited from)
  *_cut.png                   the same, background removed (rembg birefnet-general)

Builds, all at one scale and standing on the same bottom row so the swivel doesn't jump:

  assets/goodwill/chair_turn.png    5 frames 64 x 56: back, back turning, side, front turning, front
  assets/goodwill/chair_back.png, chair_front.png   frames 0 and 4 on their own (the level's decals)
  assets/goodwill/bulb_glow.png     the warm glow added round the bulb (64 x 60)
  assets/party/portraits/lightbulb.png   his talk-box portrait (80 x 80 shown 4x), via portrait.py

Prints where the bulb sits in the front frame, for GLOW_AT in goodwill_story.gd and the
bulb_glow decal in data/gssm_level.json.
"""
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "goodwill" / "source"
GW = ROOT / "assets" / "goodwill"
FW, FH = 64, 56
COLOURS = 48


def load(name):
    a = np.array(Image.open(SRC / f"lightbulb_{name}_take1_cut.png").convert("RGBA"))
    solid = a[..., 3] > 128
    # keep the biggest piece only (stray specks from the cut go)
    lab, n = ndimage.label(solid, np.ones((3, 3)))
    if n > 1:
        sizes = ndimage.sum(solid, lab, range(1, n + 1))
        solid = np.isin(lab, 1 + np.where(sizes > sizes.max() * 0.02)[0])
    # colours for soft edge pixels come from the nearest solid pixel, so no backdrop bleeds in
    core = ndimage.binary_erosion(solid, np.ones((3, 3)), iterations=2)
    idx = ndimage.distance_transform_edt(~core, return_distances=False, return_indices=True)
    rgb = a[..., :3][idx[0], idx[1]]
    return rgb, solid


def shrink(rgb, solid, k, squeeze=1.0):
    """Scale by k (k * squeeze across), BOX filtered, hard alpha."""
    ys, xs = np.where(solid)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    w = max(1, round((x1 - x0) * k * squeeze))
    h = max(1, round((y1 - y0) * k))
    c = Image.fromarray(rgb[y0:y1, x0:x1]).resize((w, h), Image.BOX)
    al = np.array(Image.fromarray(np.where(solid[y0:y1, x0:x1], 255, 0).astype(np.uint8)).resize((w, h), Image.BOX)) > 110
    # no loose specks at this size: drop any piece under 12 pixels
    lab, n = ndimage.label(al, np.ones((3, 3)))
    for i in range(1, n + 1):
        if (lab == i).sum() < 12:
            al[lab == i] = False
    return np.array(c), al


def frame(rgb, al, cx):
    """Into a 64 x 56 frame, standing on the bottom row, its chair post at column cx."""
    out = np.zeros((FH, FW, 4), np.uint8)
    h, w = al.shape
    ox = FW // 2 - cx
    oy = FH - h
    for y in range(h):
        for x in range(w):
            if al[y, x] and 0 <= y + oy < FH and 0 <= x + ox < FW:
                out[y + oy, x + ox, :3] = rgb[y, x]
                out[y + oy, x + ox, 3] = 255
    return out


def post_x(al):
    """The chair's centre post: the middle of the bottom quarter (the star base)."""
    h = al.shape[0]
    xs = np.where(al[int(h * 0.8):].any(0))[0]
    return (xs.min() + xs.max() + 1) // 2


def main():
    views = {n: load(n) for n in ("back", "side", "front")}
    # one scale for all three: the front view (bulb top to wheels) fills the frame height
    ys = np.where(views["front"][1])[0]
    k = (FH - 1) / (ys.max() + 1 - ys.min())
    small = {}
    for n, (rgb, solid) in views.items():
        small[n] = shrink(rgb, solid, k)
    turning_back = shrink(*views["back"], k, squeeze=0.72)
    turning_front = shrink(*views["front"], k, squeeze=0.72)
    seq = [small["back"], turning_back, small["side"], turning_front, small["front"]]
    frames = [frame(r, a, post_x(a)) for r, a in seq]
    # one shared palette over all five, so the colours don't flicker as he turns
    strip = np.concatenate(frames, axis=1)
    pal = Image.fromarray(strip[..., :3]).quantize(COLOURS, method=Image.MEDIANCUT, dither=0)
    q = np.array(Image.fromarray(strip[..., :3]).quantize(palette=pal, dither=0).convert("RGB"))
    q[strip[..., 3] == 0] = 0
    strip = np.dstack([q, strip[..., 3]])
    Image.fromarray(strip, "RGBA").save(GW / "chair_turn.png")
    Image.fromarray(strip[:, :FW], "RGBA").save(GW / "chair_back.png")
    Image.fromarray(strip[:, 4 * FW:], "RGBA").save(GW / "chair_front.png")
    # where's the bulb in the front frame: the bright yellow-white pixels near the top
    f = strip[:, 4 * FW:].astype(int)
    bright = (f[..., 3] > 0) & (f[..., 0] > 170) & (f[..., 1] > 140)
    bright[FH // 2:] = False
    by, bx = np.where(bright)
    bcx, bcy = (bx.min() + bx.max() + 1) / 2, (by.min() + by.max() + 1) / 2
    r = max(bx.max() + 1 - bx.min(), by.max() + 1 - by.min()) / 2
    print(f"bulb centre in the front frame: ({bcx:.1f}, {bcy:.1f}), radius {r:.1f}")
    # the glow: warm, strongest on the bulb, centred at (32, 30) of its 64 x 60
    yy, xx = np.mgrid[0:60, 0:64]
    d = np.sqrt((xx - 32) ** 2 + (yy - 30) ** 2)
    a = np.clip(1.0 - d / (r * 2.6), 0, 1) ** 1.6
    glow = np.zeros((60, 64, 4), np.uint8)
    glow[..., 0], glow[..., 1], glow[..., 2] = 255, 214, 120
    glow[..., 3] = (a * 140).astype(np.uint8)
    Image.fromarray(glow, "RGBA").save(GW / "bulb_glow.png")
    print(f"glow top-left relative to the chair frame: ({bcx - 32:.0f}, {bcy - 30:.0f})")
    # the portrait: head, bulb and chest from the front render
    rgb, solid = views["front"]
    ys, xs = np.where(solid)
    top = ys.min()
    crop = Image.open(SRC / "lightbulb_front_take1_cut.png").convert("RGBA")
    a = np.array(crop)
    cut_top, cut_bot = top + int(0.07 * (ys.max() - top)), top + int(0.47 * (ys.max() - top))
    a[:cut_top, ..., 3] = 0
    a[cut_bot:, ..., 3] = 0
    tmp = SRC / "lightbulb_portrait_crop_cut.png"
    Image.fromarray(a).save(tmp)
    tool = ROOT / "tools" / "handoff_builders" / "handoff_tools" / "portrait.py"
    subprocess.run([sys.executable, str(tool), str(tmp), str(ROOT / "assets" / "party" / "portraits" / "lightbulb.png"), "0.0"], check=True)


if __name__ == "__main__":
    main()
