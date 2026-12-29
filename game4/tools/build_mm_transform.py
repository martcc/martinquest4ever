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


def crop_sprite(name, box, height):
    """A close-up: the part of a source cut in box (fractions of its width/height: x0, y0, x1, y1),
    pixelated so it's `height` px tall."""
    rgb, solid = load(name)
    h, w = solid.shape
    x0, y0, x1, y1 = int(box[0] * w), int(box[1] * h), int(box[2] * w), int(box[3] * h)
    rgb, solid = rgb[y0:y1, x0:x1], solid[y0:y1, x0:x1]
    return Sprite(*pixelate(rgb, solid, height / solid.shape[0]))


def rings(canvas, cx, cy, t, col=(255, 220, 240), n=3, speed=9, squash=0.28):
    """Flat rings of light spreading out across the floor from his feet."""
    for k in range(n):
        r = (t * speed + k * 26) % 90 + 4
        for a in np.linspace(0, 2 * math.pi, int(r * 4)):
            x, y = int(cx + math.cos(a) * r), int(cy + math.sin(a) * r * squash)
            if 0 <= x < W and 0 <= y < H:
                fade = 1 - r / 94
                canvas[y, x] = (np.array(canvas[y, x], float) * (1 - fade) + np.array(col) * fade).astype(np.uint8)


def speedlines(canvas, t, col=(255, 236, 246), n=40, up=True):
    """Streaks rushing up the screen: he's being lifted through the light."""
    r = random.Random(1000 + t)
    for _ in range(n):
        x = r.randrange(0, W)
        ln = r.randrange(10, 40)
        y0 = (r.randrange(0, H + ln) - (t * 23) % (H + ln)) % (H + ln) - ln
        for y in range(y0, y0 + ln):
            if 0 <= y < H:
                canvas[y, x] = col


def zoom_lines(canvas, cx, cy, t, col=(255, 240, 250), n=28):
    """Manga focus lines from the edges toward a point."""
    r = random.Random(2000 + t)
    for _ in range(n):
        a = r.uniform(0, 2 * math.pi)
        r0 = r.uniform(70, 95)
        for d in range(int(r0), 190):
            x, y = int(cx + math.cos(a) * d * 1.6), int(cy + math.sin(a) * d)
            if 0 <= x < W and 0 <= y < H:
                canvas[y, x] = col


def watch_face(canvas, cx, cy, t, r=13):
    """The Magic Minion Watch: a gold bezel, a pink face, a star, rays turning round it."""
    yy, xx = np.mgrid[0:H, 0:W]
    d = np.hypot(xx - cx, yy - cy)
    ang = np.arctan2(yy - cy, xx - cx)
    rays = (d > r + 2) & (d < r + 22 + 6 * math.sin(t)) & (np.sin(ang * 8 + t * 0.7) > 0.55)
    canvas[rays] = (np.array(canvas[rays], float) * 0.3 + np.array([255, 250, 210]) * 0.7).astype(np.uint8)
    canvas[(d <= r + 2) & (d > r)] = (120, 70, 20)
    canvas[(d <= r) & (d > r - 2)] = (240, 200, 70)
    canvas[d <= r - 2] = (255, 120, 180) if t % 2 else (255, 160, 205)
    sparkle(canvas, cx, cy, 0, (255, 255, 255))


