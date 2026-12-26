"""Pixel FX strips for Sanjeev's three spirit spells (battle.gd _rise_from_bones, _blood_pact, _spring_break).
Drawn procedurally at pixel size (no background: every pixel outside the effect is fully transparent).
  assets/fx/fx_rise_ring.png     12 frames 64x24  green rune ring opening on the floor, spinning, fading
  assets/fx/fx_rise_pillar.png   10 frames 40x112 the Boneyard's light: a green pillar with bones and
                                                  motes rising up it, flaring and thinning out
  assets/fx/fx_blood_sigil.png   10 frames 48x48  the Beamer's imp sigil drawing itself in red, then pulsing
  assets/fx/fx_blood_drop.png     6 frames 8x12   a blood drop falling and splatting
  assets/fx/fx_spring_scroll.png  9 frames 80x40  the Magna Carta unrolling in gold, SPRING BREAK on it
  assets/fx/fx_spring_steam.png   8 frames 40x40  a puff of bathroom steam rising and fading
  assets/fx/icon_spring_break.png 13x13           the x2 badge on a buffed fighter
  assets/fx/icon_blood_pact.png   13x13           (spare) a red drop
Run: python3 tools/build_spirit_spell_fx.py"""
import math, os, random
from PIL import Image, ImageDraw
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'fx')
random.seed(11)


def strip(frames):
    w, h = frames[0].size
    s = Image.new('RGBA', (w * len(frames), h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        s.paste(f, (i * w, 0))
    return s


def save(name, im):
    im.save(os.path.join(OUT, name))
    print(name, im.size)


def put(im, x, y, c):
    x, y = int(round(x)), int(round(y))
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), c)


# ---------------------------------------------------------------- Rise From Bones: the ring
G0, G1, G2, G3 = (20, 70, 30, 255), (40, 150, 60, 255), (110, 230, 120, 255), (220, 255, 210, 255)
frames = []
for f in range(12):
    im = Image.new('RGBA', (64, 24), (0, 0, 0, 0))
    grow = min(1.0, (f + 1) / 5.0)
    fade = 1.0 if f < 9 else (12 - f) / 3.0
    rx, ry = 29 * grow, 9 * grow
    rot = f * 0.35
    # the outer and inner ellipse
    for k in range(240):
        a = k / 240 * math.tau
        put(im, 32 + math.cos(a) * rx, 12 + math.sin(a) * ry, G2 if k % 6 else G3)
        put(im, 32 + math.cos(a) * rx * 0.72, 12 + math.sin(a) * ry * 0.72, G1)
    # rune ticks between the rings, spinning
    for r in range(10):
        a = rot + r / 10 * math.tau
        for t in range(3):
            rr = 0.76 + t * 0.07
            put(im, 32 + math.cos(a) * rx * rr, 12 + math.sin(a) * ry * rr, G3 if t == 1 else G2)
        # little bone glyph: a cross-tick
        put(im, 32 + math.cos(a + 0.1) * rx * 0.83, 12 + math.sin(a + 0.1) * ry * 0.83, G2)
    # a five point star inside
    if grow >= 1.0:
        pts = [(32 + math.cos(rot * 0.5 + i * math.tau / 5 - math.pi / 2) * rx * 0.66,
                12 + math.sin(rot * 0.5 + i * math.tau / 5 - math.pi / 2) * ry * 0.66) for i in range(5)]
        d = ImageDraw.Draw(im)
        for i in range(5):
            d.line([pts[i], pts[(i + 2) % 5]], fill=G1)
    if fade < 1.0:
        a = im.split()[3].point(lambda v: int(v * fade))
        im.putalpha(a)
    frames.append(im)
save('fx_rise_ring.png', strip(frames))

# ---------------------------------------------------------------- Rise From Bones: the pillar
BONE, BONE_D = (240, 236, 220, 255), (170, 165, 150, 255)


def bone(im, x, y, ang):
    # a 7px bone at an angle, knobs at each end
    dx, dy = math.cos(ang), math.sin(ang)
    for t in range(-3, 4):
        put(im, x + dx * t, y + dy * t, BONE)
    for e in (-3, 3):
        put(im, x + dx * e - dy, y + dy * e + dx, BONE_D)
        put(im, x + dx * e + dy, y + dy * e - dx, BONE_D)


