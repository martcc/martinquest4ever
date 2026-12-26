"""The sheet of paper on the desk in the empty room on the girls' side of the 3rd floor (Martin, 2026-12-26):
a little pencil drawing of a knight in his armour (the beaked helmet, the big rounded pauldrons, a cape)
and I WILL NEVER written across it over and over, the hand getting harder and wilder down the page.

Writes:
  assets/gssm/source/closeup_never_paper_src.png   1280 x 720, smooth (kept for the final polish pass)
  assets/gssm/closeup_never_paper.png              1280 x 720, pixelated 4x like the other close-ups
Handwriting: Reenie Beanie (Google Fonts, OFL), tools/fonts/ReenieBeanie.ttf.
Run from game4/:  python tools/build_never_paper.py
"""
from pathlib import Path
import math
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "gssm"
FONT = Path(__file__).resolve().parent / "fonts" / "ReenieBeanie.ttf"
W, H = 1280, 720
PW, PH = 560, 760            # the sheet (it runs off the bottom of the close-up a little)
R = random.Random(1226)


def bez(p0, p1, p2, p3, n=40):
    out = []
    for i in range(n + 1):
        t = i / n
        a = (1 - t) ** 3, 3 * (1 - t) ** 2 * t, 3 * (1 - t) * t ** 2, t ** 3
        out.append((a[0] * p0[0] + a[1] * p1[0] + a[2] * p2[0] + a[3] * p3[0],
                    a[0] * p0[1] + a[1] * p1[1] + a[2] * p2[1] + a[3] * p3[1]))
    return out


def pencil(d, pts, w=2, dark=70, passes=2, wob=1.6):
    """A pencil line: drawn twice or three times, a little off each time, like a sketch."""
    for k in range(passes):
        jx, jy = R.uniform(-wob, wob), R.uniform(-wob, wob)
        q = [(x + jx + R.uniform(-0.6, 0.6), y + jy + R.uniform(-0.6, 0.6)) for x, y in pts]
        a = max(28, 230 - int(dark * 1.25) - R.randint(0, 30))
        d.line(q, fill=(a - 10, a - 8, a), width=w)


def hatch(d, box, inside, step=6, ang=0.9, dark=110):
    x0, y0, x1, y1 = box
    ca, sa = math.cos(ang), math.sin(ang)
    for k in range(-400, 400, step):
        seg = []
        for t in range(-400, 400, 2):
            x, y = (x0 + x1) / 2 + k * ca - t * sa, (y0 + y1) / 2 + k * sa + t * ca
            if inside(x, y):
                seg.append((x, y))
            elif seg:
                if len(seg) > 2:
                    pencil(d, seg, 1, dark, 1, 0.5)
                seg = []
        if len(seg) > 2:
            pencil(d, seg, 1, dark, 1, 0.5)