def wipe(canvas, s, cx, bottom, frac, axis="up", col_edge=(255, 250, 200)):
    """The costume coming in on a close-up: silhouette everywhere except the part already revealed,
    with a line of sparkles on the edge. axis up: from the bottom; right: from the left."""
    w, h = s.size
    if axis == "up":
        edge = int(h * (1 - frac))
        x0, y0 = paste(canvas, s, cx, bottom, mode="sil", reveal_from=edge)
        for xx in range(x0, x0 + w, 7):
            sparkle(canvas, xx, y0 + edge, rng.choice([1, 2]), col_edge)
    else:
        x0, y0 = int(round(cx - w / 2)), int(bottom - h)
        edge = int(w * frac)
        a = Sprite(s.rgb, s.al.copy())
        a.al[:, edge:] = False
        b = Sprite(s.rgb, s.al.copy())
        b.al[:, :edge] = False
        paste(canvas, b, cx, bottom, mode="sil")
        # the coloured part: paste with the same origin
        for y, x in zip(*np.where(a.al)):
            if 0 <= y0 + y < H and 0 <= x0 + x < W:
                canvas[y0 + y, x0 + x] = s.rgb[y, x]
        for yy in range(y0, y0 + h, 7):
            sparkle(canvas, x0 + edge, yy, rng.choice([1, 2]), col_edge)


def panel(canvas, box, fill_fn):
    """A comic panel: white border, its own picture inside."""
    x0, y0, x1, y1 = box
    sub = fill_fn()
    canvas[y0:y1, x0:x1] = sub[y0:y1, x0:x1]
    canvas[y0:y0 + 2, x0:x1] = 255
    canvas[y1 - 2:y1, x0:x1] = 255
    canvas[y0:y1, x0:x0 + 2] = 255
    canvas[y0:y1, x1 - 2:x1] = 255


def shake(canvas, dx, dy):
    canvas[:] = np.roll(np.roll(canvas, dy, axis=0), dx, axis=1)


