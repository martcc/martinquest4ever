"""The GRAVITY WELL move icon, made like the other move icons (a Diffus object on white, cut, then
icons3.py-style pixelation): diffus_gravity_well_icon.png -> cut/icon_cut.png (full res, white out)
-> assets/icons/gravity_well_{16,24,32,64}.png.

    python cut_icon.py
"""
from pathlib import Path
import numpy as np
from PIL import Image
import make_icons   # pixel(): the item-icon pixelation (1 px ink outline, 20 colours)

HERE = Path(__file__).resolve().parent


def cut_white(rgb: np.ndarray) -> np.ndarray:
    """Alpha = how far from the white backdrop; colour un-mixed from the white."""
    f = rgb.astype(np.float32) / 255.0
    a = np.clip((1.0 - f.min(2)) / 0.92, 0.0, 1.0)   # the backdrop is ~0.97-1.0
    col = np.where(a[..., None] > 0.01, (f - (1.0 - a[..., None])) / np.maximum(a[..., None], 0.01), 0)
    out = np.zeros(rgb.shape[:2] + (4,), np.uint8)
    out[..., :3] = np.clip(col * 255.0, 0, 255).astype(np.uint8)
    out[..., 3] = (a * 255).astype(np.uint8)
    return out


if __name__ == "__main__":
    rgb = np.array(Image.open(HERE / "diffus_gravity_well_icon.png").convert("RGB"))
    cut = cut_white(rgb)
    (HERE / "cut").mkdir(exist_ok=True)
    Image.fromarray(cut).save(HERE / "cut" / "icon_cut.png")
    for n in (16, 24, 32, 64):
        Image.fromarray(make_icons.pixel(cut, n)).save(make_icons.DST / f"gravity_well_{n}.png")
