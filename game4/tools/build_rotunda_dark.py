"""Draws assets/gssm/rotunda_dark.png: the darkness over the main office end of the Vishnu hallway (696 x 150,
shown 4x, a decal at bg x 636, just past the brick pillar where the office starts; see tools/join_hall_office.py).
The main office is pitch black (like the nurse's office): this sits in front of everything as a "dark_mask"
decal, and Sanjeev's torch lights a ring through it (shaders/dark_mask.gdshader). It's black right from
the pillar's far edge.
Run from game4/:  python tools/build_rotunda_dark.py
"""
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
W, H = 696, 150
DARK = 255            # pitch black (Martin)
SPILL = 0             # no hallway light spills in: it's black right from the pillar's edge
img = np.zeros((H, W, 4), np.uint8)
img[..., :3] = (0, 2, 4)
a = np.full((H, W), DARK, np.float32)
x = np.arange(SPILL)
ramp = 150 + (DARK - 150) * (x / SPILL) ** 0.8
if SPILL:
    a[:, :SPILL] = np.floor(ramp / 8) * 8      # banded, so it stays pixel art
img[..., 3] = np.clip(a, 0, 255).astype(np.uint8)
Image.fromarray(img, "RGBA").save(ROOT / "assets" / "gssm" / "rotunda_dark.png")
print("wrote rotunda_dark.png")
