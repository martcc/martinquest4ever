"""The leader tied up by the goblins in the blue room: a 4-frame struggle loop for each member, from
Diffus renders (Seedream 5.0 Pro, their own reference image; originals in assets/party/source/tied/).

Each take is the 1568 x 726 screenshot of a 16:9 sheet of four poses on white. rembg (isnet-general-use)
cuts it; the cut is split into the four figures by which quarter of the sheet each blob's centre falls in;
each figure keeps its place in its panel (so the body stays put while it leans) and is shrunk by one
factor for the whole sheet, so the seated figure is SEATED x that member's standing height. Frames are the
member's own frame size (96 wide, their strip's height), feet on their feet line, facing as rendered.

Writes assets/party/<id>_tied.png (4 frames side by side) and the full-res cut-outs next to the takes.
    python3 tools/build_tied.py            (from game4/)
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "party" / "source" / "tied"
# who: take, frame height (their strip), feet row, standing height (px)
WHO = {
    "joseph": ("joseph_tied_take1.jpg", 120, 117, 76),
    "ben": ("ben_tied_take1.jpg", 100, 97, 78),
    "sanjeev": ("sanjeev_tied_take1.jpg", 100, 97, 82),
}
SEATED = 0.6          # knees up, sitting on the floor: about 0.6 of standing
FW = 96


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


def cut(path):
    out = path.with_name(path.stem + "_cut.png")
    if out.exists():
        return np.array(Image.open(out))
    from rembg import new_session, remove
    c = remove(Image.open(path).convert("RGB"), session=new_session("isnet-general-use"))
    c.save(out)
    return np.array(c)


for who, (take, fh, foot, stand) in WHO.items():
    p = SRC / take
    if not p.exists():
        print("no take yet for", who)
        continue
    arr = cut(p)
    # rembg takes bits of white scarf inside the outline for background: holes inside the figure are
    # filled back in from the render
    src = np.array(Image.open(p).convert("RGB"))
    a = ndimage.binary_fill_holes(arr[..., 3] > 40)
    hole = a & (arr[..., 3] <= 40)
    arr[hole, :3] = src[hole]
    arr[a, 3] = np.maximum(arr[a, 3], 255 * hole[a])
    # drop specks, then split the sheet into the four figures at the emptiest column near each quarter
    # line (capes can touch, so it isn't always four separate blobs)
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
    hs = [b[3] - b[1] + 1 for b in boxes]
    K = SEATED * stand / float(np.median(hs))
    bottom = max(b[3] for b in boxes)
    frames = []
    for i, (m, b) in enumerate(zip(figs, boxes)):
        fig = arr.copy()
        fig[~m] = 0
        fig = fig[b[1]:b[3] + 1, b[0]:b[2] + 1]
        w, h = max(1, round(fig.shape[1] * K)), max(1, round(fig.shape[0] * K))
        s = shrink(fig, w, h)
        fr = np.zeros((fh, FW, 4), np.uint8)
        # where it sat in its panel, the panel's middle on the frame's middle
        x = round((b[0] - (x0s + i * panel + panel / 2)) * K) + FW // 2
        y = foot + 1 - h - round((bottom - b[3]) * K)
        x0, y0 = max(0, x), max(0, y)
        fr[y0:y0 + h - (y0 - y), x0:x0 + w - (x0 - x)] = s[y0 - y:, x0 - x:][:fh - y0, :FW - x0]
        # no stray pixels: only the figure (and anything over a few pixels joined to nothing)
        fl, fn = ndimage.label(fr[..., 3] > 0)
        fs = ndimage.sum(fr[..., 3] > 0, fl, range(1, fn + 1))
        fr[np.isin(fl, [i + 1 for i in range(fn) if fs[i] < 12])] = 0
        frames.append(fr)
    st = np.concatenate(frames, 1)
    rgb = Image.fromarray(st[..., :3]).quantize(colors=64, method=Image.Quantize.MAXCOVERAGE, dither=Image.Dither.NONE).convert("RGB")
    st[..., :3] = np.asarray(rgb)
    st[st[..., 3] == 0, :3] = 0
    Image.fromarray(st, "RGBA").save(ROOT / "assets" / "party" / f"{who}_tied.png")
    print(who, "K=%.4f" % K, "frame heights", [int(f[..., 3].any(1).sum()) for f in frames])
