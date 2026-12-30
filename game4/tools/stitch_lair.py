"""Continuous lair (Martín 2026-12-30: "don't just mirror the levels, make it one continuous thing").
lair_bg_take1.png is extended to the right in passes (Diffus Nano Banana Pro, Edit Image, 21:9): each
pass is fed the right 549/1568 of the previous picture on white and paints the rest. The renders
(source/lair_extend_takeN.png, 1568 wide as captured) are chained here: each pass's new part is
colour-matched to the context next to the seam (the gain fades out over 400 px) and cross-faded
over 60 px. Writes source/lair_long.png (672 rows), which tools/build_lair.py shrinks for the game.
Run from game4/:  python3 tools/stitch_lair.py"""
from pathlib import Path
import numpy as np
from PIL import Image
S = Path(__file__).resolve().parent.parent / "assets/brawler/lair/source"
H = 672
CTX = 549 / 1568
base = Image.open(S / "lair_bg_take1.png").convert("RGB")
long = np.asarray(base.resize((round(base.width * H / base.height), H), Image.LANCZOS), np.float32)
k = 1
while (S / f"lair_extend_take{k}.png").exists():
    r = Image.open(S / f"lair_extend_take{k}.png").convert("RGB")
    r = np.asarray(r.resize((round(r.width * H / r.height), H), Image.LANCZOS), np.float32)
    seam = round(r.shape[1] * CTX)
    new = r[:, seam:].copy()
    # brightness/colour step at the seam: split it, the old tail moves halfway up to the new part and
    # the new part halfway down, both fading out over 300 px (per 24-row band, smoothed)
    B = 24
    ref = long[:, -30:].reshape(B, H // B, 30, 3).mean((1, 2))
    cur = new[:, :30].reshape(B, H // B, 30, 3).mean((1, 2))
    d = np.repeat(cur - ref, H // B, 0)
    from scipy.ndimage import gaussian_filter1d
    d = gaussian_filter1d(d, 12, axis=0)[:, None, :]
    R = 300
    rl = np.clip(np.arange(R) / R, 0, 1)[None, :, None]          # 0..1 towards the seam
    long[:, -R:] += d / 2 * rl
    rn = np.clip(1 - np.arange(new.shape[1]) / R, 0, 1)[None, :, None]
    new = new - d / 2 * rn
    long = np.concatenate([long, new], 1)
    k += 1
out = Image.fromarray(np.clip(long, 0, 255).astype(np.uint8))
out.save(S / "lair_long.png")
print("lair_long.png", out.size, "passes", k - 1)
