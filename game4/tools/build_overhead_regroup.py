"""The campus from above for the regroup's spell cutaway (after Chapter 1): the intro's overhead
(assets/gssm/intro/overhead.png) with the three bodies on the lawn gone. In their place the three
stand in a row with Martin facing them, and there's the fresh crater he came down in, just past him.

  assets/gssm/intro/overhead_regroup.png   256 x 150 like the overhead (drawn x4 in the game)
    python3 tools/build_overhead_regroup.py      (from game4/)
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets/gssm/intro/overhead.png"
OUT = ROOT / "assets/gssm/intro/overhead_regroup.png"

im = Image.open(SRC).convert("RGBA")
px = im.load()

# the bodies lie in x 120..137, y 96..102: cover them with the lawn just below (y 104..110)
for y in range(96, 103):
    for x in range(120, 138):
        px[x, y] = px[x, y + 8]

# the crater: a scorched bowl in the lawn, a lighter ring of thrown-up earth round it
CX, CY = 144, 99
for y in range(CY - 3, CY + 4):
    for x in range(CX - 5, CX + 6):
        d = ((x - CX) / 5.0) ** 2 + ((y - CY) / 3.0) ** 2
        if d <= 0.45:
            px[x, y] = (30, 24, 20, 255)
        elif d <= 0.8:
            px[x, y] = (58, 48, 40, 255)
        elif d <= 1.05:
            px[x, y] = (150, 136, 112, 255)

# them, seen from above: hair on top, clothes under it (2 x 2 px each)
HAIR = (34, 26, 22, 255)
people = [
    (122, (95, 108, 60, 255)),    # Ben, green cloak
    (125, (31, 79, 155, 255)),    # Sanjeev, blue robe
    (128, (239, 238, 223, 255)),  # Joseph, white
    (133, (226, 222, 210, 255)),  # Martin, white shirt, facing them
]
for x, cloth in people:
    px[x, 98] = HAIR
    px[x + 1, 98] = HAIR
    px[x, 99] = cloth
    px[x + 1, 99] = cloth
    px[x, 100] = (40, 34, 28, 255)       # a shadow under them
    px[x + 1, 100] = (40, 34, 28, 255)

im.save(OUT)
print("wrote", OUT)
