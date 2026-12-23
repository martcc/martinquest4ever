"""Builds the defeated star player lying sprawled on the gym floor after the fight:
assets/gssm/star_dead.png. Cuts her idle frame into torso, arms and legs, flings the arms out and
spreads the legs around the shoulder and hip joints, lays the body down (head to the left), squashes
it onto the floor and puts a pool of blood under her. Pixels are alpha 0 or 255.
Run from game4/: python3 tools/build_star_dead.py"""
import numpy as np
from PIL import Image, ImageDraw

src = Image.open("assets/enemies/star_idle.png").crop((0, 0, 128, 150)).convert("RGBA")
a = np.array(src)
H, W = a.shape[:2]
yy, xx = np.mgrid[0:H, 0:W]
opaque = a[:, :, 3] > 127
legs = opaque & (yy >= 101)
arm_l = opaque & (yy >= 62) & (yy < 101) & (xx < 53)
arm_r = opaque & (yy >= 62) & (yy < 101) & (xx >= 76)
torso = opaque & ~legs & ~arm_l & ~arm_r
leg_l = legs & (xx < 64)
leg_r = legs & (xx >= 64)


def part(m, pivot, deg):
    p = a.copy()
    p[~m] = 0
    im = Image.fromarray(p)
    big = Image.new("RGBA", (400, 400), (0, 0, 0, 0))
    off = (200 - pivot[0], 200 - pivot[1])
    big.paste(im, off)
    return big.rotate(deg, resample=Image.NEAREST, center=(200, 200)), pivot


canvas = Image.new("RGBA", (400, 400), (0, 0, 0, 0))
pieces = [
    (leg_l, (57, 101), -22), (leg_r, (71, 101), 22),
    (torso, (64, 80), 0),
    (arm_l, (51, 64), -55), (arm_r, (78, 64), 60),
]
for m, pivot, deg in pieces:
    img, pv = part(m, pivot, deg)
    shift = (pv[0] - 64, pv[1] - 80)
    canvas.alpha_composite(img, (shift[0], shift[1]))
# lay her down, head to the left, then squash onto the floor
body = canvas.rotate(90, resample=Image.NEAREST, expand=False)
bb = body.getbbox()
body = body.crop(bb)
bw, bh = body.size
body = body.resize((bw, max(1, int(bh * 0.5))), Image.NEAREST)
bw, bh = body.size
# blood pool under the head and chest
pad = 14
out = Image.new("RGBA", (bw + pad * 2, bh + pad * 2), (0, 0, 0, 0))
d = ImageDraw.Draw(out)
rng = np.random.default_rng(7)
for k in range(9):
    cx = pad + bw * rng.uniform(0.05, 0.5)
    cy = pad + bh * rng.uniform(0.35, 0.9)
    rx, ry = rng.uniform(10, 22), rng.uniform(4, 8)
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=(110, 0, 0, 255))
for k in range(5):
    cx = pad + bw * rng.uniform(0.08, 0.45)
    cy = pad + bh * rng.uniform(0.45, 0.85)
    rx, ry = rng.uniform(5, 12), rng.uniform(2, 4)
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=(150, 0, 0, 255))
out.alpha_composite(body, (pad, pad))
o = np.array(out)
o[:, :, 3] = np.where(o[:, :, 3] > 127, 255, 0)
o[o[:, :, 3] == 0] = 0
Image.fromarray(o).crop(Image.fromarray(o).getbbox()).save("assets/gssm/star_dead.png")
print(Image.open("assets/gssm/star_dead.png").size)
