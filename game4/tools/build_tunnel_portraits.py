"""Talk portraits for the tunnel scene (Martín's script, 2026-12-29), from Martín's own drawings:
  mirror_mary.png  her head and the top of her mirror, from assets/brawler/mirror_mary/source/mirror_mary_cut.png
  jorja.png        her paper cut-out (assets/brawler/jorja/cutout.png, tools/build_jorja.py), whole
Pencil stays smooth (no pixelation), 320 x 320 on transparent, like Titan's.
    python3 tools/build_tunnel_portraits.py     (from game4/)"""
from pathlib import Path
from PIL import Image

R = Path(__file__).resolve().parent.parent
OUT = R / "assets" / "party" / "portraits"

mm = Image.open(R / "assets/brawler/mirror_mary/source/mirror_mary_cut.png").convert("RGBA")
w = mm.width
side = int(w * 0.92)
x0 = (w - side) // 2
mm.crop((x0, 0, x0 + side, side)).resize((300, 300), Image.LANCZOS)
c = Image.new("RGBA", (320, 320))
c.alpha_composite(mm.crop((x0, 0, x0 + side, side)).resize((300, 300), Image.LANCZOS), (10, 20))
c.save(OUT / "mirror_mary.png")

j = Image.open(R / "assets/brawler/jorja/source/jorja_cut_full.png").convert("RGBA")
k = 290 / max(j.size)
j = j.resize((round(j.width * k), round(j.height * k)), Image.LANCZOS)
c = Image.new("RGBA", (320, 320))
c.alpha_composite(j, ((320 - j.width) // 2, 320 - j.height - 6))
c.save(OUT / "jorja.png")
print("ok")
