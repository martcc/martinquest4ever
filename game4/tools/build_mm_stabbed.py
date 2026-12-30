"""Martín 2026-12-30: when Jorja runs the katana through him he should go down like real motion
capture, not hang there. A Nano Banana Pro edit of sheet_jump_hurt_take1.png (same Masked Minion,
same scale): sheet_stabbed_take1.png / take2.png in assets/masked_minion/source, figures cut whole
(rembg isnet, every figure as one piece, sorted by row then x) into cut/stabbed1/ and cut/stabbed2/.

The sequence: jolt (hands to the stomach, mouth open), doubled over, knees buckling, one knee down,
both knees, slumped forward on his knees, tipping forward (the slumped figure turned 38 degrees
about his knees), face down on the floor.

    python3 tools/build_mm_stabbed.py   (from game4/) -> assets/brawler/masked_minion/mm_stabbed.png
                                         (and masked_minion_bandaged is not needed: it's before the temple)
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage

sys.argv = sys.argv[:1]
sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_mm_sprites as B   # noqa: E402

S1, S2 = "stabbed1", "stabbed2"
FRAMES = [(S1, 0), (S1, 1), (S1, 2), (S1, 4), (S1, 3), (S2, 4), "tip", (S1, 6)]


def tipped():
    """The slumped kneeling figure turned forward about his knees (the lowest front point)."""
    im = Image.open(B.CUT / S2 / "fig_04.png").convert("RGBA")
    a = np.array(im)
    solid = a[..., 3] > 140
    ys, xs = np.where(solid)
    # pivot: the front of his knees on the floor
    floor = ys.max()
    near = xs[ys > floor - 25]
    px, py = float(near.mean()), float(floor)
    pad = max(im.size)
    big = Image.new("RGBA", (im.width + 2 * pad, im.height + 2 * pad))
    big.paste(im, (pad, pad))
    big = big.rotate(-38, resample=Image.BICUBIC, center=(px + pad, py + pad))
    bb = big.getchannel("A").point(lambda v: 255 if v > 140 else 0).getbbox()
    return big.crop(bb)


def main():
    pieces = []
    for key in FRAMES:
        if key == "tip":
            im = tipped()
            a = np.array(im)
            solid = a[..., 3] > 140
            core = ndimage.binary_erosion(solid, np.ones((3, 3)), iterations=2)
            idx = ndimage.distance_transform_edt(~core, return_distances=False, return_indices=True)
            c, al = B.shrink(a[..., :3][idx[0], idx[1]], solid)
        else:
            c, al = B.shrink(*B.load(*key))
        pieces.append((c, al))
    px = np.concatenate([c[a] for c, a in pieces])
    pal = Image.fromarray(px.reshape(-1, 1, 3)).quantize(B.COLOURS, method=Image.Quantize.MEDIANCUT)
    FW, FH, FEET = B.FW, B.FH, B.FEET
    strip = np.zeros((FH, FW * len(pieces), 4), np.uint8)
    # the first frame's torso sits in the middle like his other strips; every later frame keeps the
    # back of his rear boot where it is in that first frame
    a0 = pieces[0][1]
    heel0 = FW / 2 - B.anchor_x(a0) + np.where(a0[-6:].any(0))[0].min()
    for i, (c, a) in enumerate(pieces):
        c = np.array(Image.fromarray(c).quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB"))
        h, w = a.shape
        # keep his boots planted: the back of the rear boot (the left-most pixel of the bottom rows;
        # he faces right) stays put, so the body folds and falls forward over them
        heel = np.where(a[-6:].any(0))[0].min()
        x0 = int(round(heel0 - heel))
        x0 = max(0, min(FW - w, x0))
        y0 = FEET + 1 - h
        cell = strip[:, i * FW:(i + 1) * FW]
        cell[y0:y0 + h, x0:x0 + w, :3][a] = c[a]
        cell[y0:y0 + h, x0:x0 + w, 3][a] = 255
        print(i, w, h, x0, y0)
    Image.fromarray(strip).save(B.OUT / "mm_stabbed.png")
    n = len(pieces)
    chk = Image.new("RGB", (FW * 3 * n, FH * 6))
    for bg_i, bg in enumerate(((255, 0, 255), (0, 200, 0))):
        back = Image.new("RGBA", (FW * n, FH), bg + (255,))
        back.alpha_composite(Image.fromarray(strip))
        chk.paste(back.convert("RGB").resize((FW * 3 * n, FH * 3), Image.NEAREST), (0, FH * 3 * bg_i))
    chk.save(B.OUT / "source" / "check_stabbed.png")
    assert set(np.unique(strip[..., 3])) <= {0, 255}
    print("ok")


if __name__ == "__main__":
    main()
