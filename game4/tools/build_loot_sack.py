"""The stolen loot sack in the blue room (by the goblins' bodies; the leader takes it back).
Source (full res, kept): assets/gssm/source/loot_sack/sack_take1.png (Diffus), sack_cut.png (rembg, cached).
Out: assets/gssm/loot_sack.png, H px tall (shown at 2.75x).
    python3 tools/build_loot_sack.py      (from game4/)"""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "gssm" / "source" / "loot_sack"
H = 30
cut_p = SRC / "sack_cut.png"
if not cut_p.exists():
    from rembg import new_session, remove
    remove(Image.open(SRC / "sack_take1.png").convert("RGB"), session=new_session("isnet-general-use")).save(cut_p)
a = np.array(Image.open(cut_p).convert("RGBA"))
m = a[..., 3] > 40
lab, n = ndimage.label(m)
sizes = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
keep = np.isin(lab, [i + 1 for i in range(n) if sizes[i] > 0.01 * sizes.max()])   # the sack, not stray bits
a[~keep] = 0
ys, xs = np.nonzero(keep)
a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
w = round(a.shape[1] * H / a.shape[0])
f = a.astype(np.float32) / 255.0
pre = f.copy()
pre[..., :3] *= pre[..., 3:4]
small = np.stack([np.asarray(Image.fromarray((pre[..., c] * 255).astype(np.uint8)).resize((w, H), Image.LANCZOS), np.float32) / 255.0 for c in range(4)], -1)
al = small[..., 3]
rgb = np.where(al[..., None] > 1e-3, small[..., :3] / np.maximum(al[..., None], 1e-3), 0)
out = np.zeros((H, w, 4), np.uint8)
out[..., :3] = np.clip(rgb * 255, 0, 255).astype(np.uint8)
out[..., 3] = np.where(al > 0.5, 255, 0)
q = Image.fromarray(out[..., :3]).quantize(colors=32, method=Image.Quantize.MAXCOVERAGE, dither=Image.Dither.NONE).convert("RGB")
out[..., :3] = np.asarray(q)
out[out[..., 3] == 0, :3] = 0
Image.fromarray(out, "RGBA").save(ROOT / "assets" / "gssm" / "loot_sack.png")
print("loot_sack", out.shape)
