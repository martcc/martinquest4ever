"""The empty pistol from Greyson's office, as a pixel item icon -> assets/icons/pistol_{16,24,32,64}.png.
Hand-pixeled at 32 (side view, muzzle right), 64 is that doubled, 24 and 16 are shrunk.

    python3 tools/build_pistol_icon.py      (from game4/)
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
G = [
    "................................",
    "................................",
    "................................",
    "................................",
    "................................",
    "................................",
    "................................",
    "................................",
    ".....hhhhhhhhhhhhhhhhhhhhhhhh...",
    "....hlllllllllllllllllllllllld..",
    "....hlsslsslsslmmmmmmmmmmmmmmd..",
    "....hmmmmmmmmmmmmmmmmmmmmmmmmd..",
    "....hmmmmmmmmmmmmmmmmmmmmmmmmo..",
    "....dddddddddddddddddddddddddd..",
    "....hmmmmmmmmmmmmmdddddddddddd..",
    "....gggggggmmdd..d....d.........",
    "....gGGGGGGgmd....d..d..........",
    "....gGgGgGGgd......dd...........",
    "....gGGGGGGgd...................",
    "...gGgGgGGgd....................",
    "...gGGGGGGgd....................",
    "...gGgGgGGgd....................",
    "..gGGGGGGGgd....................",
    "..gGgGgGGgd.....................",
    "..gGGGGGGgd.....................",
    "..ggggggggd.....................",
    "................................",
    "................................",
    "................................",
    "................................",
    "................................",
    "................................",
]
C = {"h": (150, 152, 158), "l": (118, 120, 126), "s": (70, 72, 78), "m": (88, 90, 96), "d": (36, 37, 41),
     "o": (14, 14, 16), "g": (40, 34, 30), "G": (66, 56, 48)}
im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
for y, row in enumerate(G):
    assert len(row) == 32, (y, len(row))
    for x, ch in enumerate(row):
        if ch != ".":
            im.putpixel((x, y), C[ch] + (255,))
out = ROOT / "assets" / "icons"
im.save(out / "pistol_32.png")
im.resize((64, 64), Image.NEAREST).save(out / "pistol_64.png")
for n in (24, 16):
    s = im.resize((n, n), Image.BOX)
    a = s.getchannel("A").point(lambda v: 255 if v >= 128 else 0)
    s.putalpha(a)
    s.save(out / f"pistol_{n}.png")
print("wrote pistol icons")
