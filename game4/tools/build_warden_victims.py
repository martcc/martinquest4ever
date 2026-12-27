"""Mabel and Kevius cut down by the Warden (the gym, after the lab): lying on their backs on the
gym floor in a pool of blood, head to the right (they fall backwards, away from him).

Each is their "stand" frame 0 (facing the camera) turned a quarter turn clockwise, so the art matches
the fall in the scene (the sprite is spun on its feet, then swapped for this), with a blood pool
drawn under them in the game's pixel size.

  assets/enemies/<id>_dead.png   96 x 100, one frame, the body centred, its lowest pixel on row 97
    python3 tools/build_warden_victims.py      (from game4/)
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
EN = ROOT / "assets" / "enemies"
FW, FH, FOOT = 96, 100, 97
BLOOD = [(92, 6, 10), (126, 12, 16), (158, 22, 24)]   # dark edge, pool, wet highlight


def main():
    rng = np.random.default_rng(7)
    for who in ("mabel", "kevius"):
        st = Image.open(EN / f"{who}_stand.png").convert("RGBA").crop((0, 0, 96, 100))
        bb = st.getbbox()
        body = np.array(st.crop(bb).rotate(-90, expand=True))
        h, w = body.shape[:2]
        fr = np.zeros((FH, FW, 4), np.uint8)
        x0, y0 = (FW - w) // 2, FOOT + 1 - h
        # the pool, under the torso and head (right two thirds), spreading on the floor
        cx, cy = x0 + w * 0.62, FOOT - 1
        yy, xx = np.mgrid[0:FH, 0:FW]
        for r, col in ((1.0, BLOOD[0]), (0.86, BLOOD[1])):
            rx, ry = w * 0.5 * r, 4.2 * r
            d = ((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2
            m = (d <= 1.0) & (yy <= FOOT + 1)
            fr[m] = col + (255,)
        # a few wet glints in the pool
        for _ in range(6):
            gx, gy = int(cx + rng.uniform(-w * 0.35, w * 0.35)), int(cy + rng.integers(-2, 2))
            if fr[gy, gx, 3]:
                fr[gy, gx] = BLOOD[2] + (255,)
        a = body[..., 3] >= 128
        # holes inside the figure (a gap in a jersey number) take the colour next to them
        holes = ndimage.binary_fill_holes(a) & ~a
        if holes.any():
            idx = ndimage.distance_transform_edt(~a, return_distances=False, return_indices=True)
            body[holes, :3] = body[idx[0][holes], idx[1][holes], :3]
            a = a | holes
        # the cut: a dark red gash across the chest (the torso is the right half of the body)
        for t in range(-4, 5):
            gx, gy = int(round(w * 0.62 + t)), int(round(h * 0.5 + t * 0.9))
            for dx in (0, 1):
                if 0 <= gy < h and 0 <= gx + dx < w and a[gy, gx + dx]:
                    body[gy, gx + dx, :3] = BLOOD[1] if dx else BLOOD[0]
        region = fr[y0:y0 + h, x0:x0 + w]
        region[a] = body[a]
        region[a, 3] = 255
        fr[..., 3] = np.where(fr[..., 3] > 0, 255, 0)
        fr[fr[..., 3] == 0, :3] = 0
        Image.fromarray(fr, "RGBA").save(EN / f"{who}_dead.png")
        print(who, "body", w, "x", h)


if __name__ == "__main__":
    main()
