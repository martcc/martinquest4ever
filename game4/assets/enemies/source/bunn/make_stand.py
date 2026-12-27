"""Mrs. Bunn standing behind her desk, breathing. From the Diffus take 2 screenshot (her on white, x 512..1056):
rembg isnet cut -> cut_full.png, pixelated to NH px tall in a 96 x 100 frame (feet 3 px off the bottom),
40 colours, alpha 0/255; then the breathing: chest up 1 px, then shoulders and head 1 px more.
Frames 0, 1, 2, 1 -> ../../bunn_stand.png. Run from this folder."""
import numpy as np
from PIL import Image
from rembg import remove, new_session
from scipy.ndimage import binary_erosion

NH, FW, FH = 66, 96, 100
src = Image.open("bunn_stand_take2.jpg").convert("RGB").crop((512, 0, 1056, 726))
cut = remove(src, session=new_session("isnet-general-use"))
cut.save("cut_full.png")
f = cut.crop(cut.getbbox())
a = np.asarray(f).astype(np.float32)
al = a[..., 3] / 255.0
hard = binary_erosion(a[..., 3] > 200, iterations=2)
ys, xs = np.where(hard)
bot = ys.max()
feet = xs[ys > bot - f.height * 0.06]
cx = (feet.min() + feet.max()) / 2.0
sc = NH / float(f.height)
nw, nh = max(1, round(f.width * sc)), max(1, round(f.height * sc))
pm = a[..., :3] * al[..., None]
rgb = np.asarray(Image.fromarray(np.clip(pm, 0, 255).astype(np.uint8)).resize((nw, nh), Image.BOX)).astype(np.float32)
A = np.asarray(Image.fromarray((hard * 255).astype(np.uint8)).resize((nw, nh), Image.BOX)) / 255.0
Wt = np.asarray(Image.fromarray((al * 255).astype(np.uint8)).resize((nw, nh), Image.BOX)) / 255.0
rgb = rgb / np.maximum(Wt[..., None], 1e-3)
out = np.zeros((FH, FW, 4), np.uint8)
x0 = int(round(FW / 2 - cx * sc)); y0 = FH - 3 - int(round(bot * sc))
for yy in range(nh):
    for xx in range(nw):
        if A[yy, xx] >= 0.5 and 0 <= x0 + xx < FW and 0 <= y0 + yy < FH:
            out[y0 + yy, x0 + xx, :3] = np.clip(rgb[yy, xx], 0, 255); out[y0 + yy, x0 + xx, 3] = 255
q = Image.fromarray(out[..., :3]).quantize(colors=40, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
f0 = np.dstack([np.asarray(q), out[..., 3]])
ys = np.where(f0[..., 3].any(1))[0]
top, h = ys.min(), ys.max() - ys.min()
arm, waist = top + int(h * 0.27), top + int(h * 0.46)


def lift(s, b, k=1):
    o = s.copy()
    o[:b - k] = s[k:b]
    return o


f1 = lift(f0, waist)
f2 = lift(f1, arm)
Image.fromarray(np.concatenate([f0, f1, f2, f1], 1), "RGBA").save("../../bunn_stand.png")
print("height", h + 1, "scale", sc)
