"""Titan's and the hot girl's photoreal talk portraits, take 2 (Martín, 2026-12-30: the one-shot
batch ones didn't match). One Diffus Nano Banana 2 edit from their photoreal sprite sheets:
assets/party/portraits/source/real/sheet_titan_hot_girl_v2.png (1376 x 768, Titan left, her right).
Cut with rembg birefnet-general-lite, white un-mixed from the soft edge, scaled to 300 wide on a
320 x 320 transparent square with the chest on the bottom edge, like the other talk portraits.
Writes titan_real.png and hot_girl_real.png; unscaled cutouts in source/real/cut_<name>_v2.png.
    python3 tools/build_real_portraits_v2.py     (from game4/)"""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from rembg import remove, new_session

R = Path(__file__).resolve().parent.parent
OUT = R / "assets" / "party" / "portraits"
SRC = OUT / "source" / "real"
CELLS = {"titan_real": (0, 0, 688, 768), "hot_girl_real": (688, 0, 1376, 768)}

sheet = Image.open(SRC / "sheet_titan_hot_girl_v2.png").convert("RGB")
sess = new_session("birefnet-general-lite")
for name, box in CELLS.items():
    cell = sheet.crop(box)
    a = np.asarray(remove(cell, session=sess)).copy()
    al = a[..., 3]
    lab, n = nd.label(al > 24)
    if n > 1:
        sizes = nd.sum(np.ones_like(al), lab, range(1, n + 1))
        al[lab != (1 + int(np.argmax(sizes)))] = 0
    src = np.asarray(cell).astype(float)
    af = al.astype(float)[..., None] / 255.0
    rgb = (src - (1 - af) * 255.0) / np.maximum(af, 1e-3)
    a[..., :3] = np.clip(rgb, 0, 255).astype(np.uint8)
    al[al < 16] = 0
    a[..., 3] = al
    a[al == 0, :3] = 0
    fig = Image.fromarray(a)
    fig = fig.crop(fig.getbbox())
    fig.save(SRC / f"cut_{name}_v2.png")
    k = min(320 / fig.width, 306 / fig.height)
    f = fig.resize((round(fig.width * k), round(fig.height * k)), Image.LANCZOS)
    c = Image.new("RGBA", (320, 320))
    c.alpha_composite(f, ((320 - f.width) // 2, 320 - f.height))
    c.save(OUT / f"{name}.png")
    print(name, fig.size, "->", f.size)
