"""build.py : cut figures (cut/<sheet>_<i>.png) -> 24-frame torch sheet laid out like sanjeev_anims.png.

For every game frame the matching new figure is placed by fitting it to the ORIGINAL frame of
assets/party/sanjeev_anims.png: one scale per Diffus sheet (median of the per-figure best fits) and per frame
the x shift that best overlaps the original body; feet on row 97 like the original. Then pix.py's recipe
(erode the soft edge, carry colour out, SAT 1.3 / contrast 1.12 / BRI 1.08, BOX shrink, hard alpha, specks
under MINC dropped) and one shared 48-colour palette for all 24 frames.
Torch anchor = top of the rag head (+2 px, into the rag) found in the hi-res cut: the right-most thing in
the upper part of the figure. Writes out/sheet_native.png, out/anchors.json, out/fit.txt."""
import json, os, sys
import numpy as np
from PIL import Image, ImageEnhance, ImageFilter
from scipy import ndimage

GAME = 'C:/Users/marti/Documents/MartinQuest4Ever/assets/party/sanjeev_anims.png'
FW, FH = 96, 100
PLAN = json.load(open('plan.json'))      # {"frame": ["sheet", figure_index], ...}
os.makedirs('out', exist_ok=True)
orig = np.array(Image.open(GAME).convert('RGBA'))
def omask(f): return orig[:, f * FW:(f + 1) * FW, 3] > 0

def load(sheet, i):
    im = Image.open(f'cut/{sheet}_{i}.png').convert('RGBA')
    return im

def fit(im, f, scales):
    """best (score, scale, dx) of figure mask vs original frame f; feet on the original's bottom row"""
    A = np.array(im.getchannel('A')) > 128
    ys, xs = np.nonzero(A); bot = ys.max()
    om = omask(f); oys, oxs = np.nonzero(om)
    best = (-1, 0, 0)
    for s in scales:
        w, h = max(1, int(im.width * s)), max(1, int(im.height * s))
        sm = np.array(Image.fromarray(A.astype(np.uint8) * 255).resize((w, h), Image.BOX)) > 127
        oy = int(round(oys.max() - bot * s))
        for dx in range(-40, 60):
            can = np.zeros((FH, FW), bool)
            y0, x0 = oy, dx
            ys0, xs0 = max(0, -y0), max(0, -x0)
            ys1, xs1 = min(h, FH - y0), min(w, FW - x0)
            if ys1 <= ys0 or xs1 <= xs0: continue
            can[y0 + ys0:y0 + ys1, x0 + xs0:x0 + xs1] = sm[ys0:ys1, xs0:xs1]
            inter = (can & om).sum()
            rec = inter / om.sum(); prec = inter / max(1, can.sum())
            sc = 2 * rec * prec / (rec + prec + 1e-9) if 0 else (0.75 * rec + 0.25 * prec)   # torch is extra: favour recall
            if sc > best[0]: best = (sc, s, dx)
    return best

