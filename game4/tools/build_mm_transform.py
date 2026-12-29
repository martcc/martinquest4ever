"""Martin turns into the Masked Minion: the magical-girl transformation frames.

Sources (assets/masked_minion/source, high-res, background already cut with rembg birefnet-general):
  martin_front_cut.png        Martin as he is (front idle render, normal clothes)
  transform_shout_cut.png     fists clenched, head back, shouting (from transform_poses_take1.png, Diffus Seedream 5.0 Pro)
  transform_spin_cut.png      spinning on his toes, arms wide
  transform_reach_cut.png     one arm up, knee lifted
  transform_pose_cut.png      the final pose: hand on hip, V sign, wink

Every frame is drawn at 256 x 150 (a quarter of the 1024 x 600 screen) and saved 4x with nearest
neighbour, so it reads as the same chunky pixel art as the rest of the game. Choppy on purpose:
scripts/brawler/transform.gd plays them at 8 fps.

  assets/brawler/transform/0.png ... N.png     the frames (opaque, full screen)
  assets/brawler/transform/source/preview.gif  the whole thing at play speed (not loaded by the game)

The beats: Martin stands there, light gathers; close-up, he SHOUTS (glowing, only his face in
colour); white flash; his glowing silhouette spins in ribbons; the costume forms from the boots up
behind a line of sparkles; the final pose with a starburst, a wink sparkle and MASKED MINION!
"""
from pathlib import Path
import math
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "masked_minion" / "source"
OUT = ROOT / "assets" / "brawler" / "transform"
FONT = ROOT / "assets" / "fonts" / "PressStart2P-Regular.ttf"
W, H = 256, 150
UP = 4
FLOOR = 142          # where his boots stand on the small canvas
BODY_H = 118         # full-body height (head top to soles) for the costume poses
rng = random.Random(7)

PINKS = [(58, 8, 40), (96, 16, 66), (140, 30, 96), (190, 60, 130), (236, 110, 170), (255, 170, 210), (255, 220, 236)]


def load(name):
    a = np.array(Image.open(SRC / name).convert("RGBA"))
    solid = a[..., 3] > 140
    lab, n = ndimage.label(solid, np.ones((3, 3)))
    if n > 1:
        sizes = ndimage.sum(solid, lab, range(1, n + 1))
        solid = np.isin(lab, 1 + np.where(sizes > sizes.max() * 0.02)[0])
    # edge colours come from just inside the cut, so no white backdrop bleeds into the outline
    core = ndimage.binary_erosion(solid, np.ones((3, 3)), iterations=2)
    idx = ndimage.distance_transform_edt(~core, return_distances=False, return_indices=True)
    rgb = a[..., :3][idx[0], idx[1]]
    ys, xs = np.where(solid)
    sl = (slice(ys.min(), ys.max() + 1), slice(xs.min(), xs.max() + 1))
    return rgb[sl], solid[sl]


def pixelate(rgb, solid, k):
    h, w = solid.shape
    nw, nh = max(1, round(w * k)), max(1, round(h * k))
    c = np.array(Image.fromarray(rgb).resize((nw, nh), Image.BOX))
    al = np.array(Image.fromarray(np.where(solid, 255, 0).astype(np.uint8)).resize((nw, nh), Image.BOX)) > 120
    lab, n = ndimage.label(al, np.ones((3, 3)))
    for i in range(1, n + 1):
        if (lab == i).sum() < 6:
            al[lab == i] = False
    return c, al


class Sprite:
    def __init__(self, rgb, al):
        self.rgb, self.al = rgb, al

    @property
    def size(self):
        return self.al.shape[1], self.al.shape[0]

    def flip(self):
        return Sprite(self.rgb[:, ::-1], self.al[:, ::-1])


def sprite(name, height=None, k=None):
    rgb, solid = load(name)
    if k is None:
        k = height / solid.shape[0]
    return Sprite(*pixelate(rgb, solid, k)), k


def quantize_all(sprites, n=56):
    """One shared palette for every pose so colours don't flicker between frames."""
    px = np.concatenate([s.rgb[s.al] for s in sprites])
    pal_img = Image.fromarray(px.reshape(-1, 1, 3)).quantize(n, method=Image.Quantize.MEDIANCUT)
    for s in sprites:
        q = Image.fromarray(s.rgb).quantize(palette=pal_img, dither=Image.Dither.NONE).convert("RGB")
        s.rgb = np.array(q)


