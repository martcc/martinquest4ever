"""Office extras:
  assets/ui/journal_page.png          an old, stained, torn diary page (300 x 260, shown 2x)
  assets/sfx/rumble.wav               the tunnel shifting overhead: a deep rumble, grit trickling
(The whiteboard close-up is made by tools/build_whiteboard.py now.)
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
