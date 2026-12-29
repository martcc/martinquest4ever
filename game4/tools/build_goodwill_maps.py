"""The Goodwill's walkable maps, from Diffus renders (Seedream 5.0 Pro, 16:9) in assets/goodwill/source,
pixelated like the school's (bg_courtyard: BOX-shrunk to 1/4 size, 150 tall, shown 4x; 48 colours outside,
96 inside, octree):

  outside_map_take1.png  the storefront head-on from the car park (Edit Image of exterior_take2.png, the
                         GOODWILL title picture, so it's the same building); take2 is the other take
                         -> assets/gssm/bg_goodwill_outside.png, 384 x 150 (level width 1536)
  inside_map_take*.png   the shop floor head-on: racks, shelves, the ceiling coming down, the front doors on
                         the left, the heap of clothes Dr. Lightbulb's chair sits on
                         -> assets/gssm/bg_goodwill_inside.png, 512 x 150 (level width 2048)

Sets the front doors' x in data/gssm_level.json to where the doors are in the pictures, and prints where
the heap's middle and top land (PILE_X and CHAIR_AT in scripts/goodwill/goodwill_story.gd).
Evie's cage stays in tools/build_goodwill.py.
Run from game4/:  python3 tools/build_goodwill_maps.py
"""
import re
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "goodwill" / "source"
LEVEL = ROOT / "data" / "gssm_level.json"
H = 150
FEET = 134
COLORS = 48


def pixelate(src, w, top, bottom, colors=COLORS):
    """Source rows top..bottom, full width, into w x 150. Octree quantizing (median cut spends every colour on
    the greys of these dim, dusty pictures and washes out the clothes)."""
    im = Image.open(src).convert("RGB")
    crop = im.crop((0, top, im.width, bottom))
    small = crop.resize((w, H), Image.BOX)
    return small.quantize(colors, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE).convert("RGB"), im.width


def set_door(area, x):
    """The front_door thing's x in one area of the level file (kept hand-formatted: a text edit)."""
    text = LEVEL.read_text()
    start = text.index(f'"{area}": {{')
    m = re.compile(r'("id": "front_door", "kind": "door", "x": )(\d+)').search(text, start)
    text = text[:m.start(2)] + str(x) + text[m.end(2):]
    LEVEL.write_text(text)


# ---------------------------------------------------------------- outside
OUT_SRC = SRC / "outside_map_take1.png"
OUT_ROWS = (150, 654)        # the sign's top to the car park; the kerb lands under everyone's feet
OUT_DOORS_SRC_X = 730        # the middle of the glass double doors in the source


def outside():
    small, sw = pixelate(OUT_SRC, 384, *OUT_ROWS)
    small.save(ROOT / "assets" / "gssm" / "bg_goodwill_outside.png")
    door = round(OUT_DOORS_SRC_X / sw * 384) * 4
    set_door("goodwill_outside", door)
    print("outside: front doors at level x", door)


# ---------------------------------------------------------------- inside
IN_SRC = SRC / "inside_map_take1.png"
IN_ROWS = (150, 658)         # 508 rows: the heap's top stays low enough for the chair to fit on it
IN_DOORS_SRC_X = 85          # the middle of the front doors (the far left)
IN_PILE_SRC = (825, 352)     # the heap's peak


def inside():
    top, bottom = IN_ROWS
    rows = bottom - top
    im = Image.open(IN_SRC)
    w = round(im.width * H / rows)
    small, sw = pixelate(IN_SRC, w, top, bottom, 96)
    small.save(ROOT / "assets" / "gssm" / "bg_goodwill_inside.png")
    k = w / sw
    door = round(IN_DOORS_SRC_X * k) * 4
    set_door("goodwill_inside", door)
    px, py = IN_PILE_SRC[0] * k, (IN_PILE_SRC[1] - top) * H / rows
    print(f"inside: {w} x {H} (level width {w * 4}), front doors at level x {door}, "
          f"heap peak at bg ({px:.0f}, {py:.0f}) = level x {px * 4:.0f}")


if __name__ == "__main__":
    outside()
    inside()
