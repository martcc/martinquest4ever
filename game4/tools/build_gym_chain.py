"""The chain and padlock on the gym's exit doors (to Vishnu hallway), locked until the gym fight.

A decal at 2 world px per pixel, laid over the doors in bg_gym.png (bg x 16-54, y 66-114):
heavy steel chain crossed over both doors and wrapped through the handles. The lock hanging
on it is the game's one lock sprite, cut straight out of Dr. Parshall's back door (office_dark.png,
drawn by build_office.py), so every locked thing shows the same lock.
Hard edges only.

  assets/gssm/gym_door_chain.png   76x96, placed at bg (16, 66) with "scale": 2
  assets/gssm/lock.png             8x12, the lock sprite, a decal at the default scale
"""
import math
from pathlib import Path
import numpy as np
from PIL import Image
import build_volleyball as vb

ROOT = Path(__file__).resolve().parent.parent
W, H = 76, 96
im = np.zeros((H, W, 4), np.uint8)
rng = np.random.default_rng(3)

STEEL = np.array([150, 154, 162]); HI = np.array([214, 218, 226]); LO = np.array([70, 72, 80])
RUST = np.array([128, 78, 44])
DARK = np.array([30, 30, 34])
GOLD = np.array([214, 176, 60]); GOLD_HI = np.array([246, 222, 120]); GOLD_LO = np.array([150, 112, 32])


def put(x, y, c):
    x, y = int(round(x)), int(round(y))
    if 0 <= x < W and 0 <= y < H:
        im[y, x, :3] = c
        im[y, x, 3] = 255


def link(cx, cy, ang, flat):
    """One chain link: a flat ring (seen face on) or one seen edge on (a short bar)."""
    ca, sa = math.cos(ang), math.sin(ang)
    if flat:
        for t in np.linspace(0, 2 * math.pi, 40):
            u, v = 4.2 * math.cos(t), 2.4 * math.sin(t)
            x, y = cx + u * ca - v * sa, cy + u * sa + v * ca
            c = HI if math.sin(t) < -0.3 else (LO if math.sin(t) > 0.5 else STEEL)
            if rng.random() < 0.08:
                c = RUST
            put(x, y, c)
    else:
        for u in np.linspace(-4, 4, 12):
            for v in (-0.6, 0.6):
                x, y = cx + u * ca - v * sa, cy + u * sa + v * ca
                put(x, y, HI if v < 0 else LO)


def chain(points, step=4.6):
    """Links along a polyline, alternating face-on and edge-on."""
    k = 0
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        d = math.hypot(x1 - x0, y1 - y0)
        ang = math.atan2(y1 - y0, x1 - x0)
        n = max(1, int(d / step))
        for i in range(n):
            f = i / n
            link(x0 + (x1 - x0) * f, y0 + (y1 - y0) * f, ang, k % 2 == 0)
            k += 1


def sag(a, b, depth, n=10):
    return [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n + depth * math.sin(math.pi * i / n)) for i in range(n + 1)]


# crossed over both doors, then wrapped twice through the handles
chain([(9, 12), (67, 84)])
chain([(67, 12), (9, 84)])
chain(sag((4, 48), (72, 48), 5))
chain(sag((6, 55), (70, 55), 7))

im = vb.outline(im, (14, 12, 16))
Image.fromarray(im, "RGBA").save(ROOT / "assets" / "gssm" / "gym_door_chain.png")
print("wrote gym_door_chain.png")

# the lock sprite, exactly as on Dr. Parshall's door
office = Image.open(ROOT / "assets" / "gssm" / "office_dark.png")
office.crop((258, 87, 266, 99)).save(ROOT / "assets" / "gssm" / "lock.png")
print("wrote lock.png")
