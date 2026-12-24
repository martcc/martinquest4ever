"""The 2 pistol rounds from the campus security office's gun safe, as a pixel item icon ->
assets/icons/pistol_ammo_{16,24,32,64}.png. Hand-pixeled at 32 (two brass cartridges standing side by side),
64 is that doubled, 24 and 16 are shrunk. Same build as tools/build_pistol_icon.py.

    python3 tools/build_pistol_ammo_icon.py      (from game4/)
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
    "..........cc..........cc........",
    ".........cCCc........cCCc.......",
    "........cCCCCc......cCCCCc......",
    "........cCCrCc......cCCrCc......",
    "........cCCrCc......cCCrCc......",
    "........kkkkkk......kkkkkk......",
    "........bBBlbd......bBBlbd......",
    "........bBBlbd......bBBlbd......",
    "........bBBlbd......bBBlbd......",
    "........bBBlbd......bBBlbd......",
    "........bBBlbd......bBBlbd......",
    "........bBBlbd......bBBlbd......",
    "........bBBlbd......bBBlbd......",
    "........bBBlbd......bBBlbd......",
    "........bBBlbd......bBBlbd......",
    "........bBBlbd......bBBlbd......",
    "........kkkkkk......kkkkkk......",
    ".......bBBBlbbd....bBBBlbbd.....",
    ".......dddddddd....dddddddd.....",
    "................................",
    "................................",
    "................................",
    "................................",
    "................................",
    "................................",
    "................................",
]
C = {"c": (120, 74, 44), "C": (176, 112, 66), "r": (214, 160, 110),          # the copper bullet
     "b": (170, 130, 40), "B": (214, 172, 66), "l": (246, 220, 130), "d": (106, 78, 26),   # the brass case
     "k": (78, 58, 22)}
im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
for y, row in enumerate(G):
    assert len(row) == 32, (y, len(row))
    for x, ch in enumerate(row):
        if ch != ".":
            im.putpixel((x, y), C[ch] + (255,))
out = ROOT / "assets" / "icons"
im.save(out / "pistol_ammo_32.png")
im.resize((64, 64), Image.NEAREST).save(out / "pistol_ammo_64.png")
for n in (24, 16):
    s = im.resize((n, n), Image.BOX)
    a = s.getchannel("A").point(lambda v: 255 if v >= 128 else 0)
    s.putalpha(a)
    s.save(out / f"pistol_ammo_{n}.png")
print("wrote pistol ammo icons")
