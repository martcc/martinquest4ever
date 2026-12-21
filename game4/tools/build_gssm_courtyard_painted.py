"""Courtyard background for chapter 1, from Martin's picture of the ruined school front
(assets/gssm/source/courtyard_ruin.png): cropped just inside both ends of the building, so the
screen stops right before the building does, then pixelated to 1/4 size (shown 4x like every
other background). No path. The teachers' bodies (assets/gssm/source/body_pile.png, a Diffus
render on white) are cut out, pixelated and piled against the east entrance at the right end.

    python3 tools/build_gssm_courtyard_painted.py

Writes assets/gssm/bg_courtyard.png and sets the courtyard's width in data/gssm_level.json,
moving its things so they keep their place on the building (the lobby doors stay at the doors).
"""
import json
import re
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "gssm" / "source" / "courtyard_ruin.png"
OUT = ROOT / "assets" / "gssm" / "bg_courtyard.png"
LEVEL = ROOT / "data" / "gssm_level.json"

H = 150                  # background height at 1/4 size (600 on screen)
FEET = 134               # GROUND_Y / 4: where everyone stands
CROP_X = (110, 1166)     # just inside the building's west and east ends
FEET_SRC = 520           # source row that lands under everyone's feet (the dirt in front)
SPAN = 380               # source rows shown top to bottom
COLORS = 48
DOORS_SRC_X = 643        # centre of the lobby doors in the source
PILE_SRC = ROOT / "assets" / "gssm" / "source" / "body_pile.png"
PILE_W = 136             # pile width at 1/4 size
PILE_BASE = 131          # row where the pile sits on the dirt
PILE_RIGHT_GAP = -PILE_W // 4   # a quarter of the heap runs off the right edge, blocking the way to the gate


def cut_out(img):
    """Remove the white backdrop: flood from the border through near-white and the soft grey
    shadow, so white shirts inside the heap stay. Returns RGBA with a hard 0/255 alpha."""
    from collections import deque
    img = img.convert("RGB")
    w, h = img.size
    px = img.load()

    def backdrop(c):
        r, g, b = c
        return min(r, g, b) > 200 and max(r, g, b) - min(r, g, b) < 18

    bg = [[False] * w for _ in range(h)]
    q = deque((x, y) for x in range(w) for y in (0, h - 1))
    q.extend((x, y) for y in range(h) for x in (0, w - 1))
    while q:
        x, y = q.popleft()
        if not (0 <= x < w and 0 <= y < h) or bg[y][x] or not backdrop(px[x, y]):
            continue
        bg[y][x] = True
        q.extend(((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))
    out = Image.new("RGBA", (w, h))
    o = out.load()
    for y in range(h):
        for x in range(w):
            o[x, y] = (0, 0, 0, 0) if bg[y][x] else px[x, y] + (255,)
    return out.crop(out.getbbox())


def pixel_pile():
    from PIL import ImageFilter
    pile = cut_out(Image.open(PILE_SRC))
    # shave one pixel off the outline so no white fringe from the backdrop survives
    pile.putalpha(pile.split()[3].filter(ImageFilter.MinFilter(3)))
    h = round(pile.height * PILE_W / pile.width)
    # premultiplied box filter so the white backdrop can't bleed into the edge pixels
    rgb = Image.new("RGB", pile.size)
    rgb.paste(pile, mask=pile.split()[3])
    a = pile.split()[3]
    small_rgb = rgb.resize((PILE_W, h), Image.BOX)
    small_a = a.resize((PILE_W, h), Image.BOX)
    sp, ap = small_rgb.load(), small_a.load()
    out = Image.new("RGBA", (PILE_W, h))
    op = out.load()
    for y in range(h):
        for x in range(PILE_W):
            al = ap[x, y]
            if al < 128:
                continue
            r, g, b = (min(255, round(c * 255 / al)) for c in sp[x, y])
            # grade into the overcast yard: a little darker and dustier
            lum = (r + g + b) / 3
            r, g, b = (round((c * 0.85 + lum * 0.15) * 0.74) for c in (r, g, b))
            op[x, y] = (r, g, b, 255)
    # its own small palette, so the bodies keep their detail next to the building
    rgb = out.convert("RGB").quantize(28, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    rgb.putalpha(out.split()[3])
    return rgb


def main():
    src = Image.open(SRC).convert("RGB")
    y0 = FEET_SRC - round(SPAN * FEET / H)
    crop = src.crop((CROP_X[0], y0, CROP_X[1], y0 + SPAN))
    w = round(crop.width * H / SPAN)
    small = crop.resize((w, H), Image.BOX)
    small = small.quantize(COLORS, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    pile = pixel_pile()
    pile_x = w - PILE_W - PILE_RIGHT_GAP
    small.paste(pile, (pile_x, PILE_BASE - pile.height), pile)
    small.save(OUT)
    pile_mid = (pile_x + PILE_W // 2) * 4

    # The level file is laid out by hand, so only the numbers are swapped, in place.
    text = LEVEL.read_text()
    yard = json.loads(text)["areas"]["courtyard"]
    old_w, new_w = yard["width"], w * 4
    old_doors = next(t["x"] for t in yard["things"] if t["id"] == "front_doors")
    doors = round((DOORS_SRC_X - CROP_X[0]) / crop.width * new_w)

    def moved(x):
        # keep the distance from the doors, squeezed to the new width
        return max(80, min(new_w - 80, round(doors + (x - old_doors) * new_w / old_w)))

    text = re.sub(r'("name": "THE COURTYARD", "width": )\d+', rf"\g<1>{new_w}", text, count=1)
    at = {"pile": pile_mid - 120, "front_doors": min(new_w - 90, pile_mid + 60), "ash": round(new_w * 0.66)}
    for t in yard["things"]:
        if t.get("edge"):
            continue
        x = at.get(t["id"], moved(t["x"]))
        text = re.sub(rf'(\{{"id": "{t["id"]}", [^\n]*?"x": )\d+', rf"\g<1>{x}", text, count=1)
    # wake up a little east of the lobby doors
    text = re.sub(r'("start": \{"area": "courtyard", "x": )\d+', rf"\g<1>{doors + 150}", text, count=1)
    LEVEL.write_text(text)
    print(f"{OUT.name}: {w}x{H}, courtyard width {old_w} -> {new_w}, doors at {doors}")


if __name__ == "__main__":
    main()
