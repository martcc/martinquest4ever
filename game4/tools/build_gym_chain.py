"""The chain and padlock on the gym's exit doors (to Vishnu hallway), locked until the gym fight.

A decal at 2 world px per pixel, laid over the doors in bg_gym.png (bg x 16-54, y 66-114):
heavy steel chain crossed over both doors and wrapped through the handles, and a big brass
padlock (the same look as the one on Dr. Parshall's back door) hanging in the middle.
Hard edges only.

  assets/gssm/gym_door_chain.png   76x96, placed at bg (16, 66) with "scale": 2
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

# the padlock: shackle through the wrap, big brass body below it
cx, top = 38, 50
for t in np.linspace(math.pi, 2 * math.pi, 60):      # shackle, 3 px thick
    for r in (6.0, 7.0, 8.0):
        put(cx + r * math.cos(t), top + 8 + r * math.sin(t), HI if r == 6.0 else (STEEL if r == 7.0 else LO))
for y in range(top + 8, top + 12):
    for x in (cx - 8, cx - 7, cx - 6, cx + 6, cx + 7, cx + 8):
        put(x, y, STEEL)
bx0, bx1, by0, by1 = cx - 11, cx + 11, top + 11, top + 32
for y in range(by0, by1):
    for x in range(bx0, bx1):
        edge = x in (bx0, bx1 - 1) or y in (by0, by1 - 1)
        f = (x - bx0) / (bx1 - bx0)
        c = DARK if edge else (GOLD_HI if f < 0.25 else (GOLD if f < 0.75 else GOLD_LO))
        put(x, y, c)
for y in (by0 + 3, by1 - 4):                           # rivets
    for x in (bx0 + 3, bx1 - 4):
        put(x, y, GOLD_LO)
for y in range(by0 + 6, by0 + 10):                     # keyhole
    for x in range(cx - 1, cx + 1):
        put(x, y, DARK)
for y in range(by0 + 10, by0 + 15):
    put(cx - 1 + (y - by0 - 10) // 3, y, DARK)
    put(cx, y, DARK)

im = vb.outline(im, (14, 12, 16))
Image.fromarray(im, "RGBA").save(ROOT / "assets" / "gssm" / "gym_door_chain.png")
print("wrote gym_door_chain.png")
