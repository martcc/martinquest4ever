"""Builds assets/gssm/gym_door_open.png: the gym's double exit door busted open, a dark doorway
(26x41 background px, drawn over bg_gym.png at x 22, y 71: the inside of the door frame), with
the door leaves swung in at the sides and the broken chain on the floor. Alpha is 0 or 255.
Run from game4/: python3 tools/build_door_open.py"""
from PIL import Image

W, H = 26, 41
im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
px = im.load()
for y in range(H):
    for x in range(W):
        # deep dark, a touch lighter toward the floor
        v = 6 + int(10 * y / H)
        px[x, y] = (v, v, v + 6, 255)
# door leaves swung inward: dark brown slivers narrowing toward the top
for y in range(H):
    w = 3 if y > 6 else 2
    for x in range(w):
        px[x, y] = (58, 36, 22, 255)
        px[W - 1 - x, y] = (58, 36, 22, 255)
    px[w, y] = (34, 22, 14, 255)
    px[W - 1 - w, y] = (34, 22, 14, 255)
# broken chain links on the floor
for i, x in enumerate(range(5, 21, 2)):
    y = H - 2 - (i % 2)
    px[x, y] = (150, 150, 160, 255)
    px[x + 1, y] = (110, 110, 120, 255)
# the padlock, fallen, open
for x in range(13, 16):
    for y in range(H - 4, H - 1):
        px[x, y] = (196, 160, 40, 255)
px[14, H - 5] = (140, 140, 150, 255)
im.save("assets/gssm/gym_door_open.png")
print("ok")
