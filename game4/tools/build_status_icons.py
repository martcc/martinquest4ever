"""Battle status icons, 13x13, in the style of icon_def_down / icon_sick / icon_pin:
  assets/fx/icon_atk_down.png   attack down (CRACKLE's rattle: their next attack does 1 less): a sword, a down arrow
  assets/fx/icon_stun.png       Stunned (CHEST BEAT, BELLY FLOP...: they lose their next turn): dizzy stars
    python3 tools/build_status_icons.py"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
ICONS = {
    "atk_down": [
        "........o....",
        ".......oWo...",
        "......oWso...",
        ".....oWso....",
        "....oWso.....",
        ".o.oWso......",
        ".obWso.......",
        "..obo..oRRo..",
        ".obobo.oRRo..",
        "oboo.oooRRooo",
        "oo....oRRRRo.",
        ".......oRRo..",
        "........oo...",
    ],
    "stun": [
        "......o......",
        ".....oYo.....",
        "..ooooYoooo..",
        "..oYYYWYYYo..",
        "...oYYYYYo...",
        "....oYoYo....",
        "...oYo.oYo...",
        "...oo...oo...",
        ".o.......o...",
        "oYo..o..oYo..",
        ".o..oYo..o...",
        ".....o.......",
        ".............",
    ],
}
C = {"o": (16, 12, 20), "W": (235, 235, 240), "s": (150, 150, 165), "b": (140, 90, 40),
     "R": (225, 50, 50), "Y": (255, 220, 60)}
for name, rows in ICONS.items():
    im = Image.new("RGBA", (13, 13), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        row = (row + "." * 13)[:13]
        for x, ch in enumerate(row):
            if ch != ".":
                im.putpixel((x, y), C[ch] + (255,))
    im.save(ROOT / "assets/fx" / f"icon_{name}.png")
print("wrote", ", ".join(ICONS))
