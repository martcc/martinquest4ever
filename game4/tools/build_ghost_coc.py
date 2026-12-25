"""GHOST COC: the mana showing itself as Coach O'Connor's ghost (blue room, after the mother goblin).
Made from Coach's own art: his arms-crossed idle and his portrait, turned see-through pale blue, his
legs thinning into a wavy wisp that sways frame to frame. Story code bobs him in the air.
Out: assets/enemies/ghost_coc_idle.png (4 frames, 96 wide), assets/party/portraits/ghost_coc*.png.
    python3 tools/build_ghost_coc.py      (from game4/)"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
GHOST = np.array([0.62, 0.9, 1.0])     # pale ghost blue
DEEP = np.array([0.16, 0.36, 0.62])


def ghost_rgb(rgb):
    lum = (rgb[..., 0] * 0.3 + rgb[..., 1] * 0.59 + rgb[..., 2] * 0.11) / 255.0
    lum = np.clip(lum * 1.35 + 0.2, 0, 1)[..., None]
    return np.clip((DEEP * (1 - lum) + GHOST * lum) * 255, 0, 255)


# ---- the sprite
src = np.array(Image.open(ROOT / "assets/enemies/coach_idle.png").convert("RGBA")).astype(np.float32)
H = src.shape[0]
frames = []
for f in range(4):
    fr = src[:, f * 96:(f + 1) * 96].copy()
    rows = np.nonzero(fr[..., 3].max(1) > 0)[0]
    top, bot = rows.min(), rows.max()
    hip = top + int((bot - top) * 0.5)           # below here: no legs, a ghost's tail
    tail_end = bot - 4
    xs = np.nonzero(fr[hip - 2, :, 3] > 0)[0]
    cx0, w0 = xs.mean(), (xs.max() - xs.min() + 1) / 2
    out = fr.copy()
    out[..., :3] = ghost_rgb(out[..., :3])
    out[hip + 1:] = 0
    fade = np.ones(H)
    for y in range(hip + 1, tail_end + 1):
        k = (y - hip) / (tail_end - hip)          # 0 at the hips, 1 at the tip
        cx = cx0 + np.sin(f * np.pi / 2 + k * 3.2) * 5 * k
        hw = w0 * (1 - k) ** 0.9 + 0.6
        xx = np.arange(96)
        inside = np.abs(xx - cx) <= hw
        shade = np.clip(1 - np.abs(xx - cx) / max(hw, 1), 0, 1)
        col = DEEP + (GHOST - DEEP) * (0.45 + 0.4 * shade[:, None])
        out[y, inside, :3] = col[inside] * 255
        out[y, inside, 3] = 255
        fade[y] = (1 - k) ** 1.2 * 0.95 + 0.05
    out[..., 3] = np.where(out[..., 3] > 30, 215, 0)
    # a soft glow halo around him
    halo = np.array(Image.fromarray(out[..., 3].astype(np.uint8)).filter(ImageFilter.MaxFilter(3))).astype(np.float32)
    glow = (halo > 0) & (out[..., 3] == 0)
    out[glow, :3] = GHOST * 255
    out[glow, 3] = 80
    out[..., 3] *= fade[:, None]
    out[out[..., 3] < 12] = 0
    frames.append(out.astype(np.uint8))
sheet = np.concatenate(frames, axis=1)
Image.fromarray(sheet, "RGBA").save(ROOT / "assets/enemies/ghost_coc_idle.png")

# ---- the portrait
P = ROOT / "assets/party/portraits"
p = np.array(Image.open(P / "coach.png").convert("RGBA")).astype(np.float32)
p[..., :3] = ghost_rgb(p[..., :3])
p[..., 3] *= 0.9
Image.fromarray(p.astype(np.uint8), "RGBA").save(P / "ghost_coc.png")
b = np.array(Image.open(P / "coach_backdrop.png").convert("RGBA")).astype(np.float32)
lum = b[..., :3].mean(-1, keepdims=True) / 255.0
b[..., :3] = np.clip((np.array([0.04, 0.1, 0.2]) * (1 - lum) + np.array([0.25, 0.5, 0.75]) * lum) * 255, 0, 255)
Image.fromarray(b.astype(np.uint8), "RGBA").save(P / "ghost_coc_backdrop.png")
Image.open(P / "coach_frame.png").save(P / "ghost_coc_frame.png")
print("ghost coc done", sheet.shape)
