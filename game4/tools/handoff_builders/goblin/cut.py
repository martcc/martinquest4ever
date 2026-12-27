"""cut.py: raw/<sheet>.png -> cut/<sheet>_<i>.png, one RGBA per figure, full res, unpixelated.
1. rembg isnet-general-use matte of the whole sheet (kept as cut/_<sheet>_matte.png).
2. Pieces within 25 px are grouped so a hand/bag the matte splits stays with its figure; the N biggest
   groups, left to right, are the figures.
3. Edge band (outer 6 px + any soft matte): alpha re-measured from colour against the local background grey
   (projection of bg-I onto bg-F, F = figure colour carried out from solid interior), alpha only goes down;
   colours un-mixed from the background and capped at the colour just inside, so no light halo.
   Faint alpha (<0.3: floor shadow, haze) dropped; specks removed.
4. Crop tight, 16 px margin."""
import sys, numpy as np
from PIL import Image
from rembg import remove, new_session
from scipy import ndimage
sess = new_session('isnet-general-use')

def refine(I, a, bgimg):
    a = a.copy(); a[a >= 250/255] = 1.0
    solid = ndimage.binary_erosion(a > 0.98, iterations=4)
    Fs = np.stack([ndimage.median_filter(I[..., c], size=5) for c in range(3)], -1)
    _, (iy, ix) = ndimage.distance_transform_edt(~solid, return_indices=True)
    F = Fs[iy, ix]
    band = ((ndimage.distance_transform_edt(a > 0.02) <= 6) | (a < 0.98)) & (a > 0)
    bg = bgimg
    d = bg - F
    ac = np.clip(((bg - I) * d).sum(-1) / np.maximum((d * d).sum(-1), 1.0), 0, 1)
    # only trust the colour estimate where figure and background differ clearly
    trust = (d * d).sum(-1) > 40 ** 2
    a2 = np.where(band & trust, np.minimum(a, ac), a)
    a2[a2 < 0.3] = 0
    lab, n = ndimage.label(a2 > 0)
    if n:
        sz = ndimage.sum(np.ones_like(a2), lab, range(1, n + 1))
        big = 1 + np.argmax(sz); keep = lab == big
        near = ndimage.binary_dilation(keep, iterations=3)
        for k in range(1, n + 1):
            if k != big and sz[k-1] >= 6 and (near & (lab == k)).any(): keep |= lab == k
        a2 = np.where(keep, a2, 0)
    # white sneaker soles are nearly the background colour, so the matte bites notches/holes into them.
    # Near solid bright pixels only (soles; hair and skin have none), close small gaps and fill holes.
    lum = I.mean(-1)
    seed = (a2 > 0.95) & (lum > 175)
    seed = ndimage.binary_opening(seed, iterations=1)
    if seed.any():
        zone = ndimage.binary_dilation(seed, iterations=10)
        msk = a2 > 0.5
        closed = ndimage.binary_fill_holes(ndimage.binary_closing(msk, iterations=5))
        add = zone & closed & ~msk & (lum > 150)
        a2 = np.where(add, 1.0, a2)
    am = np.maximum(a2, 1e-3)[..., None]
    C = np.clip((I - (1 - am) * bg) / am, 0, 255)
    semi = (a2 > 0) & (a2 < 1)
    C[semi] = np.minimum(C[semi], F[semi] + 12)
    return C, a2

for spec in sys.argv[1:]:
    name, n = spec.split(':'); n = int(n)
    src = Image.open(f'raw/{name}.png').convert('RGB')
    I = np.asarray(src).astype(np.float32)
    m = np.asarray(remove(src, session=sess, only_mask=True)).astype(np.float32)
    Image.fromarray(m.astype(np.uint8)).save(f'cut/_{name}_matte.png')
    # local background: blur of the pixels the matte calls background, filled in under the figures
    bgm = m < 5
    _, (iy, ix) = ndimage.distance_transform_edt(~bgm, return_indices=True)
    bgfill = I[iy, ix]
    bgimg = np.stack([ndimage.uniform_filter(bgfill[..., c], 61) for c in range(3)], -1)
    b = m > 40
    grp, k = ndimage.label(ndimage.binary_dilation(b, iterations=12))
    sz = ndimage.sum(b, grp, range(1, k + 1))
    objs = ndimage.find_objects(grp)
    keep = np.argsort(sz)[::-1][:n] + 1
    keep = sorted(keep, key=lambda q: objs[q-1][1].start)
    for i, q in enumerate(keep):
        sl = objs[q-1]
        pad = 20
        y0, y1 = max(0, sl[0].start-pad), min(I.shape[0], sl[0].stop+pad)
        x0, x1 = max(0, sl[1].start-pad), min(I.shape[1], sl[1].stop+pad)
        a = np.where((grp == q) & (m > 3), m, 0)[y0:y1, x0:x1] / 255.0
        C, a2 = refine(I[y0:y1, x0:x1], a, bgimg[y0:y1, x0:x1])
        out = np.dstack([C, a2 * 255]).clip(0, 255).astype(np.uint8); out[a2 == 0] = 0
        ys, xs = np.where(a2 > 0); M = 16
        out = out[max(0, ys.min()-M):ys.max()+1+M, max(0, xs.min()-M):xs.max()+1+M]
        Image.fromarray(out, 'RGBA').save(f'cut/{name}_{i}.png')
        print(name, i, 'at', x0 + max(0, xs.min()-M), y0 + max(0, ys.min()-M), 'size', out.shape[1], out.shape[0])
