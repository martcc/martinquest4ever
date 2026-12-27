"""Builds 16x16 item icons in the same style as the others (dark outline, flat shades):
assets/items/whistle.png (Coach's shiny silver whistle) and key_ring.png (his key ring).
Run from game4/: python3 tools/build_loot_icons.py"""
from PIL import Image

O = (30, 30, 36, 255)
L = (235, 238, 245, 255)
M = (180, 186, 198, 255)
D = (120, 126, 140, 255)
G = (214, 170, 40, 255)
GD = (150, 110, 20, 255)
R = (190, 40, 40, 255)
P = {".": None, "o": O, "l": L, "m": M, "d": D, "g": G, "h": GD, "r": R}

WHISTLE = [
    "................",
    "................",
    "..rr............",
    ".r..r...........",
    ".r...r..........",
    "..r..ooooooooo..",
    "...rolllllmmmmo.",
    "...olmmmmmmmmmdo",
    "..olmmmmooodddo.",
    "..olmmmmo.oddo..",
    "..olmmmmo..oo...",
    "..odmmmdo.......",
    "...oddddo.......",
    "....oooo........",
    "................",
    "................",
]
KEYS = [
    "................",
    ".....oooo.......",
    "....oggggo......",
    "...og....go.....",
    "...og....go.....",
    "...og....go.....",
    "....oggggo......",
    ".....oolo.......",
    "....olmo.oo.....",
    "...olmo.ohho....",
    "...olo..ohgo....",
    "...olmo..ogo....",
    "...olo...ohgo...",
    "...ollo..ogo....",
    "...oooo..ohgo...",
    "..........ooo...",
]
for name, rows in (("whistle", WHISTLE), ("key_ring", KEYS)):
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if P[ch]:
                im.putpixel((x, y), P[ch])
    im.save(f"assets/items/{name}.png")
print("ok")