bones = [(random.uniform(8, 32), random.uniform(0, 1), random.uniform(0, math.tau), random.uniform(0.6, 1.2)) for _ in range(9)]
motes = [(random.uniform(4, 36), random.uniform(0, 1), random.uniform(0.8, 1.6)) for _ in range(26)]
frames = []
for f in range(10):
    im = Image.new('RGBA', (40, 112), (0, 0, 0, 0))
    t = f / 9.0
    width = [4, 8, 12, 14, 14, 13, 11, 8, 5, 2][f]
    alpha = [120, 170, 210, 230, 230, 220, 200, 160, 110, 60][f]
    for y in range(112):
        top_fade = min(1.0, y / 30.0)
        for x in range(40):
            dd = abs(x - 19.5)
            if dd <= width:
                core = 1.0 - dd / max(1, width)
                c = G3 if core > 0.8 else G2 if core > 0.45 else G1
                a = int(alpha * top_fade * (0.35 + 0.65 * core))
                if (x + y + f) % 7 == 0 and core < 0.45:
                    a = int(a * 0.5)
                im.putpixel((x, y), (c[0], c[1], c[2], a))
    for (bx, by, ba, sp) in bones:
        y = 104 - ((by + t * sp) % 1.0) * 100
        if f < 9:
            bone(im, bx, y, ba + f * 0.6)
    for (mx, my, sp) in motes:
        y = 108 - ((my + t * sp) % 1.0) * 108
        put(im, mx + math.sin(f + my * 9) * 1.5, y, G3 if (f + int(my * 10)) % 2 else G2)
    frames.append(im)
save('fx_rise_pillar.png', strip(frames))

