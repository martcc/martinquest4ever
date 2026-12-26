"""Martin's room: the window wall has collapsed (Martin, 2026-12-26). That's where the rubble piled
against the caf's back doors and windows came from. A jagged hole where the window was, open to
the grey sky and the campus beyond, exposed brick round its edge, a bent rebar, and chunks of wall on
the floor. Decal martin_hole.png at the room's own scale over bg x 268-304 of bg_martin_room."""
import random
from PIL import Image, ImageDraw
random.seed(11)
bg = Image.open("assets/gssm/bg_martin_room.png").convert("RGBA")
X0 = 268
dec = bg.crop((X0, 0, 304, 150))
W, H = dec.size
# the edge of the hole, top to bottom (bg x), then along the broken floor to the right edge
edge = [(281, 0), (285, 5), (279, 11), (286, 18), (281, 26), (288, 34), (280, 43), (286, 51), (279, 60),
        (285, 70), (278, 79), (284, 90), (277, 100), (283, 109), (288, 117), (296, 126), (304, 132)]
poly = [(x - X0, y) for x, y in edge] + [(W, H), (W, 0)]
mask = Image.new("L", (W, H), 0)
ImageDraw.Draw(mask).polygon(poly, fill=255)
out = Image.new("RGBA", (W, H))
o = out.load()
for y in range(H):
    for x in range(W):
        if y < 92:          # grey sky, lighter toward the horizon
            k = y / 92
            o[x, y] = (int(150 + 60 * k), int(160 + 52 * k), int(170 + 40 * k), 255)
        else:               # the rubble heap below, falling away into the dark
            k = min(1.0, (y - 92) / 50)
            c = int(120 - 70 * k)
            o[x, y] = (c + random.randint(-14, 14), c - 6 + random.randint(-10, 10), c - 10 + random.randint(-8, 8), 255)
d = ImageDraw.Draw(out)
for bx, by, bw, bh in [(286, 80, 6, 12), (293, 76, 4, 16), (298, 82, 6, 10), (290, 86, 3, 6)]:   # the campus, far off
    d.rectangle([bx - X0, by, bx - X0 + bw, by + bh], fill=(120, 128, 136, 255))
    for wy in range(by + 2, by + bh, 3):
        for wx in range(bx + 1, bx + bw, 2):
            out.putpixel((wx - X0, wy), (140, 146, 152, 255))
for _ in range(60):                                                   # bricks in the heap
    x, y = random.randint(0, W - 3), random.randint(93, H - 3)
    out.putpixel((x, y), (132 + random.randint(-15, 15), 70, 52, 255)); out.putpixel((x + 1, y), (110, 58, 44, 255))
dec.paste(out, (0, 0), mask)
# exposed brick and broken plaster round the edge
for i in range(len(edge) - 1):
    (x1, y1), (x2, y2) = edge[i], edge[i + 1]
    n = max(abs(x2 - x1), abs(y2 - y1))
    for t in range(n + 1):
        x = round(x1 + (x2 - x1) * t / n) - X0
        y = round(y1 + (y2 - y1) * t / n)
        for dx in (-1, -2, -3, -4, -5):
            if 0 <= x + dx < W and 0 <= y < H:
                col = (150, 82, 62, 255) if (y // 2 + (dx if y % 4 < 2 else dx + 1)) % 3 else (104, 56, 42, 255)
                if dx == -5:
                    col = (176, 170, 158, 255)   # the plaster's broken lip
                dec.putpixel((x + dx, y), col)
for (x, y) in [(281, 40), (282, 40), (283, 41), (284, 42), (285, 42), (286, 43), (287, 45), (286, 66), (287, 66), (288, 67), (289, 69)]:   # a bent rebar sticking out
    dec.putpixel((x - X0, y), (64, 60, 58, 255))
for pts in [[(276, 20), (273, 24), (274, 29), (270, 33)], [(275, 62), (271, 66), (272, 71)], [(274, 92), (270, 95)]]:   # cracks running off it
    ImageDraw.Draw(dec).line([(x - X0, y) for x, y in pts], fill=(120, 114, 106, 255))
for x, y, w, h in [(272, 118, 4, 3), (277, 121, 3, 2), (280, 114, 5, 3), (270, 125, 3, 2), (283, 126, 4, 2)]:   # chunks on the floor
    ImageDraw.Draw(dec).rectangle([x - X0, y, x - X0 + w, y + h], fill=(168, 160, 148, 255), outline=(120, 112, 104, 255))
dec.save("assets/gssm/martin_hole.png")
print("ok", dec.size)
