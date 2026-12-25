"""The mother goblin (the boss after the blue room ambush), from Diffus sheets made off Martin's reference.

Sources (full res, kept): assets/enemies/source/mother_goblin/
  reference_grok.png        Martin's reference
  walk_take1.png            6 poses: walk cycle 0-3, idle 4-5
  fight_take1.png           6 poses: slam up, slam down, stomp up, stomp down, hurt, knocked out
  flop_take1.png            6 poses: belly flop wind-up, flying, landed; sick, puking, wiping her mouth
  *_cut_full.png            each sheet with the background removed (rembg isnet-general-use, cached)
  *_N.png                   each figure on its own, full res

Out: assets/enemies/mother_goblin_<anim>.png, FW x FH frames, feet on row FOOT, facing right (battle.gd
mirrors): idle, walk, slam, stomp, swipe, hurt, down, flop, puke.

    python3 tools/build_mother_goblin.py      (from game4/)
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "enemies" / "source" / "mother_goblin"
OUT = ROOT / "assets" / "enemies"

FW, FH, FOOT = 128, 128, 125
STAND = 112.0                         # standing, crown to feet, in pixels (the party stands ~78)


def cut(name):
    out = SRC / f"{name}_cut_full.png"
    if not out.exists():
        from rembg import new_session, remove
        remove(Image.open(SRC / f"{name}_take1.png").convert("RGB"),
               session=new_session("isnet-general-use")).save(out)
    return np.array(Image.open(out).convert("RGBA"))


def figures(a, n):
    """The n figures of a sheet, left to right. They can touch (a stomping foot, the knocked-out one), so
    the mask is eroded until n big pieces stand apart, and every pixel goes to the nearest piece."""
    m = a[..., 3] > 40
    m = ndimage.binary_fill_holes(m)
    for it in range(0, 40, 2):
        er = ndimage.binary_erosion(m, iterations=it) if it else m
        lab, k = ndimage.label(er)
        sizes = ndimage.sum(np.ones_like(lab), lab, range(1, k + 1))
        big = [i + 1 for i in range(k) if sizes[i] > 4000]
        if len(big) >= n:
            break
    big = sorted(big, key=lambda b: -ndimage.sum(np.ones_like(lab), lab, b))[:n]
    keep = np.where(np.isin(lab, big), lab, 0)
    _, (iy, ix) = ndimage.distance_transform_edt(keep == 0, return_indices=True)
    near = keep[iy, ix]
    near[~m] = 0
    order = sorted(big, key=lambda b: np.nonzero(keep == b)[1].mean())
    figs = []
    for b in order:
        sel = near == b
        # stray specks that went to this figure but aren't joined to its body
        lb, kk = ndimage.label(sel)
        if kk > 1:
            sz = ndimage.sum(np.ones_like(lb), lb, range(1, kk + 1))
            sel = np.isin(lb, [i + 1 for i in range(kk) if sz[i] >= 0.02 * sz.max()])
        out = a.copy()
        out[~sel] = 0
        ys, xs = np.nonzero(sel)
        figs.append(out[ys.min():ys.max() + 1, xs.min():xs.max() + 1])
    return figs


def shrink(a, w, h):
    f = a.astype(np.float32) / 255.0
    pre = f.copy()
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


def torso_x(fig):
    """Where her body is across the figure: the middle of the mask in its upper-middle band (the belly and
    chest), so the frames line up on her body and not on a swinging arm or leg."""
    al = fig[..., 3] > 40
    h = al.shape[0]
    band = al[int(h * 0.3):int(h * 0.6)]
    xs = np.nonzero(band)[1]
    return xs.mean() if xs.size else al.shape[1] / 2


def frame(fig, k, lying=False):
    w, h = max(1, round(fig.shape[1] * k)), max(1, round(fig.shape[0] * k))
    s = shrink(fig, w, h)
    fr = np.zeros((FH, FW, 4), np.uint8)
    cx = FW // 2 if lying else FW // 2 - 4
    x = cx - (w // 2 if lying else round(torso_x(fig) * k))
    y = FOOT + 1 - h
    x0, y0 = max(0, x), max(0, y)
    part = s[y0 - y:, x0 - x:][:FH - y0, :FW - x0]
    fr[y0:y0 + part.shape[0], x0:x0 + part.shape[1]] = part
    return fr


def clean(st):
    """Every speck under 12 px is dropped, then one 64-colour palette for her whole set."""
    al = st[..., 3] > 0
    lab, n = ndimage.label(al)
    if n:
        sz = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
        st[np.isin(lab, [i + 1 for i in range(n) if sz[i] < 12])] = 0
    return st


walk = figures(cut("walk"), 6)
K = STAND / float(np.median([f.shape[0] for f in walk[4:6]]))
print("K", round(K, 4))
F = {"walk": [frame(f, K) for f in walk]}
fight_path = SRC / "fight_take1.png"
if fight_path.exists():
    fight = figures(cut("fight"), 6)
    # this sheet came out drawn smaller than the walk sheet: scaled on its own, so her flinch (a slight
    # crouch) stands 0.88 of her full height
    KF = 0.88 * STAND / fight[4].shape[0]
    print("KF", round(KF, 4))
    F["fight"] = [frame(f, KF, lying=(i == 5)) for i, f in enumerate(fight)]
if (SRC / "flop_take1.png").exists():
    flop = figures(cut("flop"), 6)
    # drawn at its own size too: her standing wipe (the last pose) stands her full height
    KP = STAND / flop[5].shape[0]
    print("KP", round(KP, 4))
    F["flop"] = [frame(f, KP, lying=(i in (1, 2))) for i, f in enumerate(flop)]
    # the leap is in the air: lifted off the floor
    F["flop"][1] = np.roll(F["flop"][1], -14, axis=0)

# one palette over everything, so the frames don't flicker between colours
allf = np.concatenate([fr for v in F.values() for fr in v], 1)
rgb = Image.fromarray(allf[..., :3]).quantize(colors=64, method=Image.Quantize.MAXCOVERAGE, dither=Image.Dither.NONE)
allf[..., :3] = np.asarray(rgb.convert("RGB"))
allf[allf[..., 3] == 0, :3] = 0
# white left over from the sheet's background (between an arm and the body)
allf[(allf[..., 3] > 0) & (allf[..., :3].min(-1) > 200)] = 0
allf = clean(allf)
i = 0
for key in F:
    for j in range(len(F[key])):
        F[key][j] = allf[:, i * FW:(i + 1) * FW]
        i += 1


def save(name, frames):
    Image.fromarray(np.concatenate(frames, 1), "RGBA").save(OUT / f"mother_goblin_{name}.png")


W = F["walk"]
save("walk", W[0:4])
save("idle", [W[4], W[5]])
if "fight" in F:
    G = F["fight"]
    save("slam", [W[4], G[0], G[1], G[1], W[4]])       # hit on frame 2
    save("stomp", [W[4], G[2], G[3], G[3], W[4]])      # hit on frame 2
    save("swipe", [W[4], G[1], W[4]])                  # hit on frame 1
    save("hurt", [G[4]])
    save("down", [G[5]])
if "flop" in F:
    P = F["flop"]
    save("flop", [P[0], P[1], P[2], P[2], W[4]])       # hit on frame 2
    save("puke", [P[3], P[4], P[4], P[5]])             # the baby comes out on frame 1
print("saved", [k for k in F])
