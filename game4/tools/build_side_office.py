"""Draws assets/gssm/bg_side_office.png: the small office by the boys' side of the main office lobby,
256 x 150 pixel art (shown 4x, 1024 wide). You walk in through the open doorway in its side wall
(the right edge here, back out to the lobby).

A cramped admin office: beige walls, a desk with a monitor and a chair, two filing cabinets, a shelf of
binders, a notice board (no text), a stopped clock, a dried-out plant, papers on the floor. Lit
normally for now, like the lobby. No text anywhere.

Things in data/gssm_level.json (bg x = level x / 4): the doorway out at the right edge.
Run from game4/:  python tools/build_side_office.py
"""
from pathlib import Path
import random
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
W, H = 256, 150
CEIL, FLOOR_Y = 22, 112
rnd = random.Random(61)
img = np.zeros((H, W, 3), np.int16)


def rect(x0, y0, x1, y1, col):
    x0, x1 = max(0, int(x0)), min(W, int(x1))
    y0, y1 = max(0, int(y0)), min(H, int(y1))
    if x0 < x1 and y0 < y1:
        img[y0:y1, x0:x1] = col


def px(x, y, col):
    if 0 <= x < W and 0 <= y < H:
        img[y, x] = col


def box(x0, x1, ybot, h, d, front, top=None, side=None):
    """A solid box against the back wall: front face, its top, and the right side (we look from the right of it)."""
    top = top or tuple(min(255, int(c * 1.25)) for c in front)
    side = side or tuple(int(c * 0.72) for c in front)
    for k in range(d):
        rect(x0 - k, ybot - h - k - 1, x1 - k, ybot - h - k, top)
        rect(x1 - k, ybot - h - k, x1 - k + 1, ybot - k, side)
    rect(x0, ybot - h, x1, ybot, front)


# ceiling: acoustic tiles, one dead light panel
rect(0, 0, W, CEIL, (206, 204, 196))
for x in range(0, W, 20):
    rect(x, 0, x + 1, CEIL, (176, 174, 168))
for y in range(0, CEIL, 10):
    rect(0, y, W, y + 1, (176, 174, 168))
rect(80, 6, 140, 12, (226, 228, 224)); rect(80, 11, 140, 12, (170, 172, 170))
rect(0, CEIL - 2, W, CEIL, (150, 148, 140))
# back wall, beige, with a skirting
rect(0, CEIL, W, FLOOR_Y, (182, 174, 152))
rect(0, FLOOR_Y - 4, W, FLOOR_Y, (110, 104, 92))
# floor: worn tile
rect(0, FLOOR_Y, W, H, (150, 146, 136))
for y in range(FLOOR_Y + 3, H, 6):
    rect(0, y, W, y + 1, (132, 128, 118))
for x in range(0, W, 14):
    rect(x, FLOOR_Y, x + 1, H, (138, 134, 124))
# the left end of the room: a corner, the side wall turning toward us
for x in range(0, 10):
    k = (10 - x) / 10
    rect(x, CEIL - int(6 * k), x + 1, FLOOR_Y + int(10 * k), (160, 152, 132))
# a shelf of binders
rect(18, 40, 66, 42, (110, 84, 60))
rect(18, 62, 66, 64, (110, 84, 60))
for i, x in enumerate(range(20, 64, 4)):
    col = [(40, 60, 120), (120, 40, 40), (40, 90, 60), (60, 60, 64)][i % 4]
    rect(x, 30 + (i % 3), x + 3, 40, col)
    if i % 5 != 2:
        rect(x, 52 + (i % 2), x + 3, 62, col)
rect(52, 54, 60, 62, (70, 70, 76))                                     # one fallen over
# two filing cabinets
for cx in (22, 40):
    box(cx, cx + 16, FLOOR_Y + 2, 40, 3, (110, 112, 112))
    for dy in (6, 16, 26, 36):
        rect(cx + 2, FLOOR_Y + 2 - dy - 8, cx + 14, FLOOR_Y + 2 - dy - 7, (84, 86, 88))
        rect(cx + 6, FLOOR_Y + 2 - dy - 5, cx + 10, FLOOR_Y + 2 - dy - 4, (60, 62, 64))
