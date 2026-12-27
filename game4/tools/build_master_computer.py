"""Ben & Sanjeev's AI master computer as a battle enemy (Martin, 2026-12-25: "make animations for the
computer so it moves its arms around, we're going to be fighting it ... and a version that's destroyed").

Rigged from the Diffus render (assets/gssm/source/master_computer/take1_cut_1536.png): the four arms are cut
off the tower at the tower's sides and swung about their shoulders, drawn behind the tower, so the joints
stay hidden. Everything is posed at 1/4 res, then box-filtered down to the strip size, hard alpha, one
shared palette for every frame.

Writes (assets/enemies/), each a row of 128 x 100 frames, facing the party, feet 2 px above the bottom:
  ai_computer_idle.png    4  arms sway, the screen breathes
  ai_computer_slam.png    6  upper arms wind up and come crashing down (hits on frame 3)
  ai_computer_shock.png   5  screen flares, bolts arc off it at the party (hits on frame 2)
  ai_computer_hurt.png    1  jolted, screen to static, arms flung out
  ai_computer_down.png    4  destroyed: screen smashed and dark, arms dead on the floor, sparks (loops)
and assets/gssm/white_room_master_destroyed.png, the wreck at room size for Ben & Sanjeev's room.
Every frame also goes to assets/enemies/source/ai_computer/ unpixelated (the 1/4-res pose) to keep.

  python3 tools/build_master_computer.py
  python3 tools/build_master_computer.py --walk-only   (just ai_computer_walk.png, 4 frames, a skitter)
"""
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets/gssm/source/master_computer/take1_cut_1536.png"
OUT = ROOT / "assets/enemies"
KEEP = OUT / "source" / "ai_computer"
FW, FH = 128, 100
WORK = 0.25                       # pose at a quarter of the 1536 render
FINAL = 66 / 1215 / WORK          # the tower (1215 px tall in the render) ends up 66 px tall
BODY_X = (490, 1090)              # the tower's columns in the render; outside them are the arms
SCREEN = (540, 705, 885, 1000)    # the tower's monitor face in the render

full = np.asarray(Image.open(SRC).convert("RGBA")).copy()
full[full[..., 3] < 40] = 0
alpha = full[..., 3] > 0
side = alpha.copy()
side[:, BODY_X[0]:BODY_X[1]] = False
lab, n = nd.label(side)
sizes = nd.sum(side, lab, range(1, n + 1))
arms = {}
for k in np.argsort(sizes)[::-1][:4]:
    ys, xs = np.where(lab == k + 1)
    left = xs.mean() < 768
    upper = ys.min() < 600
    edge = BODY_X[0] - 1 if left else BODY_X[1]
    ey = ys[xs == edge]
    piv = (edge, float(ey.mean()) if len(ey) else float(ys.min() + 60))
    name = ("u" if upper else "l") + ("l" if left else "r")
    layer = np.zeros_like(full)
    layer[lab == k + 1] = full[lab == k + 1]
    arms[name] = (layer, piv, left)
body = full.copy()
body[side & np.isin(lab, [k + 1 for k in np.argsort(sizes)[::-1][:4]])] = 0


def small(arr):
    im = Image.fromarray(arr)
    return im.resize((round(im.width * WORK), round(im.height * WORK)), Image.LANCZOS)


BODY = small(body)
ARMS = {k: (small(v[0]), (v[1][0] * WORK, v[1][1] * WORK), v[2]) for k, v in arms.items()}
SX0, SY0, SX1, SY1 = [round(v * WORK) for v in SCREEN]
CW = round(FW / FINAL)
CH = round(FH / FINAL)
FOOT = round(1385 * WORK)          # the tower's feet in the work image


