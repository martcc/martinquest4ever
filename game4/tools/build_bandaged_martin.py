"""Martin, bandaged up after Jorja's katana, asleep on a bamboo mat in the temple (Martín's script,
2026-12-29). Built from the hero's own lying-down frame (mm_down frame 3) so he matches the sprite
exactly: bandages wrapped round his middle and his head, and a pixel bamboo mat under him.
Out: assets/brawler/temple/bandaged_martin.png (the hero's pixel scale; brawler.json cast height
= its height x 2.83)."""
from PIL import Image, ImageDraw
import random
R = "assets/brawler/masked_minion/mm_down.png"
OUT = "assets/brawler/temple/bandaged_martin.png"
sheet = Image.open(R).convert("RGBA")
fr = sheet.crop((288, 0, 432, 100))
fr = fr.crop(fr.getbbox())
w, h = fr.size
pad = 6
mat_h = 5
W, H = w + pad * 2, h + mat_h + 3
out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
d = ImageDraw.Draw(out)
# the mat: bamboo slats, a darker binding stripe at each end, a soft shadow under it
my = H - mat_h
d.rectangle((1, H - 2, W - 2, H - 1), fill=(0, 0, 0, 70))
for x in range(0, W):
    t = (x // 2) % 2
    base = (196, 168, 104) if t == 0 else (176, 146, 86)
    for y in range(my, H - 1):
        c = base if y != my else (214, 190, 128)
        out.putpixel((x, y), c + (255,))
    if x % 2 == 1:
        for y in range(my, H - 1):
            out.putpixel((x, y), (140, 112, 62, 255))
for x0 in (3, W - 5):
    d.rectangle((x0, my, x0 + 1, H - 2), fill=(110, 60, 40, 255))
# him, lying on it
out.alpha_composite(fr, (pad, my - h + 1))
a = out.split()[3]
px = out.load()
# bandages: white wraps with grey shading across his middle (where the bodice meets the skirt),
# only over his own pixels; and one round his head
def wrap(x0, x1, rows, shade=False):
    for x in range(x0, x1):
        for y in range(0, my):
            if a.getpixel((x, y)) > 128:
                yy = [y for y in range(0, my) if a.getpixel((x, y)) > 128]
                top, bot = min(yy), max(yy)
                for y2 in range(top, bot + 1):
                    k = (x - x0) % rows
                    if k == rows - 1:
                        px[x, y2] = (198, 196, 190, 255)
                    else:
                        px[x, y2] = (244, 242, 236, 255) if (y2 - top) > 0 else (220, 218, 212, 255)
                break
# find his extent
xs = [x for x in range(W) if any(a.getpixel((x, y)) > 128 for y in range(0, my))]
x0, x1 = min(xs), max(xs)
L = x1 - x0
wrap(x0 + int(L * 0.25), x0 + int(L * 0.47), 3)   # chest and belly
wrap(x0 + int(L * 0.04), x0 + int(L * 0.10), 2)   # round his head
# a small red seep on the belly wrap
cx = x0 + int(L * 0.38)
for y in range(0, my):
    if a.getpixel((cx, y)) > 128:
        px[cx, y] = (170, 30, 30, 255); px[cx + 1, y] = (150, 25, 25, 255)
        break
out.save(OUT)
out.resize((W * 6, H * 6), Image.NEAREST).save("/tmp/bandaged_preview.png")
print(out.size)
