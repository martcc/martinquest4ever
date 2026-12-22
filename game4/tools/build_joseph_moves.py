"""Pixel art for Joseph's moves (PRAY, GLIZZY BASH, RIZZ). Alpha is 0 or 255 only, no background.

  assets/fx/icon_heart.png      13 x 13  RIZZ: sits beside the turn triangle with turns left
  assets/fx/icon_shield.png     13 x 13  prayer for ENDURANCE (+10% DEFENSE)
  assets/fx/icon_explosion.png  13 x 13  prayer for STRENGTH (+0.1 ATTACK / INTELLECT multiplier)
  assets/fx/star_david.png      25 x 25  the blessing: spins over the target, sinks in, flash
  assets/fx/fx_glow.png         4 frames of 21 x 21: the glow on the glizzy while he prays

The kneel, bash and flex poses are stand-ins built from his existing frames in battle.gd until
real poses are cut from video.

    python3 tools/build_joseph_moves.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
FX = ROOT / "assets/fx"
OUT = (24, 18, 16)


def canvas(w: int, h: int) -> np.ndarray:
    return np.zeros((h, w, 4), np.uint8)


def put(img, x, y, col):
    if 0 <= x < img.shape[1] and 0 <= y < img.shape[0]:
        img[y, x, :3] = col
        img[y, x, 3] = 255


def outline(img: np.ndarray, col=OUT) -> np.ndarray:
    """A 1 px dark outline around everything drawn (4-neighbours)."""
    a = img[..., 3] > 0
    ring = np.zeros_like(a)
    ring[1:, :] |= a[:-1, :]
    ring[:-1, :] |= a[1:, :]
    ring[:, 1:] |= a[:, :-1]
    ring[:, :-1] |= a[:, 1:]
    ring &= ~a
    img[ring, :3] = col
    img[ring, 3] = 255
    return img


def from_mask(rows: list[str], pal: dict) -> np.ndarray:
    h, w = len(rows), len(rows[0])
    img = canvas(w, h)
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch in pal:
                put(img, x, y, pal[ch])
    return img


HEART = [
    ".............",
    ".............",
    "..rrr...rrr..",
    ".rhhrr.rrrrr.",
    ".rhrrrrrrrrr.",
    ".rrrrrrrrrrr.",
    ".rrrrrrrrrrd.",
    "..rrrrrrrrd..",
    "...rrrrrrd...",
    "....rrrrd....",
    ".....rrd.....",
    "......d......",
    ".............",
]
SHIELD = [
    ".............",
    ".sssssssssss.",
    ".shhbbbbbbbs.",
    ".shbbbbbbbbs.",
    ".sbbbyyybbbs.",
    ".sbbyyyyybbs.",
    ".sbbbyyybbbs.",
    "..sbbbbbbbs..",
    "..sbbbbbbbs..",
    "...sbbbbbs...",
    "....sbbbs....",
    ".....sss.....",
    ".............",
]
BOOM = [
    "......y......",
    ".y...yoy...y.",
    "..yy.yoy.yy..",
    "..yooyooyooy.",
    "...yooooooy..",
    ".yyoowwwooyy.",
    "yoooowwwoooy.",
    ".yyoowwwooyy.",
    "...yooooooy..",
    "..yooyooyooy.",
    "..yy.yoy.yy..",
    ".y...yoy...y.",
    "......y......",
]


def _line(m: np.ndarray, x0: int, y0: int, x1: int, y1: int) -> None:
    """Bresenham line, 1 px."""
    dx, dy = abs(x1 - x0), -abs(y1 - y0)
    sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
    err = dx + dy
    while True:
        m[y0, x0] = True
        if x0 == x1 and y0 == y1:
            return
        e2 = 2 * err
        if e2 >= dy:
            err += dy
            x0 += sx
        if e2 <= dx:
            err += dx
            y0 += sy


def star_of_david(size=25) -> np.ndarray:
    """Two interlocked triangles drawn as 2 px gold lines, hollow in the middle."""
    img = canvas(size, size)
    up = [(12, 1), (23, 19), (1, 19)]
    down = [(12, 23), (1, 5), (23, 5)]
    m = np.zeros((size, size), bool)
    for tri in (up, down):
        for i in range(3):
            (x0, y0), (x1, y1) = tri[i], tri[(i + 1) % 3]
            _line(m, x0, y0, x1, y1)
    thick = m.copy()
    thick[1:, :] |= m[:-1, :]          # 2 px tall lines
    img[thick, :3] = (236, 186, 60)
    img[m, :3] = (255, 240, 160)       # bright top row of each line
    img[thick, 3] = 255
    return outline(img, (90, 60, 20))


def glow_frames() -> np.ndarray:
    """A soft holy glow, 4 frames pulsing (rings of light, dithered)."""
    s = 21
    out = canvas(s * 4, s)
    bayer = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
    yy, xx = np.mgrid[0:s, 0:s]
    d = np.hypot(xx - 10, yy - 10)
    pal = [(255, 214, 90), (255, 236, 150), (255, 252, 225)]
    for f, rad in enumerate([6.0, 8.0, 9.5, 8.0]):
        fr = canvas(s, s)
        v = 1.0 - d / rad + bayer[yy % 4, xx % 4] * 0.45 - 0.2
        for i, col in enumerate(pal):
            m = v > i * 0.33
            fr[m, :3] = col
            fr[m, 3] = 255
        out[:, f * s:(f + 1) * s] = fr
    return out


def main() -> None:
    FX.mkdir(parents=True, exist_ok=True)
    heart = outline(from_mask(HEART, {"r": (226, 54, 84), "h": (255, 170, 190), "d": (150, 24, 50)}))
    shield = outline(from_mask(SHIELD, {"s": (200, 204, 214), "h": (240, 244, 250), "b": (52, 96, 190), "y": (250, 214, 90)}))
    boom = outline(from_mask(BOOM, {"y": (250, 200, 60), "o": (240, 110, 30), "w": (255, 246, 210)}))
    for name, img in [("icon_heart", heart), ("icon_shield", shield), ("icon_explosion", boom),
                      ("star_david", star_of_david()), ("fx_glow", glow_frames())]:
        Image.fromarray(img).save(FX / f"{name}.png")
        print(name, img.shape[1], "x", img.shape[0])


if __name__ == "__main__":
    main()