def pose(lift=None, dx=0, dy=0, tilt=0.0, screen=None, extra=None, seed=0):
    """lift: degrees each arm swings up (negative: down), keys ul ur ll lr. screen: a function that
    repaints the screen box of the body. extra: draw on top (bolts, sparks)."""
    lift = lift or {}
    can = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
    ox = CW // 2 - BODY.width // 2 + dx
    oy = CH - round(2 / FINAL) - FOOT + dy
    b = BODY.copy()
    if screen:
        b = screen(b, seed)
    for k in ("ul", "ur", "ll", "lr"):
        im, (px, py), left = ARMS[k]
        ang = lift.get(k, 0.0)
        rot = im.rotate(-ang if left else ang, resample=Image.BICUBIC, center=(px, py))
        can.alpha_composite(rot, (ox, oy))
    can.alpha_composite(b, (ox, oy))
    if tilt:
        can = can.rotate(tilt, resample=Image.BICUBIC, center=(CW // 2, CH - round(2 / FINAL)))
    if extra:
        extra(can, ox, oy, seed)
    return can


def screen_glow(k):
    def f(b, seed):
        a = np.asarray(b).astype(np.float32)
        reg = a[SY0:SY1, SX0:SX1]
        cyan = (reg[..., 1] > reg[..., 0] + 30) & (reg[..., 2] > reg[..., 0] + 30)
        reg[cyan, :3] = np.clip(reg[cyan, :3] * k, 0, 255)
        return Image.fromarray(a.astype(np.uint8))
    return f


def screen_flash(b, seed):
    a = np.asarray(b).astype(np.float32)
    reg = a[SY0:SY1, SX0:SX1]
    m = reg[..., 3] > 0
    reg[m, :3] = reg[m, :3] * 0.3 + np.array([200, 255, 255]) * 0.7
    return Image.fromarray(a.astype(np.uint8))


def screen_static(b, seed):
    a = np.asarray(b).copy()
    rng = np.random.default_rng(seed + 7)
    reg = a[SY0 + 4:SY1 - 4, SX0 + 4:SX1 - 4]
    v = rng.integers(40, 230, reg.shape[:2])
    reg[..., 0] = v
    reg[..., 1] = np.clip(v + 20, 0, 255)
    reg[..., 2] = np.clip(v + 30, 0, 255)
    return Image.fromarray(a)


def screen_smashed(b, seed):
    a = np.asarray(b).copy()
    m = a[..., 3] > 0
    a[m, :3] = (a[m, :3] * 0.72).astype(np.uint8)          # scorched all over, the status lights dead
    reg = a[SY0 + 4:SY1 - 4, SX0 + 4:SX1 - 4]
    reg[..., :3] = (reg[..., :3] * 0.18).astype(np.uint8) + np.array([12, 14, 16], np.uint8)
    im = Image.fromarray(a)
    d = ImageDraw.Draw(im)
    rnd = random.Random(3)
    cx, cy = SX0 + (SX1 - SX0) * 0.42, SY0 + (SY1 - SY0) * 0.45
    for i in range(9):
        ang = i / 9 * 6.283 + rnd.uniform(-0.3, 0.3)
        x, y = cx, cy
        for _ in range(4):
            nx, ny = x + math.cos(ang) * rnd.uniform(6, 14), y + math.sin(ang) * rnd.uniform(6, 14)
            nx, ny = min(max(nx, SX0 + 4), SX1 - 5), min(max(ny, SY0 + 4), SY1 - 5)
            d.line([(x, y), (nx, ny)], fill=(210, 220, 226, 255), width=2)
            x, y, ang = nx, ny, ang + rnd.uniform(-0.5, 0.5)
    d.ellipse([cx - 5, cy - 5, cx + 5, cy + 5], fill=(30, 30, 34, 255))
    # scorched dents on the casing
    for (sx, sy) in ((150, 70), (230, 300), (190, 160)):
        d.ellipse([sx - 9, sy - 6, sx + 9, sy + 6], fill=(26, 22, 20, 235))
    return im


def bolts(k):
    def f(can, ox, oy, seed):
        d = ImageDraw.Draw(can)
        rnd = random.Random(seed * 31 + k)
        sx, sy = ox + (SX0 + SX1) / 2, oy + (SY0 + SY1) / 2
        for b in range(3):
            x, y = sx, sy
            tx = CW                      # art faces right (the battle flips it to face the party)
            ty = sy + rnd.uniform(-60, 120)
            pts = [(x, y)]
            for i in range(8):
                t = (i + 1) / 8
                pts.append((sx + (tx - sx) * t + rnd.uniform(-6, 6), sy + (ty - sy) * t + rnd.uniform(-16, 16)))
            d.line(pts, fill=(120, 240, 255, 255), width=5)
            d.line(pts, fill=(240, 255, 255, 255), width=2)
    return f


def sparks(can, ox, oy, seed):
    d = ImageDraw.Draw(can)
    rnd = random.Random(seed * 17 + 1)
    spots = [(ox + BODY_X[0] * WORK + 4, oy + 640 * WORK), (ox + BODY_X[1] * WORK - 4, oy + 900 * WORK),
             (ox + (SX0 + SX1) * 0.5, oy + SY0 + 20)]
    for i, (x, y) in enumerate(spots):
        if (i + seed) % 2:
            continue
        for _ in range(6):
            a = rnd.uniform(0, 6.283)
            ln = rnd.uniform(6, 18)
            d.line([(x, y), (x + math.cos(a) * ln, y + math.sin(a) * ln)], fill=(255, 230, 120, 255), width=5)
        d.ellipse([x - 7, y - 7, x + 7, y + 7], fill=(255, 255, 230, 255))
    # a thin smoke wisp off the top, rising frame to frame
    for j in range(4):
        x = ox + 760 * WORK + math.sin(seed + j) * 6
        y = oy + 170 * WORK - 14 - j * 14 - (seed % 4) * 4
        d.ellipse([x - 8 - j * 2, y - 6, x + 8 + j * 2, y + 6], fill=(110, 110, 114, 200))


def lerp(a, b, t):
    return {k: a.get(k, 0) + (b.get(k, 0) - a.get(k, 0)) * t for k in ("ul", "ur", "ll", "lr")}


ANIMS = {
    "idle": [pose({"ul": 4, "ur": -2, "ll": -3, "lr": 3}, screen=screen_glow(1.0)),
             pose({"ul": 9, "ur": 4, "ll": 2, "lr": -1}, dy=-1, screen=screen_glow(1.15)),
             pose({"ul": 4, "ur": 9, "ll": 5, "lr": -4}, dy=-1, screen=screen_glow(1.3)),
             pose({"ul": -1, "ur": 4, "ll": 1, "lr": 0}, screen=screen_glow(1.12))],
    "slam": [pose({"ul": 4, "ur": 4}),
             pose({"ul": 26, "ur": 26, "ll": 10, "lr": 10}, dy=-2),
             pose({"ul": 48, "ur": 48, "ll": 18, "lr": 18}, dy=-5, screen=screen_glow(1.4)),
             pose({"ul": -34, "ur": -34, "ll": -14, "lr": -14}, dy=3, screen=screen_glow(1.4)),
             pose({"ul": -38, "ur": -38, "ll": -16, "lr": -16}, dy=3),
             pose({"ul": 8, "ur": 8, "ll": 2, "lr": 2})],
    "shock": [pose({"ul": 6, "ur": 6}, screen=screen_glow(1.3)),
              pose({"ul": 20, "ur": 20, "ll": 14, "lr": 14}, dy=-2, screen=screen_flash),
              pose({"ul": 24, "ur": 24, "ll": 18, "lr": 18}, dy=-2, screen=screen_flash, extra=bolts(1), seed=1),
              pose({"ul": 22, "ur": 22, "ll": 16, "lr": 16}, dy=-2, screen=screen_flash, extra=bolts(2), seed=2),
              pose({"ul": 8, "ur": 8, "ll": 4, "lr": 4}, screen=screen_glow(1.2))],
    # a skitter (added in the polish pass): the legs step in pairs, the tower bobs and rocks a little
    "walk": [pose({"ul": 8, "ur": 2, "ll": 16, "lr": -10}, dy=-3, tilt=-1.5, screen=screen_glow(1.1)),
             pose({"ul": 4, "ur": 4, "ll": 2, "lr": 2}, dy=0, screen=screen_glow(1.0)),
             pose({"ul": 2, "ur": 8, "ll": -10, "lr": 16}, dy=-3, tilt=1.5, screen=screen_glow(1.1)),
             pose({"ul": 4, "ur": 4, "ll": 2, "lr": 2}, dy=0, screen=screen_glow(1.0))],
    "hurt": [pose({"ul": 30, "ur": 22, "ll": 24, "lr": 30}, dx=6, tilt=-4, screen=screen_static, seed=3)],
    "down": [pose({"ul": -34, "ur": -40, "ll": -26, "lr": -30}, dy=-2, tilt=4, screen=screen_smashed,
                  extra=sparks, seed=s) for s in range(4)],
}


def pixelate(frames):
    out = []
    for im in frames:
        a = np.asarray(im).astype(np.float32) / 255
        pm = a.copy()
        pm[..., :3] *= pm[..., 3:4]
        sm = np.asarray(Image.fromarray((pm * 255).astype(np.uint8)).resize((FW, FH), Image.BOX)).astype(np.float32) / 255
        al = sm[..., 3]
        rgb = np.where(al[..., None] > 0.01, sm[..., :3] / np.maximum(al[..., None], 1e-3), 0)
        rgb = np.clip(rgb * 1.08, 0, 1)
        o = np.zeros((FH, FW, 4), np.uint8)
        o[..., :3] = (rgb * 255).astype(np.uint8)
        o[..., 3] = (al > 0.45) * 255
        out.append(o)
    return out


def main():
    KEEP.mkdir(parents=True, exist_ok=True)
    (KEEP / ".gdignore").touch()
    px = {k: pixelate(v) for k, v in ANIMS.items()}
    # one palette for every frame of every animation
    allf = np.concatenate([f[..., :3][f[..., 3] > 0][None] for v in px.values() for f in v], axis=1)
    pal_src = Image.fromarray(allf.astype(np.uint8))
    pal = pal_src.quantize(40, method=Image.Quantize.MEDIANCUT)
    for k, frames in px.items():
        strip = np.zeros((FH, FW * len(frames), 4), np.uint8)
        for i, f in enumerate(frames):
            q = np.asarray(Image.fromarray(f[..., :3]).quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB"))
            g = f.copy()
            g[..., :3] = q
            g[g[..., 3] == 0] = 0
            strip[:, i * FW:(i + 1) * FW] = g
            ANIMS[k][i].save(KEEP / f"{k}_{i}.png")
        Image.fromarray(strip).save(OUT / f"ai_computer_{k}.png")
        print(k, len(frames))
    # the wreck at room size (40 px tall like the standing one), for Ben & Sanjeev's room after the fight
    wreck = pose({"ul": -34, "ur": -40, "ll": -26, "lr": -30}, dy=-2, tilt=4, screen=screen_smashed)
    bb = wreck.getchannel("A").point(lambda v: 255 if v > 100 else 0).getbbox()
    w = wreck.crop(bb)
    hh = 34
    ww = round(w.width * hh / w.height)
    a = np.asarray(w).astype(np.float32) / 255
    pm = a.copy()
    pm[..., :3] *= pm[..., 3:4]
    sm = np.asarray(Image.fromarray((pm * 255).astype(np.uint8)).resize((ww, hh), Image.BOX)).astype(np.float32) / 255
    al = sm[..., 3]
    rgb = np.where(al[..., None] > 0.01, sm[..., :3] / np.maximum(al[..., None], 1e-3), 0)
    o = np.zeros((hh, ww, 4), np.uint8)
    o[..., :3] = np.asarray(Image.fromarray((np.clip(rgb * 1.08, 0, 1) * 255).astype(np.uint8)).quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB"))
    o[..., 3] = (al > 0.45) * 255
    o[o[..., 3] == 0] = 0
    Image.fromarray(o).save(ROOT / "assets/gssm/white_room_master_destroyed.png")
    print("wreck", ww, hh)


def walk_only():
    """Writes only ai_computer_walk.png, quantized to the colours already in the other strips so the
    shipped idle/slam/shock/hurt/down art stays byte-for-byte as it is."""
    cols = np.concatenate([np.asarray(Image.open(OUT / f"ai_computer_{k}.png").convert("RGBA")).reshape(-1, 4)
                           for k in ("idle", "slam", "shock", "hurt", "down")])
    cols = np.unique(cols[cols[:, 3] > 0][:, :3], axis=0)
    frames = pixelate(ANIMS["walk"])
    strip = np.zeros((FH, FW * len(frames), 4), np.uint8)
    for i, f in enumerate(frames):
        rgb = f[..., :3].reshape(-1, 1, 3).astype(np.int32)
        idx = ((rgb - cols[None].astype(np.int32)) ** 2).sum(-1).argmin(1)
        g = f.copy()
        g[..., :3] = cols[idx].reshape(FH, FW, 3)
        g[g[..., 3] == 0] = 0
        strip[:, i * FW:(i + 1) * FW] = g
        ANIMS["walk"][i].save(KEEP / f"walk_{i}.png")
    Image.fromarray(strip).save(OUT / "ai_computer_walk.png")
    print("walk", len(frames), "colours", len(cols))


if __name__ == "__main__":
    import sys
    if "--walk-only" in sys.argv:
        walk_only()
    else:
        main()
