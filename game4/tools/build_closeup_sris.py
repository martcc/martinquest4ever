"""Builds assets/gssm/closeup_sris.png, the close-up that cuts in when the party finds Dr. Sris in
the courtyard pile (1280 x 720).

The photo is a Diffus render (Flux.2 Klein, made-up person, no real face) saved as
assets/gssm/source/closeup_photo.jpg. On top of it this draws the blue lanyard round his neck and
the pixel-art faculty ID ("GSSM / DR. SRIS"), the same badge as the painted fallback
(tools/build_closeup_sris_painted.py), then pixelates the corpse and lanyard (200 wide, 32 colours) and lays the badge on at 2x so it reads.
Run from game4/:  python tools/build_closeup_sris.py [width]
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

# ------------------------------------------------------------------ badge (pixel art, 3x)
bw, bh = 58, 40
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
# ------------------------------------------------------------------ lanyard and badge, full size
d = ImageDraw.Draw(photo)
for pts in cords:
    d.line([(x + 4, y + 6) for x, y in pts], fill=(14, 14, 16), width=12, joint="curve")
    d.line(pts, fill=(34, 60, 120), width=10, joint="curve")
    d.line([(x - 2, y - 2) for x, y in pts], fill=(72, 102, 160), width=3, joint="curve")

# ------------------------------------------------------------------ pixelate everything but the badge
# Corpse and lanyard are shrunk to PIXEL_W wide (chunky, like the cast) with a small palette; the
# picture is then blown back up 4x, and the badge goes on at 2x so it stays readable.
PIXEL_W = int(sys.argv[1]) if len(sys.argv) > 1 else 200
COLORS = int(sys.argv[2]) if len(sys.argv) > 2 else 32
PIXEL_H = PIXEL_W * 9 // 16
UP = 4
small = photo.resize((PIXEL_W, PIXEL_H), Image.BOX)
arr = np.asarray(small).astype(np.float32)
arr = arr * 0.9 + arr.mean(-1, keepdims=True) * 0.1
small = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
small = small.quantize(colors=COLORS, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE).convert("RGB")
big = small.resize((PIXEL_W * UP, PIXEL_H * UP), Image.NEAREST)
k = PIXEL_W * UP / 1280

# badge at 1x: grime and top light, then turned and blown up 2x
arr = np.asarray(badge).astype(np.float32)
h, w = arr.shape[:2]
spots = rng.random((h, w)) < 0.03
arr[spots, :3] *= rng.uniform(0.4, 0.7, spots.sum())[:, None] * np.array([0.9, 1.0, 0.85])
yy, xx = np.mgrid[0:h, 0:w]
smear = np.clip(1 - np.abs((xx - w * 0.75) + (yy - h * 0.8)) / 8, 0, 1) * 0.45
arr[..., :3] *= (1 - smear)[..., None] * np.array([1, 0.97, 0.9]) + smear[..., None] * np.array([0.5, 0.45, 0.35])
arr[..., :3] *= (0.7 + 0.18 * (1 - yy / h))[..., None]
badge = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA").rotate(-12, resample=Image.NEAREST, expand=True)
badge = badge.resize((badge.width * 2, badge.height * 2), Image.NEAREST)
cx, cy = int(CLIP[0] * k), int(CLIP[1] * k)
bx, by = cx - badge.width // 2 + 6, cy - 4
shadow = Image.new("RGBA", badge.size, (0, 0, 0, 0))
shadow.paste((0, 0, 0, 130), (0, 0), badge.split()[3])
big.paste(shadow, (bx + 4, by + 6), shadow)
big.paste(badge, (bx, by), badge)
d = ImageDraw.Draw(big)
d.rectangle((cx - 4, cy - 8, cx + 4, cy + 2), fill=(120, 122, 130), outline=(50, 50, 56), width=2)
big.save(OUT)
print("wrote", OUT, big.size)
