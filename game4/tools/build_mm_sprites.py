"""The Masked Minion's beat 'em up strips, from the Diffus sprite sheets (Nano Banana Pro, 2026-12-29).

Sources in assets/masked_minion/source:
  sheet_idle_walk_take1.png     row 1 boxer's stance x4, row 2 walk x4
  sheet_punch_kick_take1.png    row 1 stance, jab, cross, uppercut; row 2 knee up, side kick, high kick, stance
  sheet_jump_hurt_take1.png     row 1 crouch, leap, tuck, jump kick; row 2 hit, falling, lying down, getting up
  sheet_stomp_take1.png         row 1 knee up, stomp, wind-up, low kick; row 2 glare, low kick, stomp, stand over
  transform_poses_take1.png     (cut/transform: the win pose comes from its last figure)
  cut/<sheet>/fig_NN.png        each figure cut out (rembg birefnet-general), full res, kept for the final polish

Every frame goes through one fixed scale (so he's the same size in every move), a shared palette,
hard alpha, and is centred on his torso with his lowest pixel on row 97 of a 144 x 100 frame,
like the party's strips. Writes assets/brawler/masked_minion/mm_<move>.png and
masked_minion/source/check_*.png (every frame 4x on magenta and on green) and preview.gif.
"""
from pathlib import Path
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "masked_minion" / "source"
CUT = SRC / "cut"
OUT = ROOT / "assets" / "brawler" / "masked_minion"
FW, FH, FEET = 144, 100, 97
STAND_H = 66          # Martin standing, head to soles, in game pixels (his party strips)
WALK_SRC_H = 371      # a walk frame in the source sheet, head to soles
K = STAND_H / WALK_SRC_H
COLOURS = 48

IW, PK, JH, TF, ST = "idle_walk", "punch_kick", "jump_hurt", "transform", "stomp"
# move: [(sheet, figure), ...]
MOVES = {
    "idle": [(IW, 0), (IW, 1), (IW, 2), (IW, 3)],
    "walk": [(IW, 4), (IW, 5), (IW, 6), (IW, 7)],
    "punch": [(PK, 0), (PK, 1)],
    "punch2": [(PK, 0), (PK, 2)],
    "punch3": [(PK, 0), (PK, 3)],
    "kick": [(PK, 4), (PK, 5), (PK, 6), (PK, 7)],
    "jump": [(JH, 0), (JH, 1), (JH, 2)],
    "jump_kick": [(JH, 3)],
    "hurt": [(JH, 4)],
    "down": [(JH, 4), (JH, 5), (JH, 6)],
    "getup": [(JH, 6), (JH, 7), (PK, 7)],
    "win": [(TF, 3)],
    # Martín: kicking Mirror Mary while she's down (sheet_stomp_take1.png, Nano Banana Pro edit of the
    # punch/kick sheet; cut with tools/cut_sheet_figures.py): knee up, stomp, wind-up, low kick,
    # glare, low kick, stomp, standing over her
    "stomp": [(ST, i) for i in range(8)],     # the transformation's last pose: hand on hip, V sign, wink
}
# frames from another sheet drawn at a different size: their height (game px) instead of K
HEIGHT = {(TF, 3): 64}
# frames that hang in the air: their lowest pixel sits this many px above the floor row
# frames that face the wrong way in the sheet (he lies with his head where he fell: to the left)
FLIP = {(JH, 6)}
AIR = {(JH, 1): 6, (JH, 2): 10, (JH, 3): 8, (JH, 5): 4}


# python3 tools/build_mm_sprites.py bandaged: the same moves from the bandaged sheets (Martín: after
# the temple the bandages stay on for good), Nano Banana Pro edits of each sheet ("add bandages,
# keep everything else"), cut with tools/cut_sheet_figures.py into cut/<sheet>_bandaged/. Writes
# assets/brawler/masked_minion_bandaged/. Each edited sheet comes back at its own size, so every
# sheet is rescaled to match the original's figures (median height) before the shared scale K.
BANDAGED = len(sys.argv) > 1 and sys.argv[1] == "bandaged"
if BANDAGED:
    OUT = ROOT / "assets" / "brawler" / "masked_minion_bandaged"


def _heights(sheet):
    hs = []
    for f in sorted((CUT / sheet).glob("fig_*.png")):
        a = np.array(Image.open(f))[..., 3] > 140
        ys = np.where(a)[0]
        hs.append(ys.max() - ys.min() + 1)
    return float(np.median(hs))


_SK = {}


def sheet_k(sheet):
    if not BANDAGED:
        return 1.0
    if sheet not in _SK:
        _SK[sheet] = _heights(sheet) / _heights(sheet + "_bandaged")
    return _SK[sheet]


