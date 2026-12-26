"""Dera's door in the 2nd floor hall, slammed shut (decal pickle_door_shut.png over the open doorway in
bg_dorm2_hall, shown from the flag pickle_room/slammed: Dera threw them out). Same wood as the open
leaf, a darker edge, a pressed-in panel and a knob on the latch side.
Usage: python tools/build_pickle_door_shut.py assets/gssm/pickle_door_shut.png
"""
import sys
from PIL import Image
X0, Y0, X1, Y1 = 221, 50, 251, 110          # the doorway inside the blue frame (bg px)
W, H = X1 - X0, Y1 - Y0
WOOD, DARK, LIGHT, KNOB = (86, 66, 40), (62, 47, 29), (104, 82, 52), (190, 176, 120)
d = Image.new('RGBA', (W, H), WOOD + (255,))
for y in range(H):
    d.putpixel((0, y), DARK + (255,))
    d.putpixel((W - 1, y), DARK + (255,))
for x in range(W):
    d.putpixel((x, 0), DARK + (255,))
for y in range(6, H - 6):                   # a pressed-in panel
    for x in (4, W - 5):
        d.putpixel((x, y), DARK + (255,))
for x in range(4, W - 4):
    d.putpixel((x, 6), DARK + (255,))
    d.putpixel((x, H - 7), LIGHT + (255,))
for y in range(29, 32):                     # the knob, latch side
    for x in range(W - 4, W - 2):
        d.putpixel((x, y), KNOB + (255,))
d.save(sys.argv[1])
