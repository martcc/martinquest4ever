"""The Warden cuts Mabel's and Kevius' throats while time is stopped (the gym, Martin 2026-12-26): they
clutch their necks, bleed, stagger, drop to their knees and collapse. From the Diffus "stage death"
sheets in assets/enemies/source/memory_unlock/ (<who>_cut_take1.png; the cut figures in cut/).
The blood is painted here at the game's pixel size (the sheets have none): a gash at the neck, and
the jersey, hands and chest soaking dark red, more each frame.

Mabel is mirrored (she goes down to the left, head to the LEFT); Kevius isn't (he goes down to the
right, head to the RIGHT): they fall apart from each other, not on top of each other.

  assets/enemies/<who>_bleed.png   96 x 100 frames, feet on row 97:
       0 hand flies to the neck (gash), 1 both hands clamped on it, 2 staggering,
       3 on the knees slumping, 4 lying on the side
  assets/enemies/<who>_dead.png    the lying frame with a full pool of blood under the neck
  assets/enemies/blood_pool.png    64 x 16 frames, a pool spreading (6 frames), drawn under a body in
                                   the scene while it bleeds out; frame 5 is the one baked into _dead
    python3 tools/build_bleed.py      (from game4/)
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from build_dera import shrink, defringe  # noqa: E402

SRC = ROOT / "assets" / "enemies" / "source" / "memory_unlock" / "cut"
OUT = ROOT / "assets" / "enemies"
FW, FH, FOOT = 96, 100, 97
PW, PH, PN = 64, 16, 6
BLOOD = [(70, 4, 8), (112, 8, 14), (150, 16, 22), (196, 40, 44)]  # darkest, dark, mid, wet glint
# the neck in sheet pixels, per pose (eyeballed on the 1376 x 768 sheets)
NECK = {
    "mabel": [(165, 178), (395, 180), (697, 242), (968, 262), (1262, 655)],
    "kevius": [(150, 162), (405, 168), (715, 236), (1005, 350), (1290, 672)],
}
MIRROR = {"mabel": True, "kevius": False}
# how far the blood has spread on them, per frame (0..1)
SOAK = [0.1, 0.35, 0.6, 0.8, 1.0]
# the face (centre) in sheet pixels, kept clean of blood
HEAD = {
    "mabel": [(165, 95), (398, 100), (740, 195), (1003, 292), (1318, 668)],
    "kevius": [(155, 95), (405, 105), (750, 195), (1045, 325), (1335, 685)],
}


def stand_height(who):
    st = Image.open(OUT / f"{who}_stand.png").convert("RGBA").crop((0, 0, 96, 100))
    bb = st.getbbox()
    return bb[3] - bb[1]


def place(s):
    fr = np.zeros((FH, FW, 4), np.uint8)
    ys, xs = np.nonzero(s[..., 3] > 0)
    s = s[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    h, w = s.shape[:2]
    x0, y0 = (FW - w) // 2, FOOT + 1 - h
    m = s[..., 3] > 0
    fr[y0:y0 + h, x0:x0 + w][m] = s[m]
    return fr, (x0 - xs.min(), y0 - ys.min())


def soak(fr, neck, head, amt, lying, rng):
    """Blood at the neck: a dark gash, a wet patch round it, and streaks running down the front
    (straight down the image while upright). The face (a disc round HEAD) stays clean."""
    a = fr[..., 3] > 0
    yy, xx = np.mgrid[0:FH, 0:FW]
    nx, ny = neck
    hx, hy, hr = head
    face = (xx - hx) ** 2 + (yy - hy) ** 2 <= hr * hr
    ok = a & ~face
    wet = np.zeros((FH, FW), bool)
    r = 1.2 + (2.5 if lying else 1.6) * amt
    wet |= ((xx - nx) / (1.6 if lying else 1.0)) ** 2 + (yy - ny) ** 2 <= r * r
    if not lying:
        half = 1 + int(round(2.5 * amt))
        for c in range(nx - half, nx + half + 1):
            run = int(round(amt * rng.uniform(6, 26) * (1.0 - 0.5 * abs(c - nx) / (half + 1))))
            wet[ny:min(FH, ny + run), max(0, c):max(0, c) + 1] = True
    m = ok & wet
    fr[m, :3] = BLOOD[1]
    dark = m & (rng.uniform(0, 1, m.shape) < 0.35)
    fr[dark, :3] = BLOOD[0]
    # the gash: a slit across the neck, with a brighter wet line
    for t in range(-2, 3):
        x, y = nx + t, ny
        if 0 <= y < FH and 0 <= x < FW and a[y, x] and not face[y, x]:
            fr[y, x, :3] = BLOOD[0]
            if 0 <= y + 1 < FH and a[y + 1, x] and not face[y + 1, x]:
                fr[y + 1, x, :3] = BLOOD[2]
    idx = np.argwhere(m)
    if len(idx):
        for i in rng.choice(len(idx), min(len(idx), 1 + int(3 * amt)), replace=False):
            fr[idx[i][0], idx[i][1], :3] = BLOOD[3]
    return fr


def pool_frames(rng):
    out = []
    yy, xx = np.mgrid[0:PH, 0:PW]
    edge = rng.uniform(-0.12, 0.12, (PH, PW))
    for i in range(PN):
        t = (i + 1) / PN
        f = np.zeros((PH, PW, 4), np.uint8)
        rx, ry = 6 + 24 * t, 1.6 + 4.6 * t
        cx, cy = PW / 2, PH - 2 - ry * 0.55
        d = ((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 + edge
        f[d <= 1.0] = BLOOD[0] + (255,)
        f[d <= 0.72] = BLOOD[1] + (255,)
        f[d <= 0.3] = BLOOD[2] + (255,)
        for _ in range(int(2 + 4 * t)):
            gx, gy = int(cx + rng.uniform(-rx * 0.6, rx * 0.6)), int(cy + rng.uniform(-ry * 0.4, ry * 0.4))
            if f[gy, gx, 3]:
                f[gy, gx, :3] = BLOOD[3]
        out.append(f)
    return out


def main():
    rng = np.random.default_rng(11)
    pools = pool_frames(rng)
    Image.fromarray(np.concatenate(pools, 1), "RGBA").save(OUT / "blood_pool.png")
    info = {}
    for who in ("mabel", "kevius"):
        name = f"{who}cut"
        boxes = json.load(open(SRC / f"{name}_boxes.json"))
        figs = [Image.open(SRC / f"{name}_{i}.png").convert("RGBA") for i in range(len(boxes))]
        b0 = figs[0].getbbox()
        k = stand_height(who) / (b0[3] - b0[1])
        frames = []
        necks = []
        for i, (f, box) in enumerate(zip(figs, boxes)):
            s = defringe(shrink(f, k))
            fr, (ox, oy) = place(s)
            nx = int(round((NECK[who][i][0] - box[0]) * k + ox))
            ny = int(round((NECK[who][i][1] - box[1]) * k + oy))
            hx = int(round((HEAD[who][i][0] - box[0]) * k + ox))
            hy = int(round((HEAD[who][i][1] - box[1]) * k + oy))
            fr = soak(fr, (nx, ny), (hx, hy, 52 * k), SOAK[i], i == 4, rng)
            if MIRROR[who]:
                fr = fr[:, ::-1].copy()
                nx = FW - 1 - nx
            frames.append(fr)
            necks.append([nx, ny])
            if i == 4:
                lying_neck = (nx, ny)
        Image.fromarray(np.concatenate(frames, 1), "RGBA").save(OUT / f"{who}_bleed.png")
        # dead: the pool (its last frame) under the neck, the body over it
        dead = np.zeros((FH, FW, 4), np.uint8)
        # the pool spreads out from the neck, a little more towards the body
        px = lying_neck[0] - PW // 2 + (6 if MIRROR[who] else -6)
        py = FOOT + 2 - PH
        p = pools[-1]
        for y in range(PH):
            for x in range(PW):
                X, Y = px + x, py + y
                if 0 <= X < FW and 0 <= Y < FH and p[y, x, 3]:
                    dead[Y, X] = p[y, x]
        body = frames[4][..., 3] > 0
        dead[body] = frames[4][body]
        Image.fromarray(dead, "RGBA").save(OUT / f"{who}_dead.png")
        # where the pool sits in the frame (its top-left), for the scene's growing pool
        info[who] = {"pool_x": px, "pool_y": py, "necks": necks}
    print(json.dumps(info))


if __name__ == "__main__":
    main()
