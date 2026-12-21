"""Ben's SHADOW BACKSHOT strip: he melts into his shadow and sinks into it.

Built from frame 0 of ben_attack.png (his ready stance), so the last rise frame lines up with the
stab. 176 x 100 frames, facing right, feet on y=97 like the attack strip. Alpha is 0 or 255 only.

  0-6  sink: shadow climbs up from his feet, then he sinks into the pool
  7-8  the pool on its own (loops while it slides across the floor)

The battle plays 0-6 forwards to go under, 7-8 while moving, and 0-6 backwards to come up.

    python3 tools/build_shadow_backshot.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets/party/ben_attack.png"
OUT = ROOT / "assets/party/ben_shadow.png"
W, H, FEET = 176, 100, 97

SHADOW = np.array([22, 14, 34], np.uint8)      # near-black violet
SHADOW_HI = np.array([58, 36, 86], np.uint8)   # rim / wisp highlight
POOL = np.array([12, 8, 20], np.uint8)

# 4x4 Bayer matrix for the dithered edge of the shadow as it climbs.
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


def base() -> np.ndarray:
    return np.array(Image.open(SRC).convert("RGBA"))[:, 0:W].copy()


def shade(img: np.ndarray, level: float) -> np.ndarray:
    """Turns the figure into shadow from the feet up. level 0 = none, 1 = all of him."""
    out = img.copy()
    a = img[:, :, 3] > 0
    ys = np.nonzero(a)[0]
    top, bot = ys.min(), ys.max()
    line = bot + 1 - level * (bot - top + 14)   # the shadow's front, moving up
    yy, xx = np.mgrid[0:H, 0:W]
    edge = (yy - line) / 10.0 + BAYER[yy % 4, xx % 4] * 0.0
    dither = (yy > line - 6) & ((yy - (line - 6)) / 6.0 > BAYER[yy % 4, xx % 4])
    mask = a & ((yy >= line) | dither)
    out[mask, :3] = SHADOW
    # one-pixel purple rim on the shadowed part's outline, so he still reads on dark floors
    rim = mask & ~(np.roll(a, 1, 1) & np.roll(a, -1, 1) & np.roll(a, 1, 0) & np.roll(a, -1, 0))
    out[rim, :3] = SHADOW_HI
    return out


def sink(img: np.ndarray, amount: float) -> np.ndarray:
    """Moves the figure down into the floor and cuts off what is below the feet line."""
    a = img[:, :, 3] > 0
    ys = np.nonzero(a)[0]
    d = int(round(amount * (FEET - ys.min() + 1)))
    out = np.zeros_like(img)
    if d < H:
        out[d:] = img[: H - d]
    out[FEET + 1 :] = 0
    return out


def pool(img: np.ndarray, width: int, phase: int = 0) -> np.ndarray:
    """Draws the shadow pool (an ellipse on the floor) under everything else."""
    if width <= 0:
        return img
    out = np.zeros_like(img)
    cx = 90  # under his feet in the ready stance
    hh = max(2, width // 14)
    yy, xx = np.mgrid[0:H, 0:W]
    e = ((xx - cx) / (width / 2)) ** 2 + ((yy - FEET) / hh) ** 2
    inside = e <= 1.0
    out[inside, :3] = POOL
    out[inside, 3] = 255
    ring = inside & (e > 0.62)
    # the rim shimmers: a few highlight pixels that move with the phase
    shimmer = ring & (((xx + phase * 3) // 3) % 3 == 0)
    out[shimmer, :3] = SHADOW_HI
    fig = img[:, :, 3] > 0
    out[fig] = img[fig]
    return out


def wisps(img: np.ndarray, n: int, rise: int, seed: int) -> np.ndarray:
    """Little shadow flecks drifting up off the pool."""
    out = img.copy()
    rng = np.random.default_rng(seed)
    for _ in range(n):
        x = int(rng.integers(74, 108))
        y = int(FEET - 3 - rng.integers(0, 10) - rise)
        size = int(rng.integers(1, 3))
        if 0 <= y < H - size:
            out[y : y + size, x : x + size, :3] = SHADOW_HI if rng.random() < 0.5 else SHADOW
            out[y : y + size, x : x + size, 3] = 255
    return out


def build() -> list[np.ndarray]:
    b = base()
    frames = [
        pool(shade(b, 0.12), 22),
        pool(shade(b, 0.40), 34),
        pool(shade(b, 0.72), 42),
        pool(shade(b, 1.00), 48),
        wisps(pool(sink(shade(b, 1.0), 0.33), 50), 4, 6, 1),
        wisps(pool(sink(shade(b, 1.0), 0.70), 50), 6, 12, 2),
        wisps(pool(np.zeros_like(b), 48), 5, 20, 3),
        pool(np.zeros_like(b), 46, 0),
        pool(np.zeros_like(b), 46, 1),
    ]
    for f in frames:
        f[:, :, 3] = np.where(f[:, :, 3] > 0, 255, 0)  # binary alpha
        f[f[:, :, 3] == 0, :3] = 0
    return frames


def main() -> None:
    frames = build()
    sheet = np.concatenate(frames, axis=1)
    Image.fromarray(sheet, "RGBA").save(OUT)
    print(OUT, sheet.shape)


if __name__ == "__main__":
    main()