def knight(d, ox, oy, s=1.0):
    """The knight, standing, a little turned: the smooth helmet with the beak visor and the eye slit,
    hair flowing out under it, rounded pauldrons, the breastplate, a long cape, the sword's hilt."""
    P = lambda x, y: (ox + x * s, oy + y * s)
    B = lambda a, b, c_, e: bez(P(*a), P(*b), P(*c_), P(*e))
    # helmet: the dome, the beak coming down to a point
    pencil(d, B((-38, 10), (-40, -40), (30, -44), (36, 6)), 3, 150)
    pencil(d, B((36, 6), (40, 30), (20, 46), (4, 70)), 3, 150)        # the beak, down to its point
    pencil(d, B((-38, 10), (-36, 34), (-20, 50), (4, 70)), 3, 150)
    pencil(d, B((-30, 18), (-10, 10), (14, 10), (32, 16)), 2, 160)    # the eye slit
    pencil(d, B((-30, 22), (-10, 15), (14, 15), (32, 21)), 2, 160)
    pencil(d, B((2, -36), (4, 0), (4, 40), (4, 66)), 2, 130)          # the ridge down the beak
    pencil(d, B((-22, 24), (-12, 40), (-4, 56), (4, 70)), 3, 170)     # the beak's edges, a V to its point
    pencil(d, B((28, 24), (20, 40), (12, 56), (4, 70)), 3, 170)
    for ex in (-16, 14):                                              # the eye holes in the slit
        d.ellipse([ox + (ex - 5) * s, oy + 14 * s, ox + (ex + 5) * s, oy + 20 * s], fill=(30, 30, 38))
    hatch(d, (-40, 12, 36, 70), lambda x, y: (x - ox) / s < -10 and 20 < (y - oy) / s < 58
          and abs((x - ox) / s) < 34 - ((y - oy) / s - 20) * 0.6, 5, 0.6, 90)
    # hair streaming out from under the helmet, behind
    for i in range(6):
        y0 = 24 + i * 6
        pencil(d, B((-36, y0), (-70 - i * 6, y0 + 10), (-60 - i * 8, y0 + 60), (-90 - i * 4, y0 + 90 + i * 6)), 1, 110, 1, 0.8)
    # the neck guard, the pauldrons
    pencil(d, B((-24, 62), (-20, 80), (20, 80), (26, 60)), 2, 140)
    pencil(d, B((-30, 76), (-100, 70), (-118, 110), (-100, 140)), 3, 160)   # left pauldron, rounded
    pencil(d, B((-100, 140), (-80, 130), (-50, 124), (-34, 110)), 2, 140)
    pencil(d, B((-96, 100), (-76, 96), (-52, 98), (-40, 106)), 1, 100)      # its plate lines
    pencil(d, B((30, 74), (100, 66), (122, 108), (104, 140)), 3, 160)       # right pauldron
    pencil(d, B((104, 140), (84, 128), (54, 122), (38, 108)), 2, 140)
    pencil(d, B((96, 98), (76, 94), (52, 96), (42, 104)), 1, 100)
    # breastplate, a ridge down the middle, the waist
    pencil(d, B((-50, 120), (-56, 190), (-40, 240), (-30, 260)), 2, 150)
    pencil(d, B((52, 118), (58, 190), (42, 240), (32, 260)), 2, 150)
    pencil(d, B((0, 90), (4, 150), (2, 200), (0, 250)), 1, 100)
    pencil(d, B((-30, 260), (-10, 270), (10, 270), (32, 260)), 2, 140)
    for i in range(3):                                                    # tasset plates
        y = 270 + i * 16
        pencil(d, B((-34 - i * 4, y), (-10, y + 10), (14, y + 10), (36 + i * 4, y)), 2, 130)
    # the cape, sweeping out behind him on both sides and down off the bottom
    pencil(d, B((-104, 132), (-150, 220), (-170, 320), (-190, 420)), 2, 140)
    pencil(d, B((106, 132), (150, 210), (176, 320), (200, 420)), 2, 140)
    pencil(d, B((-190, 420), (-100, 400), (60, 440), (200, 420)), 2, 120)
    for i in range(4):                                                    # its folds
        x = -150 + i * 40
        pencil(d, B((x + 30, 200), (x + 10, 280), (x + 20, 340), (x, 410)), 1, 80, 1)
    hatch(d, (-190, 140, -60, 420), lambda x, y: -175 < (x - ox) / s < -110 + ((y - oy) / s - 140) * 0.05
          and 150 < (y - oy) / s < 410, 7, 1.1, 70)
    # the sword's hilt at his hip, the arm resting on it
    pencil(d, B((60, 150), (74, 200), (80, 240), (84, 280)), 2, 140)     # the arm
    pencil(d, B((54, 280), (70, 276), (100, 276), (116, 280)), 3, 170)   # crossguard
    pencil(d, B((84, 280), (86, 320), (88, 360), (90, 400)), 2, 150)     # the scabbard
    pencil(d, B((84, 262), (84, 270), (85, 276), (85, 280)), 4, 170)     # grip
    d.ellipse([ox + 80 * s, oy + 254 * s, ox + 90 * s, oy + 264 * s], outline=(90, 90, 100), width=2)   # pommel


