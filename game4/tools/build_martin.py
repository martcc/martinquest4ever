"""Martín as a party member: every strip and his portrait, from Diffus renders.

Sources are in assets/party/source/martin/ (Diffus, Seedream 5.0 Pro, Edit Image, 1.5K; image 1 was his
full-body reference martin_ref.png, image 2 its face enlarged, martin_ref_face.png). Each sheet is kept
untouched; the rembg cut-out (isnet-general-use, full size, before pixelation) is saved next to it as
<sheet>_cut.png.

Each sheet is N figures in R rows on white. The cut is split into rows at the empty horizontal gaps, the
figures in a row are its biggest blobs left to right (smaller bits join the nearest figure). The whole
sheet is shrunk by one factor so his standing height is HEIGHT game px (5'4": Ben and Sanjeev are 74 px
at 6'0"), then each figure goes into its frame with its feet 2 px above the bottom:
  - "panel" sheets keep each figure's place in its panel (so lunges and steps move as rendered);
  - "centre" sheets (walk, idle, crouch-walk) put each figure's hips in the middle of the frame.

Writes assets/party/martin_anims.png (0-7 walk, 8-11 front idle, 12-15 crouch down, 16-23 crouch-walk),
martin_attack.png, martin_punch.png, martin_cast.png, martin_hurt.png, martin_guard.png, martin_down.png, martin_wake.png,
and portraits/martin.png (+ backdrop and frame in his colour).

    python3 tools/build_martin.py            (from game4/)
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "party" / "source" / "martin"
OUT = ROOT / "assets" / "party"
HIP_X = 60          # "tile" sheets: where the first frame's hips go
HEIGHT = 66          # top of the hair to the soles, standing
FH, FOOT = 100, 97   # frame height, feet row

# out name: sheet, rows, figures per row, frames to take (sheet order), frame width, placement,
#           which taken frame is the standing one (sets the scale), or None to use the shared scale
SHEETS = {
    "walk": ("walk_sheet.png", 2, 4, range(8), 96, "centre", ("max", 65)),
    "idle": ("idle_sheet.png", 1, 4, range(4), 96, "centre", 0),
    "crouch": ("crouch_sheet.png", 2, 4, range(4), 96, "centre", 0),
    "crouch_walk": ("crouch_walk_sheet.png", 2, 4, range(8), 96, "centre", None),
    "attack": ("attack_sheet.png", 2, 3, range(6), 176, "tile", 0),         # frame 0 stands tall, hand on the hilt
    "cast": ("cast_sheet.png", 1, 4, range(4), 176, "panel", 0),
    "hurt": ("hurt_sheet.png", 1, 4, range(4), 128, "panel", 0),
    "punch": ("punch_sheet.png", 1, 4, range(4), 128, "panel", (0, 63)),     # bare-fist PUNCH (Titan fight): guard, wind-up, punch, back; frame 0 is a guard crouch

    "guard": ("guard_sheet.png", 1, 4, range(4), 128, "panel", 3),           # frame 3 stands tall
    "down": ("down_sheet.png", 2, 4, range(4), 176, "panel", None),
    "wake": ("down_sheet.png", 2, 4, range(4, 8), 176, "panel", 3),          # frame 3 stands again
}
# Sheets with no standing frame borrow the scale of the one named here (same render size and framing).
SCALE_FROM = {"crouch_walk": "crouch", "down": "wake"}
# Clean-ups in the finished frames: (name) -> [(frame, x0, y0, x1, y1)] cleared
ERASE: dict = {}


def shrink(a, w, h):
    """Area-average with premultiplied alpha, then hard alpha (0 or 255)."""
    a = a.astype(np.float32) / 255.0
    pre = a.copy()
    pre[..., :3] *= pre[..., 3:4]
    small = np.stack([np.asarray(Image.fromarray((pre[..., c] * 255).astype(np.uint8)).resize((w, h), Image.BOX),
                                 np.float32) / 255.0 for c in range(4)], -1)
    al = small[..., 3]
    rgb = np.where(al[..., None] > 1e-3, small[..., :3] / np.maximum(al[..., None], 1e-3), 0)
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = np.clip(rgb * 255, 0, 255).astype(np.uint8)
    out[..., 3] = np.where(al > 0.33, 255, 0)   # low enough that the thin saber blade survives
    out[out[..., 3] == 0, :3] = 0
    return out


def cut(path):
    out = path.with_name(path.stem + "_cut.png")
    if out.exists():
        return np.array(Image.open(out).convert("RGBA"))
    from rembg import new_session, remove
    c = remove(Image.open(path).convert("RGB"), session=new_session("isnet-general-use"))
    c.save(out)
    return np.array(c)


def solid(path):
    """Cut-out with a hard outline: holes rembg half-kept are figure, white halo near the edge is not."""
    arr = cut(path)
    src = np.array(Image.open(path).convert("RGB"))
    full = ndimage.binary_fill_holes(arr[..., 3] > 40)
    holes, nh = ndimage.label(full & (arr[..., 3] <= 40))
    means = ndimage.mean(arr[..., 3], holes, range(1, nh + 1)) if nh else []
    hole = np.isin(holes, [i + 1 for i in range(nh) if means[i] >= 15])
    a = (arr[..., 3] > 40) | hole
    edge = ndimage.distance_transform_edt(a) <= 8
    light = src.min(axis=2) > 228   # near-white only: the saber blade is light grey and stays
    a &= ~(edge & light & (arr[..., 3] < 220) & ~hole)
    arr[..., :3] = src
    arr[~a] = 0
    arr[a, 3] = 255
    return arr, a


def figures(a, rows, per_row):
    """Masks of every figure, row by row, left to right."""
    lab, n = ndimage.label(a)
    sizes = ndimage.sum(a, lab, range(1, n + 1))
    keep = [i + 1 for i in range(n) if sizes[i] >= 300]
    # rows: split at the widest empty horizontal gaps
    occ = np.isin(lab, keep).any(1)
    ys = np.nonzero(occ)[0]
    bands = [(ys.min(), ys.max())]
    if rows > 1:
        gaps = []
        y = ys.min()
        while y < ys.max():
            if not occ[y]:
                y1 = y
                while not occ[y1]:
                    y1 += 1
                gaps.append((y1 - y, y, y1))
                y = y1
            y += 1
        gaps = sorted(sorted(gaps, reverse=True)[:rows - 1], key=lambda g: g[1])
        bands, top = [], ys.min()
        for _, g0, g1 in gaps:
            bands.append((top, g0 - 1))
            top = g1
        bands.append((top, ys.max()))
    com = {i: ndimage.center_of_mass(lab == i) for i in keep}
    out = []
    for b0, b1 in bands:
        ids = [i for i in keep if b0 <= com[i][0] <= b1]
        big = sorted(ids, key=lambda i: -sizes[i - 1])[:per_row]
        big.sort(key=lambda i: com[i][1])
        figs = [lab == j for j in big]
        dist = [ndimage.distance_transform_edt(~f) for f in figs]
        for i in ids:
            if i in big:
                continue
            m = lab == i
            d = [float(dd[m].min()) for dd in dist]
            k = int(np.argmin(d))
            if d[k] <= 40:
                figs[k] |= m
        out.append(figs)
    return out


def hips_x(m):
    """x of the body: the median of the figure's pixels in the band around the belt (45-60% down)."""
    ys, xs = np.nonzero(m)
    y0, y1 = ys.min(), ys.max()
    band = (ys > y0 + 0.40 * (y1 - y0)) & (ys < y0 + 0.60 * (y1 - y0))
    return float(np.median(xs[band]))


