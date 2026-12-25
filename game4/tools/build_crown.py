"""The Crown of the Mother Goblin, from a Diffus render (original in assets/items/source/crown/).
Writes assets/items/crown_mother_goblin.png and assets/icons/crown_mother_goblin_{16,24,32,64}.png (the item icons) and crown_mother_goblin_big.png
(BIG px wide: Sanjeev holds it up in his orb while he analyzes it, and it's shown in the world).
    python3 tools/build_crown.py      (from game4/)"""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "items" / "source" / "crown"
BIG = 30
cut_p = SRC / "crown_cut.png"
if not cut_p.exists():
    from rembg import new_session, remove
    remove(Image.open(SRC / "crown_take1.png").convert("RGB"), session=new_session("isnet-general-use")).save(cut_p)
a = np.array(Image.open(cut_p).convert("RGBA"))
a[(a[..., :3].min(-1) > 205)] = 0   # white showing through the ring
m = a[..., 3] > 40
lab, n = ndimage.label(m)
sizes = ndimage.sum(m, lab, range(1, n + 1))
keep = np.isin(lab, [i + 1 for i in range(n) if sizes[i] > 0.02 * sizes.max()])
a[~keep] = 0
ys, xs = np.nonzero(keep)
a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def small(w, h, colors):
    f = a.astype(np.float32) / 255.0
    pre = f.copy()
    pre[..., :3] *= pre[..., 3:4]
    s = np.stack([np.asarray(Image.fromarray((pre[..., c] * 255).astype(np.uint8)).resize((w, h), Image.LANCZOS), np.float32) / 255.0 for c in range(4)], -1)
    al = s[..., 3]
    rgb = np.where(al[..., None] > 1e-3, s[..., :3] / np.maximum(al[..., None], 1e-3), 0)
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = np.clip(np.clip((rgb - 0.5) * 1.35 + 0.5, 0, 1) * 1.5 * 255, 0, 255).astype(np.uint8)   # a touch brighter: it's dark iron
    out[..., 3] = np.where(al > 0.45, 255, 0)
    q = Image.fromarray(out[..., :3]).quantize(colors=colors, method=Image.Quantize.MAXCOVERAGE, dither=Image.Dither.NONE).convert("RGB")
    out[..., :3] = np.asarray(q)
    # a dark outline, so the iron reads on anything (the blue orb, the floor)
    out = np.pad(out, ((1, 1), (1, 1), (0, 0)))
    ring = ndimage.binary_dilation(out[..., 3] > 0) & (out[..., 3] == 0)
    out[ring] = (22, 18, 24, 255)
    out[out[..., 3] == 0, :3] = 0
    return out


ar = a.shape[0] / a.shape[1]
big = small(BIG - 2, max(1, round((BIG - 2) * ar)), 24)
Image.fromarray(big, "RGBA").save(ROOT / "assets" / "items" / "crown_mother_goblin_big.png")
def icon(n):
    w = n - 2
    h = max(1, round(w * ar))
    ic = small(w - 2, h - 2 if h > 3 else h, 16 if n <= 24 else 32)
    h, w = ic.shape[:2]
    out = np.zeros((n, n, 4), np.uint8)
    y = (n - h) // 2 + n // 8
    out[y:y + h, (n - w) // 2:(n - w) // 2 + w] = ic
    return out


for n in (16, 24, 32, 64):
    Image.fromarray(icon(n), "RGBA").save(ROOT / "assets" / "icons" / f"crown_mother_goblin_{n}.png")
# the victory screen's loot list reads assets/items/<icon>.png
Image.fromarray(icon(16), "RGBA").save(ROOT / "assets" / "items" / "crown_mother_goblin.png")
print("crown", big.shape)