# ---------------------------------------------------------------- Beamer Blood Pact: the sigil
R0, R1, R2, R3 = (60, 0, 8, 255), (150, 10, 20, 255), (230, 40, 40, 255), (255, 170, 150, 255)
frames = []
for f in range(10):
    im = Image.new('RGBA', (48, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    draw = min(1.0, (f + 1) / 5.0)          # how much of it has drawn itself
    pulse = f >= 5
    hot = R3 if (pulse and f % 2 == 0) else R2
    # circle, drawn round from the top
    n = int(200 * draw)
    for k in range(n):
        a = -math.pi / 2 + k / 200 * math.tau
        put(im, 24 + math.cos(a) * 19, 25 + math.sin(a) * 19, hot)
        put(im, 24 + math.cos(a) * 17, 25 + math.sin(a) * 17, R1)
    # inverted triangle
    if draw > 0.4:
        tri = [(24 + math.cos(a) * 17, 25 + math.sin(a) * 17) for a in (math.pi / 2, math.pi / 2 + math.tau / 3, math.pi / 2 + 2 * math.tau / 3)]
        for i in range(3):
            d.line([tri[i], tri[(i + 1) % 3]], fill=hot)
    # horns over the top of the circle
    if draw > 0.7:
        for side in (-1, 1):
            pts = [(24 + side * 8, 9), (24 + side * 13, 4), (24 + side * 15, 0), (24 + side * 12, 5), (24 + side * 10, 9)]
            d.polygon(pts, fill=R1, outline=hot)
    # the eye in the middle
    if draw >= 1.0:
        d.ellipse([20, 22, 28, 28], fill=R0, outline=hot)
        put(im, 24, 25, R3)
        put(im, 23, 25, R3)
    if pulse:
        # a glow ring outside, pulsing out
        rr = 20 + (f - 5) * 1.2
        for k in range(160):
            a = k / 160 * math.tau
            if k % 3:
                put(im, 24 + math.cos(a) * rr, 25 + math.sin(a) * rr, (R2[0], R2[1], R2[2], max(40, 220 - (f - 5) * 45)))
    frames.append(im)
save('fx_blood_sigil.png', strip(frames))

frames = []
for f in range(6):
    im = Image.new('RGBA', (8, 12), (0, 0, 0, 0))
    if f < 3:
        y = 1 + f * 3
        put(im, 4, y, R2); put(im, 4, y + 1, R1); put(im, 3, y + 1, R1); put(im, 4, y + 2, R0)
        put(im, 4, y - 1, R3)
    else:
        w = f - 1
        for x in range(4 - w, 4 + w + 1):
            put(im, x, 11, R1)
        put(im, 4, 10, R2)
        if f == 4:
            put(im, 4 - w - 1, 9, R1); put(im, 4 + w + 1, 9, R1)
    frames.append(im)
save('fx_blood_drop.png', strip(frames))

# ---------------------------------------------------------------- Spring Break: the scroll
GD0, GD1, GD2, GD3 = (110, 70, 20, 255), (200, 150, 50, 255), (250, 215, 110, 255), (255, 250, 220, 255)
PARCH, PARCH_D, INK = (245, 232, 196, 255), (214, 190, 140, 255), (120, 40, 30, 255)
TXT = ["SPRING", "BREAK"]
# a tiny 3x5 font for the scroll's words
FONT = {
    'S': ["111", "100", "111", "001", "111"], 'P': ["111", "101", "111", "100", "100"],
    'R': ["110", "101", "110", "101", "101"], 'I': ["111", "010", "010", "010", "111"],
    'N': ["101", "111", "111", "111", "101"], 'G': ["111", "100", "101", "101", "111"],
    'B': ["110", "101", "110", "101", "110"], 'E': ["111", "100", "110", "100", "111"],
    'A': ["010", "101", "111", "101", "101"], 'K': ["101", "110", "100", "110", "101"],
}


def word(im, w, cx, y, col):
    x = cx - (len(w) * 4 - 1) // 2
    for ch in w:
        for r, row in enumerate(FONT[ch]):
            for c, b in enumerate(row):
                if b == '1':
                    put(im, x + c, y + r, col)
        x += 4


frames = []
for f in range(9):
    im = Image.new('RGBA', (80, 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    open_ = min(1.0, (f + 1) / 5.0)
    half = int(34 * open_)
    if half > 2:
        d.rectangle([40 - half, 9, 40 + half, 31], fill=PARCH)
        d.line([(40 - half, 9), (40 + half, 9)], fill=PARCH_D)
        d.line([(40 - half, 31), (40 + half, 31)], fill=PARCH_D)
        for x in range(40 - half, 40 + half, 5):
            put(im, x, 30, PARCH_D)
    if open_ >= 1.0:
        word(im, TXT[0], 40, 12, INK)
        word(im, TXT[1], 40, 19, INK)
        # wax seal
        d.ellipse([36, 25, 44, 33], fill=(170, 30, 30, 255), outline=(110, 10, 10, 255))
        put(im, 40, 29, (240, 120, 110, 255))
        if f >= 6:   # a glint across it
            gx = 40 - half + (f - 6) * 26
            for k in range(6):
                put(im, gx + k, 10 + k * 3, GD3)
    # the two gold rollers
    for side in (-1, 1):
        x = 40 + side * (half + 2)
        d.rectangle([x - 2, 6, x + 2, 34], fill=GD1, outline=GD0)
        d.line([(x, 7), (x, 33)], fill=GD2)
        d.rectangle([x - 3, 4, x + 3, 6], fill=GD2, outline=GD0)
        d.rectangle([x - 3, 34, x + 3, 36], fill=GD2, outline=GD0)
    frames.append(im)
save('fx_spring_scroll.png', strip(frames))

frames = []
puffs = [(random.uniform(-6, 6), random.uniform(-4, 4), random.uniform(5, 9)) for _ in range(6)]
for f in range(8):
    im = Image.new('RGBA', (40, 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    t = f / 7.0
    a = int(220 * (1 - t) ** 0.8)
    for (px, py, r) in puffs:
        rr = r * (0.6 + t * 0.9)
        cx, cy = 20 + px * (1 + t), 30 + py - t * 18
        d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=(255, 250, 235, a))
        d.ellipse([cx - rr * 0.6, cy - rr * 0.9, cx + rr * 0.4, cy - rr * 0.2], fill=(255, 255, 255, min(255, a + 30)))
    frames.append(im)
save('fx_spring_steam.png', strip(frames))

# ---------------------------------------------------------------- badges
im = Image.new('RGBA', (13, 13), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
d.ellipse([0, 0, 12, 12], fill=GD1, outline=GD0)
for (x, y) in [(3, 4), (5, 6), (3, 8), (4, 5), (4, 7), (5, 4), (5, 8), (3, 6)]:
    pass
# "x2": an x and a 2 in 3x5 pixels
for (x, y) in [(2, 4), (4, 4), (3, 5), (2, 6), (4, 6)]:
    put(im, x, y + 1, GD3)
for r, row in enumerate(["111", "001", "111", "100", "111"]):
    for c, b in enumerate(row):
        if b == '1':
            put(im, 7 + c, 4 + r, GD3)
save('icon_spring_break.png', im)
im = Image.new('RGBA', (13, 13), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
d.polygon([(6, 1), (10, 7), (9, 10), (6, 12), (3, 10), (2, 7)], fill=R1, outline=R0)
put(im, 5, 6, R3); put(im, 5, 7, R2)
save('icon_blood_pact.png', im)
