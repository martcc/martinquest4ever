"""The nurse's office torch, from the Diffus render (assets/gssm/source/torch.png, already cut out; the
untouched high-res takes are in MartinQuest4Ever_work/nurse_torch on Martin's PC, see SOURCES.md there):

  assets/gssm/nurse_office/torch.png   lying on the floor in the slit's light, at the party's scale (shown 4x)
  assets/gssm/nurse_office/torch_glow.png  a glowing outline round it (Martin: the torch wasn't obvious), drawn
                                       in front of the dark at screen resolution, pulsing (level file "pulse")
  assets/icons/torch_{16,24,32,64}.png the item icon, on the diagonal like the other icons

Shrunk with premultiplied alpha, then the alpha snapped hard so no half-see-through edge pixel is left.
Run from game4/:  python tools/build_torch.py   (then tools/build_nurse_office.py, which lights it)
"""
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = Image.open(ROOT / "assets" / "gssm" / "source" / "torch.png").convert("RGBA")


def shrink(im, w, h, colors=24):
    a = np.asarray(im).astype(np.float32) / 255.0
    pre = a.copy()
    pre[..., :3] *= pre[..., 3:4]                                      # premultiply so the edge never pulls in background
    small = np.stack([np.asarray(Image.fromarray((pre[..., c] * 255).astype(np.uint8)).resize((w, h), Image.LANCZOS),
                                 np.float32) / 255.0 for c in range(4)], -1)
    al = small[..., 3]
    rgb = np.where(al[..., None] > 1e-3, small[..., :3] / np.maximum(al[..., None], 1e-3), 0)
    keep = al > 0.5
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = np.clip(rgb * 255, 0, 255).astype(np.uint8)
    out[..., 3] = np.where(keep, 255, 0)
    img = Image.fromarray(out, "RGBA")
    q = img.convert("RGB").quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    q = np.asarray(q).copy()
    res = np.zeros((h, w, 4), np.uint8)
    res[..., :3] = q
    res[..., 3] = out[..., 3]
    res[res[..., 3] == 0, :3] = 0
    return Image.fromarray(res, "RGBA")


def tight(im):
    return im.crop(im.getbbox())


def check(im, name):
    a = np.asarray(im)
    semi = ((a[..., 3] > 0) & (a[..., 3] < 255)).sum()
    edge = a[..., 3] == 255
    pad = np.pad(edge, 1)
    border = edge & ~(pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:])
    light = (a[..., :3].min(2) > 200) & border
    print(f"{name}: {im.size}, half-see-through px {semi}, whitish edge px {light.sum()}")


# on the floor: about 60 cm long against the ~55 px tall party, tilted to lie along the streak of light
# (head to the left and a little lower, as the streak runs down-left from the door)
LONG = 28
floor = tight(SRC.rotate(13, resample=Image.BICUBIC, expand=True))
fh = max(1, round(floor.height * LONG / floor.width))
spr = tight(shrink(floor, LONG, fh))
# a 1 px contact shadow under it so it sits on the tile
a = np.asarray(spr).copy()
H, W = a.shape[:2]
outp = np.zeros((H + 1, W, 4), np.uint8)
for x in range(W):
    ys = np.nonzero(a[:, x, 3])[0]
    if len(ys):
        outp[ys[-1] + 1, x] = (12, 10, 8, 150)
outp[:H][a[..., 3] > 0] = a[a[..., 3] > 0]
spr = Image.fromarray(outp, "RGBA")
dest = ROOT / "assets" / "gssm" / "nurse_office" / "torch.png"
spr.save(dest)
check(spr, "floor torch")

# the glow outline, at screen resolution (4x): a bright warm line hugging the torch, a soft halo outside it
GP = 10                                                               # padding round it, screen px
m = np.asarray(spr)[..., 3] == 255
m4 = np.kron(m, np.ones((4, 4), bool))
m4 = np.pad(m4, GP)
def dilate(b, r):
    out = b.copy()
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            if dx * dx + dy * dy <= r * r:
                out |= np.roll(np.roll(b, dy, 0), dx, 1)
    return out
core = dilate(m4, 2) & ~m4
halo = np.zeros(m4.shape, np.float32)
for r, a_ in ((4, 0.7), (6, 0.42), (9, 0.2)):
    halo = np.maximum(halo, (dilate(m4, r) & ~m4) * a_)
g = np.zeros(m4.shape + (4,), np.uint8)
g[..., :3] = (255, 214, 130)
g[..., 3] = (np.maximum(halo, core * 1.0) * 255).astype(np.uint8)
g[core, :3] = (255, 240, 200)
Image.fromarray(g, "RGBA").save(ROOT / "assets" / "gssm" / "nurse_office" / "torch_glow.png")
print("glow", g.shape[1], "x", g.shape[0], "screen px, padding", GP)

# the item icons: on the diagonal, head up and right like the key
diag = tight(SRC.rotate(-140, resample=Image.BICUBIC, expand=True))
for n in (16, 24, 32, 64):
    fit = round(n * 0.94)
    s = fit / max(diag.size)
    ic = tight(shrink(diag, max(1, round(diag.width * s)), max(1, round(diag.height * s)), colors=32 if n >= 32 else 16))
    canvas = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    canvas.alpha_composite(ic, ((n - ic.width) // 2, (n - ic.height) // 2))
    canvas.save(ROOT / "assets" / "icons" / f"torch_{n}.png")
    check(canvas, f"icon {n}")