def main():
    """The transformation, about 15 s at 8 fps (Martín: 3x longer, new beats, not slowed down)."""
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "source").mkdir(exist_ok=True)
    pose, k = sprite("transform_pose_cut.png", BODY_H)
    spin, _ = sprite("transform_spin_cut.png", k=k * 1.0)
    reach, _ = sprite("transform_reach_cut.png", k=k)
    shout, _ = sprite("transform_shout_cut.png", k=k * 1.3)  # the close-up
    martin, _ = sprite("martin_front_cut.png", BODY_H * 0.97)
    kneel, _ = sprite("transform_kneel_cut.png", BODY_H * 0.74)
    back, _ = sprite("transform_back_cut.png", BODY_H * 1.0)
    point, _ = sprite("transform_point_cut.png", BODY_H * 1.0)
    cross, _ = sprite("transform_cross_cut.png", BODY_H * 1.0)
    # close-ups for the costume coming in piece by piece
    m_up = crop_sprite("martin_front_cut.png", (0.0, 0.0, 1.0, 0.52), 150)          # waist up, big
    gloves = crop_sprite("transform_cross_cut.png", (0.05, 0.02, 0.98, 0.42), 120)  # the crossed gloves
    boots = crop_sprite("transform_point_cut.png", (0.0, 0.58, 1.0, 1.0), 132)      # the boots
    bow = crop_sprite("transform_cross_cut.png", (0.2, 0.12, 0.8, 0.52), 140)       # bow and brooch
    face = crop_sprite("transform_point_cut.png", (0.30, 0.0, 0.85, 0.22), 136)     # the tiara
    small = [pose, spin, reach, shout, martin, kneel, back, point, cross, m_up, gloves, boots, bow, face]
    quantize_all(small)
    cx = W // 2
    frames = []

    def new(t, **kw):
        return background(t, **kw)

    # 1. Martin as he is; rings of light spread across the floor round his feet, light gathers
    for t in range(6):
        c = new(t, beam=t * 0.17)
        rings(c, cx, FLOOR, t)
        sparkles(c, 3 + t * 3, t, (cx - 60, 10, cx + 60, FLOOR))
        paste(c, martin, cx, FLOOR)
        frames.append(c)
    # 2. NEW: close on him, waist up: the Magic Minion Watch on his wrist lights up, rays turning
    #    round it, the light climbing up him; focus lines
    mw, mh = m_up.size
    for i in range(10):
        t = 6 + i
        c = new(t, beam=0.6 + i * 0.04)
        zoom_lines(c, cx, 70, t)
        x0, y0 = paste(c, m_up, cx, H + 2)
        watch_face(c, x0 + int(mw * 0.80), y0 + int(mh * 0.86), t, r=9 + min(i, 6))
        if i >= 6:
            flash(c, (i - 5) * 0.12)
        frames.append(c)
    # 3. close-up: he SHOUTS, the light takes his body, only his face is still him
    face_rows = int(shout.size[1] * 0.30)
    sb = 10 + shout.size[1]
    for t in range(16, 21):
        c = new(t, beam=1.0)
        outline_glow(c, shout, cx, sb, (255, 140, 200), r=2)
        paste(c, shout, cx + (1 if t % 2 else -1), sb, mode="sil", keep_rows=face_rows)
        sparkles(c, 14, t)
        frames.append(c)
    # 4. white flash
    for a in (0.55, 1.0):
        c = new(21, beam=1.0)
        paste(c, shout, cx, sb, mode="sil", keep_rows=face_rows)
        flash(c, a)
        frames.append(c)
    # 5. NEW: lifted up through the light: streaks rushing past, his glowing silhouette rising,
    #    turning (spin pose, flipping), from small and far to close
    for i in range(10):
        t = 23 + i
        c = new(t, beam=0.4)
        speedlines(c, t)
        sc = 0.45 + i * 0.06
        s = Sprite(*pixelate(spin.rgb, spin.al, sc)) if sc < 1 else spin
        s = s if i % 2 else s.flip()
        bottom = int(H - 6 - i * 3)
        outline_glow(c, s, cx, bottom, (255, 140, 200), r=1)
        paste(c, s, cx, bottom, mode="sil")
        sparkles(c, 10, t)
        frames.append(c)
    # 6. the spin: glowing silhouette, flipping each frame, ribbons wrapping him
    for t in range(33, 41):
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
    # 7. NEW: the costume, piece by piece, in close-ups, each wiping in from silhouette to colour
    #    with a line of sparkles: the gloves (left to right), the boots (bottom up), the bow and its
    #    brooch (a glint), the tiara (a glint)
    for i in range(8):
        t = 41 + i
        c = new(t, burst=True)
        zoom_lines(c, cx, 75, t)
        wipe(c, gloves, cx, 135, min(1.0, (i + 1) / 6), axis="right")
        sparkles(c, 6, t)
        frames.append(c)
    for i in range(8):
        t = 49 + i
        c = new(t, burst=True)
        zoom_lines(c, cx, 75, t)
        wipe(c, boots, cx, H - 4, min(1.0, (i + 1) / 6), axis="up")
        sparkles(c, 6, t)
        frames.append(c)
    bw, bh = bow.size
    for i in range(6):
        t = 57 + i
        c = new(t, burst=True)
        zoom_lines(c, cx, 75, t)
        x0, y0 = paste(c, bow, cx, H - 4, mode="sil" if i < 1 else "color")
        if i >= 1:
            gx, gy = x0 + bw // 2, y0 + int(bh * 0.52)
            sparkle(c, gx, gy, 0, (255, 255, 255))
            if i in (2, 3):
                watch_face(c, gx, gy, t, r=5)
        if i == 1:
            flash(c, 0.4)
        frames.append(c)
    fw, fh = face.size
    for i in range(6):
        t = 63 + i
        c = new(t, burst=True)
        zoom_lines(c, cx, 75, t)
        x0, y0 = paste(c, face, cx, H - 4, mode="sil" if i < 1 else "color")
        if i >= 1:
            sparkle(c, x0 + int(fw * 0.42) + (i % 3) * 3, y0 + int(fh * 0.30), 0, (255, 255, 255))
        if i == 1:
            flash(c, 0.4)
        frames.append(c)
    # 8. the whole costume forms from the boots up (reach pose), a line of sparkles at the edge
    rh = reach.size[1]
    for i, t in enumerate(range(69, 75)):
        c = new(t, beam=0.6)
        edge = int(rh * (1 - (i + 1) / 6))
        outline_glow(c, reach, cx, FLOOR, (255, 140, 200), r=2)
        paste(c, reach, cx, FLOOR, mode="sil", reveal_from=edge)
        y = FLOOR - rh + edge
        for xx in range(cx - 34, cx + 35, 6):
            sparkle(c, xx + (i * 3) % 6, y, rng.choice([1, 2]), (255, 250, 200))
        sparkles(c, 8, t)
        frames.append(c)
    # 9. NEW: he turns his back, arms out, and looks over his shoulder; hair and ribbons flying
    for i in range(8):
        t = 75 + i
        c = new(t, beam=0.5)
        ribbon(c, cx, 30, FLOOR, t * 0.9, (255, 120, 190), amp=60, width=3, front=False)
        paste(c, back, cx + (i % 2), FLOOR)
        ribbon(c, cx, 30, FLOOR, t * 0.9, (255, 120, 190), amp=60, width=3, front=True)
        if i >= 4:
            sparkle(c, cx + 6, FLOOR - back.size[1] + 14, 0, (255, 255, 255))
        sparkles(c, 8, t)
        frames.append(c)
    # 10. NEW: three comic panels slam in one by one: pointing, arms crossed, ready
    boxes = [(4, 4, 88, 146), (88, 4, 172, 146), (172, 4, 252, 146)]
    poses3 = [point, cross, pose]
    for i in range(12):
        t = 83 + i
        c = new(t, burst=True)
        c[:] = (c.astype(float) * 0.5).astype(np.uint8)
        for k3 in range(3):
            if i >= k3 * 3:
                bx = boxes[k3]

                def fill(k3=k3, bx=bx, t=t):
                    p = new(t + k3 * 5, burst=True)
                    paste(p, poses3[k3], (bx[0] + bx[2]) // 2, bx[3] + 22)
                    return p
                panel(c, bx, fill)
                if i == k3 * 3:
                    shake(c, 2, 0)
                    flash(c, 0.35)
        sparkles(c, 6, t)
        frames.append(c)
    # 11. NEW: the heroic landing: he drops from the top of the screen onto one knee, a shockwave
    #     ring and dust across the floor, the screen shakes
    kh = kneel.size[1]
    drops = [-60, 10, 70, FLOOR]
    for i in range(10):
        t = 95 + i
        c = new(t, beam=0.3)
        bottom = drops[i] if i < len(drops) else FLOOR
        if i >= 3:
            rings(c, cx, FLOOR, i - 3, (255, 255, 255), n=2, speed=22)
            for d in range(-70, 71, 9):
                for kk in range(2):
                    x, y = cx + d + (i * 5 % 7), FLOOR - 2 - kk - abs(d) // 20 + (i - 3)
                    if 0 <= x < W and 0 <= y < H and abs(d) > 10:
                        c[y, x] = (240, 220, 235)
        paste(c, kneel, cx, bottom if bottom < FLOOR else FLOOR, mode="color" if i >= 3 else "sil")
        if i == 3:
            flash(c, 0.6)
        if i in (3, 4, 5):
            shake(c, (-3, 3, -1)[i - 3], (2, -2, 1)[i - 3])
        frames.append(c)
    # 12. the pose: starburst, wink sparkle, MASKED MINION! slams in big and settles
    pw, ph = pose.size
    for i in range(18):
        t = 105 + i
        c = new(t, burst=True)
        if i == 0:
            flash(c, 0.6)
        sparkles(c, 10, t)
        x0, y0 = paste(c, pose, cx, FLOOR)
        if i % 4 in (1, 2):
            sparkle(c, x0 + int(pw * 0.60), y0 + int(ph * 0.10), 0, (255, 255, 255))
        if i >= 3:
            sz = {3: 28, 4: 22, 5: 18}.get(i, 16)
            text(c, "MASKED", 6 if i > 5 else 2, sz)
            text(c, "MINION!", 128 if i > 5 else 150 - sz - 4, sz)
            if i in (3, 4):
                shake(c, 2 if i == 3 else -2, 1)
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
