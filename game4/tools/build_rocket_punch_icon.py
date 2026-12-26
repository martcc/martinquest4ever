"""ROCKET PUNCH (Kirtinator's move): a gunmetal robot fist flying right on a rocket flame.
Drawn big (256 px, the original kept at assets/icons/source/rocket_punch_256.png), then cut down to
assets/icons/rocket_punch_{16,24,32,64}.png.
    python3 tools/build_rocket_punch_icon.py"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
N = 256


def flame() -> Image.Image:
    im = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # outer red-orange plume, then orange, yellow, white core: teardrops pointing left
    for col, x0, h in [((200, 40, 20, 255), 6, 70), ((245, 110, 25, 255), 30, 54),
                       ((255, 200, 60, 255), 58, 38), ((255, 250, 210, 255), 82, 22)]:
        cy = 134
        d.polygon([(x0, cy), (112, cy - h // 2 - 4), (112, cy + h // 2 + 4)], fill=col)
        d.ellipse((96 - h // 3, cy - h // 2 - 4, 120 + h // 3, cy + h // 2 + 4), fill=col)
    # two stray flame tongues
    d.polygon([(22, 104), (90, 116), (84, 126)], fill=(230, 80, 20, 255))
    d.polygon([(26, 166), (90, 150), (84, 142)], fill=(230, 80, 20, 255))
    return im


def fist() -> Image.Image:
    im = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    o = (12, 12, 16, 255)
    # thruster nozzle (the wrist)
    d.polygon([(96, 104), (126, 112), (126, 156), (96, 164)], fill=o)
    d.polygon([(100, 110), (122, 116), (122, 152), (100, 158)], fill=(70, 72, 80, 255))
    d.rectangle((104, 112, 110, 156), fill=(120, 124, 134, 255))
    # forearm cuff with a red band
    d.rounded_rectangle((118, 96, 150, 172), 8, fill=o)
    d.rounded_rectangle((123, 101, 145, 167), 6, fill=(58, 60, 68, 255))
    d.rectangle((131, 101, 138, 167), fill=(200, 30, 30, 255))
    d.rectangle((131, 101, 133, 167), fill=(255, 110, 100, 255))
    # the fist block
    d.rounded_rectangle((142, 80, 246, 186), 26, fill=o)
    d.rounded_rectangle((148, 86, 240, 180), 22, fill=(52, 54, 62, 255))
    # light from the top: upper half lighter
    d.rounded_rectangle((152, 90, 236, 128), 16, fill=(84, 87, 98, 255))
    d.rounded_rectangle((160, 94, 226, 104), 5, fill=(150, 154, 166, 255))
    # four finger knuckle rows on the front (right) face
    for i in range(4):
        y = 92 + i * 22
        d.rounded_rectangle((206, y, 242, y + 20), 8, fill=o)
        d.rounded_rectangle((209, y + 3, 238, y + 17), 6, fill=(96, 100, 112, 255) if i == 0 else (74, 77, 88, 255))
        d.rectangle((214, y + 5, 232, y + 7), fill=(170, 174, 186, 255))
    # thumb wrapped across the bottom
    d.rounded_rectangle((156, 150, 214, 184), 14, fill=o)
    d.rounded_rectangle((160, 154, 210, 180), 11, fill=(66, 68, 78, 255))
    d.rectangle((168, 157, 200, 160), fill=(132, 136, 148, 255))
    # rivets
    for (x, y) in [(162, 116), (182, 116), (162, 138), (182, 138)]:
        d.ellipse((x - 4, y - 4, x + 4, y + 4), fill=o)
        d.ellipse((x - 2, y - 3, x + 2, y + 1), fill=(160, 164, 176, 255))
    return im


def build() -> None:
    big = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    f = flame()
    glow = f.filter(ImageFilter.GaussianBlur(6))
    big.alpha_composite(glow)
    big.alpha_composite(f)
    # speed lines over the flame
    d = ImageDraw.Draw(big)
    for y, x0 in [(92, 40), (178, 50)]:
        d.rectangle((x0, y, x0 + 46, y + 5), fill=(255, 235, 180, 220))
    big.alpha_composite(fist())
    src = ROOT / "assets" / "icons" / "source"
    src.mkdir(parents=True, exist_ok=True)
    # fill the square: the drawing's box, centred, a small margin
    bb = big.getbbox()
    side = max(bb[2] - bb[0], bb[3] - bb[1]) + 8
    sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    sq.alpha_composite(big.crop(bb), ((side - (bb[2] - bb[0])) // 2, (side - (bb[3] - bb[1])) // 2))
    big = sq.resize((N, N), Image.LANCZOS)
    big.save(src / "rocket_punch_256.png")
    out = ROOT / "assets" / "icons"
    for n in (64, 32, 24, 16):
        s = big.resize((n, n), Image.BOX)
        a = s.getchannel("A").point(lambda v: 255 if v >= 110 else 0)
        s.putalpha(a)
        s.save(out / f"rocket_punch_{n}.png")


if __name__ == "__main__":
    build()