def pixelate(im, sc):
    arr = np.array(im); A = arr[..., 3]
    solid = A > 200
    E = 5
    core = ndimage.binary_erosion(solid, np.ones((3, 3)), iterations=E)
    thin = solid & ~ndimage.binary_dilation(core, np.ones((3, 3)), iterations=E + 1)
    solid = core | thin
    idx = ndimage.distance_transform_edt(~solid, return_distances=False, return_indices=True)
    rgbim = Image.fromarray(arr[..., :3][idx[0], idx[1]])
    rgbim = ImageEnhance.Color(rgbim).enhance(1.3); rgbim = ImageEnhance.Contrast(rgbim).enhance(1.12)
    rgbim = ImageEnhance.Brightness(rgbim).enhance(1.08)
    w, h = int(im.width * sc), int(im.height * sc)
    srgb = np.array(rgbim.resize((w, h), Image.BOX))
    k = max(1, int(round(1 / sc)))
    al = np.array(im.getchannel('A').resize((w, h), Image.BOX)).astype(int)
    amax = np.array(im.getchannel('A').filter(ImageFilter.MaxFilter(2 * (k // 2) + 1)).resize((w, h), Image.BOX)).astype(int)
    alpha = np.where((al > 128) | ((amax > 200) & (al > 30)), 255, 0)
    lab, nl = ndimage.label(alpha > 0, structure=np.ones((3, 3)))
    if nl > 1:
        szs = ndimage.sum(alpha > 0, lab, range(1, nl + 1))
        alpha = np.where(np.isin(lab, [i + 1 for i, z in enumerate(szs) if z >= 8]), alpha, 0)
    return Image.fromarray(np.dstack([srgb, alpha]).astype(np.uint8))

def torch_top(im):
    """hi-res (x, y) of the middle of the rag head's top: the right-most mass in the upper 55 % of the figure"""
    A = np.array(im.getchannel('A')) > 128
    ys, xs = np.nonzero(A); top, bot = ys.min(), ys.max()
    up = A[: int(top + 0.55 * (bot - top))]
    cols = np.nonzero(up.any(0))[0]
    xr = cols.max()
    band = np.zeros_like(A); band[:, max(0, xr - 70):xr + 1] = True
    # the rag head: columns of the band that have mask above the hand; take its top
    tb = A & band
    tb[int(top + 0.55 * (bot - top)):] = False
    ty = np.nonzero(tb.any(1))[0].min()
    rows = tb[ty:ty + 14]
    xx = np.nonzero(rows.any(0))[0]
    return (xx.min() + xx.max()) / 2.0, float(ty)

# 1. scale per sheet
sheets = {}
for f, (sh, i) in PLAN.items(): sheets.setdefault(sh, []).append((int(f), i))
scale_of, log = {}, []
for sh, lst in sheets.items():
    ss = []
    for f, i in lst:
        im = load(sh, i)
        oys = np.nonzero(omask(f))[0]; oh = oys.max() - oys.min()
        A = np.array(im.getchannel('A')) > 128; hh = np.nonzero(A.any(1))[0]; hh = hh.max() - hh.min()
        base = oh / hh
        sc, s, dx = fit(im, f, np.linspace(base * 0.8, base * 1.15, 15))
        ss.append(s); log.append(f'{sh} fig{i} -> frame {f}: free fit scale {s:.4f} score {sc:.3f}')
    scale_of[sh] = float(np.median(ss)); log.append(f'{sh}: scale {scale_of[sh]:.4f}')
# 2. place, pixelate
frames, anchors = [], {}
for f in range(24):
    sh, i = PLAN[str(f)]
    im = load(sh, i); s = scale_of[sh]
    sc, _, dx = fit(im, f, [s])
    small = pixelate(im, s)
    A = np.array(im.getchannel('A')) > 128; bot = np.nonzero(A.any(1))[0].max()
    oy = int(round(np.nonzero(omask(f))[0].max() - bot * s))
    fr = Image.new('RGBA', (FW, FH), (0, 0, 0, 0)); fr.alpha_composite(small, (dx, oy)) if dx >= 0 and oy >= 0 else fr.paste(small, (dx, oy), small)
    frames.append(fr)
    tx, ty = torch_top(im)
    anchors[str(f)] = [round(dx + tx * s, 1), round(oy + ty * s + 2, 1)]
    log.append(f'frame {f}: {sh} fig{i} dx {dx} oy {oy} overlap {sc:.3f} torch {anchors[str(f)]}')
sheet = Image.new('RGBA', (FW * 24, FH))
for k, fr in enumerate(frames): sheet.alpha_composite(fr, (k * FW, 0))
q = sheet.convert('RGB').quantize(48, method=Image.MEDIANCUT, dither=0).convert('RGB')
sheet = Image.merge('RGBA', (*q.split(), sheet.getchannel('A')))
sheet.save('out/sheet_native.png')
json.dump(anchors, open('out/anchors.json', 'w'), indent=1)
open('out/fit.txt', 'w').write('\n'.join(log)); print('\n'.join(log))
