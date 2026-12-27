"""check.py: final/*.png over dark, light and blue -> check/_all.png (whole frames) and check/_zoom_<name>.png
(2x zoom of the hair/edge area over the three backgrounds). Also counts light rim pixels."""
import glob, os, numpy as np
from PIL import Image
from scipy import ndimage
os.makedirs('check', exist_ok=True)
BGS = [(20, 20, 24), (235, 235, 235), (40, 70, 200)]
files = sorted(glob.glob('final/*.png'))
def comp(a, bg):
    al = a[..., 3:] / 255.0
    return (a[..., :3] * al + np.array(bg) * (1 - al)).astype(np.uint8)
rows = []
for f in files:
    a = np.asarray(Image.open(f)).astype(np.float32)
    h = 360; s = h / a.shape[0]
    small = np.asarray(Image.fromarray(a.astype(np.uint8)).resize((max(1, int(a.shape[1] * s)), h), Image.LANCZOS)).astype(np.float32)
    rows.append(np.concatenate([comp(small, bg) for bg in BGS], 1))
    # rim stats: edge px (alpha>0 touching alpha==0) that are light
    al = a[..., 3] > 0
    rim = al & ~ndimage.binary_erosion(al)
    lum = a[..., :3].mean(-1)
    print(os.path.basename(f), 'rim px', rim.sum(), 'rim lighter than 200:', int((rim & (lum > 200)).sum()), 'lighter than 160:', int((rim & (lum > 160)).sum()))
    # zoom: top 40% (hair) at 2x, cropped to 500 px wide around the hair
    ys, xs = np.where(a[..., 3] > 0)
    y0 = ys.min(); x0 = max(0, xs[ys < y0 + 60].mean().astype(int) - 140)
    crop = a[y0:y0 + 220, x0:x0 + 280]
    z = np.asarray(Image.fromarray(crop.astype(np.uint8)).resize((crop.shape[1] * 2, crop.shape[0] * 2), Image.NEAREST)).astype(np.float32)
    Image.fromarray(np.concatenate([comp(z, bg) for bg in BGS], 1)).save(f'check/_zoom_{os.path.basename(f)}')
W = max(r.shape[1] for r in rows)
sheet = np.concatenate([np.pad(r, ((0, 0), (0, W - r.shape[1]), (0, 0)), constant_values=128) for r in rows], 0)
Image.fromarray(sheet).save('check/_all.png')
