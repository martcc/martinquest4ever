"""Builds assets/gssm/closeup_sris.png, the close-up that cuts in when the party finds Dr. Sris in
the courtyard pile (1280 x 720).

The photo is a Diffus render (Flux.2 Klein, made-up person, no real face) saved as
assets/gssm/source/closeup_photo.jpg. On top of it this draws the blue lanyard round his neck and
the pixel-art faculty ID ("GSSM / DR. SRIS"), the same badge as the painted fallback
(tools/build_closeup_sris_painted.py), blown up 3x, then dirtied and shaded to sit in the light.
Run from game4/:  python tools/build_closeup_sris.py
"""
from pathlib import Path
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
lan = Image.new("RGBA", photo.size, (0, 0, 0, 0))
ld = ImageDraw.Draw(lan)
for pts in cords:
    ld.line([(x + 4, y + 6) for x, y in pts], fill=(0, 0, 0, 120), width=12, joint="curve")   # shadow
    ld.line(pts, fill=(34, 60, 120, 255), width=10, joint="curve")
    ld.line([(x - 2, y - 2) for x, y in pts], fill=(70, 100, 160, 160), width=3, joint="curve")  # sheen
lan = lan.filter(ImageFilter.GaussianBlur(0.8))
photo.paste(lan, (0, 0), lan)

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
badge = badge.resize((bw * 3, bh * 3), Image.NEAREST)
# grime: the same green-grey rot speckles as the shirt, and a dark smear across a corner
arr = np.asarray(badge).astype(np.float32)
h, w = arr.shape[:2]
spots = rng.random((h, w)) < 0.025
arr[spots, :3] *= rng.uniform(0.35, 0.7, spots.sum())[:, None] * np.array([0.9, 1.0, 0.85])
yy, xx = np.mgrid[0:h, 0:w]
smear = np.clip(1 - np.abs((xx - w * 0.75) + (yy - h * 0.8)) / 22, 0, 1) * 0.45
arr[..., :3] *= (1 - smear)[..., None] * np.array([1, 0.97, 0.9]) + smear[..., None] * np.array([0.5, 0.45, 0.35])
arr[..., :3] *= (0.66 + 0.18 * (1 - yy / h))[..., None]             # lit from the top like him, as dim as the shirt
badge = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA").rotate(-12, resample=Image.BICUBIC, expand=True)
bx, by = CLIP[0] - badge.width // 2 + 8, CLIP[1] - 6
shadow = Image.new("RGBA", badge.size, (0, 0, 0, 0))
shadow.paste((0, 0, 0, 140), (0, 0), badge.split()[3])
shadow = shadow.filter(ImageFilter.GaussianBlur(6))
photo.paste(shadow, (bx + 8, by + 12), shadow)
photo.paste(badge, (bx, by), badge)
d = ImageDraw.Draw(photo)
d.rounded_rectangle((CLIP[0] - 9, CLIP[1] - 14, CLIP[0] + 9, CLIP[1] + 4), 4, fill=(120, 122, 130), outline=(50, 50, 56), width=2)

# ------------------------------------------------------------------ match the photo's grade
out = np.asarray(photo).astype(np.float32)
grey = out.mean(-1, keepdims=True)
out = out * 0.9 + grey * 0.1
out += rng.normal(0, 3.0, out.shape)                                  # film grain over everything
Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(OUT)
print("wrote", OUT)