cache = {}
scales = {}
strips = {}
order = sorted(SHEETS, key=lambda k: k in SCALE_FROM)   # sheets that set a scale go first
for name in order:
    sheet, rows, per_row, take, FW, place, stand = SHEETS[name]
    p = SRC / sheet
    if not p.exists():
        print("no sheet yet:", sheet)
        continue
    if sheet not in cache:
        arr, a = solid(p)
        cache[sheet] = (arr, a, figures(a, rows, per_row))
    arr, a, figrows = cache[sheet]
    allf = [f for r in figrows for f in r]
    if len(allf) != rows * per_row:
        print(name, ": found", len(allf), "figures, wanted", rows * per_row)
    figs = [allf[i] for i in take if i < len(allf)]
    boxes = []
    for m in figs:
        ys, xs = np.nonzero(m)
        boxes.append((xs.min(), ys.min(), xs.max(), ys.max()))
    if stand is not None:
        # stand: index of the standing frame, or (index, its height in px), or ("max", height of the tallest)
        idx_s, hgt = stand if isinstance(stand, tuple) else (stand, HEIGHT)
        if idx_s == "max":
            K = hgt / float(max(b[3] - b[1] + 1 for b in boxes))
        else:
            b = boxes[idx_s]
            K = hgt / float(b[3] - b[1] + 1)
    else:
        K = scales.get(SCALE_FROM.get(name), None)
        if K is None:   # fall back to the tallest figure being standing height
            K = HEIGHT / float(max(b[3] - b[1] + 1 for b in boxes))
    scales[name] = K
    # panels: the row's span split evenly
    frames = []
    for i, (m, b) in enumerate(zip(figs, boxes)):
        idx = list(take)[i]
        r = idx // per_row
        rowm = np.any(figrows[r], axis=0)
        cols = np.nonzero(rowm.any(0))[0]
        x0s, x1s = cols.min(), cols.max()
        panel = (x1s - x0s + 1) / per_row
        fig = arr.copy()
        fig[~m] = 0
        fig = fig[b[1]:b[3] + 1, b[0]:b[2] + 1]
        w, h = max(1, round(fig.shape[1] * K)), max(1, round(fig.shape[0] * K))
        s = shrink(fig, w, h)
        if place == "tile":
            # the sheet is cut into equal tiles from one static-camera video: keep each figure where it
            # stands in its tile, with the first frame's hips at HIP_X (room in front for the blade)
            tw = arr.shape[1] / per_row
            if i == 0:
                tshift = HIP_X - round((hips_x(m) - (idx % per_row) * tw) * K)
            x = round((b[0] - (idx % per_row) * tw) * K) + tshift
            ground = max(np.nonzero(f)[0].max() for f in figrows[r])
            y = FOOT + 1 - h - round((ground - b[3]) * K)
        elif place == "centre":
            x = FW // 2 - round((hips_x(m) - b[0]) * K)
            y = FOOT + 1 - h
        else:
            # the first frame's hips go to the frame centre; the rest keep their offset in their panel
            i0 = list(take)[0]
            c0 = np.nonzero(np.any(figrows[i0 // per_row], axis=0).any(0))[0]
            p0 = (c0.max() - c0.min() + 1) / per_row
            shift = FW // 2 - round((hips_x(figs[0]) - (c0.min() + (i0 % per_row) * p0 + p0 / 2)) * K)
            x = round((b[0] - (x0s + (idx % per_row) * panel + panel / 2)) * K) + shift
            # every figure of the row stands on the row's ground line (its lowest sole)
            ground = max(np.nonzero(f)[0].max() for f in figrows[r])
            y = FOOT + 1 - h - round((ground - b[3]) * K)
        fr = np.zeros((FH, FW, 4), np.uint8)
        if x < 0 or x + w > FW or y < 0:
            print(name, "frame", i, "clipped: x", x, "w", w, "y", y)
        x0, y0 = max(0, x), max(0, y)
        piece = s[y0 - y:, x0 - x:][:FH - y0, :FW - x0]
        fr[y0:y0 + piece.shape[0], x0:x0 + piece.shape[1]] = piece
        for k, ex0, ey0, ex1, ey1 in ERASE.get(name, []):
            if k == i:
                fr[ey0:ey1, ex0:ex1] = 0
        fl, fn = ndimage.label(fr[..., 3] > 0)
        fs = ndimage.sum(fr[..., 3] > 0, fl, range(1, fn + 1))
        fr[np.isin(fl, [j + 1 for j in range(fn) if fs[j] < 12])] = 0
        frames.append(fr)
    strips[name] = np.concatenate(frames, 1)
    print(name, "K=%.4f" % K, len(frames), "frames")

# pale fringe: light outline pixels sitting against dark ones (hair, boots) are left-over white backdrop
def peel(st):
    for _ in range(2):
        a = st[..., 3] > 0
        lum = st[..., :3].astype(np.int32).mean(2)
        edge = a & ~ndimage.binary_erosion(a)
        dark = (lum < 90) & a
        nd = ndimage.uniform_filter(dark.astype(np.float32), 3) * 9
        na = ndimage.uniform_filter(a.astype(np.float32), 3) * 9
        bad = edge & (lum > 140) & (nd >= 0.5 * (na - 1))
        st[bad] = 0
    return st


for n in strips:
    st = strips[n]   # no peel: it deleted his white shirt along the outline (birefnet cuts need none)
    # the peel can cut a hair-thin piece loose: drop specks under 6 px
    lab, k = ndimage.label(st[..., 3] > 0)
    if k > 1:
        sz = ndimage.sum(st[..., 3] > 0, lab, range(1, k + 1))
        st[np.isin(lab, [j + 1 for j in range(k) if sz[j] < 6])] = 0
    strips[n] = st

# one palette for every strip, so colours match between animations
names = [n for n in SHEETS if n in strips]
big = np.concatenate([strips[n].reshape(-1, 4) for n in names], 0)
solid_px = big[big[..., 3] > 0][:, :3]
pal_img = Image.fromarray(solid_px.reshape(1, -1, 3)).quantize(colors=56, method=Image.Quantize.MAXCOVERAGE,
                                                              dither=Image.Dither.NONE)
for n in names:
    st = strips[n]
    q = Image.fromarray(st[..., :3]).quantize(palette=pal_img, dither=Image.Dither.NONE).convert("RGB")
    st[..., :3] = np.asarray(q)
    st[st[..., 3] == 0, :3] = 0

ANIMS = ["walk", "idle", "crouch", "crouch_walk"]
if all(n in strips for n in ANIMS):
    Image.fromarray(np.concatenate([strips[n] for n in ANIMS], 1), "RGBA").save(OUT / "martin_anims.png")
for n in names:
    if n not in ANIMS:
        Image.fromarray(strips[n], "RGBA").save(OUT / f"martin_{n}.png")
print("wrote", names)


# ---- portrait: chest-up render -> 80x80 pixel art shown 4x (320x320), hard alpha -------------------------
P = SRC / "portrait_take2.png"
if P.exists():
    pa = cut(P)
    src = np.array(Image.open(P).convert("RGB"))
    a = pa[..., 3] > 128
    lab, n = ndimage.label(a)
    if n:
        sizes = ndimage.sum(a, lab, range(1, n + 1))
        a = lab == (int(np.argmax(sizes)) + 1)
    ys, xs = np.nonzero(a)
    top = ys.min()
    side = int((pa.shape[0] - top) * 1.0)          # hair top near the top edge, chest cut at the bottom
    cx = int(np.median(xs[ys < top + side // 3]))   # centred on the head
    y0 = max(0, top + int(side * 0.05))   # trims the top of his big hair so the face sits where the others' do
    side = min(side, pa.shape[0] - y0)              # the chest still reaches the bottom edge
    x0 = max(0, min(pa.shape[1] - side, cx - side // 2))
    crop = np.zeros((side, side, 4), np.uint8)
    piece = np.dstack([src, (a * 255).astype(np.uint8)])[y0:y0 + side, x0:x0 + side]
    crop[:piece.shape[0], :piece.shape[1]] = piece
    crop[..., :3] = (crop[..., :3].astype(np.float32) * 0.84).astype(np.uint8)   # down to the cast's darker studio light
    small = shrink(crop, 80, 80)
    q = Image.fromarray(small[..., :3]).quantize(colors=64, method=Image.Quantize.MAXCOVERAGE, dither=Image.Dither.NONE)
    small[..., :3] = np.asarray(q.convert("RGB"))
    small[small[..., 3] == 0, :3] = 0
    Image.fromarray(small, "RGBA").resize((320, 320), Image.NEAREST).save(OUT / "portraits" / "martin.png")
    print("portrait: crop", x0, y0, side)
