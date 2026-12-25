"""The mother goblin's treasure pile (what she blows up into), from a Diffus render (originals in
assets/items/source/treasure_pile/: treasure_take1.png untouched, treasure_cut.png its rembg isnet cut).
Writes assets/fx/treasure_pile.png: W art px wide, shown at the battle's enemy scale (2.75), alpha 0/255.
    python3 tools/build_treasure_pile.py      (from game4/)"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "items" / "source" / "treasure_pile"
W = 130
cut_p = SRC / "treasure_cut.png"
if not cut_p.exists():
    from rembg import new_session, remove
    remove(Image.open(SRC / "treasure_take1.png").convert("RGB"), session=new_session("isnet-general-use")).save(cut_p)
a = np.array(Image.open(cut_p).convert("RGBA"))
# keep the pile and the coins that rolled off it; drop specks
m = a[..., 3] > 40
lab, n = ndimage.label(m)
sizes = ndimage.sum(m, lab, range(1, n + 1))
keep = np.isin(lab, [i + 1 for i in range(n) if sizes[i] > 300])
a[~keep] = 0
ys, xs = np.nonzero(keep)
a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
H = round(W * a.shape[0] / a.shape[1])

# sharpen at full res first so single coins survive the shrink, then box-average (alpha-premultiplied)
sharp = np.array(Image.fromarray(np.ascontiguousarray(a[..., :3])).filter(ImageFilter.UnsharpMask(radius=6, percent=120, threshold=2)))
f = np.dstack([sharp, a[..., 3]]).astype(np.float32) / 255.0
f[..., :3] *= f[..., 3:4]
s = np.stack([np.asarray(Image.fromarray((f[..., c] * 255).astype(np.uint8)).resize((W, H), Image.BOX), np.float32) / 255.0 for c in range(4)], -1)
al = s[..., 3]
rgb = np.where(al[..., None] > 1e-3, s[..., :3] / np.maximum(al[..., None], 1e-3), 0)
rgb = np.clip(((rgb - 0.5) * 1.1 + 0.5) * 1.1, 0, 1)
out = np.zeros((H, W, 4), np.uint8)
out[..., :3] = (rgb * 255).astype(np.uint8)
out[..., 3] = np.where(al > 0.5, 255, 0)
q = Image.fromarray(out[..., :3]).quantize(colors=64, method=Image.Quantize.MAXCOVERAGE, dither=Image.Dither.NONE).convert("RGB")
out[..., :3] = np.asarray(q)
# a dark outline so it reads on the grey floor
out = np.pad(out, ((1, 1), (1, 1), (0, 0)))
ring = ndimage.binary_dilation(out[..., 3] > 0) & (out[..., 3] == 0)
out[ring] = (24, 20, 24, 255)
out[out[..., 3] == 0, :3] = 0
(ROOT / "assets" / "fx").mkdir(exist_ok=True)
Image.fromarray(out, "RGBA").save(ROOT / "assets" / "fx" / "treasure_pile.png")
print("treasure_pile", out.shape)
