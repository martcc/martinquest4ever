"""The goblins in the dirt tunnel (Diffus renders, cut with rembg: assets/gssm/source/goblin/tunnel/, see its
README). Same little goblin as the nurse's office robber, at the same size (standing ~49 px at 2.75 scale).

  assets/gssm/goblin_dance.png     the robber's victory dance with the loot sack, 4 frames of DW x DH, facing right
  assets/enemies/goblin_idle.png   battle strips, 96 x 100 frames, feet on row 97, facing right (battle.gd mirrors):
  assets/enemies/goblin_stab.png     idle 0-1 (dagger ready), stab 0-4 (pull back, lunge, STAB on 2, recover, ready),
  assets/enemies/goblin_down.png     down (knocked out), hurt (flinch), walk (the nurse goblin's run, no dagger)
  assets/enemies/goblin_hurt.png
  assets/enemies/goblin_walk.png

    python3 tools/build_goblin_tunnel.py      (from game4/)
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "gssm" / "source" / "goblin"
T = SRC / "tunnel"


def shrink(im, w, h):
    a = np.asarray(im.convert("RGBA")).astype(np.float32) / 255.0
    pre = a.copy()
    pre[..., :3] *= pre[..., 3:4]   # premultiplied, so no background is pulled into the edge
    small = np.stack([np.asarray(Image.fromarray((pre[..., c] * 255).astype(np.uint8)).resize((w, h), Image.LANCZOS),
                                 np.float32) / 255.0 for c in range(4)], -1)
    al = small[..., 3]
    rgb = np.where(al[..., None] > 1e-3, small[..., :3] / np.maximum(al[..., None], 1e-3), 0)
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = np.clip(rgb * 255, 0, 255).astype(np.uint8)
    out[..., 3] = np.where(al > 0.5, 255, 0)
    out[out[..., 3] == 0, :3] = 0
    return out


def place(figs, boxes, panel_w, k, fw, fh, foot_row, anchor_x, max_bottom):
    """Shrinks each figure by k and puts it in its own fw x fh frame where it stood in its panel of the
    sheet (so the body stays put while an arm or a leg moves), feet on foot_row."""
    frames = []
    for i, (fig, b) in enumerate(zip(figs, boxes)):
        w, h = max(1, round(fig.width * k)), max(1, round(fig.height * k))
        s = shrink(fig, w, h)
        fr = np.zeros((fh, fw, 4), np.uint8)
        x = round((b[0] - i * panel_w) * k) + anchor_x
        y = foot_row + 1 - h - round((max_bottom - b[3]) * k)   # feet where they were in the sheet
        x0, y0 = max(0, x), max(0, y)
        fr[y0:y0 + h - (y0 - y), x0:x0 + w - (x0 - x)] = s[y0 - y:, x0 - x:][:fh - y0, :fw - x0]
        frames.append(fr)
    return frames


def strip(frames, palette=64):
    st = np.concatenate(frames, 1)
    rgb = Image.fromarray(st[..., :3]).quantize(colors=palette, method=Image.Quantize.MAXCOVERAGE, dither=Image.Dither.NONE).convert("RGB")
    st[..., :3] = np.asarray(rgb)
    st[st[..., 3] == 0, :3] = 0
    return st


# ---------------------------------------------------------------- the dance (sheet: 4 panels in 1290 px)
dboxes = json.load(open(T / "dance_boxes.json"))
dfigs = [Image.open(T / f"dance_{i}.png") for i in range(4)]
KD = 44.0 / 603.0                      # the bouncing crouch is 603 px in the sheet -> 44 px (stands ~49)
max_bottom = max(b[3] for b in dboxes)
DW, DH = 64, 56
dance = place(dfigs, dboxes, 1290 / 4, KD, DW, DH, DH - 3, 6, max_bottom)
dance = strip(dance)
# in the battle art's 96 x 100 frames too (feet on row 97), so the tunnel can use it as an "npc" anim
D96 = []
for i in range(4):
    f = np.zeros((100, 96, 4), np.uint8)
    f[97 - (DH - 3):100 - 3 + 3, 16:16 + DW] = dance[:, i * DW:(i + 1) * DW]
    D96.append(f)

# ---------------------------------------------------------------- the fighter (sheet: 8 panels in 1290 px)
fboxes = json.load(open(T / "fighter_boxes.json"))
ffigs = [Image.open(T / f"fighter_{i}.png") for i in range(8)]
KF = 41.0 / 274.0                      # the dagger-ready crouch is 274 px -> 41 px (the walk stands ~47)
max_bottom = max(b[3] for b in fboxes[:7])
fr = place(ffigs[:7], fboxes[:7], 1290 / 8, KF, 96, 100, 97, 31, max_bottom)
# the knockout lies along the floor: centred in its frame, on the floor line
b = fboxes[7]
w, h = round(ffigs[7].width * KF), round(ffigs[7].height * KF)
ko = np.zeros((100, 96, 4), np.uint8)
ko[98 - h:98, (96 - w) // 2:(96 - w) // 2 + w] = shrink(ffigs[7], w, h)
allf = strip(fr + [ko])
F = [allf[:, i * 96:(i + 1) * 96] for i in range(8)]
E = ROOT / "assets" / "enemies"
Image.fromarray(np.concatenate([F[0], F[1]], 1), "RGBA").save(E / "goblin_idle.png")
Image.fromarray(np.concatenate([F[2], F[3], F[4], F[5], F[0]], 1), "RGBA").save(E / "goblin_stab.png")
Image.fromarray(F[6], "RGBA").save(E / "goblin_hurt.png")
Image.fromarray(F[7], "RGBA").save(E / "goblin_down.png")

# ---------------------------------------------------------------- walk: the nurse goblin's run, in 96 x 100 frames
K = 50.0 / 1011.0
runs = []
for n in ["run_1", "run_2", "run_3", "run_4"]:
    im = Image.open(SRC / f"{n}.png").convert("RGBA")
    bb = im.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox()
    im = im.crop(bb)
    w, h = round(im.width * K), round(im.height * K)
    f = np.zeros((100, 96, 4), np.uint8)
    f[98 - h:98, (96 - w) // 2:(96 - w) // 2 + w] = shrink(im, w, h)
    runs.append(f)
walk = strip(runs)
Image.fromarray(walk, "RGBA").save(E / "goblin_walk.png")
Image.fromarray(np.concatenate(D96, 1), "RGBA").save(E / "goblin_dance.png")

# ---------------------------------------------------------------- the getaway: the run with the sack over his back
# the sack is lifted out of the first dance frame (its brown pixels) and drawn behind him
d0 = dance[:, :DW].astype(int)
brown = (d0[..., 3] > 0) & (d0[..., 0] > d0[..., 2] + 20) & (d0[..., 0] >= d0[..., 1]) & (d0[..., 0] > 70)
from scipy import ndimage
lab, n = ndimage.label(brown)
brown = lab == (1 + int(np.argmax(ndimage.sum(brown, lab, range(1, n + 1)))))
ys, xs = np.nonzero(brown)
sack = np.zeros((ys.max() - ys.min() + 1, xs.max() - xs.min() + 1, 4), np.uint8)
sack[ys - ys.min(), xs - xs.min()] = dance[ys, xs]
Image.fromarray(sack, "RGBA").save(ROOT / "assets" / "gssm" / "goblin_sack.png")   # the loot sack on its own (blue room)
bag_runs = []
for i in range(4):
    f = walk[:, i * 96:(i + 1) * 96].copy()
    fa = f[..., 3] > 0
    fy, fx = np.nonzero(fa)
    top = fy.min()
    left = fx[fy < top + 22].min()          # his back, at shoulder height
    y0, x0 = top + 8 + (1 if i % 2 else 0), left - sack.shape[1] // 2 - 1
    out = np.zeros_like(f)
    sm = sack[..., 3] > 0
    out[y0:y0 + sack.shape[0], x0:x0 + sack.shape[1]][sm] = sack[sm]
    out[fa] = f[fa]                          # slung over his back: he's drawn over it
    bag_runs.append(out)
Image.fromarray(np.concatenate(bag_runs, 1), "RGBA").save(E / "goblin_run_bag.png")
print("goblin dance", DW, "x", DH, "; enemy strips written")
