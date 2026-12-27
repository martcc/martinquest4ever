"""The mother goblin's treasure pile (what she blows up into), from a Diffus render (originals in
assets/items/source/treasure_pile/: treasure_take1.png untouched, treasure_cut.png its rembg isnet cut).
tools/shrink_treasure_crown.py takes the (much too big) crown off the cut: treasure_cut_no_crown.png and
treasure_crown_cut.png. This pixelates the heap W art px wide and sets a 14 px hand-drawn crown on it (the size it was on her head)
and sets the crown on top -> assets/fx/treasure_pile.png, shown at the battle's enemy scale (2.75), alpha 0/255.
    python3 tools/build_treasure_pile.py      (from game4/)"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "items" / "source" / "treasure_pile"
W = 130
OUTLINE = (24, 20, 24, 255)
cut_p = SRC / "treasure_cut.png"
if not cut_p.exists():
    from rembg import new_session, remove
    remove(Image.open(SRC / "treasure_take1.png").convert("RGB"), session=new_session("isnet-general-use")).save(cut_p)
if not (SRC / "treasure_cut_no_crown.png").exists():
    import runpy
    runpy.run_path(str(Path(__file__).with_name("shrink_treasure_crown.py")))


def crop(a):
    m = a[..., 3] > 40
    lab, n = ndimage.label(m)
    sizes = ndimage.sum(m, lab, range(1, n + 1))
    keep = np.isin(lab, [i + 1 for i in range(n) if sizes[i] > 300])
    a = a.copy()
    a[~keep] = 0
    ys, xs = np.nonzero(keep)
    return a[ys.min():ys.max() + 1, xs.min():xs.max() + 1], xs.min(), ys.min()


def pixelate(a, w, gain, bright, colors, sharpen=True, keep=0.5):
    h = max(1, round(w * a.shape[0] / a.shape[1]))
    rgb0 = np.ascontiguousarray(a[..., :3])
    if sharpen:   # at full res first, so single coins survive the shrink
        rgb0 = np.array(Image.fromarray(rgb0).filter(ImageFilter.UnsharpMask(radius=6, percent=120, threshold=2)))
    f = np.dstack([rgb0, a[..., 3]]).astype(np.float32) / 255.0
    f[..., :3] *= f[..., 3:4]
    s = np.stack([np.asarray(Image.fromarray((f[..., c] * 255).astype(np.uint8)).resize((w, h), Image.BOX), np.float32) / 255.0 for c in range(4)], -1)
    al = s[..., 3]
    rgb = np.where(al[..., None] > 1e-3, s[..., :3] / np.maximum(al[..., None], 1e-3), 0)
    rgb = np.clip(((rgb - 0.5) * gain + 0.5) * bright, 0, 1)
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = (rgb * 255).astype(np.uint8)
    out[..., 3] = np.where(al > keep, 255, 0)
    q = Image.fromarray(out[..., :3]).quantize(colors=colors, method=Image.Quantize.MAXCOVERAGE, dither=Image.Dither.NONE).convert("RGB")
    out[..., :3] = np.asarray(q)
    return out


full = np.array(Image.open(cut_p).convert("RGBA"))
heap, hx, hy = crop(np.array(Image.open(SRC / "treasure_cut_no_crown.png").convert("RGBA")))
k = W / heap.shape[1]                                   # art px per render px
pile = pixelate(heap, W, 1.1, 1.1, 64)
# lone see-through pixels inside the heap get filled from their neighbours
hole = ndimage.binary_fill_holes(pile[..., 3] > 0) & (pile[..., 3] == 0)
if hole.any():
    idx = ndimage.distance_transform_edt(pile[..., 3] == 0, return_distances=False, return_indices=True)
    pile[hole, :3] = pile[idx[0][hole], idx[1][hole], :3]
    pile[hole, 3] = 255
# the crown: at this size a shrunk render is mush, so it's drawn by hand in the render's colours (dark hammered
# iron, five spikes with the middle one tallest, the oval green stone), 14 px across
CROWN = [            # O outline, L lit iron, M iron, D shadowed iron, X darkest, G/g the stone, . clear
    "......OO......",
    "......LD......",
    "O.....LD.....O",
    "LO..OLMDO..OLD",
    "LD..LDMDDO.LDD",
    "LDO.LDMMD..LDD",
    "LMMMLMgGMMMLMD",
    "MLMDMDGGDMLDMD",
    "DDXDDXXXXDXDDX",
    "OOOOOOOOOOOOOO",
]
PAL = {"O": OUTLINE, "L": (150, 147, 150, 255), "M": (104, 101, 106, 255), "D": (66, 63, 68, 255),
       "X": (44, 41, 46, 255), "G": (34, 128, 62, 255), "g": (110, 200, 120, 255)}
crown = np.array([[PAL.get(ch, (0, 0, 0, 0)) for ch in row] for row in CROWN], np.uint8)
# it sits where the big one stood: middle of the old crown's columns, its band sunk a little into the coins
X0, X1, PILE_TOP = 742, 1298, 486                     # as in shrink_treasure_crown.py
cx = round(((X0 + X1) / 2 - hx) * k)
bottom = round((PILE_TOP + 24 - hy) * k)
ch, cw = crown.shape[:2]
top = bottom - ch
pad_top = max(0, -top)
pile = np.pad(pile, ((pad_top, 0), (0, 0), (0, 0)))
top += pad_top
x0 = cx - cw // 2
reg = pile[top:top + ch, x0:x0 + cw]
on = crown[..., 3] > 0
reg[on] = crown[on]
# a dark outline round the whole heap so it reads on the grey floor
out = np.pad(pile, ((1, 1), (1, 1), (0, 0)))
ring = ndimage.binary_dilation(out[..., 3] > 0) & (out[..., 3] == 0)
out[ring] = OUTLINE
out[out[..., 3] == 0, :3] = 0
(ROOT / "assets" / "fx").mkdir(exist_ok=True)
Image.fromarray(out, "RGBA").save(ROOT / "assets" / "fx" / "treasure_pile.png")
print("treasure_pile", out.shape, "crown", crown.shape)
