"""Bakes the torch flame into Sanjeev's torch animations, so the fire is part of each frame and can't lag
behind the torch (Martin). Reads assets/party/sanjeev_torch_anims.png (the torch, unlit: kept as the
source), assets/party/torch_flame.png (6 flame frames, 12 x 18) and sanjeev_torch_anchors.json (where the
torch head is in each 96 x 100 frame), and writes assets/party/sanjeev_torch_lit_anims.png. Frame n gets
flame frame n % 6, standing on the anchor (as party_member.gd used to place it: centred, base on the point).
Run from game4/:  python tools/bake_torch_flame.py
"""
import json
from pathlib import Path
from PIL import Image

P = Path(__file__).resolve().parent.parent / "assets" / "party"
FW, FH = 96, 100
sheet = Image.open(P / "sanjeev_torch_anims.png").convert("RGBA")
flame = Image.open(P / "torch_flame.png").convert("RGBA")
anchors = json.loads((P / "sanjeev_torch_anchors.json").read_text())
fw = flame.width // 6
out = sheet.copy()
for n in range(sheet.width // FW):
    ax, ay = anchors.get(str(n), [48, 40])
    f = flame.crop(((n % 6) * fw, 0, (n % 6 + 1) * fw, flame.height))
    x = n * FW + int(round(ax - fw / 2))
    y = int(round(ay - flame.height))
    out.alpha_composite(f, (x, max(0, y)))
out.save(P / "sanjeev_torch_lit_anims.png")
print("wrote sanjeev_torch_lit_anims.png")
