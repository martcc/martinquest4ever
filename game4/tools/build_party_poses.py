"""Party move poses from Diffus renders (Seedream 5.0 Pro, Edit Image, 16:9, each member's reference image):
Joseph's GLIZZY BASH, RIZZ and PRAY (assets/party/source/joseph_moves/), and for all three the hit reaction
(assets/party/source/hurt/) and the GUARD brace and victory cheer (assets/party/source/guard_win/).

Each sheet is the full-res 2048 x 1152 render of four poses side by side on white, facing right. rembg
(isnet-general-use) cuts it; the four figures are the four biggest blobs (smaller bits join the nearest);
the whole sheet is shrunk by one factor so the first (standing) frame is the member's standing height;
each figure keeps its place in its panel (so the body leans and steps as rendered) and the strip is
centred so frame 0's feet sit where the member's battle idle stands.

Writes assets/party/<who>_<move>.png and the full-res cut next to each sheet.
    python3 tools/build_party_poses.py            (from game4/)
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
PARTY = ROOT / "assets" / "party" / "source"
# who: frame height, feet row, head (hat, kippah) to soles of the standing frame, as in their other strips
WHO = {"joseph": (120, 117, 74), "ben": (100, 97, 74), "sanjeev": (100, 97, 80)}
# (who, move): folder, sheet, frame width
MOVES = {
    ("joseph", "bash"): ("joseph_moves", "glizzy_sheet.png", 128),
    ("joseph", "rizz"): ("joseph_moves", "rizz_sheet.png", 128),
    ("joseph", "pray"): ("joseph_moves", "pray_sheet.png", 128),
    ("joseph", "hurt"): ("hurt", "joseph_hurt_sheet.png", 128),
    ("ben", "hurt"): ("hurt", "ben_hurt_sheet.png", 128),
    ("sanjeev", "hurt"): ("hurt", "sanjeev_hurt_sheet.png", 128),
    # 0 ready, 1 GUARD brace, 2 victory cheer, 3 victory pose
    ("joseph", "guard"): ("guard_win", "joseph_guard_win_sheet.png", 128),
    ("ben", "guard"): ("guard_win", "ben_guard_win_sheet.png", 128),
    ("sanjeev", "guard"): ("guard_win", "sanjeev_guard_win_sheet.png", 128),
}

# Bits the cut gave to the wrong frame, cleared in the finished frame: (who, move) -> [(frame, x0, y0, x1, y1)]
ERASE = {
    ("ben", "guard"): [(3, 40, 8, 52, 36), (3, 49, 36, 53, 58)],      # the top of the cheering frame's bow, joined to the cape
    ("joseph", "guard"): [(0, 38, 110, 58, 119)],  # the next frame's staff shadow on the floor
}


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


for (who, move), (folder, sheet, FW) in MOVES.items():
    FH, FOOT, STAND = WHO[who]
    p = PARTY / folder / sheet
    if not p.exists():
        print("no sheet yet for", who, move)
        continue
    arr = cut(p)
    src = np.array(Image.open(p).convert("RGB"))
    # Only holes rembg half-kept (mean alpha 15+) are figure; the gaps between the legs and inside a
    # raised arm come back near 0 and stay background.
    full = ndimage.binary_fill_holes(arr[..., 3] > 40)
    holes, nh = ndimage.label(full & (arr[..., 3] <= 40))
    means = ndimage.mean(arr[..., 3], holes, range(1, nh + 1))
    hole = np.isin(holes, [i + 1 for i in range(nh) if means[i] >= 15])
    a = (arr[..., 3] > 40) | hole
    # white halo: hair strands rembg half-kept carry the white backdrop in them. Near the outline, light
    # pixels it only half-kept are background.
    edge = ndimage.distance_transform_edt(a) <= 8
    light = src.min(axis=2) > 175
    a &= ~(edge & light & (arr[..., 3] < 220) & ~hole)
    arr[hole, :3] = src[hole]
    arr[a, 3] = np.maximum(arr[a, 3], 255 * hole[a])
    arr[~a] = 0
    # every pixel inside the outline is solid (the cut leaves the white stole half see-through)
    arr[a, :3] = src[a]
    arr[a, 3] = 255
    # the four figures: the four biggest blobs; smaller bits go to the nearest one. If a staff joins
    # two figures, fall back to cutting at the emptiest column near each quarter line.
    lab, n = ndimage.label(a)
    sizes = ndimage.sum(a, lab, range(1, n + 1))
    keep = [i + 1 for i in range(n) if sizes[i] >= 400]
    a = np.isin(lab, keep)
    cols = a.sum(0)
    xs_all = np.nonzero(cols)[0]
    x0s, x1s = xs_all.min(), xs_all.max()
    panel = (x1s - x0s + 1) / 4.0
    big = sorted(keep, key=lambda i: -sizes[i - 1])[:4]
    if len(big) == 4:
        cx = {i: float(np.nonzero(lab == i)[1].mean()) for i in keep}
        big.sort(key=lambda i: cx[i])
        figs = [lab == j for j in big]
        # a smaller bit (a bow or staff end the cut split off) joins the figure it is nearest to,
        # pixel to pixel; a bit far from every figure (a floor shadow, a speck) is dropped
        dist = [ndimage.distance_transform_edt(~f) for f in figs]
        for i in keep:
            if i in big:
                continue
            m = lab == i
            d = [float(dd[m].min()) for dd in dist]
            k = int(np.argmin(d))
            if d[k] <= 30:
                figs[k] |= m
        a = np.any(figs, axis=0)
    else:
        cuts = [x0s]
        for k in (1, 2, 3):
            c = int(x0s + k * panel)
            cuts.append(c - 120 + int(np.argmin(cols[c - 120:c + 121])))
        cuts.append(x1s + 1)
        xx = np.arange(a.shape[1])[None, :]
        figs = [a & (xx >= cuts[k]) & (xx < cuts[k + 1]) for k in range(4)]
    boxes = []
    for m in figs:
        ys, xs = np.nonzero(m)
        boxes.append((xs.min(), ys.min(), xs.max(), ys.max()))
    # standing height of frame 0: the head (top of the body column) to the soles
    m0 = figs[0]
    body_x = int(np.median(np.nonzero(m0[boxes[0][3] - 40:boxes[0][3]])[1]))  # around the feet
    head_top = np.nonzero(m0[:, body_x - 150:body_x + 150].any(1))[0].min()
    K = STAND / float(boxes[0][3] - head_top + 1)
    bottom = max(b[3] for b in boxes)
    # frame 0's feet centre goes to the frame centre; everything else keeps its offset from its panel
    shift = FW // 2 - round((body_x - (x0s + panel / 2)) * K)
    frames = []
    for i, (m, b) in enumerate(zip(figs, boxes)):
        fig = arr.copy()
        fig[~m] = 0
        fig = fig[b[1]:b[3] + 1, b[0]:b[2] + 1]
        w, h = max(1, round(fig.shape[1] * K)), max(1, round(fig.shape[0] * K))
        s = shrink(fig, w, h)
        fr = np.zeros((FH, FW, 4), np.uint8)
        x = round((b[0] - (x0s + i * panel + panel / 2)) * K) + shift
        y = FOOT + 1 - h - round((bottom - b[3]) * K)
        if x < 0 or x + w > FW or y < 0:
            print(move, "frame", i, "clipped: x", x, "w", w, "y", y)
        x0, y0 = max(0, x), max(0, y)
        fr[y0:y0 + h - (y0 - y), x0:x0 + w - (x0 - x)] = s[y0 - y:, x0 - x:][:FH - y0, :FW - x0]
        for k, x0, y0, x1, y1 in ERASE.get((who, move), []):
            if k == i:
                fr[y0:y1, x0:x1] = 0
        fl, fn = ndimage.label(fr[..., 3] > 0)
        fs = ndimage.sum(fr[..., 3] > 0, fl, range(1, fn + 1))
        fr[np.isin(fl, [i + 1 for i in range(fn) if fs[i] < 12])] = 0
        frames.append(fr)
    st = np.concatenate(frames, 1)
    rgb = Image.fromarray(st[..., :3]).quantize(colors=64, method=Image.Quantize.MAXCOVERAGE, dither=Image.Dither.NONE).convert("RGB")
    st[..., :3] = np.asarray(rgb)
    st[st[..., 3] == 0, :3] = 0
    Image.fromarray(st, "RGBA").save(ROOT / "assets" / "party" / f"{who}_{move}.png")
    print(who, move, "K=%.4f" % K, "boxes", [(int(f[..., 3].any(0).nonzero()[0].min()), int(f[..., 3].any(0).nonzero()[0].max())) for f in frames])
