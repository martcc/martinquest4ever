"""STAND-INS for the two fursonas (Martín's script, 2026-12-30: after Mickey Liu, Martin's fursona
Butterscotch, a Shiba Inu, phases out of him like a JoJo stand; then Sanjeev's monkey). Simple pixel
drawings so the scene plays until the real art is made; the real frames go in the same folders with
the same names (idle/0.png, idle/1.png ...), drawn facing right, feet on the bottom edge, and this
script never overwrites a folder that has a source/ folder (real art).

Also the bus stand-ins (the back of the bus to York, SC): assets/brawler/bus/bg_bus.png (window
panes clear so the scenery strip shows through), bus_outside.png (scrolls past) and
bus_seats_front.png (the seat backs in front of them, drawn over them so they read as sitting).

    python3 tools/build_fursona_standins.py      (from game4/)
"""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent / "assets" / "brawler"


def outline(im, col):
    """A 1 px glow round the drawing (the stand look)."""
    a = im.getchannel("A")
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    px = a.load()
    o = out.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            if px[x, y] == 0 and any(0 <= x + dx < w and 0 <= y + dy < h and px[x + dx, y + dy] > 0
                                     for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                o[x, y] = col
    out.alpha_composite(im)
    return out


def shiba(bob):
    im = Image.new("RGBA", (48, 72), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    OR, CR, DK, BK = (214, 128, 52, 255), (246, 228, 196, 255), (150, 80, 30, 255), (30, 22, 20, 255)
    y = bob
    # curled tail behind
    d.ellipse((4, 34 + y, 16, 46 + y), fill=OR)
    d.ellipse((7, 37 + y, 13, 43 + y), fill=CR)
    # legs
    d.rectangle((17, 54, 22, 69), fill=OR)
    d.rectangle((26, 54, 31, 69), fill=OR)
    d.rectangle((16, 67, 23, 70), fill=CR)
    d.rectangle((25, 67, 32, 70), fill=CR)
    # body
    d.ellipse((14, 30 + y, 34, 58 + y), fill=OR)
    d.ellipse((18, 34 + y, 30, 54 + y), fill=CR)
    # arms
    d.rectangle((10, 34 + y, 15, 48 + y), fill=OR)
    d.rectangle((33, 34 + y, 38, 48 + y), fill=OR)
    d.rectangle((10, 47 + y, 15, 50 + y), fill=CR)
    d.rectangle((33, 47 + y, 38, 50 + y), fill=CR)
    # head
    d.polygon([(13, 14 + y), (16, 1 + y), (22, 10 + y)], fill=OR)
    d.polygon([(35, 14 + y), (32, 1 + y), (26, 10 + y)], fill=OR)
    d.polygon([(15, 12 + y), (16, 5 + y), (19, 10 + y)], fill=DK)
    d.polygon([(33, 12 + y), (32, 5 + y), (29, 10 + y)], fill=DK)
    d.ellipse((11, 8 + y, 37, 32 + y), fill=OR)
    d.ellipse((15, 18 + y, 33, 32 + y), fill=CR)
    d.rectangle((16, 14 + y, 18, 15 + y), fill=CR)   # brows
    d.rectangle((30, 14 + y, 32, 15 + y), fill=CR)
    d.rectangle((18, 17 + y, 19, 19 + y), fill=BK)
    d.rectangle((29, 17 + y, 30, 19 + y), fill=BK)
    d.rectangle((22, 22 + y, 26, 24 + y), fill=BK)
    d.line((24, 25 + y, 24, 27 + y), fill=BK)
    d.line((21, 27 + y, 27, 27 + y), fill=BK)
    # a red collar
    d.rectangle((18, 31 + y, 30, 33 + y), fill=(200, 40, 40, 255))
    return outline(im, (255, 236, 150, 255))


def monkey(bob):
    im = Image.new("RGBA", (48, 72), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    BR, TN, DK, BK = (112, 72, 42, 255), (222, 186, 140, 255), (80, 50, 28, 255), (25, 18, 14, 255)
    y = bob
    # long curly tail
    d.arc((2, 30 + y, 20, 60 + y), 90, 300, fill=BR, width=3)
    d.arc((2, 22 + y, 14, 36 + y), 180, 360, fill=BR, width=3)
    # legs, bowed
    d.rectangle((16, 54, 21, 66), fill=BR)
    d.rectangle((27, 54, 32, 66), fill=BR)
    d.rectangle((14, 66, 22, 70), fill=TN)
    d.rectangle((26, 66, 34, 70), fill=TN)
    # body
    d.ellipse((14, 30 + y, 34, 58 + y), fill=BR)
    d.ellipse((19, 36 + y, 29, 54 + y), fill=TN)
    # long arms down to the knees
    d.rectangle((9, 33 + y, 14, 56 + y), fill=BR)
    d.rectangle((34, 33 + y, 39, 56 + y), fill=BR)
    d.rectangle((8, 55 + y, 14, 59 + y), fill=TN)
    d.rectangle((34, 55 + y, 40, 59 + y), fill=TN)
    # head and the big round ears
    d.ellipse((6, 12 + y, 15, 22 + y), fill=BR)
    d.ellipse((33, 12 + y, 42, 22 + y), fill=BR)
    d.ellipse((8, 14 + y, 13, 20 + y), fill=TN)
    d.ellipse((35, 14 + y, 40, 20 + y), fill=TN)
    d.ellipse((12, 4 + y, 36, 30 + y), fill=BR)
    d.ellipse((15, 10 + y, 33, 30 + y), fill=TN)
    d.rectangle((14, 9 + y, 34, 11 + y), fill=DK)
    d.rectangle((18, 15 + y, 20, 18 + y), fill=BK)
    d.rectangle((28, 15 + y, 30, 18 + y), fill=BK)
    d.rectangle((22, 21 + y, 23, 22 + y), fill=BK)
    d.rectangle((25, 21 + y, 26, 22 + y), fill=BK)
    d.line((20, 26 + y, 28, 26 + y), fill=BK)
    return outline(im, (180, 255, 170, 255))


def bus():
    D = ROOT / "bus"
    D.mkdir(parents=True, exist_ok=True)
    W, H = 256, 150
    bg = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    d = ImageDraw.Draw(bg)
    d.rectangle((0, 0, W, 20), fill=(196, 196, 186, 255))            # ceiling
    d.rectangle((0, 7, W, 9), fill=(250, 250, 225, 255))             # light strip
    d.rectangle((0, 20, W, 30), fill=(150, 152, 150, 255))           # ad rail
    for x in range(6, W, 42):
        d.rectangle((x, 22, x + 32, 28), fill=[(200, 70, 60, 255), (60, 110, 190, 255), (230, 200, 80, 255)][(x // 42) % 3])
    d.rectangle((0, 30, W, 90), fill=(170, 172, 168, 255))           # wall
    for x in range(4, W, 48):                                         # windows (clear: scenery behind)
        d.rectangle((x, 34, x + 42, 72), fill=(40, 40, 44, 255))
        d.rectangle((x + 2, 36, x + 40, 70), fill=(0, 0, 0, 0))
        d.line((x + 21, 36, x + 21, 70), fill=(40, 40, 44, 255), width=1)
    d.rectangle((0, 90, W, 104), fill=(120, 122, 126, 255))          # wall under the windows
    d.rectangle((0, 104, W, H), fill=(70, 74, 80, 255))              # floor
    for x in range(0, W, 8):
        d.line((x, 104, x - 30, H), fill=(62, 66, 72, 255))
    d.rectangle((0, 30, 6, 120), fill=(230, 200, 40, 255))           # yellow pole
    # the back bench (they sit on it, facing us)
    d.rounded_rectangle((168, 72, 252, 104), 5, fill=(36, 70, 140, 255))
    d.rounded_rectangle((171, 75, 249, 100), 4, fill=(50, 92, 170, 255))
    bg.save(D / "bg_bus.png")
    # scenery: sky, hills, trees, telephone poles (tiles across)
    o = Image.new("RGBA", (256, 40), (130, 190, 236, 255))
    d = ImageDraw.Draw(o)
    for x in range(-20, 280, 64):
        d.ellipse((x, 18, x + 90, 60), fill=(96, 150, 80, 255))
    d.rectangle((0, 30, 256, 40), fill=(86, 130, 70, 255))
    for x in range(10, 256, 37):
        d.ellipse((x, 20, x + 10, 32), fill=(48, 96, 48, 255))
        d.rectangle((x + 4, 30, x + 5, 34), fill=(80, 56, 30, 255))
    for x in (40, 170):
        d.rectangle((x, 6, x + 1, 36), fill=(90, 70, 50, 255))
        d.rectangle((x - 3, 9, x + 4, 9), fill=(90, 70, 50, 255))
    o.save(D / "bus_outside.png")
    # the row of seat backs in front of the back bench, down to the floor: drawn over them so only
    # their top halves show (sitting)
    f = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(f)
    for x0 in (164, 210):
        d.rounded_rectangle((x0, 100, x0 + 44, 150), 5, fill=(36, 70, 140, 255))
        d.rounded_rectangle((x0 + 3, 103, x0 + 41, 128), 4, fill=(50, 92, 170, 255))
        d.rectangle((x0 + 2, 98, x0 + 42, 100), fill=(160, 160, 160, 255))
    f.save(D / "bus_seats_front.png")


for name, fn in (("butterscotch", shiba), ("monkey", monkey)):
    d = ROOT / "fursona" / name
    if (d / "source").exists():
        print(name, "has real art, left alone")
        continue
    (d / "idle").mkdir(parents=True, exist_ok=True)
    for i, b in enumerate((0, 1, 1, 0)):
        fn(b).save(d / "idle" / f"{i}.png")
    print(name, "stand-in written")
if not (ROOT / "bus" / "source").exists():
    bus()
    print("bus stand-ins written")
