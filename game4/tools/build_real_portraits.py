"""Photoreal talk portraits for the cast once they've popped real (Martín, 2026-12-30:
"you need a real portrait whenever they aren't drawings").
Source: assets/party/portraits/source/real/sheet.png, one Diffus Nano Banana edit made from the
photoreal sprite sources (3 x 2 grid on white: Mary, Jorja, Mickey Liu / hot girl, Titan).
Cut with rembg isnet (soft edge, white un-mixed from it), each head-and-shoulders scaled to fit
320 x 320 on transparent with the shoulders on the bottom edge, like the drawn ones.
Writes jorja_real.png, mickey_lu.png, hot_girl_real.png, titan_real.png
and keeps the unscaled cutouts in source/real/cut_<name>.png.
Mirror Mary's (mirror_mary_real.png) is NOT from the sheet (Martín: it didn't look like her and had no
mirror): it's her own photoreal idle sprite source (brawler/mirror_mary/source/photoreal/cut_0.png),
head and the top of her mirror, framed like her drawn one.
    python3 tools/build_real_portraits.py     (from game4/)"""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from rembg import remove, new_session

R = Path(__file__).resolve().parent.parent
OUT = R / "assets" / "party" / "portraits"
SRC = OUT / "source" / "real"
# cell boxes on the 1248 x 832 sheet
CELLS = {
    "jorja_real": (416, 0, 832, 416),
    "mickey_lu": (832, 0, 1248, 416),
    "hot_girl_real": (0, 416, 416, 832),
    "titan_real": (400, 416, 848, 832),
}

sheet = Image.open(SRC / "sheet.png").convert("RGB")
sess = new_session("isnet-general-use")
for name, box in CELLS.items():
    cell = sheet.crop(box)
    a = np.asarray(remove(cell, session=sess)).copy()
    al = a[..., 3]
    # keep only the biggest figure, fill enclosed holes
    lab, n = nd.label(al > 24)
    if n > 1:
        sizes = nd.sum(np.ones_like(al), lab, range(1, n + 1))
        keep = lab == (1 + int(np.argmax(sizes)))
        al[~keep] = 0
    # colour from the sheet, with the white background un-mixed out of the soft edge (no halo)
    src = np.asarray(cell).astype(float)
    af = al.astype(float)[..., None] / 255.0
    rgb = (src - (1 - af) * 255.0) / np.maximum(af, 1e-3)
    a[..., :3] = np.clip(rgb, 0, 255).astype(np.uint8)
    al[al < 16] = 0
    a[..., 3] = al
    a[al == 0, :3] = 0
    fig = Image.fromarray(a)
    fig = fig.crop(fig.getbbox())
    fig.save(SRC / f"cut_{name}.png")
    # square from the top of the head, as wide as the figure; scale to 300 wide, sit on the bottom
    k = min(300 / fig.width, 306 / fig.height)  # whole figure shows (her top included)
    f = fig.resize((round(fig.width * k), round(fig.height * k)), Image.LANCZOS)
    c = Image.new("RGBA", (320, 320))
    top = 14
    f = f.crop((0, 0, f.width, min(f.height, 320 - top)))
    c.alpha_composite(f, ((320 - f.width) // 2, 320 - f.height))
    c.save(OUT / f"{name}.png")
    print(name, fig.size, "->", f.size)

mm = Image.open(R / "assets/brawler/mirror_mary/source/photoreal/cut_0.png").convert("RGBA")
x0, y0, x1, y1 = mm.getbbox()
side, cx = x1 - x0, (x0 + x1) // 2
mm = mm.crop((cx - side // 2, y0 - 4, cx + side // 2, y0 - 4 + side)).resize((320, 320), Image.LANCZOS)
mm.save(OUT / "mirror_mary_real.png")
print("mirror_mary_real from her sprite")
