"""VISOR LASER, animated (Martin, 2026-12-27): Kirtinator's laser pose (kirtinator_laser.png, from the Diffus
sheet battle_take2 pose 3, built by build_kirtinator.py) turned into a strip:
  0  wind-up: fists up (the idle stance)
  1  the pose, the visor starts to glow
  2  charging: the glow grows, the visor goes white-hot
  3  FIRE: a step of recoil, the visor blazing, red light on his face and chest
  4  FIRE (flicker)
  5  cool-down: the visor dark, a wisp of smoke
-> assets/enemies/kirtinator_laser_anim.png (6 x 128 x 100). The beam itself is drawn in the game
(kirti_moves.gd _laser). Run after build_kirtinator.py:
    python3 tools/build_kirtinator_laser_anim.py"""
from pathlib import Path

import numpy as np
from PIL import Image

E = Path(__file__).resolve().parent.parent / "assets" / "enemies"
FW = 128


def visor(a: np.ndarray) -> tuple:
    r, g, al = a[..., 0].astype(int), a[..., 1].astype(int), a[..., 3]
    ys, xs = np.nonzero((r > 150) & (r - g > 70) & (al > 0))
    return float(xs.mean()), float(ys.mean()), (ys, xs)


def lit(base: np.ndarray, rad: float, power: float, hot: bool, dx: int = 0) -> np.ndarray:
    a = np.roll(base, dx, axis=1).copy()
    cx, cy, (ys, xs) = visor(a)
    if hot:   # the visor slit itself: white-hot centre, bright red rim
        a[ys, xs, :3] = (255, 90, 70)
        mid = np.abs(ys - cy) <= 0.6
        a[ys[mid], xs[mid], :3] = (255, 235, 220)
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    # the glow reaches further forward (he faces right) than back
    d = np.sqrt(((xx - cx) * np.where(xx > cx, 0.7, 1.4)) ** 2 + ((yy - cy) * 1.2) ** 2)
    f = np.clip(1.0 - d / rad, 0, 1) * power
    f[ys, xs] = 0
    body = a[..., 3] > 0
    # on him: red light added to what's there (face, chest)
    for ch, k in ((0, 255), (1, 70), (2, 50)):
        v = a[..., ch].astype(float)
        v = np.where(body, np.minimum(255, v + f * k * 0.8), v)
        a[..., ch] = v.astype(np.uint8)
    # in the air: a stepped halo (three hard levels, so it stays pixel art)
    air = (~body) & (f > 0.15)
    lvl = np.where(f > 0.6, 200, np.where(f > 0.35, 130, 70))
    a[air, 0], a[air, 1], a[air, 2] = 255, 60, 40
    a[air, 3] = lvl[air]
    return a


def cool(base: np.ndarray) -> np.ndarray:
    a = base.copy()
    cx, cy, (ys, xs) = visor(a)
    a[ys, xs, :3] = (120, 24, 20)
    # a wisp of smoke curling up off the visor
    for i, (ox, oy) in enumerate([(1, -2), (2, -3), (2, -4), (1, -5), (2, -6), (3, -7), (3, -8)]):
        x, y = int(round(cx)) + ox + 2, int(round(cy)) + oy
        a[y, x] = (150, 150, 160, 190 - i * 18)
        if i % 2 == 0:
            a[y, x + 1] = (120, 120, 130, 140 - i * 15)
    return a


def build() -> None:
    pose = np.array(Image.open(E / "kirtinator_laser.png").convert("RGBA"))[:, :FW]
    idle = np.array(Image.open(E / "kirtinator_idle.png").convert("RGBA"))[:, :FW]
    frames = [
        idle,
        lit(pose, 5.0, 0.55, False),
        lit(pose, 9.0, 0.8, True),
        lit(pose, 13.0, 1.0, True, dx=-1),
        lit(pose, 11.0, 0.9, True, dx=-1),
        cool(pose),
    ]
    Image.fromarray(np.concatenate(frames, 1), "RGBA").save(E / "kirtinator_laser_anim.png")


if __name__ == "__main__":
    build()
