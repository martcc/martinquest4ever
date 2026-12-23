"""Volleyball art for the gym: a shaded, paneled volleyball (8-frame spin, for Mabel and Kevius's
passing) and the ball cart full of them that stands by the bleachers.

Both are drawn at 2 world px per pixel (between the background's 4 and the cast's 2.75), with
hard edges only: every pixel is either fully opaque or fully clear.

  assets/gssm/volleyball.png   8 frames of 16x16, side by side (a spin)
  assets/gssm/ball_cart.png    the cart, 72x84, casters on the bottom row
"""
import math
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "gssm"

WHITE = np.array([238, 236, 226])
BLUE = np.array([30, 70, 170])
GOLD = np.array([236, 190, 40])
SEAM = np.array([70, 66, 70])
LIGHT = np.array([-0.55, -0.65, 0.52]); LIGHT /= np.linalg.norm(LIGHT)


def rot(a, b):
    ca, sa, cb, sb = math.cos(a), math.sin(a), math.cos(b), math.sin(b)
    rx = np.array([[1, 0, 0], [0, ca, -sa], [0, sa, ca]])
    ry = np.array([[cb, 0, sb], [0, 1, 0], [-sb, 0, cb]])
    return ry @ rx


def ball(d: int, spin: float, tilt=0.5, ss=6, palette=(WHITE, BLUE, GOLD)) -> np.ndarray:
    """RGBA image of a d-px volleyball. Six faces of three curved strips each (the real panel
    layout), lit from the upper left, with a soft dark rim and a specular glint."""
    n = d * ss
    yy, xx = np.mgrid[0:n, 0:n]
    x = (xx + 0.5) / n * 2 - 1
    y = (yy + 0.5) / n * 2 - 1
    r2 = x * x + y * y
    inside = r2 <= 1.0
    z = np.sqrt(np.clip(1 - r2, 0, 1))
    N = np.stack([x, y, z], -1)
    M = rot(tilt, spin)
    P = N @ M                                    # point on the ball in its own frame
    ax = np.abs(P)
    face = np.argmax(ax, -1)                     # which cube face
    col = np.zeros(x.shape + (3,))
    seam = np.zeros(x.shape, bool)
    for f in range(3):
        m = face == f
        # strips run along the next axis on one pair of faces, the one after on the other
        u_axis = (f + 1) % 3 if f != 1 else (f + 2) % 3
        u = P[..., u_axis] / np.maximum(ax[..., f], 1e-6)          # -1..1 across the face
        k = np.clip(((u + 1) / 2 * 3).astype(int), 0, 2)
        frac = (u + 1) / 2 * 3 - k
        for s in range(3):
            c = palette[(s + f) % 3]
            col[m & (k == s)] = c
        seam |= m & ((frac < 0.07) | (frac > 0.93))
        # face borders
        other = [a for a in range(3) if a != f]
        for a in other:
            seam |= m & (ax[..., a] / np.maximum(ax[..., f], 1e-6) > 0.95)
    col[seam] = SEAM
    lam = np.clip(N @ LIGHT, 0, 1)
    shade = 0.38 + 0.72 * lam
    rim = 1 - 0.35 * (1 - z) ** 3
    col = col * (shade * rim)[..., None]
    H = LIGHT + np.array([0, 0, 1.0]); H /= np.linalg.norm(H)
    spec = np.clip(N @ H, 0, 1) ** 40
    col = col + 255 * 0.55 * spec[..., None]
    col = np.clip(col, 0, 255)
    img = np.zeros((n, n, 4))
    img[..., :3] = col
    img[..., 3] = inside * 255.0
    # down-sample: average colour of covered sub-pixels, then a hard alpha
    img = img.reshape(d, ss, d, ss, 4)
    a = img[..., 3].mean(axis=(1, 3))
    rgb = (img[..., :3] * img[..., 3:4]).sum(axis=(1, 3)) / np.maximum(img[..., 3].sum(axis=(1, 3)), 1e-6)[..., None]
    out = np.zeros((d, d, 4), np.uint8)
    keep = a >= 128
    out[..., :3] = np.clip(rgb, 0, 255).astype(np.uint8)
    out[..., 3] = np.where(keep, 255, 0)
    out[~keep, :3] = 0
    return out


