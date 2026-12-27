"""Raise the stairwell at the left of the jungle (bg_monkey_jungle.png) so the floor strip runs
unbroken under it like the rest of the room (Martin). The doorway box moves up RAISE px; the floor
rows it leaves are filled with the floor just to its right. The original is kept in
assets/gssm/source/bg_monkey_jungle_pre_stairs_raise.png. Run from game4/."""
from pathlib import Path
from PIL import Image

BG = Path("assets/gssm/bg_monkey_jungle.png")
KEEP = Path("assets/gssm/source/bg_monkey_jungle_pre_stairs_raise.png")
X0, X1 = 11, 58        # the doorway box (frame included)
TOP, BOT = 40, 150     # its rows
RAISE = 14             # new bottom: the dark ground line under the boulder (y ~136)
FLOOR_FROM = 60        # floor columns copied in under the door
EDGE = 52              # from here on the boulder overlaps the box

src = Image.open(KEEP if KEEP.exists() else BG).convert("RGBA")
if not KEEP.exists():
    src.save(KEEP)
out = src.copy()
box = src.crop((X0, TOP, X1, BOT))
out.paste(box, (X0, TOP - RAISE))
y0 = BOT - RAISE
w = X1 - X0
floor = src.crop((FLOOR_FROM, y0, FLOOR_FROM + w, BOT))
out.paste(floor, (X0, y0))
# the boulder pokes into the box's right edge: there, only the dark door frame moves; the
# boulder stays where it was
for x in range(EDGE, X1):
    for y in range(TOP - RAISE, BOT - RAISE):
        moved = out.getpixel((x, y))
        if sum(moved[:3]) / 3 > 60:
            out.putpixel((x, y), src.getpixel((x, y)))
out.save(BG)
print("raised", RAISE, "px")
