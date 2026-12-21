"""Builds assets/gssm/closeup_sris.png, the close-up that cuts in when the party finds Dr. Sris in
the courtyard pile (1280 x 720).

The photo is a Diffus render (Flux.2 Klein, made-up person, no real face) saved as
assets/gssm/source/closeup_photo.jpg. On top of it this draws the blue lanyard round his neck and
the pixel-art faculty ID ("GSSM / DR. SRIS"), the same badge as the painted fallback
(tools/build_closeup_sris_painted.py), then pixelates it (384 wide by default) to match the game.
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
# ------------------------------------------------------------------ pixelate
# The photo (with the lanyard) is shrunk to PIXEL_W wide and cut to a 128-colour palette, like every
# other picture in the game; the badge goes on afterwards at 1 pixel per pixel so its text stays sharp.
PIXEL_W = int(sys.argv[1]) if len(sys.argv) > 1 else 384
PIXEL_H = PIXEL_W * 9 // 16
k = PIXEL_W / 1280
small = photo.resize((PIXEL_W, PIXEL_H), Image.LANCZOS)
arr = np.asarray(small).astype(np.float32)
grey = arr.mean(-1, keepdims=True)
arr = arr * 0.9 + grey * 0.1
small = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
small = small.quantize(colors=128, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")

# the lanyard, drawn at the small size so it stays a crisp blue cord
d = ImageDraw.Draw(small)
for pts in cords:
    pts = [(x * k, y * k) for x, y in pts]
    d.line([(x + 1, y + 2) for x, y in pts], fill=(20, 20, 22), width=3)
    d.line(pts, fill=(34, 60, 120), width=3)
    d.line([(x, y - 1) for x, y in pts], fill=(72, 102, 160), width=1)

# grime on the badge: rot speckles and a dark smear across a corner, lit from the top like him
arr = np.asarray(badge).astype(np.float32)
h, w = arr.shape[:2]
spots = rng.random((h, w)) < 0.03
arr[spots, :3] *= rng.uniform(0.4, 0.7, spots.sum())[:, None] * np.array([0.9, 1.0, 0.85])
yy, xx = np.mgrid[0:h, 0:w]
smear = np.clip(1 - np.abs((xx - w * 0.75) + (yy - h * 0.8)) / 8, 0, 1) * 0.45
arr[..., :3] *= (1 - smear)[..., None] * np.array([1, 0.97, 0.9]) + smear[..., None] * np.array([0.5, 0.45, 0.35])
arr[..., :3] *= (0.66 + 0.18 * (1 - yy / h))[..., None]
badge = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA").rotate(-12, resample=Image.NEAREST, expand=True)
cx, cy = int(CLIP[0] * k), int(CLIP[1] * k)
bx, by = cx - badge.width // 2 + 3, cy - 2
shadow = Image.new("RGBA", badge.size, (0, 0, 0, 0))
shadow.paste((0, 0, 0, 120), (0, 0), badge.split()[3])
small.paste(shadow, (bx + 2, by + 3), shadow)
small.paste(badge, (bx, by), badge)
d = ImageDraw.Draw(small)
d.rectangle((cx - 2, cy - 4, cx + 2, cy + 1), fill=(120, 122, 130), outline=(50, 50, 56))
small.save(OUT)
print("wrote", OUT, small.size)
