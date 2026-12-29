"""The Goodwill's walkable maps, from Diffus renders (Seedream 5.0 Pro, 16:9) in assets/goodwill/source,
pixelated like the school's (bg_courtyard: BOX-shrunk to 1/4 size, 150 tall, shown 4x; 48 colours outside,
96 inside, octree):

  outside_map_take1.png  the storefront head-on from the car park (Edit Image of exterior_take2.png, the
                         GOODWILL title picture, so it's the same building); take2 is the other take
                         -> assets/gssm/bg_goodwill_outside.png, 384 x 150 (level width 1536)
  inside_map_take*.png   (+ inside_back_wall_take1.png, the store made twice as long: compose_long)
                         the shop floor head-on: racks, shelves, the ceiling coming down, the front doors on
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
# The store is twice as long (Martín, 2026-12-28): inside_map_take1.png cut at its back right corner
# (source x LONG_CUT), the flat back wall inside_back_wall_take1.png (Diffus, Edit Image of take 1:
# "the stretch further along the store") put in, then its mirror, colour-matched and cross-faded, then
# take 1's right-hand wall at the far end. Written as inside_map_long.png (source px, 2580 x 726).
LONG_CUT = 1130
LONG_ADD = 1290          # source px added: the level doubles
LONG_K = 0.62            # the back-wall render shrunk so its stripe and floor sit where take 1's do


def compose_long():
    import numpy as np
    o = np.asarray(Image.open(SRC / "inside_map_take1.png").convert("RGB")).astype(float)
    p = Image.open(SRC / "inside_back_wall_take1.png").convert("RGB").crop((0, 0, 1520, 882))
    p = np.asarray(p.resize((round(1520 * LONG_K), round(882 * LONG_K)), Image.LANCZOS)).astype(float)
    off = 292 - round(291 * LONG_K)          # the blue stripe's middle row: 292 in take 1, 291 in the render
    H = o.shape[0]
    P = np.zeros((H, p.shape[1], 3))
    top = max(0, off)
    P[top:min(H, off + p.shape[0])] = p[top - off:min(H, off + p.shape[0]) - off]
    if off > 0:
        P[:off] = p[0]
    if off + p.shape[0] < H:
        P[off + p.shape[0]:] = p[-1]
    ref, src = o[150:658, 450:1100], P[150:658]
    for c in range(3):
        P[..., c] = (P[..., c] - src[..., c].mean()) / src[..., c].std() * ref[..., c].std() + ref[..., c].mean()
    P = np.clip(P, 0, 255)[:, :740]          # up to just before the heap of clothes on its floor
    S = np.concatenate([P, P[:, ::-1]], 1)[:, :LONG_ADD]
    out = np.concatenate([o[:, :LONG_CUT], S, o[:, LONG_CUT:]], 1)
    F = 80
    w = np.linspace(0, 1, F)[None, :, None]
    out[:, LONG_CUT - F // 2:LONG_CUT + F // 2] = o[:, LONG_CUT - F // 2:LONG_CUT + F // 2] * (1 - w) + S[:, :F] * w
    x = LONG_CUT + LONG_ADD
    out[:, x - F // 2:x + F // 2] = S[:, LONG_ADD - F:LONG_ADD] * (1 - w) + o[:, LONG_CUT - F // 2:LONG_CUT + F // 2] * w
    Image.fromarray(out.astype(np.uint8)).save(SRC / "inside_map_long.png")


IN_SRC = SRC / "inside_map_long.png"
IN_ROWS = (150, 658)         # 508 rows: the heap's top stays low enough for the chair to fit on it
IN_DOORS_SRC_X = 85          # the middle of the front doors (the far left)
IN_PILE_SRC = (825, 352)     # the heap's peak


def inside():
    compose_long()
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
