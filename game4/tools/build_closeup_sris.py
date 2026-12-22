"""Builds assets/gssm/closeup_sris.png, the close-up that cuts in when the party finds Dr. Sris in
the courtyard pile.

The photo is a Diffus render (Flux.2 Klein, made-up person, no real face) saved as
assets/gssm/source/closeup_photo.jpg. On top of it this draws the blue lanyard round his neck and
then pixelates it all to 96 wide (64 colours) and lays a pixel-art faculty ID
("GSSM / DR. SRIS") on a finer grid so it reads. 1920 x 1080.
Run from game4/:  python tools/build_closeup_sris.py
"""
from pathlib import Path
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "gssm" / "source" / "closeup_photo.jpg"
OUT = ROOT / "assets" / "gssm" / "closeup_sris.png"
rng = np.random.default_rng(3)

photo = Image.open(SRC).convert("RGB").resize((1280, 720), Image.LANCZOS)

# ------------------------------------------------------------------ lanyard
# Two cords: one comes from under the left side of his neck, one from the throat by the collar;
# they meet at the clip above the badge, which lies on his chest.
CLIP = (880, 470)
cords = [
    [(600, 520), (650, 560), (730, 560), (820, 520), CLIP],     # under the neck, across the collar
    [(820, 330), (850, 380), (872, 430), CLIP],                 # from the throat, down the shirt
]

# ------------------------------------------------------------------ lanyard, full size
d = ImageDraw.Draw(photo)
for pts in cords:
    d.line([(x + 4, y + 6) for x, y in pts], fill=(14, 14, 16), width=12, joint="curve")
    d.line(pts, fill=(34, 60, 120), width=10, joint="curve")
    d.line([(x - 2, y - 2) for x, y in pts], fill=(72, 102, 160), width=3, joint="curve")

# ------------------------------------------------------------------ pixelate, then the ID card
# The whole picture (corpse and lanyard) goes down to 96 wide with 64 colours, chunky like the
# cast, and is blown up 20x to 1920x1080. The ID card is drawn on its own finer grid (a 3x5 pixel
# font) and laid on at 15x so "GSSM / DR. SRIS" still reads.
N, COLORS, UP = 96, 64, 20
H = N * 9 // 16
small = photo.resize((N, H), Image.BOX)
arr = np.asarray(small).astype(np.float32)
arr = arr * 0.9 + arr.mean(-1, keepdims=True) * 0.1
small = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)).quantize(
    colors=COLORS, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE).convert("RGB")
big = small.resize((N * UP, H * UP), Image.NEAREST)

G = {"G": ["111", "100", "101", "101", "111"], "S": ["111", "100", "111", "001", "111"],
     "M": ["101", "111", "111", "101", "101"], "D": ["110", "101", "101", "101", "110"],
     "R": ["110", "101", "110", "101", "101"], ".": ["0", "0", "0", "0", "1"],
     "I": ["111", "010", "010", "010", "111"]}


def text(img, x, y, s, col):
    for ch in s:
        g = G[ch]
        for r, row in enumerate(g):
            for c, v in enumerate(row):
                if v == "1":
                    img.putpixel((x + c, y + r), col)
        x += len(g[0]) + 1


bw, bh = 23, 21
b = Image.new("RGB", (bw, bh), (214, 210, 194))
bd = ImageDraw.Draw(b)
bd.rectangle((0, 0, bw - 1, bh - 1), outline=(60, 60, 64))
bd.rectangle((1, 1, bw - 2, 6), fill=(32, 62, 132))
text(b, 2, 1, "GSSM", (236, 236, 240))
text(b, 2, 8, "DR.", (30, 30, 36))
text(b, 2, 14, "SRIS", (30, 30, 36))
bd.rectangle((bw - 6, 9, bw - 2, 15), fill=(140, 140, 150))     # photo square
BU = 15
k = 1920 / 1280
cx, cy = int(CLIP[0] * k), int(CLIP[1] * k)
bx, by = cx - (bw * BU) // 2 + BU, cy
d = ImageDraw.Draw(big)
d.rectangle((bx + BU, by + BU, bx + bw * BU + BU - 1, by + bh * BU + BU - 1), fill=(16, 16, 18))  # shadow
big.paste(b.resize((bw * BU, bh * BU), Image.NEAREST), (bx, by))
d.rectangle((cx - BU, cy - 2 * BU, cx + BU - 1, cy - 1), fill=(120, 122, 130))                   # clip
big.save(OUT)
print("wrote", OUT, big.size)
