"""Dr. Monkey's face for the turn order (and anywhere a portrait is drawn): head and shoulders from her
were-monkey design (Diffus, already cut with rembg isnet: assets/enemies/source/dr_monkey/cut/design_0.png),
pixelated like the party portraits (80 x 80 blocks of 4 -> 320 x 320, alpha 0 or 255).
The full-res bust crop is kept in source/dr_monkey/portrait/ for the final polish pass.
    python3 tools/build_dr_monkey_portrait.py      (from game4/)"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets/enemies/source/dr_monkey"
fig = Image.open(SRC / "cut/design_0.png").convert("RGBA")   # 332 x 615, her head top left

# square bust: hair top near the top, face a bit left of centre (she leans left), bananas at the bottom
BOX = (-12, -20, 230, 222)
bust = Image.new("RGBA", (BOX[2] - BOX[0], BOX[3] - BOX[1]), (0, 0, 0, 0))
bust.alpha_composite(fig, (-BOX[0], -BOX[1]))
out = SRC / "portrait"
out.mkdir(exist_ok=True)
bust.save(out / "bust_full.png")

N = 80
small = bust.resize((N, N), Image.BOX)
al = np.array(small)[:, :, 3] > 127
rgb = small.convert("RGB").quantize(64, method=Image.MEDIANCUT).convert("RGB")
o = np.dstack([np.array(rgb), np.where(al, 255, 0).astype(np.uint8)])
o[~al] = 0
Image.fromarray(o).resize((320, 320), Image.NEAREST).save(ROOT / "assets/party/portraits/dr_monkey.png")