def main():
    # the desk under it: dark wood
    desk = np.zeros((H, W, 3), np.uint8)
    yy, xx = np.mgrid[0:H, 0:W]
    grain = 0.5 + 0.5 * np.sin(yy * 0.11 + np.sin(xx * 0.003) * 2 + np.sin(xx * 0.013 + yy * 0.02) * 0.25) * (0.9 + 0.1 * np.sin(xx * 0.9 + yy * 0.3))
    base = np.array([96, 64, 38], np.float32)
    desk[:] = np.clip(base * (0.72 + 0.32 * grain[..., None]), 0, 255).astype(np.uint8)
    img = Image.fromarray(desk, "RGB")

    sheet = Image.new("RGB", (PW, PH), (238, 236, 228))
    d = ImageDraw.Draw(sheet)
    # paper tooth
    a = np.array(sheet).astype(np.int16)
    a += np.random.default_rng(5).integers(-6, 6, a.shape[:2])[..., None]
    sheet = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(sheet)

    # I WILL NEVER, over and over, down the whole sheet and right over the drawing
    y = 18
    row = 0
    while y < PH - 10:
        size = 34 + row * 2 + R.randint(-3, 3)
        font = ImageFont.truetype(str(FONT), size)
        dark = min(250, 110 + row * 9)
        x = R.randint(-30, 20)
        while x < PW:
            word = "I WILL NEVER"
            layer = Image.new("L", (int(size * 6.5), int(size * 1.6)), 0)
            ImageDraw.Draw(layer).text((4, 2), word, font=font, fill=dark)
            if row > 9:                                                    # pressing harder: gone over twice
                ImageDraw.Draw(layer).text((5, 3), word, font=font, fill=dark)
            layer = layer.rotate(R.uniform(-4, 4) - row * 0.3, resample=Image.BICUBIC, expand=True)
            ink = Image.new("RGB", layer.size, (52, 52, 62))
            sheet.paste(ink, (int(x), int(y - size * 0.3)), layer)
            x += font.getlength(word) + R.randint(14, 40)
        y += size * 0.82
        row += 1
    knight(ImageDraw.Draw(sheet), PW * 0.5, 262, 0.94)   # low on the sheet: the talk box covers the top
    # the sheet: a little crumpled, a soft shadow, turned a few degrees on the desk
    sheet = sheet.filter(ImageFilter.GaussianBlur(0.4))
    sh = Image.new("L", (PW + 60, PH + 60), 0)
    ImageDraw.Draw(sh).rectangle([30, 30, PW + 30, PH + 30], fill=150)
    sh = sh.filter(ImageFilter.GaussianBlur(14)).rotate(-3.5, resample=Image.BICUBIC, expand=True)
    px, py = (W - sh.width) // 2 + 14, 0
    img.paste(Image.new("RGB", sh.size, (20, 12, 6)), (px, py), sh)
    sm = Image.new("L", (PW, PH), 255)
    rs = sheet.rotate(-3.5, resample=Image.BICUBIC, expand=True)
    rm = sm.rotate(-3.5, resample=Image.BICUBIC, expand=True)
    img.paste(rs, ((W - rs.width) // 2, -10), rm)
    # light falling from the window on the right
    a = np.array(img).astype(np.float32)
    a *= (0.78 + 0.3 * (xx / W))[..., None]
    img = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    (OUT / "source").mkdir(exist_ok=True)
    img.save(OUT / "source" / "closeup_never_paper_src.png")
    small = img.resize((W // 4, H // 4), Image.BOX).quantize(colors=128, method=Image.Quantize.MEDIANCUT,
                                                              dither=Image.Dither.NONE).convert("RGB")
    small.resize((W, H), Image.NEAREST).save(OUT / "closeup_never_paper.png")
    print("wrote", OUT / "closeup_never_paper.png")


if __name__ == "__main__":
    main()
