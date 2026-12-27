"""finalize.py: picked cuts -> final/ (same names as the game folder), all at ONE camera scale.
Scale yardstick = the T-shirt area (sqrt of purple px), compared on the upright poses:
run sheet ~187, sheet1 standing startled 256, sheet3 startled 232. Everything is brought DOWN to the run
sheet's scale (no upscaling): sheet1 x187/256, sheet3 x187/232.
Each animation shares one canvas: frames keep their sheet ground line (feet on the same floor y,
the flight frame stays raised) and are lined up on the shirt's centre x. Premultiplied Lanczos resize."""
import numpy as np
from PIL import Image
S1, S2, S3 = 187/256, 1.0, 187/232
# (out name, cut file, sheet x, sheet y, scale) -- x,y = where cut.py cropped it in its sheet
ANIMS = {
 'rummage': [('rummage_1', 'sheet1_rummage_startled_0', 54, 565, S1),
             ('rummage_2', 'sheet1_rummage_startled_1', 764, 519, S1),
             ('rummage_3', 'sheet1_rummage_startled_2', 1466, 529, S1)],
 'startled': [('startled', 'sheet3_startled_crop_1', 425, 111, S3)],
 'run': [('run_1', 'sheet2_run_0', 47, 348, S2), ('run_2', 'sheet2_run_1', 866, 344, S2),
         ('run_3', 'sheet2_run_2', 1353, 328, S2), ('run_4', 'sheet2_run_3', 2142, 339, S2)],
}
def rs(a, s):
    if s == 1.0: return a.astype(np.float32)
    f = a.astype(np.float32); al = f[..., 3:] / 255
    pm = np.dstack([f[..., :3] * al, f[..., 3:]])
    w, h = round(a.shape[1] * s), round(a.shape[0] * s)
    ch = [np.asarray(Image.fromarray(pm[..., c]).resize((w, h), Image.LANCZOS)) for c in range(4)]
    out = np.dstack(ch).clip(0, 255); al = out[..., 3:] / 255
    out[..., :3] = np.where(al > 0, out[..., :3] / np.maximum(al, 1e-3), 0)
    return out.clip(0, 255)
M = 16
for anim, frames in ANIMS.items():
    items = []
    for out, f, x, y, s in frames:
        a = rs(np.asarray(Image.open(f'cut/{f}.png')), s)
        al = a[..., 3]
        r, g, b = a[..., 0], a[..., 1], a[..., 2]
        shirt = (al > 200) & (b > r) & (r > g + 10) & (b < 140)
        cx = np.where(shirt)[1].mean()
        items.append((out, a, cx, y * s))
    left = max(cx for _, _, cx, _ in items); right = max(a.shape[1] - cx for _, a, cx, _ in items)
    top = min(ty for *_, ty in items); bot = max(ty + a.shape[0] for _, a, _, ty in items)
    W, H = int(np.ceil(left + right)), int(np.ceil(bot - top))
    for out, a, cx, ty in items:
        c = np.zeros((H, W, 4), np.float32)
        ox, oy = int(round(left - cx)), int(round(ty - top))
        c[oy:oy + a.shape[0], ox:ox + a.shape[1]] = a
        c = c.clip(0, 255).astype(np.uint8); c[c[..., 3] < 8] = 0
        Image.fromarray(c, 'RGBA').save(f'final/{out}.png')
        print(out, W, H)
