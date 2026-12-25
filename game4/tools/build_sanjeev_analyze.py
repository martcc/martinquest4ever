"""Sanjeev's ANALYZE loop: he turns a glowing blue orb over in his hands while he studies something.
Story code floats the item he's looking at in the orb (sac_story.gd ANALYZE_ORB, printed here), so the
one animation works for every item. From a Diffus render (Seedream 5.0 Pro, his own sprites as the
reference; original in assets/party/source/analyze/).

The take is a 16:9 sheet of four poses on white. rembg (isnet-general-use) cuts it, it's split into the
four figures at the emptiest column near each quarter line, all shrunk by one factor (the tallest pose
= his standing height), feet on his feet line, the feet's middle at FOOT_X in every frame.
Writes assets/party/sanjeev_analyze.png (4 frames of 112 x 100).
    python3 tools/build_sanjeev_analyze.py      (from game4/)"""
import importlib.util
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "party" / "source" / "analyze"
spec = importlib.util.spec_from_file_location("tied", ROOT / "tools" / "build_tied.py")
FW, FH, FOOT, STAND, FOOT_X = 112, 100, 97, 82, 56


def shrink(a, w, h):
    a = a.astype(np.float32) / 255.0
    pre = a.copy()
    pre[..., :3] *= pre[..., 3:4]
    small = np.stack([np.asarray(Image.fromarray((pre[..., c] * 255).astype(np.uint8)).resize((w, h), Image.LANCZOS),
                                 np.float32) / 255.0 for c in range(4)], -1)
    al = small[..., 3]
    rgb = np.where(al[..., None] > 1e-3, small[..., :3] / np.maximum(al[..., None], 1e-3), 0)
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = np.clip(rgb * 255, 0, 255).astype(np.uint8)
    out[..., 3] = np.where(al > 0.5, 255, 0)
    out[out[..., 3] == 0, :3] = 0
    return out


take = SRC / "sanjeev_analyze_take1.png"
cut_p = SRC / "sanjeev_analyze_take1_cut.png"
if not cut_p.exists():
    from rembg import new_session, remove
    remove(Image.open(take).convert("RGB"), session=new_session("isnet-general-use")).save(cut_p)
arr = np.array(Image.open(cut_p).convert("RGBA"))
src = np.array(Image.open(take).convert("RGB")).astype(int)
# the orbs: bright light blue (rembg may half-drop the glow: put them back from the render)
orb = (src[..., 2] > 200) & (src[..., 1] > 150) & (src[..., 0] < 190) & (src[..., 2] - src[..., 0] > 60)
orb = ndimage.binary_opening(orb, iterations=2)
ol, on = ndimage.label(orb)
osz = ndimage.sum(orb, ol, range(1, on + 1))
orb = np.isin(ol, [i + 1 for i in range(on) if osz[i] > 800])
orb = ndimage.binary_fill_holes(ndimage.binary_closing(orb, iterations=4))
arr[orb, :3] = src[orb]
arr[orb, 3] = 255
a = ndimage.binary_fill_holes(arr[..., 3] > 40)
lab, n = ndimage.label(a)
sizes = ndimage.sum(a, lab, range(1, n + 1))
a = np.isin(lab, [i + 1 for i in range(n) if sizes[i] >= 400])
cols = a.sum(0)
xs_all = np.nonzero(cols)[0]
x0s, x1s = xs_all.min(), xs_all.max()
panel = (x1s - x0s + 1) / 4.0
cuts = [x0s]
for k in (1, 2, 3):
    c = int(x0s + k * panel)
    cuts.append(c - 80 + int(np.argmin(cols[c - 80:c + 81])))
cuts.append(x1s + 1)
xx = np.arange(a.shape[1])[None, :]
figs = [a & (xx >= cuts[k]) & (xx < cuts[k + 1]) for k in range(4)]
boxes = []
for m in figs:
    ys, xs = np.nonzero(m)
    boxes.append((xs.min(), ys.min(), xs.max(), ys.max()))
K = STAND / float(max(b[3] - b[1] + 1 for b in boxes))
frames, anchors = [], []
for i, (m, b) in enumerate(zip(figs, boxes)):
    fig = arr.copy()
    fig[~m] = 0
    fig = fig[b[1]:b[3] + 1, b[0]:b[2] + 1]
    w, h = max(1, round(fig.shape[1] * K)), max(1, round(fig.shape[0] * K))
    s = shrink(fig, w, h)
    # feet: the bottom 6% of the figure
    fm = m[b[3] - int(0.06 * (b[3] - b[1])):b[3] + 1]
    fx = np.nonzero(fm.any(0))[0].mean() - b[0]
    x = FOOT_X - round(fx * K)
    y = FOOT + 1 - h
    fr = np.zeros((FH, FW, 4), np.uint8)
    x0, y0 = max(0, x), max(0, y)
    fr[y0:y0 + h - (y0 - y), x0:x0 + min(w - (x0 - x), FW - x0)] = s[y0 - y:, x0 - x:][:FH - y0, :FW - x0]
    fl, fn = ndimage.label(fr[..., 3] > 0)
    fs = ndimage.sum(fr[..., 3] > 0, fl, range(1, fn + 1))
    fr[np.isin(fl, [j + 1 for j in range(fn) if fs[j] < 12])] = 0
    frames.append(fr)
    oy, ox = np.nonzero(orb & m)
    anchors.append([int(round(x + (ox.mean() - b[0]) * K)), int(round(y + (oy.mean() - b[1]) * K))])
st = np.concatenate(frames, 1)
rgb = Image.fromarray(st[..., :3]).quantize(colors=64, method=Image.Quantize.MAXCOVERAGE, dither=Image.Dither.NONE).convert("RGB")
st[..., :3] = np.asarray(rgb)
st[st[..., 3] == 0, :3] = 0
Image.fromarray(st, "RGBA").save(ROOT / "assets" / "party" / "sanjeev_analyze.png")
print("K=%.4f" % K, "heights", [int(f[..., 3].any(1).sum()) for f in frames], "ANALYZE_ORB", anchors)