def paste(canvas, s, cx, bottom, mode="color", glow=0.0, keep_rows=None, reveal_from=None):
    """Paste sprite s centred at cx with its bottom row at `bottom`.
    mode color: as is. mode sil: glowing silhouette (pale pink-white). keep_rows: rows above this
    stay in colour in sil mode (the face). reveal_from: rows at or below this are in colour,
    the rest silhouette (the costume forming from the boots up)."""
    w, h = s.size
    x0, y0 = int(round(cx - w / 2)), int(bottom - h)
    sil = np.array([255, 236, 246], dtype=np.float32)
    rgb = s.rgb.astype(np.float32)
    rows = np.arange(h)[:, None]
    if mode == "sil":
        colour = np.zeros((h, w), bool)
        if keep_rows is not None:
            colour |= rows < keep_rows
        if reveal_from is not None:
            colour |= rows >= reveal_from
        lum = rgb.mean(axis=2, keepdims=True) / 255.0
        shade = sil * (0.80 + 0.20 * lum)
        out = np.where(colour[..., None], rgb, shade)
    else:
        out = rgb
    if glow:
        out = out * (1 - glow) + 255 * glow
    out = np.clip(out, 0, 255).astype(np.uint8)
    for y in range(h):
        cy = y0 + y
        if not 0 <= cy < H:
            continue
        for x in range(w):
            cxp = x0 + x
            if 0 <= cxp < W and s.al[y, x]:
                canvas[cy, cxp] = out[y, x]
    return x0, y0


def outline_glow(canvas, s, cx, bottom, colour, r=2):
    """A soft pixel halo round the figure (drawn before it)."""
    w, h = s.size
    x0, y0 = int(round(cx - w / 2)), int(bottom - h)
    big = ndimage.binary_dilation(s.al, np.ones((3, 3)), iterations=r)
    for y, x in zip(*np.where(big & ~s.al)):
        cy, cxp = y0 + y, x0 + x
        if 0 <= cy < H and 0 <= cxp < W:
            canvas[cy, cxp] = (np.array(canvas[cy, cxp], float) * 0.35 + np.array(colour) * 0.65).astype(np.uint8)


def background(t, beam=0.0, burst=False):
    """Deep pink, banded radial gradient (hard steps, no smooth blending), turning slowly."""
    yy, xx = np.mgrid[0:H, 0:W]
    cx, cy = W / 2, H * 0.48
    d = np.hypot((xx - cx) / 1.6, yy - cy)
    ang = np.arctan2(yy - cy, xx - cx)
    v = 1 - np.clip(d / 140, 0, 1)
    if burst:
        rays = (np.sin(ang * 12 + t * 0.6) > 0.25)
        v = v + rays * 0.22
    else:
        swirl = np.sin(ang * 3 + d * 0.06 - t * 0.9) * 0.08
        v = v + swirl
    v = v + beam * np.exp(-((xx - cx) / 26) ** 2) * 0.3
    idx = np.clip((v * (len(PINKS) - 0.01)).astype(int), 0, len(PINKS) - 1)
    return np.array(PINKS, dtype=np.uint8)[idx]


SPARK = [
    ["..#..", "..#..", "##W##", "..#..", "..#.."],
    [".#.", "#W#", ".#."],
    ["#"],
]


def sparkle(canvas, x, y, size=0, col=(255, 250, 200)):
    pat = SPARK[size]
    h, w = len(pat), len(pat[0])
    for j, row in enumerate(pat):
        for i, ch in enumerate(row):
            if ch == ".":
                continue
            px, py = x + i - w // 2, y + j - h // 2
            if 0 <= px < W and 0 <= py < H:
                canvas[py, px] = (255, 255, 255) if ch == "W" else col


def sparkles(canvas, n, t, box=(0, 0, W, H), cols=((255, 250, 200), (255, 200, 235), (200, 240, 255))):
    r = random.Random(t * 31 + n)
    for _ in range(n):
        sparkle(canvas, r.randrange(box[0], box[2]), r.randrange(box[1], box[3]), r.choice([0, 1, 1, 2, 2, 2]), r.choice(cols))


def ribbon(canvas, cx, top, bottom, phase, col, amp=30, width=4, front=None):
    """A ribbon spiralling round the figure; front=True draws only the half in front of him."""
    for y in range(top, bottom):
        a = phase + y * 0.09
        s = math.sin(a)
        if front is not None and ((math.cos(a) > 0) != front):
            continue
        x = int(cx + s * amp)
        shade = 0.7 + 0.3 * math.cos(a)
        c = tuple(int(min(255, v * shade + 30)) for v in col)
        for k in range(width):
            if 0 <= x + k < W and 0 <= y < H:
                canvas[y, x + k] = c


def text(canvas, s, y, size=16, col=(255, 240, 120), shadow=(90, 10, 60)):
    img = Image.fromarray(canvas)
    d = ImageDraw.Draw(img)
    f = ImageFont.truetype(str(FONT), size)
    w = d.textlength(s, font=f)
    x = (W - w) / 2
    for dx, dy in ((2, 2), (1, 2), (2, 1)):
        d.text((x + dx, y + dy), s, font=f, fill=shadow)
    d.text((x, y), s, font=f, fill=col)
    canvas[:] = np.array(img)


