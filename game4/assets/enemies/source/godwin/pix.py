import numpy as np
from PIL import Image
NH, FW, FH = 74, 96, 100
figs = [Image.open(f'fig{i}.png').convert('RGBA') for i in range(4)]
# one scale for all frames (from the median figure height) so breathing shows as real movement
hs = [f.height for f in figs]
sc = NH / float(np.median(hs))
frames = []
for f in figs:
    a = np.asarray(f).astype(np.float32)
    al = a[..., 3:4] / 255.0
    # erode the soft edge a little so pale background blend doesn't survive the shrink
    hard = (a[..., 3] > 200)
    from scipy.ndimage import binary_erosion
    hard = binary_erosion(hard, iterations=2)
    # feet centre: the bottom 6% rows
    ys, xs = np.where(hard)
    bot = ys.max()
    feet = xs[ys > bot - f.height * 0.06]
    cx = (feet.min() + feet.max()) / 2.0
    pm = a.copy(); pm[..., :3] *= al; pm[..., 3] = hard * 255.0
    nw, nh = max(1, round(f.width * sc)), max(1, round(f.height * sc))
    rgb = Image.fromarray(np.clip(pm[..., :3], 0, 255).astype(np.uint8)).resize((nw, nh), Image.BOX)
    am = Image.fromarray((hard * 255).astype(np.uint8)).resize((nw, nh), Image.BOX)
    alw = Image.fromarray((al[..., 0] * 255).astype(np.uint8)).resize((nw, nh), Image.BOX)
    r = np.asarray(rgb).astype(np.float32); A = np.asarray(am).astype(np.float32) / 255.0; W_ = np.asarray(alw).astype(np.float32) / 255.0
    r = r / np.maximum(W_[..., None], 1e-3)
    out = np.zeros((FH, FW, 4), np.uint8)
    keep = A >= 0.5
    x0 = int(round(FW / 2 - cx * sc)); y0 = FH - 3 - (int(round(bot * sc)))
    for yy in range(nh):
        for xx in range(nw):
            if keep[yy, xx]:
                X, Y = x0 + xx, y0 + yy
                if 0 <= X < FW and 0 <= Y < FH:
                    out[Y, X, :3] = np.clip(r[yy, xx], 0, 255); out[Y, X, 3] = 255
    frames.append(out)
strip = np.concatenate(frames, 1)
im = Image.fromarray(strip, 'RGBA')
# shared palette, hard alpha
rgb = im.convert('RGB')
q = rgb.quantize(colors=40, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert('RGB')
o = np.dstack([np.asarray(q), np.asarray(im)[..., 3]])
Image.fromarray(o, 'RGBA').save('godwin_stand.png')
print('scale', sc, 'heights', hs)
