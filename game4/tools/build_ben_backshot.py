"""Ben's SHADOW BACKSHOT hit: a powerful hip thrust into the target's back.

Built from frame 0 of ben_attack.png (the pose he rises out of the shadow in) by sliding each row
sideways: hips forward and shoulders back for the thrust, the other way for the wind-up.
176 x 100 frames, facing right, feet on y=97. Alpha is 0 or 255 only.

  0 wind-up   1 thrust   2 big wind-up   3 big thrust (with motion lines)   4 back to rest

The battle plays 0,1,0,1,2,3,3,4 and hits on the second 3.

    python3 tools/build_ben_backshot.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets/party/ben_attack.png"
OUT = ROOT / "assets/party/ben_backshot.png"
W, H, FEET, HIP, TOP = 176, 100, 97, 64, 24


def base() -> np.ndarray:
    return np.array(Image.open(SRC).convert("RGBA"))[:, 0:W].copy()


def pose(img: np.ndarray, hips: float, lean: float) -> np.ndarray:
    """hips: how far the hips move forward (px). lean: how far the head moves back from there."""
    out = np.zeros_like(img)
    for y in range(H):
        if y <= HIP:
            off = hips - lean * (HIP - y) / (HIP - TOP)
        else:
            off = hips * (FEET - y) / (FEET - HIP)   # feet stay planted
        out[y] = np.roll(img[y], int(round(off)), axis=0)
    return out


def motion_lines(img: np.ndarray) -> np.ndarray:
    """Three short white streaks trailing behind the hips."""
    out = img.copy()
    a = img[:, :, 3] > 0
    for y, length in ((58, 9), (63, 13), (68, 8)):
        xs = np.nonzero(a[y])[0]
        if xs.size == 0:
            continue
        end = xs.min() - 3
        out[y, max(0, end - length) : end, :3] = 255
        out[y, max(0, end - length) : end, 3] = 255
    return out


def build() -> list[np.ndarray]:
    b = base()
    frames = [
        pose(b, -6, -8),
        pose(b, 8, 12),
        pose(b, -9, -12),
        motion_lines(pose(b, 14, 20)),
        b,
    ]
    for f in frames:
        f[:, :, 3] = np.where(f[:, :, 3] > 0, 255, 0)  # binary alpha
        f[f[:, :, 3] == 0, :3] = 0
    return frames


def main() -> None:
    sheet = np.concatenate(build(), axis=1)
    Image.fromarray(sheet, "RGBA").save(OUT)
    print(OUT, sheet.shape)


if __name__ == "__main__":
    main()
