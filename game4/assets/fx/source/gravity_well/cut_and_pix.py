"""GRAVITY WELL ring: Diffus take 1 (4 frames on black) -> full-res cut frames -> pixel strip.

  python cut_and_pix.py
    cut/frame0-3.png             full-res frames (512 x 700 source px), black background removed
                                 (alpha from brightness, colour un-premultiplied off the black)
    ../../fx_gravity_well.png    the game strip: 4 frames of 96 x 132, alpha 0/255 only, 32 colours,
                                 ring centre (the target's feet) on row 88 of each frame
"""
from pathlib import Path
import numpy as np
from scipy import ndimage
from PIL import Image

HERE = Path(__file__).resolve().parent
SRC = HERE / "diffus_gravity_well_take1.png"
CENTERS = [248, 715, 1212, 1685]   # ring centre x of each frame in the 2048 x 1152 render
SPLITS = [481, 915, 1505]          # render x where one frame's glow ends and the next one's starts
FLOOR_Y = 667                      # ring centre y (same row in all four)
TOP, BOTTOM, HALF = 200, 900, 256  # crop: rows TOP..BOTTOM, CENTER +- HALF
GW_W, GW_H = 96, 132
FADE = 70.0
THRESH = 56                        # brightness (0-255) a game pixel needs to be kept


def cut(rgb: np.ndarray) -> np.ndarray:
    """Black background out: alpha = brightness, colour divided back out of the black."""
    f = rgb.astype(np.float32)
    a = f.max(2)
    al = np.clip((a - 18.0) / (255.0 - 18.0), 0.0, 1.0)   # the render's "black" sits at ~10-18
    col = np.where(al[..., None] > 0, f / np.maximum(a, 1.0)[..., None] * 255.0, 0)
    out = np.zeros(rgb.shape[:2] + (4,), np.uint8)
    out[..., :3] = np.clip(col, 0, 255).astype(np.uint8)
    out[..., 3] = (al * 255).astype(np.uint8)
    return out


def main() -> None:
    im = np.array(Image.open(SRC).convert("RGB"))
    im = np.pad(im, ((0, 0), (HALF, HALF), (0, 0)))   # frame 0 reaches past the left edge
    (HERE / "cut").mkdir(exist_ok=True)
    frames = []
    for i, cx in enumerate(CENTERS):
        crop = im[TOP:BOTTOM, cx:cx + 2 * HALF].copy()
        # only this frame's effect: black out what lies past the split lines to its neighbours
        x0 = cx - HALF   # render x of the crop's column 0
        lo = SPLITS[i - 1] if i > 0 else -HALF
        hi = SPLITS[i] if i < len(SPLITS) else 2048 + HALF
        cols = np.arange(2 * HALF) + x0
        crop[:, (cols < lo) | (cols >= hi)] = 0
        # and fade it out over the last FADE px before the crop's sides, so the big impact
        # frame's cracks taper off instead of stopping on a straight line
        d = np.minimum(np.arange(2 * HALF), np.arange(2 * HALF)[::-1]).astype(np.float32)
        crop = (crop * np.clip(d / FADE, 0.0, 1.0)[None, :, None]).astype(np.uint8)
        c = cut(crop)
        Image.fromarray(c).save(HERE / "cut" / f"frame{i}.png")
        # pixelate: average the premultiplied colour (what it looks like on black) per game pixel
        small = np.array(Image.fromarray(crop).resize((GW_W, GW_H), Image.BOX)).astype(np.float32)
        lum = small.max(2)
        keep = lum >= THRESH
        # lone specks of 1-2 pixels go
        lab, n = ndimage.label(keep, np.ones((3, 3)))
        for k in range(1, n + 1):
            m = lab == k
            if m.sum() <= 2:
                keep &= ~m
        # un-premultiply toward full glow brightness, but keep the hot/cool range (no flat colour)
        gain = np.clip(255.0 / np.maximum(lum, 1.0), 1.0, 2.2)[..., None]
        col = np.clip(small * gain, 0, 255).astype(np.uint8)
        f = np.zeros((GW_H, GW_W, 4), np.uint8)
        f[..., :3] = col
        f[..., 3] = np.where(keep, 255, 0)
        f[~keep, :3] = 0
        frames.append(f)
    strip = np.concatenate(frames, axis=1)
    # one shared palette over the kept pixels
    rgb = Image.fromarray(strip[..., :3])
    q = np.array(rgb.quantize(32, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB"))
    strip[..., :3] = np.where(strip[..., 3:] > 0, q, 0)
    Image.fromarray(strip).save(HERE.parent.parent / "fx_gravity_well.png")
    print("frames", len(frames), "strip", strip.shape, "alpha values", np.unique(strip[..., 3]))


if __name__ == "__main__":
    main()
