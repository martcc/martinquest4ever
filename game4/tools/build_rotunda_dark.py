"""Draws assets/gssm/rotunda_dark.png: the darkness in front of the main office (704 x 150, shown 4x).
The main office is pitch black (like the nurse's office): this sits in front of everything as a "dark_mask"
decal, and Sanjeev's torch lights a ring through it (shaders/dark_mask.gdshader). Only a little of the
Vishnu hallway's daylight spills in at the left edge, the way you came in.
Run from game4/:  python tools/build_rotunda_dark.py
"""
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
W, H = 704, 150
DARK = 246            # the same near-opaque black as nurse_dark.png
SPILL = 48            # how far the hallway light reaches in from the left edge
img = np.zeros((H, W, 4), np.uint8)
img[..., :3] = (0, 2, 4)
a = np.full((H, W), DARK, np.float32)
x = np.arange(SPILL)
ramp = 150 + (DARK - 150) * (x / SPILL) ** 0.8
a[:, :SPILL] = np.floor(ramp / 8) * 8          # banded, so it stays pixel art
img[..., 3] = np.clip(a, 0, 255).astype(np.uint8)
Image.fromarray(img, "RGBA").save(ROOT / "assets" / "gssm" / "rotunda_dark.png")
print("wrote rotunda_dark.png")
