"""Pixel art for Greyson's pistol shot in battle (battle.gd _pistol_shot), drawn by hand here:
  assets/fx/pistol_flash.png   muzzle flash, 3 frames of 12 x 9 (burst, smaller, last flicker),
                               the muzzle on the left edge's middle row (x 0, y 4)
  assets/fx/shell_casing.png   the spent brass casing, 4 x 2

    python tools/build_pistol_fx.py
"""
import os

from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "fx")
W = (255, 255, 240, 255)   # white-hot core
Y = (255, 230, 90, 255)    # yellow
O = (255, 150, 40, 255)    # orange
R = (200, 70, 20, 255)     # dark orange edge

FLASH = [
    [   # the burst
        "....R.......",
        "..R.OO..R...",
        "...OYYO.O...",
        "OOYYWWYYOOR.",
        "WWWWWWWWYYOO",
        "OOYYWWYYOOR.",
        "...OYYO.O...",
        "..R.OO..R...",
        "....R.......",
    ],
    [   # smaller
        "............",
        "............",
        "...O.O......",
        "..OYYYO.....",
        "WWWWWYYOO...",
        "..OYYYO.....",
        "...O.O......",
        "............",
        "............",
    ],
    [   # the last flicker
        "............",
        "............",
        "............",
        "..O.........",
        "YYYO........",
        "..O.........",
        "............",
        "............",
        "............",
    ],
]
COL = {"W": W, "Y": Y, "O": O, "R": R}

CASING = ["BBBb", "bbbd"]
CCOL = {"B": (235, 190, 80, 255), "b": (190, 140, 50, 255), "d": (120, 85, 30, 255)}


def draw(rows, cols):
    im = Image.new("RGBA", (len(rows[0]), len(rows)), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in cols:
                im.putpixel((x, y), cols[ch])
    return im


if __name__ == "__main__":
    strip = Image.new("RGBA", (12 * len(FLASH), 9), (0, 0, 0, 0))
    for i, rows in enumerate(FLASH):
        strip.paste(draw(rows, COL), (12 * i, 0))
    strip.save(os.path.join(OUT, "pistol_flash.png"))
    draw(CASING, CCOL).save(os.path.join(OUT, "shell_casing.png"))
    print("pistol_flash.png", strip.size, "shell_casing.png (4, 2)")
