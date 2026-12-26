"""The boys' dorm door in the main office (the little wood door set in the side of the boys' glass
cage, card reader beside it), standing open once the RA Keycard is used (decal boys_door_open.png,
shown from the flag west_hall/boys_open; like security_door_open.png on the other side). Built from
the background itself: the wood leaf is swung in, so the doorway is dark, with a sliver of the leaf
on the hinge side, and the reader's light is green.
Usage: python tools/build_boys_door_open.py assets/gssm/bg_west_hall_lit.png assets/gssm/boys_door_open.png
"""
import sys
from PIL import Image
src = Image.open(sys.argv[1]).convert('RGB')
X0, Y0, X1, Y1 = 860, 60, 878, 98          # the decal's box (bg px); it goes at x 860, y 60
d = Image.new('RGBA', (X1 - X0, Y1 - Y0), (0, 0, 0, 0))
DARK, DARK2 = (24, 25, 31), (34, 35, 42)
WOOD, WOOD_L = (98, 54, 36), (132, 76, 50)
for y in range(64, 96):                     # the doorway, dark past the reader
    for x in range(865, 873):
        d.putpixel((x - X0, y - Y0), (DARK if y > 70 else DARK2) + (255,))
    for x in (873,):                        # the leaf swung in, edge on, against the hinge side
        d.putpixel((x - X0, y - Y0), (WOOD_L if y % 7 else WOOD) + (255,))
for y in range(64, 96):                     # the reader still in front of the door's left edge
    for x in range(861, 868):
        p = src.getpixel((x, y))
        if p == (48, 49, 52) or p == (101, 104, 105) or p == (23, 25, 38):
            d.putpixel((x - X0, y - Y0), p + (255,))
for x, y in ((864, 77), (865, 77)):         # its light, green now
    d.putpixel((x - X0, y - Y0), (80, 230, 90, 255))
d.save(sys.argv[2])
