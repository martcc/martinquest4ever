"""Titan's talk-box face (assets/party/portraits/titan.png, 320 x 320): head and shoulders cut from
Martín's drawing (assets/brawler/titan/source/titan_cut.png, the full-res cut). Run from game4/."""
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
full = np.asarray(Image.open(ROOT / "assets" / "brawler" / "titan" / "source" / "titan_cut.png").convert("RGBA"))
side = 620                 # top of his hair to the T on his chest
cx = 672                   # the middle of his head
crop = full[0:side, cx - side // 2:cx + side // 2]
rgb = Image.fromarray(np.ascontiguousarray(crop[..., :3])).resize((320, 320), Image.LANCZOS)
al = np.asarray(Image.fromarray(np.ascontiguousarray(crop[..., 3])).resize((320, 320), Image.BOX)) >= 128
out = np.dstack([np.asarray(rgb), np.where(al, 255, 0).astype(np.uint8)])
Image.fromarray(out, "RGBA").save(ROOT / "assets" / "party" / "portraits" / "titan.png")
print("titan.png 320 x 320")
