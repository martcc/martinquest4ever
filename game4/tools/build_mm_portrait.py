"""Martin's talk portrait as the Masked Minion (Martín, 2026-12-29: "make a new thing for him in the
masked minion outfit... with new animations"), used in the side scroller in place of his normal one.

Expressions, each cut chest-up from the high-res costume renders in assets/masked_minion/source/
(rembg cuts, kept full size) and pixelated like his normal portrait (80x80, 64 colours, shown 4x):
  neutral   costume_front_take2   (front, calm)
  point     transform_point_cut   (three-quarter, determined)
  shout     transform_shout_cut   (head back, yelling: lines in capitals)
  cross     transform_cross_cut   (glaring over his crossed gloves)
  smug      transform_pose_cut    (the wink and the V sign)
  pained    transform_kneel_cut   (head down: after the katana)
Each gets two frames (the second nudged up a pixel and a touch brighter: the talking bob) and a
third with a glint on the tiara. Writes assets/party/portraits/martin_mm_<expr>_<n>.png.

    python3 tools/build_mm_portrait.py [PREVIEW.png]     (from game4/)
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "masked_minion" / "source"
OUT = ROOT / "assets" / "party" / "portraits"
sys.path.insert(0, str(Path(__file__).resolve().parent))

# expr: (source, centre x, top, side) as fractions of the source's width / height / height
EXPR = {
    "neutral": ("costume_front_take2.png", 0.50, 0.035, 0.26),
    "point": ("transform_point_cut.png", 0.32, 0.000, 0.22),
    "shout": ("transform_shout_cut.png", 0.47, 0.000, 0.34),
    "cross": ("transform_cross_cut.png", 0.52, 0.010, 0.25),
    "smug": ("transform_pose_cut.png", 0.42, 0.000, 0.24),
    "pained": ("transform_kneel_cut.png", 0.57, 0.000, 0.36),
}
# where the tiara's jewel sits in the 80x80 frame, for the glint
GLINT = {"neutral": (40, 18), "point": (44, 16), "shout": (42, 14), "cross": (40, 18), "smug": (40, 16), "pained": (44, 26)}


def cutout(name):
    p = SRC / name
    if name.endswith("_cut.png"):
        return np.array(Image.open(p).convert("RGBA"))
    c = SRC / "cut" / (Path(name).stem + "_cut.png")
    if not c.exists():
        from rembg import new_session, remove
        c.parent.mkdir(exist_ok=True)
        remove(Image.open(p).convert("RGB"), session=new_session("isnet-general-use")).save(c)
    a = np.array(Image.open(c).convert("RGBA"))
    src = np.array(Image.open(p).convert("RGB"))
    al = ndimage.binary_fill_holes(a[..., 3] > 60)
    al = ndimage.binary_erosion(al, iterations=6)   # no white halo from the backdrop
    a[..., :3] = src
    a[..., 3] = np.where(al, 255, 0)
    return a


def shrink(a, w, h):
    a = a.astype(np.float32) / 255.0
    pre = a.copy()
    pre[..., :3] *= pre[..., 3:4]
    small = np.stack([np.asarray(Image.fromarray((pre[..., c] * 255).astype(np.uint8)).resize((w, h), Image.BOX), np.float32) / 255.0 for c in range(4)], -1)
    al = small[..., 3]
    rgb = np.where(al[..., None] > 1e-3, small[..., :3] / np.maximum(al[..., None], 1e-3), 0)
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = np.clip(rgb * 255, 0, 255).astype(np.uint8)
    out[..., 3] = np.where(al > 0.4, 255, 0)
    out[out[..., 3] == 0, :3] = 0
    return out


frames = {}
for ex, (name, fx, ft, fs) in EXPR.items():
    a = cutout(name)
    h, w = a.shape[:2]
    side = int(fs * h)
    cx, y0 = int(fx * w), int(ft * h)
    x0 = cx - side // 2
    crop = np.zeros((side, side, 4), np.uint8)
    sx0, sy0 = max(0, x0), max(0, y0)
    piece = a[sy0:y0 + side, sx0:x0 + side]
    crop[sy0 - y0:sy0 - y0 + piece.shape[0], sx0 - x0:sx0 - x0 + piece.shape[1]] = piece
    crop[..., :3] = (crop[..., :3].astype(np.float32) * 0.86).astype(np.uint8)
    small = shrink(crop, 80, 80)
    lab, n = ndimage.label(small[..., 3] > 0)
    if n > 1:
        sz = ndimage.sum(small[..., 3] > 0, lab, range(1, n + 1))
        small[np.isin(lab, 1 + np.where(sz < 30)[0])] = 0   # stray specks
    frames[ex] = small

# one palette across every expression, so nothing flickers between them
allpx = np.concatenate([f[f[..., 3] > 0][:, :3] for f in frames.values()])
pal = Image.fromarray(allpx.reshape(-1, 1, 3)).quantize(64, method=Image.Quantize.MAXCOVERAGE)
for f in OUT.glob("martin_mm_*.png"):
    f.unlink()
prev = []
for ex, small in frames.items():
    q = np.asarray(Image.fromarray(small[..., :3]).quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB"))
    small[..., :3] = np.where(small[..., 3:4] > 0, q, 0)
    f0 = small
    f1 = np.zeros_like(small)
    f1[:-1] = small[1:]          # the bob: up a pixel
    f1[-1] = small[-1]
    f1[..., :3] = np.clip(f1[..., :3].astype(int) + 8, 0, 255).astype(np.uint8) * (f1[..., 3:4] > 0)
    f2 = f0.copy()
    gx, gy = GLINT[ex]
    for dx, dy, c in [(0, 0, 255), (-1, 0, 235), (1, 0, 235), (0, -1, 235), (0, 1, 235), (-2, 0, 200), (2, 0, 200), (0, -2, 200), (0, 2, 200)]:
        if f2[gy + dy, gx + dx, 3]:
            f2[gy + dy, gx + dx, :3] = (c, c, 230)
    for n, f in enumerate([f0, f1, f2]):
        Image.fromarray(f, "RGBA").resize((320, 320), Image.NEAREST).save(OUT / f"martin_mm_{ex}_{n}.png")
    prev.append(f0)
if len(sys.argv) > 1:
    bd = Image.open(OUT / "martin_backdrop.png").convert("RGBA").resize((160, 160))
    s = Image.new("RGBA", (160 * len(prev), 160))
    for i, f in enumerate(prev):
        b = bd.copy()
        b.alpha_composite(Image.fromarray(f, "RGBA").resize((160, 160), Image.NEAREST))
        s.paste(b, (160 * i, 0))
    s.save(sys.argv[1])
print("expressions", list(frames))
