"""Sanjeev's spells: FIREBALL (charged like a kamehameha, then thrown) and CRACKLE (lightning over
every enemy). Everything is pixel art with alpha 0 or 255 only.

Strips for Sanjeev, 176 x 100 frames, facing right, feet on y=97 (same as his attack strip):
  sanjeev_fireball.png  0 ready  1-4 charging (3-4 loop while it grows)  5 thrust (fireball leaves
                        his hand, at HAND_RELEASE)  6 follow-through
  sanjeev_crackle.png   0-1 wand up  2-4 sparks crackle round the wand tip (loop)  5 wand down

Effects (drawn by the battle at the same 2.75 px scale as the characters):
  fx_fireball.png       24 x 16, 2 frames: the flying fireball, flames trailing left
  fx_explosion.png      40 x 40, 6 frames: flash, fireball, smoke, gone
  fx_crackle.png        160 x 168, 6 frames: lightning over the whole enemy side, from the top of
                        the screen. Placed with its top-left at stage (560, 0) it strikes the
                        three enemy spots.

    python3 tools/build_sanjeev_spells.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
PARTY = ROOT / "assets/party"
FX = ROOT / "assets/fx"
W, H = 176, 100
HAND_CHARGE = (104, 57)   # where the ball sits in his hand while charging
HAND_RELEASE = (128, 40)  # fingertips on the thrust frame

# fire palette, dark to light
FIRE = [(120, 20, 10), (200, 50, 10), (245, 120, 20), (255, 200, 60), (255, 245, 200)]
# lightning palette
BOLT = [(40, 60, 160), (90, 150, 255), (180, 220, 255), (255, 255, 255)]
SMOKE = [(70, 64, 70), (110, 102, 108)]
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


def blank(w: int, h: int) -> np.ndarray:
    return np.zeros((h, w, 4), np.uint8)


def px(img: np.ndarray, x: int, y: int, col) -> None:
    if 0 <= x < img.shape[1] and 0 <= y < img.shape[0]:
        img[y, x, :3] = col
        img[y, x, 3] = 255


def ball(img: np.ndarray, cx: float, cy: float, r: float, phase: int = 0, pal=FIRE) -> None:
    """A glowing ball: bands from the rim (dark) to the core (white), ragged with dither."""
    h, w = img.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.hypot(xx - cx, yy - cy) / max(r, 0.5)
    jitter = BAYER[(yy + phase) % 4, (xx + phase) % 4] * 0.35
    d = d + jitter - 0.15
    bands = len(pal)
    for i, col in enumerate(pal):
        m = d <= 1.0 - i / bands
        img[m, :3] = col
        img[m, 3] = 255


def under(fig: np.ndarray, fx: np.ndarray) -> np.ndarray:
    """fig drawn over fx."""
    out = fx.copy()
    m = fig[:, :, 3] > 0
    out[m] = fig[m]
    return out


def over(fig: np.ndarray, fx: np.ndarray) -> np.ndarray:
    out = fig.copy()
    m = fx[:, :, 3] > 0
    out[m] = fx[m]
    return out


def outline(fig: np.ndarray, col, phase: int) -> np.ndarray:
    """A flickering 1 px aura round the figure (every other pixel, shifting with phase)."""
    a = fig[:, :, 3] > 0
    grow = a.copy()
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        grow |= np.roll(np.roll(a, dy, 0), dx, 1)
    ring = grow & ~a
    yy, xx = np.mgrid[0:H, 0:W]
    ring &= ((xx + yy + phase) % 3) != 0
    out = fig.copy()
    out[ring, :3] = col
    out[ring, 3] = 255
    return out


def cast_frame(i: int) -> np.ndarray:
    src = np.array(Image.open(PARTY / "sanjeev_cast.png").convert("RGBA"))
    f = blank(W, H)
    f[:, 40:136] = src[:, i * 96 : (i + 1) * 96]
    return f


def attack_frame(i: int) -> np.ndarray:
    src = np.array(Image.open(PARTY / "sanjeev_attack.png").convert("RGBA"))
    return src[:, i * W : (i + 1) * W].copy()


def sparks_in(img: np.ndarray, cx: int, cy: int, n: int, dist: int, seed: int, pal) -> None:
    """Little embers being pulled in toward the ball (or crackling round the wand)."""
    rng = np.random.default_rng(seed)
    for _ in range(n):
        ang = rng.uniform(0, 2 * np.pi)
        r = rng.uniform(dist * 0.6, dist)
        x, y = int(cx + np.cos(ang) * r), int(cy + np.sin(ang) * r)
        px(img, x, y, pal[int(rng.integers(2, len(pal)))])
        # a short streak pointing at the centre
        px(img, int(cx + np.cos(ang) * (r - 1.5)), int(cy + np.sin(ang) * (r - 1.5)), pal[1])


def fireball_strip() -> list[np.ndarray]:
    cx, cy = HAND_CHARGE
    frames = []
    f = cast_frame(0)
    frames.append(f)
    for k, (r, n) in enumerate([(2.5, 5), (4.5, 8), (7.0, 12), (8.5, 14)]):
        fig = cast_frame(1)
        if k >= 2:
            fig = outline(fig, FIRE[2] if k == 2 else FIRE[3], k)
        fx = blank(W, H)
        ball(fx, cx, cy, r, phase=k)
        sparks_in(fx, cx, cy, n, 8 + 2 * k, seed=10 + k, pal=FIRE)
        frames.append(over(fig, fx))
    # thrust: a burst at the fingertips as the ball leaves
    fig = attack_frame(2)
    fx = blank(W, H)
    hx, hy = HAND_RELEASE
    for ang in np.linspace(0, 2 * np.pi, 10, endpoint=False):
        for r in (3, 4, 5):
            px(fx, int(hx + 2 + np.cos(ang) * r), int(hy + np.sin(ang) * r * 0.7), FIRE[3] if r < 5 else FIRE[2])
    ball(fx, hx + 2, hy, 2.5, pal=FIRE[2:])
    frames.append(over(fig, fx))
    frames.append(attack_frame(3))
    return frames


def wand_tip(fig: np.ndarray) -> tuple[int, int]:
    a = fig[:, :, 3] > 0
    ys, xs = np.nonzero(a)
    i = xs.argmax()
    return int(xs[i]), int(ys[i])


def line(img: np.ndarray, x0, y0, x1, y1, col) -> None:
    n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
    for i in range(n + 1):
        t = i / n
        px(img, int(round(x0 + (x1 - x0) * t)), int(round(y0 + (y1 - y0) * t)), col)


def arc(img: np.ndarray, x0, y0, x1, y1, rng, col, rough=2.0) -> None:
    """A jagged, unbroken line: kinks every few pixels, joined with straight segments."""
    n = max(1, int(np.hypot(x1 - x0, y1 - y0) / 3))
    pts = [(x0, y0)]
    for i in range(1, n):
        t = i / n
        pts.append((x0 + (x1 - x0) * t + rng.uniform(-rough, rough), y0 + (y1 - y0) * t + rng.uniform(-rough, rough)))
    pts.append((x1, y1))
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        line(img, ax, ay, bx, by, col)


def crackle_strip() -> list[np.ndarray]:
    frames = [cast_frame(2), cast_frame(3)]
    for k in range(3):
        fig = cast_frame(3)
        tx, ty = wand_tip(fig)
        fx = blank(W, H)
        rng = np.random.default_rng(40 + k)
        for _ in range(4 + k):
            ang = rng.uniform(0, 2 * np.pi)
            r = rng.uniform(5, 10)
            arc(fx, tx, ty, tx + np.cos(ang) * r, ty + np.sin(ang) * r, rng, BOLT[2 + (k % 2)], 1.2)
        ball(fx, tx, ty, 2.5 + k % 2, phase=k, pal=BOLT[1:])
        frames.append(outline(over(fig, fx), BOLT[1], k) if k == 2 else over(fig, fx))
    frames.append(cast_frame(1))
    return frames


def fx_fireball() -> list[np.ndarray]:
    out = []
    for k in range(2):
        f = blank(24, 16)
        rng = np.random.default_rng(70 + k)
        # tail: flame tongues trailing to the left
        for y in range(4, 12):
            length = int(10 - abs(y - 8) * 1.6 + rng.integers(-1, 2))
            for x in range(max(0, 14 - length), 14):
                t = (14 - x) / max(length, 1)
                px(f, x, y, FIRE[2] if t < 0.4 else FIRE[1] if t < 0.75 else FIRE[0])
        ball(f, 16, 8, 7.5, phase=k)
        out.append(f)
    return out


def fx_explosion() -> list[np.ndarray]:
    out = []
    S = 40
    c = S / 2
    for k, (r, kind) in enumerate([(5, "flash"), (10, "fire"), (15, "fire"), (17, "smoke"), (18, "thin"), (19, "gone")]):
        f = blank(S, S)
        if kind == "flash":
            ball(f, c, c, r, pal=FIRE[3:])
        elif kind == "fire":
            ball(f, c, c, r, phase=k)
            # chunks flung outward
            rng = np.random.default_rng(80 + k)
            for _ in range(10):
                ang = rng.uniform(0, 2 * np.pi)
                d = r + rng.uniform(1, 4)
                px(f, int(c + np.cos(ang) * d), int(c + np.sin(ang) * d), FIRE[int(rng.integers(1, 4))])
        else:
            # smoke: grey puffs drifting up and out, thinning with dither
            keep = {"smoke": 1.0, "thin": 0.55, "gone": 0.2}[kind]
            rise = (k - 3) * 3
            yy, xx = np.mgrid[0:S, 0:S]
            for i, ang in enumerate(np.linspace(0, 2 * np.pi, 7, endpoint=False)):
                d = 6 + (k - 3) * 3
                pcx, pcy = c + np.cos(ang + 0.4) * d, c + np.sin(ang + 0.4) * d * 0.8 - rise
                pr = 5.5 - (k - 3) * 1.2
                m = (np.hypot(xx - pcx, yy - pcy) <= pr) & (BAYER[yy % 4, xx % 4] < keep)
                f[m, :3] = SMOKE[1] if i % 2 else SMOKE[0]
                f[m, 3] = 255
            if kind == "smoke":
                ball(f, c, c, 5, pal=FIRE[1:3])
        out.append(f)
    return out


CRACKLE_W, CRACKLE_H = 160, 168
# enemy spots (stage px) -> crackle frame px: x' = (x - 560) / 2.75, ground y' = y / 2.75
STRIKES = [((650 - 560) / 2.75, 452 / 2.75), ((790 - 560) / 2.75, 410 / 2.75),
           ((915 - 560) / 2.75, 372 / 2.75)]


def bolt(img, x_top, x_bot, y_bot, rng, thick: bool) -> None:
    """A forked bolt from the top of the frame down to (x_bot, y_bot)."""
    pts = [(x_top, 0.0)]
    steps = 9
    for i in range(1, steps):
        t = i / steps
        pts.append((x_top + (x_bot - x_top) * t + rng.uniform(-6, 6), y_bot * t))
    pts.append((x_bot, y_bot))
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        if thick:
            for dx in (-1, 1):
                arc(img, x0 + dx, y0, x1 + dx, y1, rng, BOLT[1], 0.3)
        arc(img, x0, y0, x1, y1, rng, BOLT[3] if thick else BOLT[2], 0.3)
    # forks
    for (x0, y0) in pts[2:-1:2]:
        x1 = x0 + rng.uniform(-14, 14)
        arc(img, x0, y0, x1, y0 + rng.uniform(6, 14), rng, BOLT[2], 1.0)


def fx_crackle() -> list[np.ndarray]:
    out = []
    for k in range(6):
        f = blank(CRACKLE_W, CRACKLE_H)
        rng = np.random.default_rng(100 + k)
        if k == 0:
            # the sky charges: sparks scattered over the top of the area
            for _ in range(40):
                px(f, int(rng.integers(0, CRACKLE_W)), int(rng.integers(0, 40)), BOLT[int(rng.integers(1, 4))])
        elif k in (1, 2, 3):
            # strikes on every enemy spot, plus extra bolts filling the gaps
            for sx, sy in STRIKES:
                bolt(f, sx + rng.uniform(-10, 10), sx, sy - 4, rng, thick=True)
                # impact splash on the ground
                for ang in np.linspace(np.pi, 2 * np.pi, 7):
                    arc(f, sx, sy - 4, sx + np.cos(ang) * 7, sy - 4 + np.sin(ang) * 4, rng, BOLT[2], 0.8)
            for _ in range(2 + k):
                x = rng.uniform(5, CRACKLE_W - 5)
                bolt(f, x, x + rng.uniform(-12, 12), rng.uniform(110, 160), rng, thick=False)
            if k == 2:
                # the big flash: arcs jumping between the enemies across the whole area
                for (ax, ay), (bx, by) in zip(STRIKES, STRIKES[1:]):
                    arc(f, ax, ay - 30, bx, by - 30, rng, BOLT[3], 4.0)
                    arc(f, ax, ay - 20, bx, by - 22, rng, BOLT[2], 4.0)
        else:
            # it fades: crackles left on the floor round each enemy
            for sx, sy in STRIKES:
                for _ in range(4 if k == 4 else 2):
                    x0, y0 = sx + rng.uniform(-14, 14), sy - rng.uniform(2, 30)
                    arc(f, x0, y0, x0 + rng.uniform(-6, 6), y0 + rng.uniform(-6, 6), rng, BOLT[2 if k == 4 else 1], 1.5)
        out.append(f)
    return out


def save(frames: list[np.ndarray], path: Path) -> None:
    for f in frames:
        f[:, :, 3] = np.where(f[:, :, 3] > 0, 255, 0)
        f[f[:, :, 3] == 0, :3] = 0
    path.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(np.concatenate(frames, axis=1), "RGBA").save(path)
    print(path, len(frames), "frames")


def main() -> None:
    save(fireball_strip(), PARTY / "sanjeev_fireball.png")
    save(crackle_strip(), PARTY / "sanjeev_crackle.png")
    save(fx_fireball(), FX / "fx_fireball.png")
    save(fx_explosion(), FX / "fx_explosion.png")
    save(fx_crackle(), FX / "fx_crackle.png")


if __name__ == "__main__":
    main()
