"""Office extras:
  assets/ui/journal_page.png          an old, stained, torn diary page (300 x 260, shown 2x)
  assets/gssm/closeup_whiteboard.png  the cat cafe whiteboard close-up (placeholder until Martin
                                      designs it): drawn at 320 x 180, blown up 4x like the cast
  assets/sfx/rumble.wav               the tunnel shifting overhead: a deep rumble, grit trickling
Run from game4/:  python tools/build_office_extras.py
"""
from pathlib import Path
import random
import wave
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
rnd = random.Random(9)
rng = np.random.default_rng(9)

# ------------------------------------------------------------------ journal page
W, H = 300, 260
yy, xx = np.mgrid[0:H, 0:W]
base = np.array([214, 196, 150], float)
noise = rng.normal(0, 1, (H // 4 + 1, W // 4 + 1))
noise = np.kron(noise, np.ones((4, 4)))[:H, :W]
col = base[None, None, :] * (1 + 0.035 * noise[..., None])
edge = np.minimum.reduce([xx, yy, W - 1 - xx, H - 1 - yy]).astype(float)
col *= (0.72 + 0.28 * np.clip(edge / 28, 0, 1))[..., None]       # browned edges
for _ in range(6):                                                # water and coffee stains
    cx, cy, r = rnd.uniform(20, W - 20), rnd.uniform(20, H - 20), rnd.uniform(14, 40)
    d = np.hypot(xx - cx, yy - cy) / r
    ring = np.exp(-((d - 1) / 0.06) ** 2) * 0.12 + (d < 1) * 0.05
    col *= (1 - ring)[..., None]
for y in range(34, H - 14, 12):                                   # faint ruled lines
    col[y, 14:W - 14] *= np.array([0.86, 0.88, 0.95])
col[:, 34:35] *= np.array([1.0, 0.8, 0.8])                        # margin
alpha = np.full((H, W), 255, np.uint8)
for x in range(W):                                                # torn top and bottom edges
    t = int(2 + 3 * abs(np.sin(x * 0.21)) + rnd.randint(0, 2))
    alpha[:t, x] = 0
    b = int(2 + 3 * abs(np.sin(x * 0.17 + 1)) + rnd.randint(0, 2))
    alpha[H - b:, x] = 0
for y in range(H):
    l = rnd.randint(0, 2)
    alpha[y, :l] = 0
    alpha[y, W - rnd.randint(0, 2):] = 0
rgba = np.dstack([np.clip(col, 0, 255).astype(np.uint8), alpha])
# quantize to a small palette so it sits with the pixel art
im = Image.fromarray(rgba, "RGBA")
rgb = im.convert("RGB").quantize(colors=24, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
out = Image.merge("RGBA", (*rgb.split(), im.split()[3]))
(ROOT / "assets" / "ui").mkdir(exist_ok=True)
out.save(ROOT / "assets" / "ui" / "journal_page.png")
print("wrote journal_page.png")

# ------------------------------------------------------------------ whiteboard close-up
CW, CH = 320, 180
img = Image.new("RGB", (CW, CH), (84, 80, 74))
d = ImageDraw.Draw(img)
d.rectangle((0, 0, CW, CH), fill=(170, 162, 140))                 # office wall behind
d.rectangle((14, 10, CW - 14, CH - 18), fill=(150, 150, 156))     # frame
d.rectangle((18, 14, CW - 18, CH - 22), fill=(232, 232, 226))     # board
d.rectangle((40, CH - 18, CW - 40, CH - 12), fill=(130, 130, 136)) # tray
d.rectangle((60, CH - 21, 76, CH - 18), fill=(40, 60, 150))
d.rectangle((84, CH - 21, 98, CH - 18), fill=(180, 50, 50))
font = ImageFont.truetype(str(ROOT / "assets" / "fonts" / "PressStart2P-Regular.ttf"), 8)
BLUE, RED, GREEN, INK = (40, 60, 150), (180, 50, 50), (40, 120, 60), (40, 40, 44)
d.text((CW // 2, 24), "MARTIN'S CAT CAFE", font=font, fill=BLUE, anchor="mt")
d.line((70, 36, CW - 70, 36), fill=BLUE)
menu = [("CATPUCCINO", "$3"), ("MEOWCHA LATTE", "$4"), ("PURR-OVER", "$3"),
        ("TUNA MELT", "$5"), ("KITTY CHOW", "$2")]
for i, (item, price) in enumerate(menu):
    y = 48 + i * 16
    d.text((40, y), item, font=font, fill=INK)
    d.text((CW - 40, y), price, font=font, fill=GREEN, anchor="ra")
d.text((CW // 2, CH - 36), "PET A CAT: FREE", font=font, fill=RED, anchor="mt")
# a little cat doodle in the corner
cx, cy = 286, 40
d.ellipse((cx - 8, cy - 6, cx + 8, cy + 8), outline=INK)
d.polygon([(cx - 8, cy - 2), (cx - 6, cy - 12), (cx - 2, cy - 5)], outline=INK)
d.polygon([(cx + 8, cy - 2), (cx + 6, cy - 12), (cx + 2, cy - 5)], outline=INK)
d.point([(cx - 3, cy), (cx + 3, cy)], fill=INK)
d.line((cx - 1, cy + 3, cx + 1, cy + 3), fill=RED)
# grime and smudges: it's been up for years
a = np.asarray(img).astype(float)
yy, xx = np.mgrid[0:CH, 0:CW]
for _ in range(20):
    sx, sy, r = rnd.uniform(18, CW - 18), rnd.uniform(14, CH - 22), rnd.uniform(6, 22)
    a *= (1 - 0.08 * np.exp(-((xx - sx) ** 2 + (yy - sy) ** 2) / (2 * r * r)))[..., None]
a *= (0.8 + 0.2 * np.clip(1 - np.hypot((xx - CW / 2) / CW, (yy - CH / 2) / CH) * 1.2, 0, 1))[..., None]
small = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).quantize(colors=32, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE).convert("RGB")
small.resize((CW * 4, CH * 4), Image.NEAREST).save(ROOT / "assets" / "gssm" / "closeup_whiteboard.png")
print("wrote closeup_whiteboard.png")

# ------------------------------------------------------------------ rumble
R = 22050
n = int(R * 3.2)
t = np.arange(n) / R
env = np.minimum(1, t / 0.25) * np.exp(-np.maximum(0, t - 1.0) / 0.8)
low = rng.standard_normal(n)
for a_ in (0.004, 0.006):                                         # very dark noise
    out_ = np.empty_like(low)
    y = 0.0
    for i in range(n):
        y += a_ * (low[i] - y)
        out_[i] = y
    low = out_
low /= np.max(np.abs(low))
sig = low * env * (0.8 + 0.2 * np.sin(2 * np.pi * 7 * t))
sig += 0.35 * np.sin(2 * np.pi * 38 * t + 3 * np.sin(2 * np.pi * 0.9 * t)) * env
for _ in range(70):                                               # grit and pebbles falling
    s = rnd.uniform(0.2, 2.8)
    i = int(s * R)
    m = int(R * 0.03)
    if i + m >= n:
        continue
    tick = rng.standard_normal(m) * np.exp(-np.arange(m) / (R * 0.004))
    sig[i:i + m] += tick * rnd.uniform(0.03, 0.12) * min(1.0, env[i] * 2)
sig = sig / np.max(np.abs(sig)) * 0.85
with wave.open(str(ROOT / "assets" / "sfx" / "rumble.wav"), "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(R)
    w.writeframes((sig * 32767).astype(np.int16).tobytes())
print("wrote rumble.wav")
