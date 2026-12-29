"""Masked Minion talk portrait (Martín, 2026-12-29: one plain profile, his real face).
Martin's own portrait (assets/party/portraits/martin.png) from the chin up, the sailor collar and
bow from the old Diffus costume portrait (assets/masked_minion/source/cut/portrait_costume_only_ref.png)
below it, his hair kept over the collar. Writes martin_mm_neutral_0..2.png (all the same: no poses)."""
from PIL import Image, ImageFilter
P = "assets/party/portraits/"
a = Image.open(P + "martin.png").convert("RGBA")
b = Image.open("assets/masked_minion/source/cut/portrait_costume_only_ref.png").convert("RGBA")
W, H = a.size
m = Image.new("L", a.size, 0)
px, pa = m.load(), a.load()
y0 = 205
for y in range(H):
    for x in range(W):
        r, g, bb, al = pa[x, y]
        v = 0 if y < y0 else min(255, (y - y0) * 255 // 12)
        if y >= y0 and al > 0 and (r * 3 + g * 6 + bb) / 10 < 55 and (x < 120 or x > 200) and y < 250:
            v = 0
        px[x, y] = v
c = Image.composite(b, a, m.filter(ImageFilter.GaussianBlur(1)))
for i in range(3):
    c.save(P + f"martin_mm_neutral_{i}.png")
c.save(P + "martin_mm.png")
