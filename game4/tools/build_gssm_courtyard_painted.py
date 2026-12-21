"""Courtyard background for chapter 1, from Martin's picture of the ruined school front
(assets/gssm/source/courtyard_ruin.png): cropped just inside both ends of the building, so the
screen stops right before the building does, then pixelated to 1/4 size (shown 4x like every
other background). No path, no extra drawing.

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


def main():
    src = Image.open(SRC).convert("RGB")
    y0 = FEET_SRC - round(SPAN * FEET / H)
    crop = src.crop((CROP_X[0], y0, CROP_X[1], y0 + SPAN))
    w = round(crop.width * H / SPAN)
    small = crop.resize((w, H), Image.BOX)
    small = small.quantize(COLORS, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    small.save(OUT)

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
    for t in yard["things"]:
        text = re.sub(rf'(\{{"id": "{t["id"]}", [^\n]*?"x": )\d+', rf"\g<1>{moved(t['x'])}", text, count=1)
    start = re.search(r'"start": \{"area": "courtyard", "x": (\d+)\}', text)
    if start:
        text = text.replace(start.group(0), f'"start": {{"area": "courtyard", "x": {moved(int(start.group(1)))}}}')
    LEVEL.write_text(text)
    print(f"{OUT.name}: {w}x{H}, courtyard width {old_w} -> {new_w}, doors at {doors}")


if __name__ == "__main__":
    main()