rect(44, FLOOR_Y - 20, 56, FLOOR_Y - 13, (124, 126, 126))              # a drawer left open
# the notice board, papers pinned on it (no text)
rect(80, 34, 130, 66, (150, 112, 70)); rect(80, 34, 130, 35, (100, 74, 46))
for _ in range(9):
    x, y = rnd.randrange(82, 120), rnd.randrange(36, 56)
    rect(x, y, x + rnd.randrange(6, 10), y + rnd.randrange(7, 11), rnd.choice([(232, 228, 214), (220, 214, 170), (200, 210, 226)]))
    px(x + 2, y + 1, (180, 40, 40))
# the clock, stopped
rect(150, 30, 160, 40, (60, 60, 64)); rect(151, 31, 159, 39, (230, 228, 220))
px(155, 32, (30, 30, 34)); px(155, 33, (30, 30, 34)); px(156, 35, (30, 30, 34)); px(157, 36, (30, 30, 34))
# the desk, its monitor, keyboard, a mug, papers; the chair pushed back
box(120, 186, FLOOR_Y + 6, 18, 5, (104, 86, 64))
rect(124, FLOOR_Y - 12, 182, FLOOR_Y + 6, (84, 68, 50))                # kneehole shadow
rect(126, FLOOR_Y - 10, 180, FLOOR_Y + 6, (60, 50, 40))
box(136, 156, FLOOR_Y - 13, 14, 3, (40, 40, 44))                       # monitor
rect(138, FLOOR_Y - 25, 154, FLOOR_Y - 15, (56, 60, 66))               # dead screen
rect(144, FLOOR_Y - 13, 148, FLOOR_Y - 11, (40, 40, 44))
rect(130, FLOOR_Y - 13, 152, FLOOR_Y - 12, (70, 70, 74))               # keyboard
rect(166, FLOOR_Y - 16, 170, FLOOR_Y - 12, (220, 220, 214))            # mug
rect(170, FLOOR_Y - 15, 171, FLOOR_Y - 13, (220, 220, 214))
rect(158, FLOOR_Y - 13, 168, FLOOR_Y - 12, (232, 228, 214))            # papers
box(190, 204, FLOOR_Y + 10, 8, 2, (50, 52, 60))                        # chair seat
rect(192, FLOOR_Y - 14, 202, FLOOR_Y + 2, (44, 46, 54))                # its back
rect(196, FLOOR_Y + 10, 198, FLOOR_Y + 16, (30, 30, 34))
rect(190, FLOOR_Y + 16, 204, FLOOR_Y + 17, (30, 30, 34))
# a dried-out plant in the corner by the door
box(208, 220, FLOOR_Y + 3, 10, 2, (120, 74, 50))
for _ in range(40):
    x, y = rnd.randrange(204, 224), rnd.randrange(FLOOR_Y - 34, FLOOR_Y - 8)
    if abs(x - 214) < (y - (FLOOR_Y - 36)) * 0.5:
        px(x, y, rnd.choice([(96, 100, 60), (120, 110, 64), (84, 80, 50)]))
# papers spilled on the floor
for _ in range(12):
    x, y = rnd.randrange(60, 220), rnd.randrange(FLOOR_Y + 8, H - 6)
    rect(x, y, x + rnd.randrange(5, 9), y + 2, rnd.choice([(232, 228, 214), (220, 214, 170)]))
# the doorway out, at the right: the side wall turning toward us with the opening onto the lobby
rect(228, CEIL, W, FLOOR_Y, (166, 158, 136))
rect(234, 40, 252, FLOOR_Y, (176, 196, 214))                           # the lobby, lit, beyond
rect(234, FLOOR_Y - 8, 252, FLOOR_Y, (214, 214, 210))
rect(232, 38, 234, FLOOR_Y, (90, 92, 98)); rect(252, 38, 254, FLOOR_Y, (90, 92, 98))
rect(232, 38, 254, 40, (90, 92, 98))
for x in range(234, 252):                                              # its floor running out to the lobby
    rect(x, FLOOR_Y, x + 1, FLOOR_Y + 6, (190, 190, 184))
# wear
for _ in range(500):
    x, y = rnd.randrange(W), rnd.randrange(CEIL, FLOOR_Y)
    if img[y, x].sum() > 400:
        img[y, x] = (img[y, x] * 0.92).astype(np.int16)

out = np.clip(img * 0.92 * np.array([1.0, 0.98, 0.95]), 0, 255).astype(np.uint8)
im = Image.fromarray(out, "RGB").quantize(colors=64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
dest = ROOT / "assets" / "gssm" / "bg_side_office.png"
im.save(dest)
print("wrote", dest)
