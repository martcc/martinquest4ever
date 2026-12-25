"""The Diversity Day Slide Clicker (Dr. Monkey's trophy): a presentation remote with a laser.
Draws assets/icons/slide_clicker_{16,24,32,64}.png and assets/items/slide_clicker.png (16).
    python3 tools/build_slide_clicker_icon.py"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
G = [
    "................................",
    "................................",
    "..........................RR....",
    ".........................RrrR...",
    "........................RrWWrR..",
    ".........................rWWr...",
    "........................oorr.....",
    ".......................ohho.....",
    "......................ohhlo.....",
    ".....................ohhlmo.....",
    "....................ohhlmmo.....",
    "...................ohhlbbmo.....",
    "..................ohhlbBbmo.....",
    ".................ohhlmbbmo......",
    "................ohhlmmmmo.......",
    "...............ohhlmPPmo........",
    "..............ohhlmPYPmo........",
    ".............ohhlmmPPmo.........",
    "............ohhlmmmmmo..........",
    "...........ohhlmCCmmo...........",
    "..........ohhlmCcCmo............",
    ".........ohhlmmCCmo.............",
    "........ohhlmmmmmo..............",
    ".......ohhlmmmmmo...............",
    "......ohlmmmmmmo................",
    "......olmmmmmmo.................",
    "......osmmmmmo..................",
    "......ossmmmo...................",
    ".......osssoo...................",
    "........ooo.....................",
    "................................",
    "................................",
]
C = {"h": (110, 112, 120), "l": (78, 80, 88), "m": (44, 45, 52), "s": (28, 28, 33), "o": (10, 10, 12),
     "b": (60, 60, 68), "B": (150, 152, 160), "P": (120, 40, 150), "Y": (220, 200, 60),
     "C": (30, 70, 160), "c": (90, 150, 230), "R": (150, 20, 20), "r": (230, 40, 40), "W": (255, 200, 200)}
im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
for y, row in enumerate(G):
    row = (row + "." * 32)[:32]
    for x, ch in enumerate(row):
        if ch != ".":
            im.putpixel((x, y), C[ch] + (255,))
out = ROOT / "assets" / "icons"
im.save(out / "slide_clicker_32.png")
im.resize((64, 64), Image.NEAREST).save(out / "slide_clicker_64.png")
for n in (24, 16):
    s = im.resize((n, n), Image.BOX)
    a = s.getchannel("A").point(lambda v: 255 if v >= 100 else 0)
    s.putalpha(a)
    s.save(out / f"slide_clicker_{n}.png")
    if n == 16:
        s.save(ROOT / "assets" / "items" / "slide_clicker.png")
print("wrote slide clicker icons")
