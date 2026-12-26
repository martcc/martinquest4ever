"""The Memory Unlock spell, fresh off the lounge printer: a printed page with a glowing blue sigil,
for Sanjeev to hold up in his analyze orb (sac_story.gd SPELL_PAPER). Drawn in pixels, so it has no
photo source to keep. Run: python3 tools/build_spell_paper.py"""
from PIL import Image
import math, os

W, H = 26, 34
im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
px = im.load()
PAPER, EDGE, INK, SHADE = (238, 236, 226, 255), (150, 146, 138, 255), (58, 56, 64, 255), (214, 210, 198, 255)
for y in range(H):
    for x in range(W):
        if x in (0, W - 1) or y in (0, H - 1):
            px[x, y] = EDGE
        else:
            px[x, y] = SHADE if x >= W - 3 or y >= H - 3 else PAPER
# dog-eared top right corner
for i in range(4):
    for j in range(4 - i):
        px[W - 1 - j, i] = (0, 0, 0, 0)
    px[W - 1 - (4 - i), i] = EDGE
# title and body lines
for x in range(4, 18):
    px[x, 4] = INK
    px[x, 5] = INK
for y, (a, b) in zip(range(25, 31, 2), [(4, 21), (4, 19), (4, 15)]):
    for x in range(a, b):
        px[x, y] = INK
# the sigil: a ring with a star inside, glowing blue
cx, cy, r = 12.5, 15.0, 6.2
for y in range(8, 23):
    for x in range(3, 23):
        d = math.hypot(x - cx, y - cy)
        if abs(d - r) < 0.7:
            px[x, y] = (70, 150, 255, 255)
        elif abs(d - r) < 1.4 and px[x, y] == PAPER:
            px[x, y] = (190, 220, 255, 255)
for k in range(5):
    a1 = -math.pi / 2 + k * 4 * math.pi / 5
    a2 = -math.pi / 2 + (k + 1) * 4 * math.pi / 5
    for t in range(24):
        f = t / 23
        x = cx + (math.cos(a1) * (1 - f) + math.cos(a2) * f) * (r - 1)
        y = cy + (math.sin(a1) * (1 - f) + math.sin(a2) * f) * (r - 1)
        px[int(round(x)), int(round(y))] = (40, 110, 230, 255)
px[12, 15] = (255, 255, 255, 255)
out = os.path.join(os.path.dirname(__file__), "..", "assets", "items", "memory_unlock_spell_big.png")
im.save(out)
print("wrote", out)