def load(sheet, n):
    src = CUT / (sheet + "_bandaged" if BANDAGED else sheet) / f"fig_{n:02d}.png"
    im = Image.open(src).convert("RGBA")
    k = sheet_k(sheet)
    if k != 1.0:
        im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    a = np.array(im)
    solid = a[..., 3] > 140
    lab, m = ndimage.label(solid, np.ones((3, 3)))
    if m > 1:
        sizes = ndimage.sum(solid, lab, range(1, m + 1))
        solid = np.isin(lab, 1 + np.where(sizes > sizes.max() * 0.01)[0])
    core = ndimage.binary_erosion(solid, np.ones((3, 3)), iterations=2)
    idx = ndimage.distance_transform_edt(~core, return_distances=False, return_indices=True)
    rgb = a[..., :3][idx[0], idx[1]]
    return rgb, solid


def shrink(rgb, solid, key=None):
    ys, xs = np.where(solid)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    k = HEIGHT[key] / (y1 - y0) if key in HEIGHT else K
    w, h = max(1, round((x1 - x0) * k)), max(1, round((y1 - y0) * k))
    c = np.array(Image.fromarray(rgb[y0:y1, x0:x1]).resize((w, h), Image.BOX))
    al = np.array(Image.fromarray(np.where(solid[y0:y1, x0:x1], 255, 0).astype(np.uint8)).resize((w, h), Image.BOX)) > 115
    lab, m = ndimage.label(al, np.ones((3, 3)))
    for i in range(1, m + 1):
        if (lab == i).sum() < 5:
            al[lab == i] = False
    return c, al


def anchor_x(al):
    """Torso centre: the middle of the rows between 25% and 55% of his height, for upright frames;
    for wide frames lying or falling, the middle of everything."""
    h, w = al.shape
    if w > h * 0.9:
        xs = np.where(al)[1]
        return xs.mean()
    band = al[int(h * 0.25): int(h * 0.55)]
    xs = np.where(band)[1]
    return xs.mean() if len(xs) else w / 2


def main():
    pieces = {}
    if BANDAGED:
        MOVES.pop("stomp", None)   # that's before the katana
    for frames in MOVES.values():
        for key in frames:
            if key not in pieces:
                c, a = shrink(*load(*key), key)
                if key in FLIP:
                    c, a = c[:, ::-1], a[:, ::-1]
                pieces[key] = (c, a)
    # one palette for all of him
    px = np.concatenate([c[a] for c, a in pieces.values()])
    pal = Image.fromarray(px.reshape(-1, 1, 3)).quantize(COLOURS, method=Image.Quantize.MEDIANCUT)
    for key, (c, a) in pieces.items():
        pieces[key] = (np.array(Image.fromarray(c).quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB")), a)

    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "source").mkdir(exist_ok=True)
    report = []
    gif = []
    for move, frames in MOVES.items():
        strip = np.zeros((FH, FW * len(frames), 4), np.uint8)
        for i, key in enumerate(frames):
            c, a = pieces[key]
            h, w = a.shape
            x0 = int(round(FW / 2 - anchor_x(a)))
            y0 = FEET + 1 - h - AIR.get(key, 0)
            x0 = max(0, min(FW - w, x0))
            if y0 < 0:
                raise SystemExit(f"{move} frame {i} is {h} px tall, does not fit")
            cell = strip[:, i * FW:(i + 1) * FW]
            cell[y0:y0 + h, x0:x0 + w, :3][a] = c[a]
            cell[y0:y0 + h, x0:x0 + w, 3][a] = 255
            report.append((move, i, key, w, h, x0, y0))
        Image.fromarray(strip).save(OUT / f"mm_{move}.png")
        # check sheet: each frame 4x on magenta, then on green
        n = len(frames)
        chk = Image.new("RGB", (FW * 4 * n, FH * 8))
        for bg_i, bg in enumerate(((255, 0, 255), (0, 200, 0))):
            back = Image.new("RGBA", (FW * n, FH), bg + (255,))
            back.alpha_composite(Image.fromarray(strip))
            chk.paste(back.convert("RGB").resize((FW * 4 * n, FH * 4), Image.NEAREST), (0, FH * 4 * bg_i))
        chk.save(OUT / "source" / f"check_{move}.png")
        for i in range(n):
            fr = Image.new("RGBA", (FW, FH), (60, 30, 70, 255))
            fr.alpha_composite(Image.fromarray(strip[:, i * FW:(i + 1) * FW].copy()))
            gif.append((move, fr.convert("RGB").resize((FW * 3, FH * 3), Image.NEAREST)))
    gif[0][1].save(OUT / "source" / "preview.gif", save_all=True, append_images=[g for _, g in gif[1:]], duration=160, loop=0)
    for r in report:
        print(*r)
    # sanity: hard alpha only, nothing touching the frame's sides
    for f in OUT.glob("mm_*.png"):
        a = np.array(Image.open(f))[..., 3]
        assert set(np.unique(a)) <= {0, 255}, f
    print("ok")


if __name__ == "__main__":
    sys.exit(main())