def outline(img: np.ndarray, color=(18, 16, 22)) -> np.ndarray:
    """A 1-px dark line around the shape so it reads against the gym wall."""
    a = img[..., 3] > 0
    grow = a.copy()
    grow[1:] |= a[:-1]; grow[:-1] |= a[1:]; grow[:, 1:] |= a[:, :-1]; grow[:, :-1] |= a[:, 1:]
    edge = grow & ~a
    out = img.copy()
    out[edge, :3] = color
    out[edge, 3] = 255
    return out


def paste(dst, src, x, y):
    h, w = src.shape[:2]
    m = src[..., 3] > 0
    dst[y:y + h, x:x + w][m] = src[m]


def build_ball():
    D = 16
    frames = []
    for i in range(8):
        b = np.zeros((D, D, 4), np.uint8)
        paste(b, ball(D - 2, i * math.pi / 4), 1, 1)
        frames.append(outline(b))
    sheet = np.concatenate(frames, 1)
    Image.fromarray(sheet, "RGBA").save(OUT / "volleyball.png")


def build_cart():
    W, H = 72, 84
    im = np.zeros((H, W, 4), np.uint8)

    def rect(x0, y0, x1, y1, c):
        im[y0:y1, x0:x1, :3] = c
        im[y0:y1, x0:x1, 3] = 255

    rect(2, 24, 70, 64, np.array([36, 36, 44]))   # the basket's shadowy inside, behind the balls
    # balls, back row first: the basket holds them from y 24 down to 62, some poke over the rim
    rng = np.random.default_rng(7)
    spots = [(6, 44), (20, 46), (34, 45), (48, 44), (55, 47),
             (12, 34), (26, 33), (40, 34), (54, 33),
             (4, 22), (18, 18), (32, 20), (46, 17), (55, 23),
             (25, 7), (40, 8)]
    for i, (bx, by) in enumerate(spots):
        d = 15 if i < 9 else 14
        pal = (WHITE, BLUE, GOLD) if i % 3 else (WHITE, np.array([40, 60, 150]), np.array([235, 235, 225]))
        b = ball(d, rng.uniform(0, 6.3), rng.uniform(0, 3.1), palette=pal)
        paste(im, outline(np.pad(b, ((1, 1), (1, 1), (0, 0)))), bx, by)
    # basket: chrome frame and a wire mesh in front of the lower balls
    STEEL = np.array([176, 184, 196]); STEEL_HI = np.array([236, 240, 246]); STEEL_LO = np.array([92, 98, 110])
    top, bot = 24, 64
    def wire(y, x):
        if im[y, x, 3]:
            im[y, x, :3] = (im[y, x, :3] * 0.35 + STEEL * 0.65).astype(np.uint8)
        else:
            im[y, x, :3] = STEEL_LO
            im[y, x, 3] = 255
    for x in range(7, 68, 6):                       # vertical wires
        for y in range(top, bot):
            wire(y, x)
    for y in range(top + 7, bot, 8):                # horizontal wires
        for x in range(2, 70):
            wire(y, x)
    rect(1, top - 1, 71, top + 2, STEEL)            # top rail
    rect(1, top - 1, 71, top, STEEL_HI)
    rect(1, bot, 71, bot + 3, STEEL)                # bottom rail
    rect(1, bot, 71, bot + 1, STEEL_HI)
    for x in (1, 68):                               # corner posts
        rect(x, top - 1, x + 3, bot + 10, STEEL)
        rect(x, top - 1, x + 1, bot + 10, STEEL_HI)
    rect(1, bot + 8, 71, bot + 10, STEEL_LO)       # base
    # casters
    for cx in (3, 66):
        rect(cx - 1, bot + 10, cx + 3, bot + 12, STEEL_LO)
        rect(cx - 2, bot + 12, cx + 5, bot + 18, np.array([26, 26, 30]))
        rect(cx, bot + 13, cx + 3, bot + 15, np.array([90, 90, 96]))
    im = outline(np.pad(im, ((1, 1), (1, 1), (0, 0))))[: H, : W]
    Image.fromarray(im, "RGBA").save(OUT / "ball_cart.png")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    build_ball()
    build_cart()
    print("wrote volleyball.png, ball_cart.png")
