"""Draws assets/gssm/closeup_sris_painted.png, the painted fallback for the close-up that cuts in when the party finds Dr. Sris in
the courtyard pile. 384 x 216, painted with real lighting (every shape is a height field lit from
the upper left) and then reduced to a pixel-art palette.

The face is made up, not anyone real: a gaunt, bald old man with grey stubble and round wire
glasses (one lens cracked), lying with his head tipped back among the other bodies. His torn white
shirt and the faculty ID on his lanyard ("DR. SRIS") tell you who it is.
Run from game4/:  python tools/build_closeup_sris.py
"""
from pathlib import Path
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
W, H = 384, 216
rng = np.random.default_rng(5)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
L = np.array([-0.5, -0.62, 0.6], np.float32)
L /= np.linalg.norm(L)


def noise(scale, seed):
    """Smooth value noise in 0..1 at roughly `scale` pixels."""
    r = np.random.default_rng(seed)
    g = r.random((H // scale + 3, W // scale + 3)).astype(np.float32)
    im = Image.fromarray((g * 255).astype(np.uint8)).resize((W + 3 * scale, H + 3 * scale), Image.BICUBIC)
    return np.asarray(im, np.float32)[:H, :W] / 255.0


def lit(z, gx, gy, albedo, ambient=0.28):
    """Lambert light for a height field with gradient (gx, gy)."""
    n = np.stack([-gx, -gy, np.ones_like(z)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    d = np.clip(n @ L, 0, 1)
    return albedo * (ambient + 0.85 * d)[..., None]


canvas = np.zeros((H, W, 3), np.float32) + np.array([16, 14, 13], np.float32)
depth = np.full((H, W), -1e9, np.float32)


def put(mask, color, zbuf):
    sel = mask & (zbuf > depth)
    canvas[sel] = color[sel]
    depth[sel] = zbuf[sel]


# ------------------------------------------------------------------ limbs and bodies (capsules)
SKINS = [(122, 112, 94), (108, 100, 86), (132, 118, 98), (96, 94, 82), (116, 100, 90), (100, 106, 88)]
CLOTH = [(58, 62, 78), (88, 70, 54), (70, 72, 70), (150, 146, 136), (60, 48, 44)]


def capsule(x0, y0, x1, y1, r, col, zbase, ambient=0.22):
    ax, ay = x1 - x0, y1 - y0
    t = np.clip(((xx - x0) * ax + (yy - y0) * ay) / (ax * ax + ay * ay), 0, 1)
    px_, py_ = x0 + t * ax, y0 + t * ay
    dx, dy = xx - px_, yy - py_
    d = np.hypot(dx, dy)
    m = d < r
    z = np.sqrt(np.clip(1 - (d / r) ** 2, 0, 1))
    gx = np.where(m, -dx / (r * np.maximum(z, 0.15)) * 0.9, 0)
    gy = np.where(m, -dy / (r * np.maximum(z, 0.15)) * 0.9, 0)
    mott = 0.85 + 0.3 * noise(6, abs(int(x0 * 7 + y0)))
    alb = np.array(col, np.float32)[None, None, :] * mott[..., None]
    put(m, lit(z, -gx, -gy, alb, ambient), zbase + z * r)


rs = np.random.default_rng(9)
for _ in range(26):                                      # the pile behind him, in shadow
    x0, y0 = rs.uniform(-40, W + 40), rs.uniform(-30, H + 30)
    ang, ln = rs.uniform(0, math.pi), rs.uniform(60, 160)
    col = SKINS[rs.integers(len(SKINS))] if rs.random() < 0.6 else CLOTH[rs.integers(len(CLOTH))]
    col = tuple(c * 0.55 for c in col)
    capsule(x0, y0, x0 + math.cos(ang) * ln, y0 + math.sin(ang) * ln, rs.uniform(9, 17), col, rs.uniform(-60, -20), 0.15)

# ------------------------------------------------------------------ shoulders and torn white shirt
HX, HY, R = 196.0, 86.0, 44.0          # head centre and radius (px)
TILT = math.radians(-16)
sh = np.hypot((xx - 196) / 150, (yy - 232) / 86)
m = sh < 1
z = np.sqrt(np.clip(1 - sh ** 2, 0, 1))
shirt = np.array([228, 226, 214], np.float32) * (0.9 + 0.2 * noise(5, 3))[..., None]
stain = noise(14, 4)
shirt = shirt * (1 - 0.45 * np.clip((stain - 0.66) * 3, 0, 1))[..., None] * np.array([1, 0.97, 0.88])
gx = np.where(m, (xx - 196) / 150 ** 2 * 150 / np.maximum(z, 0.2) * 0.5, 0)
gy = np.where(m, (yy - 232) / 86 ** 2 * 86 / np.maximum(z, 0.2) * 0.5, 0)
put(m, lit(z, gx, gy, shirt), z * 40)
# open collar and a tear showing the chest
for cx, side in ((176, -1), (216, 1)):
    col = (np.abs(xx - cx - side * (yy - 150) * 0.5) < 9) & (yy > 140) & (yy < 176)
    canvas[col & m] *= 0.82
neck_open = ((xx - 196) / 22) ** 2 + ((yy - 158) / 26) ** 2 < 1
chest = np.array([110, 98, 80], np.float32)[None, None, :] * (0.8 + 0.3 * noise(4, 6))[..., None]
put(neck_open, lit(np.full((H, W), 0.8), np.zeros((H, W)), (yy - 150) / 60, chest), np.full((H, W), 41.0))
tear = (np.abs(yy - (184 + 0.35 * (xx - 250))) < 3 + 4 * noise(3, 7)) & (xx > 236) & (xx < 300)
canvas[tear & m] = canvas[tear & m] * 0.35

# collar points and the button placket
im0 = Image.fromarray(np.clip(canvas, 0, 255).astype(np.uint8))
d0 = ImageDraw.Draw(im0)
d0.polygon([(172, 140), (150, 168), (182, 176)], fill=(232, 230, 220), outline=(150, 148, 140))
d0.polygon([(220, 138), (246, 164), (212, 176)], fill=(214, 212, 202), outline=(140, 138, 130))
d0.line([(197, 180), (200, 216)], fill=(170, 168, 158))
for by_ in (190, 206):
    d0.ellipse((197, by_, 201, by_ + 3), fill=(236, 234, 226), outline=(120, 118, 110))
canvas = np.asarray(im0, np.float32).copy()

# ------------------------------------------------------------------ neck
neck = (np.abs(xx - (196 + (yy - 120) * 0.12)) < 20) & (yy > 112) & (yy < 162)
nz = np.sqrt(np.clip(1 - ((xx - 196) / 20) ** 2, 0, 1))
skin_alb = np.array([138, 112, 88], np.float32)
alb = skin_alb[None, None, :] * (0.85 + 0.25 * noise(4, 8))[..., None]
put(neck, lit(nz, (xx - 196) / 30, np.full((H, W), -0.1), alb), 44 + nz * 10)
# tendons and the hollow under the jaw
for tx in (186, 206):
    canvas[neck & (np.abs(xx - tx - (yy - 120) * 0.12) < 1.5)] *= 0.8

# ------------------------------------------------------------------ the head
c, s = math.cos(TILT), math.sin(TILT)
u = ((xx - HX) * c + (yy - HY) * s) / R
v = (-(xx - HX) * s + (yy - HY) * c) / R


def g(cu, cv, su, sv, amp):
    return amp * np.exp(-(((u - cu) / su) ** 2 + ((v - cv) / sv) ** 2))


aw = 1.0 - 0.32 * np.clip(v - 0.15, 0, 1) - 0.1 * np.clip(-v - 0.6, 0, 1)
head_r = (u / aw) ** 2 + (v / 1.22) ** 2
hm = head_r < 1
hz = np.sqrt(np.clip(1 - head_r, 0, 1)) * 0.9
hz += g(0, -0.3, 0.7, 0.1, 0.10)                                      # brow ridge
hz += g(-0.37, -0.08, 0.17, 0.13, -0.32) + g(0.37, -0.08, 0.17, 0.13, -0.32)   # sunken sockets
hz += g(-0.37, -0.06, 0.09, 0.05, 0.07) + g(0.37, -0.06, 0.09, 0.05, 0.07)     # closed lids
hz += g(0, 0.1, 0.07, 0.3, 0.22) + g(0, 0.34, 0.11, 0.08, 0.12)               # nose, tip
hz += g(-0.13, 0.38, 0.05, 0.04, -0.08) + g(0.13, 0.38, 0.05, 0.04, -0.08)     # nostrils
hz += g(-0.56, 0.12, 0.14, 0.12, 0.10) + g(0.56, 0.12, 0.14, 0.12, 0.10)       # cheekbones
hz += g(-0.46, 0.45, 0.16, 0.18, -0.16) + g(0.46, 0.45, 0.16, 0.18, -0.16)     # hollow cheeks
hz += g(-0.82, -0.36, 0.14, 0.2, -0.08) + g(0.82, -0.36, 0.14, 0.2, -0.08)     # temples
hz += g(0, 0.62, 0.26, 0.04, -0.05)                                   # lips
hz += g(0, 0.9, 0.2, 0.12, 0.07)                                      # chin
hgy, hgx = np.gradient(hz * R * 0.9)
skin = np.array([142, 114, 88], np.float32)[None, None, :] * (0.9 + 0.16 * noise(3, 11))[..., None]
rot = np.clip((noise(10, 12) - 0.5) * 2, 0, 0.55)                         # grey-green decay
skin = skin * (1 - rot[..., None]) + np.array([104, 112, 86])[None, None, :] * rot[..., None]
bruise = np.clip((noise(7, 13) - 0.66) * 3, 0, 0.7)
skin = skin * (1 - 0.35 * bruise[..., None]) * np.array([1, 0.96, 1.02])
shade = lit(hz, hgx, hgy, skin, 0.24)
# ambient occlusion in the sockets, nostrils and mouth
hz8 = Image.fromarray(np.clip(hz * 200, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(4))
occ = np.clip(1 - 3.6 * (np.asarray(hz8, np.float32) / 200 - hz), 0.35, 1)
shade *= occ[..., None]
put(hm, shade, 60 + hz * 30)
# ears
for side in (-1, 1):
    eu = ((u - side * 0.98) / 0.13) ** 2 + ((v - 0.05) / 0.26) ** 2 < 1
    ez = np.full((H, W), 0.6)
    put(eu & ~hm, lit(ez, np.full((H, W), side * 0.4), np.zeros((H, W)), skin * 0.85), np.full((H, W), 58.0))
# mouth: slack, a dark gap
mouth = (np.abs(v - 0.63 - 0.06 * np.cos(u * 6)) < 0.05) & (np.abs(u) < 0.22)
canvas[mouth & hm] = canvas[mouth & hm] * 0.18
# eyelid lines
for side in (-1, 1):
    lid = (np.abs(v + 0.05 - 0.05 * ((u - side * 0.37) / 0.12) ** 2) < 0.02) & (np.abs(u - side * 0.37) < 0.12)
    canvas[lid & hm] *= 0.45
# grey stubble and thin white hair at the sides
st = (rng.random((H, W)) < 0.12) & hm & (((v > 0.5) & (np.abs(u) < 0.75)) | ((v > 0.47) & (v < 0.56) & (np.abs(u) < 0.25)))
canvas[st] = canvas[st] * 0.75 + np.array([150, 150, 146]) * 0.25
hair = hm & (np.abs(u) > 0.72) & (v > -0.5) & (v < 0.12) & (noise(2, 21) > 0.45)
canvas[hair] = canvas[hair] * 0.5 + np.array([196, 194, 186]) * 0.5
# age spots on the scalp
for _ in range(9):
    su_, sv_ = rng.uniform(-0.6, 0.6), rng.uniform(-1.05, -0.5)
    sp = hm & (((u - su_) / 0.05) ** 2 + ((v - sv_) / 0.04) ** 2 < 1)
    canvas[sp] *= 0.78

# ------------------------------------------------------------------ glasses (round wire, one cracked)
im = Image.fromarray(np.clip(canvas, 0, 255).astype(np.uint8))
d = ImageDraw.Draw(im)


def to_xy(uu, vv):
    return (HX + (uu * c - vv * s) * R, HY + (uu * s + vv * c) * R)


WIRE, WIRE_HI = (40, 36, 28), (196, 178, 128)
lens_r = 0.23 * R
centres = [to_xy(-0.38, -0.06), to_xy(0.38, -0.06)]
for i, (cx, cy) in enumerate(centres):
    d.ellipse((cx - lens_r, cy - lens_r, cx + lens_r, cy + lens_r), outline=WIRE, width=2)
    d.arc((cx - lens_r, cy - lens_r, cx + lens_r, cy + lens_r), 200, 290, fill=WIRE_HI, width=1)
    d.line([(cx - lens_r * 0.5, cy - lens_r * 0.55), (cx - lens_r * 0.1, cy - lens_r * 0.7)], fill=(210, 214, 210))
bx0, by0 = to_xy(-0.18, -0.1)
bx1, by1 = to_xy(0.18, -0.1)
d.line([(bx0, by0), ((bx0 + bx1) / 2, by0 - 3), (bx1, by1)], fill=WIRE, width=2)
for side in (-1, 1):
    ex, ey = to_xy(side * 0.58, -0.08)
    tx, ty = to_xy(side * 0.98, -0.02)
    d.line([(ex, ey), (tx, ty)], fill=WIRE, width=2)
cx, cy = centres[1]                                       # the cracked lens
for a in (20, 110, 200, 290):
    r1 = math.radians(a)
    d.line([(cx + 2, cy - 1), (cx + math.cos(r1) * lens_r * 0.9, cy + math.sin(r1) * lens_r * 0.9)], fill=(214, 220, 216))
d.line([(cx - 4, cy + 3), (cx - 9, cy + 7)], fill=(214, 220, 216))

# ------------------------------------------------------------------ lanyard and ID
lan = (36, 64, 132)
d.line([(172, 122), (168, 146), (154, 164)], fill=lan, width=3)
d.line([(222, 120), (212, 148), (176, 166)], fill=lan, width=3)
bx, by, bw, bh = 138, 158, 58, 40
badge = Image.new("RGBA", (bw, bh), (226, 222, 206, 255))
bd = ImageDraw.Draw(badge)
bd.rectangle((0, 0, bw - 1, bh - 1), outline=(70, 70, 74))
bd.rectangle((1, 1, bw - 2, 9), fill=(32, 62, 132))
font = ImageFont.truetype(str(ROOT / "assets" / "fonts" / "PressStart2P-Regular.ttf"), 8)
bd.text((3, 2), "GSSM", font=font, fill=(236, 236, 240))
bd.text((3, 14), "DR.", font=font, fill=(30, 30, 36))
bd.text((3, 24), "SRIS", font=font, fill=(30, 30, 36))
bd.rectangle((bw - 15, 13, bw - 4, 30), fill=(150, 150, 160))      # photo square, faded out
bd.rectangle((bw - 13, 15, bw - 6, 28), fill=(128, 128, 138))
bd.line([(2, bh - 4), (bw - 3, bh - 4)], fill=(32, 62, 132))
badge = badge.rotate(-9, resample=Image.BICUBIC, expand=True)
im.paste(badge, (bx, by), badge)
d.line([(160, 162), (165, 166)], fill=(140, 140, 150), width=2)       # clip

canvas = np.asarray(im, np.float32).copy()

# ------------------------------------------------------------------ an arm lying across, in front
depth[:] = -1e9
capsule(-20, 200, 120, 150, 15, (112, 102, 86), 100, 0.3)
capsule(120, 150, 150, 112, 11, (112, 102, 86), 100, 0.3)
capsule(330, 230, 400, 120, 18, (60, 62, 78), 100, 0.25)

# ------------------------------------------------------------------ flies, grade, vignette
for _ in range(22):
    fx, fy = rng.integers(0, W), rng.integers(0, H)
    canvas[fy:fy + 2, fx:fx + 3] = (14, 14, 16)
    canvas[max(0, fy - 1), fx:fx + 3:2] = (120, 126, 130)
vig = np.clip(1.35 - np.hypot((xx - 196) / 250, (yy - 110) / 160), 0.25, 1)
key = np.clip(1.5 - np.hypot((xx - 185) / 150, (yy - 90) / 110) * 0.7, 0.7, 1.45)
canvas *= (vig * key)[..., None]
grey = canvas.mean(-1, keepdims=True)
canvas = canvas * 0.78 + grey * 0.22                       # drain the colour a bit
canvas *= np.array([0.96, 1.0, 1.02])
out = Image.fromarray(np.clip(canvas, 0, 255).astype(np.uint8))
out = out.quantize(colors=64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
dest = ROOT / "assets" / "gssm" / "closeup_sris_painted.png"
out.save(dest)
out.resize((W * 3, H * 3), Image.NEAREST).save("/tmp/art/closeup.png")
print("wrote", dest)
