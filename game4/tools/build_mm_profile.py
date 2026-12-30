"""Masked Minion talk portrait (Martín, 2026-12-29: one plain profile of him in the outfit, his own face,
no poses). Source: the costume render (masked_minion/source/costume_front_take2.png) head and chest,
with Martin's real face (party/source/martin/portrait_take2.png) put on by Diffus FaceSwapper:
assets/masked_minion/source/mm_profile_faceswap.png. Cut with rembg (isnet-general-use), framed and
pixelated exactly like his normal portrait (tools/build_martin.py): 80x80, 64 colours, shown 4x.
Writes party/portraits/martin_mm_neutral_0..2.png (all the same) and martin_mm.png."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage
from rembg import remove, new_session
sys.path.insert(0, str(Path(__file__).resolve().parent))
ROOT = Path(__file__).resolve().parent.parent
# v2 (Martín, 2026-12-30: "it doesn't match my face"): his own photo, cut out, with the outfit's collar,
# top and bow laid over his shoulders. That composite is built from a personal photo, so it is NOT in
# this public repo: it lives in the project files (masked_minion/private_sources/). Pass its path:
#   python3 tools/build_mm_profile.py /mnt/project-files/masked_minion/private_sources/mm_profile_photo_composite.png
# v3 (Martín, 2026-12-30, "regenerate it"), then dropped the same night ("that does NOT look like me, just
# use the original photo"). v4: Nano Banana Pro edit of his own photo (full quality) as image 1 plus the
# costume, TIGHT 0.72: private_sources/mm_profile_regen_photo_ref(_cut).png. The v3 render from his
# photos plus the costume, cut with rembg, built with TIGHT 0.95. Hi-res kept privately as
# private_sources/mm_profile_regen_b_top.png (and the cut). With no argument the older face-swap render is used.
SRC = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "assets/masked_minion/source/mm_profile_faceswap.png"
CUT = SRC if len(sys.argv) > 1 else SRC.with_name("mm_profile_faceswap_cut.png")
P = ROOT / "assets/party/portraits"


def shrink(a, w, h):
    a = a.astype(np.float32) / 255.0
    pre = a.copy()
    pre[..., :3] *= pre[..., 3:4]
    small = np.stack([np.asarray(Image.fromarray((pre[..., c] * 255).astype(np.uint8)).resize((w, h), Image.BOX),
                                 np.float32) / 255.0 for c in range(4)], -1)
    al = small[..., 3]
    rgb = np.where(al[..., None] > 1e-3, small[..., :3] / np.maximum(al[..., None], 1e-3), 0)
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = np.clip(rgb * 255, 0, 255).astype(np.uint8)
    out[..., 3] = np.where(al > 0.33, 255, 0)
    out[out[..., 3] == 0, :3] = 0
    return out


if not CUT.exists():
    remove(Image.open(SRC).convert("RGB"), session=new_session("isnet-general-use")).save(CUT)
pa = np.array(Image.open(CUT).convert("RGBA"))
src = np.array(Image.open(SRC).convert("RGB"))
# Martín 2026-12-30 ("you never fixed this"): the soft edge of the hair cut kept the white backdrop mixed
# in, which pixelated into a grey fringe round his curls. Un-mix the white from every part-see-through
# pixel (colour = (seen - (1 - alpha) * white) / alpha) and only keep pixels that are mostly him.
_f = pa[..., 3:4].astype(np.float32) / 255.0
src = np.where(_f > 0.02, np.clip((src.astype(np.float32) - (1 - _f) * 255.0) / np.maximum(_f, 0.02), 0, 255), src).astype(np.uint8)
pa[..., 3] = np.where(pa[..., 3] >= 200, 255, 0)
TIGHT = 0.74 if len(sys.argv) == 1 else float(sys.argv[2]) if len(sys.argv) > 2 else 0.62
a = pa[..., 3] > 128
lab, n = ndimage.label(a)
a = lab == (int(np.argmax(ndimage.sum(a, lab, range(1, n + 1)))) + 1)
ys, xs = np.nonzero(a)
top = ys.min()
# the same framing as his normal portrait: hair top near the top edge, chest at the bottom
side = int((pa.shape[0] - top) * TIGHT)   # tighter than his normal one: the render shows more chest
cx = int(np.median(xs[ys < top + side // 3]))
y0 = max(0, top + int(side * (0.04 if len(sys.argv) == 1 else -0.03)))   # the photo one keeps all his hair
side = min(side, pa.shape[0] - y0)
x0 = max(0, min(pa.shape[1] - side, cx - side // 2))
crop = np.zeros((side, side, 4), np.uint8)
piece = np.dstack([src, (a * 255).astype(np.uint8)])[y0:y0 + side, x0:x0 + side]
crop[:piece.shape[0], :piece.shape[1]] = piece
c = crop[..., :3].astype(np.float32)
# a touch more contrast so the face doesn't read flat once it's 80 px
c = (c - 128.0) * 1.12 + 128.0
crop[..., :3] = np.clip(c * 0.84, 0, 255).astype(np.uint8)
small = shrink(crop, 80, 80)
# no stray grey specks: drop loose bits of curl smaller than 6 px, and light, colourless pixels on the outline
_m = small[..., 3] > 0
_lab, _n = ndimage.label(_m)
_sz = ndimage.sum(_m, _lab, range(1, _n + 1))
for _i, _z in enumerate(_sz):
    if _z < 6:
        _m[_lab == _i + 1] = False
for _ in range(2):
    _edge = _m & ~ndimage.binary_erosion(_m)
    _rgb = small[..., :3].astype(np.int32)
    _grey = (_rgb.max(-1) - _rgb.min(-1) < 22) & (_rgb.mean(-1) > 95)
    _m &= ~(_edge & _grey)
small[~_m] = 0
q = Image.fromarray(small[..., :3]).quantize(colors=64, method=Image.Quantize.MAXCOVERAGE, dither=Image.Dither.NONE)
small[..., :3] = np.asarray(q.convert("RGB"))
small[small[..., 3] == 0, :3] = 0
img = Image.fromarray(small, "RGBA").resize((320, 320), Image.NEAREST)
for i in range(3):
    img.save(P / f"martin_mm_neutral_{i}.png")
img.save(P / "martin_mm.png")
print("crop", x0, y0, side)
