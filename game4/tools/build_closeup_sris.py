"""Draws assets/gssm/closeup_sris.png: the close-up that cuts in when the party finds Dr. Sris in
the courtyard pile. Pixel art at 256 x 150 (shown stretched to the screen). On purpose it shows no
face: a tangle of grey limbs, a torn white dress shirt, his cracked round wire glasses and his
faculty badge ("DR. SRIS") on its lanyard are what tell you who it is.
Run from game4/:  python tools/build_closeup_sris.py
"""
from pathlib import Path
import math
import random
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
W, H = 256, 150
rnd = random.Random(4)

im = Image.new("RGB", (W, H), (24, 20, 18))
d = ImageDraw.Draw(im)

# ground murk
for _ in range(900):
    x, y = rnd.randrange(W), rnd.randrange(H)
    c = rnd.randrange(18, 40)
    d.point((x, y), (c + 6, c + 2, c))

# tangled limbs: thick rounded strokes in grey, sallow and bruised tones
SKIN = [(118, 112, 96), (104, 100, 86), (132, 122, 100), (92, 90, 80), (110, 96, 88), (86, 96, 82)]


def limb(x0, y0, ang, length, width, col):
    pts = []
    x, y = x0, y0
    for i in range(8):
        pts.append((x, y))
        ang += rnd.uniform(-0.25, 0.25)
        x += math.cos(ang) * length / 8
        y += math.sin(ang) * length / 8
    pts.append((x, y))
    shade = tuple(max(0, v - 30) for v in col)
    d.line(pts, fill=shade, width=width + 2, joint="curve")
    d.line(pts, fill=col, width=width, joint="curve")
    hi = tuple(min(255, v + 18) for v in col)
    d.line([(p[0], p[1] - width // 3) for p in pts], fill=hi, width=max(1, width // 4))


for _ in range(26):
    limb(rnd.randrange(-30, W + 30), rnd.randrange(10, H + 20), rnd.uniform(0, math.tau),
         rnd.randrange(60, 150), rnd.randrange(9, 17), rnd.choice(SKIN))
# cloth scraps between them
for _ in range(14):
    x, y = rnd.randrange(W), rnd.randrange(H)
    col = rnd.choice([(52, 48, 60), (70, 40, 38), (44, 58, 52), (80, 74, 64)])
    d.polygon([(x, y), (x + rnd.randrange(10, 30), y + rnd.randrange(-6, 6)),
               (x + rnd.randrange(5, 25), y + rnd.randrange(8, 20)), (x - rnd.randrange(0, 10), y + rnd.randrange(6, 16))], fill=col)

# his torn white dress shirt across the middle (the thin chest of a skinny man), with a dark gap
shirt = [(70, 58), (150, 50), (176, 82), (168, 128), (92, 136), (60, 104)]
d.polygon([(x + 2, y + 2) for x, y in shirt], fill=(30, 28, 26))
d.polygon(shirt, fill=(196, 192, 178))
for _ in range(220):  # grime and stains
    x, y = rnd.randrange(60, 176), rnd.randrange(50, 136)
    if im.getpixel((x, y)) == (196, 192, 178):
        c = rnd.choice([(170, 164, 140), (150, 140, 112), (120, 96, 70), (182, 176, 160)])
        d.point((x, y), c)
d.line([(112, 54), (118, 132)], fill=(150, 146, 132), width=1)          # button placket
for y in range(62, 130, 12):
    d.point((115, y), (230, 228, 220))
d.polygon([(128, 86), (150, 92), (140, 112), (122, 104)], fill=(40, 30, 26))   # tear
# an arm in the sleeve, the hand thin and grey
d.polygon([(150, 52), (206, 40), (214, 56), (170, 78)], fill=(186, 182, 168))
d.line([(210, 48), (236, 44), (246, 50)], fill=(108, 104, 92), width=7, joint="curve")
for k in range(4):
    d.line([(244, 47 + k * 2), (252, 44 + k * 3)], fill=(98, 94, 84), width=2)

# lanyard and faculty badge
d.line([(96, 58), (100, 84), (110, 96)], fill=(40, 70, 130), width=2)
d.line([(132, 54), (124, 84), (114, 96)], fill=(40, 70, 130), width=2)
badge = (92, 96, 140, 124)
d.rectangle((badge[0] + 2, badge[1] + 2, badge[2] + 2, badge[3] + 2), fill=(20, 18, 16))
d.rectangle(badge, fill=(226, 222, 206), outline=(60, 60, 64))
d.rectangle((badge[0] + 1, badge[1] + 1, badge[2] - 1, badge[1] + 6), fill=(36, 70, 140))
font = ImageFont.truetype(str(ROOT / "assets" / "fonts" / "PressStart2P-Regular.ttf"), 8)
d.text((badge[0] + 4, badge[1] + 10), "DR.", font=font, fill=(30, 30, 36))
d.text((badge[0] + 4, badge[1] + 19), "SRIS", font=font, fill=(30, 30, 36))
d.rectangle((badge[2] - 10, badge[1] + 9, badge[2] - 3, badge[1] + 18), fill=(150, 150, 160))  # photo square, blank
d.line([(badge[2] - 12, badge[3] - 3), (badge[2] - 3, badge[1] + 21)], fill=(120, 40, 30))  # smear on the corner

# his round wire glasses, one lens cracked, lying on the shirt
GL = (200, 196, 170)
for cx in (176, 196):
    d.ellipse((cx - 8, 98, cx + 8, 114), outline=GL, width=1)
d.line([(184, 104), (188, 104)], fill=GL)
d.line([(168, 104), (160, 100)], fill=GL)
d.line([(204, 104), (214, 98)], fill=GL)
d.line([(172, 100), (180, 112)], fill=(240, 240, 230))
d.line([(176, 99), (174, 110), (182, 106)], fill=(240, 240, 230))
for x, y in ((193, 102), (199, 108)):
    d.point((x, y), (255, 255, 255))

# rot: dark patches and flies
for _ in range(40):
    x, y = rnd.randrange(W), rnd.randrange(H)
    r = rnd.randrange(2, 6)
    d.ellipse((x - r, y - r, x + r, y + r), fill=(54, 50, 38))
for _ in range(30):
    x, y = rnd.randrange(W), rnd.randrange(H)
    d.rectangle((x, y, x + 1, y + 1), fill=(8, 8, 10))
    if rnd.random() < 0.5:
        d.point((x - 1, y - 1), (190, 196, 200))

# grade: cold and sick, then a heavy vignette
px = im.load()
for y in range(H):
    for x in range(W):
        r, g, b = px[x, y]
        lum = (r * 3 + g * 6 + b) / 10
        r = int(lum * 0.92 + r * 0.25)
        g = int(lum * 0.98 + g * 0.22)
        b = int(lum * 0.80 + b * 0.18)
        dx, dy = (x - W / 2) / (W / 2), (y - H * 0.48) / (H / 2)
        v = max(0.0, 1.0 - 0.75 * (dx * dx + dy * dy) ** 1.2)
        px[x, y] = (min(255, int(r * v)), min(255, int(g * v)), min(255, int(b * v)))

im = im.quantize(colors=48, method=Image.Quantize.MEDIANCUT).convert("RGB")
out = ROOT / "assets" / "gssm" / "closeup_sris.png"
im.save(out)
print("wrote", out)
