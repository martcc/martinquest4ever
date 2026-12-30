"""The kung fu temple, where Martin wakes up bandaged after Jorja's katana (Martín's script,
2026-12-29): Mickey Liu's temple in the mountains with his weed fields on the terraces round it.
From a Diffus render (Seedream 5.0 Pro, text to image) kept full size:

  assets/brawler/temple/source/temple_bg_take1.png
    -> assets/brawler/temple/bg_temple.png: shrunk to 150 rows like the other stages (shown 4x),
       one screen wide (the scene and the Mickey Liu fight happen right there)

Run from game4/:  python3 tools/build_temple.py
"""
from pathlib import Path
from PIL import Image

D = Path(__file__).resolve().parent.parent / "assets" / "brawler" / "temple"
H = 150
bg = Image.open(D / "source" / "temple_bg_take1.png").convert("RGB")
w = round(bg.width * H / bg.height)
small = bg.resize((w, H), Image.BOX).quantize(64, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE).convert("RGB")
small.save(D / "bg_temple.png")
print("bg_temple.png", small.size, "(stage width %d)" % (small.width * 4))