def flash(canvas, amount):
    canvas[:] = np.clip(canvas.astype(float) * (1 - amount) + 255 * amount, 0, 255).astype(np.uint8)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "source").mkdir(exist_ok=True)
    pose, k = sprite("transform_pose_cut.png", BODY_H)
    spin, _ = sprite("transform_spin_cut.png", k=k * 1.0)
    reach, _ = sprite("transform_reach_cut.png", k=k)
    shout, _ = sprite("transform_shout_cut.png", k=k * 1.3)  # the close-up
    martin, _ = sprite("martin_front_cut.png", BODY_H * 0.97)
    quantize_all([pose, spin, reach, shout, martin])
    cx = W // 2
    frames = []

    def new(t, **kw):
        return background(t, **kw)

    # 1. Martin as he is; light starts to gather round him
    for t in range(4):
        c = new(t, beam=t * 0.25)
        sparkles(c, 3 + t * 4, t, (cx - 60, 10, cx + 60, FLOOR))
        paste(c, martin, cx, FLOOR)    # no halo on him: it read as a white line round his legs
        frames.append(c)
    # 2. close-up: he SHOUTS, the light takes his body, only his face is still him
    face_rows = int(shout.size[1] * 0.30)
    sb = 10 + shout.size[1]   # his hair 10 px under the top of the screen, cut off at the thighs
    for t in range(4, 9):
        c = new(t, beam=1.0)
        outline_glow(c, shout, cx, sb, (255, 140, 200), r=2)
        paste(c, shout, cx + (1 if t % 2 else -1), sb, mode="sil", keep_rows=face_rows)
        sparkles(c, 14, t)
        frames.append(c)
    # 3. white flash
    for a in (0.55, 1.0):
        c = new(9, beam=1.0)
        paste(c, shout, cx, sb, mode="sil", keep_rows=face_rows)
        flash(c, a)
        frames.append(c)
    # 4. the spin: glowing silhouette, flipping each frame, ribbons wrapping him
    for t in range(11, 19):
        c = new(t, beam=0.8)
        s = spin if t % 2 else spin.flip()
        bottom = FLOOR - 6 - int(4 * math.sin(t))
        ribbon(c, cx, 14, FLOOR, t * 1.1, (255, 120, 190), amp=44, front=False)
        ribbon(c, cx, 20, FLOOR, t * 1.1 + 2.5, (255, 230, 120), amp=38, front=False)
        outline_glow(c, s, cx, bottom, (255, 140, 200), r=2)
        paste(c, s, cx, bottom, mode="sil")
        ribbon(c, cx, 14, FLOOR, t * 1.1, (255, 120, 190), amp=44, front=True)
        ribbon(c, cx, 20, FLOOR, t * 1.1 + 2.5, (255, 230, 120), amp=38, front=True)
        sparkles(c, 16, t)
        frames.append(c)
    # 5. the costume forms from the boots up (reach pose), a line of sparkles at the edge
    rh = reach.size[1]
    for i, t in enumerate(range(19, 25)):
        c = new(t, beam=0.6)
        edge = int(rh * (1 - (i + 1) / 6))
        outline_glow(c, reach, cx, FLOOR, (255, 140, 200), r=2)
        paste(c, reach, cx, FLOOR, mode="sil", reveal_from=edge)
        y = FLOOR - rh + edge
        for xx in range(cx - 34, cx + 35, 6):
            sparkle(c, xx + (i * 3) % 6, y, rng.choice([1, 2]), (255, 250, 200))
        sparkles(c, 8, t)
        frames.append(c)
    # 6. the pose: starburst, wink sparkle, MASKED MINION!
    pw, ph = pose.size
    for i, t in enumerate(range(25, 41)):
        c = new(t, burst=True)
        if i == 0:
            flash(c, 0.6)
        sparkles(c, 10, t)
        x0, y0 = paste(c, pose, cx, FLOOR)
        # wink: a sparkle by his eye, on and off
        if i % 4 in (1, 2):
            sparkle(c, x0 + int(pw * 0.60), y0 + int(ph * 0.10), 0, (255, 255, 255))
        if i >= 3:
            # MASKED across the top of the screen, MINION! across the bottom, framing him
            text(c, "MASKED", 6 if i > 3 else 2, 16)
            text(c, "MINION!", 128 if i > 3 else 132, 16)
        frames.append(c)

    for f in OUT.glob("*.png"):
        f.unlink()
    big = []
    for n, c in enumerate(frames):
        im = Image.fromarray(c).resize((W * UP, H * UP), Image.NEAREST)
        im.save(OUT / f"{n}.png")
        big.append(im.resize((W * 2, H * 2), Image.NEAREST))
    big[0].save(OUT / "source" / "preview.gif", save_all=True, append_images=big[1:], duration=125, loop=0)
    print(len(frames), "frames")


if __name__ == "__main__":
    main()
