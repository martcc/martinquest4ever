"""The boys' dorm (Martin, 2026-12-25): the way up past the RA Keycard door in the main office.

Martin's photo of the 3rd-floor boys' hall: white walls, deep maroon box pillars standing out from the
wall every couple of doors, honey-wood doors in maroon frames with a black card reader beside each one,
a brown carpet, a white drop ceiling with square vents, an exit sign at the far end. "The 2nd floor is
the same, it's just blue": here the pillars and frames are blue. Layout after his D&D session 2 map:
  ELEVATOR ROOM (ground floor, behind the glass): a white room, the stairwell on the left caved in and
                buried (the rubble goes up through the ceiling: that's the way up), the elevator on the
                right, the glass doors back out to the main office in the middle.
  2ND FLOOR HALL: the cave-in on the left (the party climbs up out of it), a long run of dorm doors,
                the elevator and a small end room on the right.
Decayed like the rest of the school. No people, no text anywhere.

Draws, 150 px tall, shown 4x (level x = bg x * 4):
  assets/gssm/bg_boys_lobby.png   320 x 150   rubble 52, glass doors 160, elevator 262
  assets/gssm/bg_dorm2_hall.png   960 x 150   rubble 56, doors DOORS2 below, elevator 846, end room 928
Unscaled renders (before the palette cut) go to assets/gssm/source/<name>_src.png.
Scale: the party stands ~52 px tall with their feet at y 134; the back wall meets the floor at y 112.
Run from game4/:  python tools/build_boys_dorm.py
"""
from pathlib import Path
import sys
import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_blue_wing import Canvas, H, CEIL, FLOOR_Y, OUT, _shade, EARTH  # noqa: E402
import build_teacher_hall as th  # noqa: E402

WHITE = (226, 224, 216)
WHITE_D = (200, 198, 190)
BLUE = (44, 74, 150)          # the 2nd floor's pillars and door frames (the 3rd floor's are maroon)
BLUE_L = (70, 104, 178)
BLUE_D = (26, 44, 96)
WOOD = (204, 152, 84)
WOOD_D = (168, 118, 58)
CARPET = (128, 104, 94)
TILE, TBAR = (220, 220, 214), (182, 182, 176)
STEEL = (150, 154, 158)
DW, DT = 30, 50               # door leaf width, door top
DOORS2 = [176, 262, 380, 466, 584, 670, 760]   # 2nd floor dorm doors (centres, bg px)
PILLARS2 = [130, 334, 538, 714]                # box pillars between pairs of doors
noise = th.noise


def mat_color(mat, u, v, w, h, seed):
    """Rubble made of the dorm itself: white drywall, blue pillar casing, ceiling tile, carpet, wood."""
    n = ((int(u) * 73856093) ^ (int(v) * 19349663) ^ seed) & 1023
    g = 0.93 + 0.12 * (n / 1023.0)
    if mat == "wall":
        return _shade(WHITE if v > 1.5 else WHITE_D, g)
    if mat == "base":
        return _shade(BLUE_D if v > h - 3 else WHITE, g)
    if mat == "pillar":
        return _shade(BLUE if v > 1.2 else BLUE_L, g)
    if mat == "tile":
        if int(u) % 11 == 0 or int(v) % 11 == 0:
            return TBAR
        return _shade(TILE, g - (0.1 if n % 7 == 0 else 0))
    if mat == "carpet":
        return _shade(CARPET, g * (0.85 if n % 3 == 0 else 1.0))
    if mat == "wood":
        return _shade(WOOD if int(v) % 4 else WOOD_D, g)
    if mat == "steel":
        return _shade(STEEL if v > 1 else (190, 194, 198), g)
    if mat == "shadow":
        return (36, 34, 34)
    if mat == "concrete":
        return _shade((136, 134, 128), g * (0.88 if n % 5 == 0 else 1.0))
    return _shade((120, 120, 118), g)


th.mat_color = mat_color      # th.slab / th.heap / th.piece draw with these materials


# ------------------------------------------------------------------ shared pieces
def ceiling(c, light, vents=()):
    W = c.W
    c.rect(0, 0, W, CEIL, TILE)
    for x in range(0, W, 12):
        c.rect(x, 0, x + 1, CEIL, TBAR)
    c.rect(0, 7, W, 8, TBAR)
    c.rect(0, CEIL, W, CEIL + 2, (170, 168, 160))         # the ceiling line, in shadow
    for vx in vents:                                       # square return vents, like the photo
        c.rect(vx, 1, vx + 18, 7, (196, 196, 190))
        for y in range(2, 7, 2):
            c.rect(vx + 2, y, vx + 16, y + 1, (120, 120, 116))
    for x in range(0, W):                                  # water stains and sag
        if noise(x, 3, 17) < 0.06:
            c.rect(x, 1, x + 3, 6, (180, 168, 144))


def wall(c, x0=0, x1=None):
    x1 = c.W if x1 is None else x1
    for x in range(x0, x1):
        for y in range(CEIL + 2, FLOOR_Y - 4):
            c.px(x, y, _shade(WHITE, 0.95 + 0.06 * noise(x, y, 2)))
    c.rect(x0, FLOOR_Y - 4, x1, FLOOR_Y, (70, 58, 52))    # dark rubber baseboard
    c.rect(x0, FLOOR_Y - 4, x1, FLOOR_Y - 3, (96, 84, 76))


def carpet(c):
    for x in range(c.W):
        for y in range(FLOOR_Y, H):
            d = noise(x, y, 9)
            col = _shade(CARPET, 0.9 + 0.14 * d)
            if d < 0.08:
                col = (104, 84, 76)
            c.px(x, y, col)
    for x in range(0, c.W):                                # the carpet darker right at the wall
        c.px(x, FLOOR_Y, (92, 74, 66))
        c.px(x, FLOOR_Y + 1, (110, 90, 80))


def pillar(c, x, w=18):
    """A box pillar standing out from the wall: lit front face, a darker side face to the right."""
    c.rect(x, CEIL + 2, x + w, FLOOR_Y + 3, BLUE)
    c.rect(x, CEIL + 2, x + 1, FLOOR_Y + 3, BLUE_L)
    c.rect(x + w, CEIL + 2, x + w + 4, FLOOR_Y + 1, BLUE_D)     # side face
    c.rect(x, FLOOR_Y - 1, x + w, FLOOR_Y + 3, (30, 40, 70))    # its baseboard
    for y in range(CEIL + 2, FLOOR_Y):
        for i in range(w):
            if noise(x + i, y, 4) < 0.05:
                c.px(x + i, y, _shade(BLUE, 0.88))
    for _ in range(14):                                          # scuffs and chipped paint
        sx, sy = c.rnd.randint(x + 1, x + w - 2), c.rnd.randint(FLOOR_Y - 30, FLOOR_Y - 2)
        c.px(sx, sy, (170, 176, 190))


def door(c, cx, state="shut"):
    x0, x1 = cx - DW // 2, cx + DW // 2
    c.rect(x0 - 3, DT - 3, x1 + 3, FLOOR_Y, BLUE)                # blue frame
    c.rect(x0 - 3, DT - 3, x1 + 3, DT - 2, BLUE_L)
    c.rect(x1 + 2, DT - 3, x1 + 3, FLOOR_Y, BLUE_D)
    if state == "open":                                          # hanging open: the dark room inside
        c.rect(x0, DT, x1, FLOOR_Y, (22, 20, 20))
        c.rect(x0, DT, x0 + 7, FLOOR_Y, _shade(WOOD, 0.7))       # the leaf, edge-on
        c.rect(x0 + 6, DT, x0 + 7, FLOOR_Y, _shade(WOOD_D, 0.5))
        c.rect(x0 + 8, FLOOR_Y - 6, x1, FLOOR_Y, (40, 34, 32))   # floor inside
    else:
        th.wood_leaf(c, x0, x1, top=DT, bottom=FLOOR_Y, k=0.95 if state == "shut" else 0.8)
        c.rect(x1 - 6, DT + 30, x1 - 4, DT + 35, (176, 178, 180))      # lever
        c.rect(x1 - 9, DT + 31, x1 - 4, DT + 32, (200, 202, 204))
        c.rect(x0 + 10, DT + 10, x1 - 10, DT + 18, (236, 232, 222))  # name card, blank
        c.rect(x0 + 11, DT + 12, x1 - 12, DT + 13, (170, 168, 160))
        c.px(x0 + 14, DT + 10, (200, 60, 60))
    # the card reader on the wall beside it (the photo), its little light out
    c.rect(x1 + 6, DT + 26, x1 + 10, DT + 34, (24, 24, 26))
    c.px(x1 + 8, DT + 27, (90, 30, 30))


def elevator(c, cx, pried=False):
    x0, x1 = cx - 18, cx + 18
    c.rect(x0 - 4, DT - 8, x1 + 4, FLOOR_Y, (168, 170, 172))    # brushed steel surround
    c.rect(x0 - 4, DT - 8, x1 + 4, DT - 7, (204, 206, 208))
    if pried:
        c.rect(x0, DT, x1, FLOOR_Y, (14, 14, 16))
        c.rect(x0, DT, cx - 6, FLOOR_Y, STEEL)
        c.rect(cx + 6, DT, x1, FLOOR_Y, STEEL)
        for y in range(DT, FLOOR_Y, 5):                          # cables in the dark shaft
            c.px(cx - 2, y, (60, 60, 60))
            c.px(cx + 2, y + 2, (60, 60, 60))
    else:
        c.rect(x0, DT, x1, FLOOR_Y, STEEL)
        c.rect(cx, DT, cx + 1, FLOOR_Y, (96, 98, 102))
        for x in range(x0, x1, 3):
            c.rect(x, DT, x + 1, FLOOR_Y, _shade(STEEL, 0.94))
    c.rect(x0 + 8, DT - 6, x1 - 8, DT - 3, (30, 30, 32))       # floor indicator, dead
    c.rect(x1 + 8, DT + 26, x1 + 12, DT + 36, (180, 182, 184))  # call buttons
    c.rect(x1 + 9, DT + 28, x1 + 11, DT + 30, (90, 90, 90))
    c.rect(x1 + 9, DT + 32, x1 + 11, DT + 34, (90, 90, 90))


def fire_alarm(c, x, y):
    c.rect(x, y, x + 5, y + 6, (180, 36, 36))
    c.rect(x + 1, y + 1, x + 4, y + 3, (236, 226, 214))


def exit_sign(c, x, y):
    c.rect(x, y, x + 14, y + 6, (230, 228, 220))
    c.rect(x + 2, y + 1, x + 12, y + 5, (176, 40, 40))         # red panel, no letters
    c.rect(x + 3, y + 2, x + 11, y + 4, (130, 30, 30))


def hole_up(c, x0, x1):
    """The ceiling broken open above the heap: the floor slab above in section, joists, the dark."""
    r = c.rnd
    c.rect(x0, 0, x1, CEIL + 4, (20, 18, 18))
    c.rect(x0, 0, x1, 3, (120, 118, 112))                         # the slab above, in section
    for x in range(x0, x1, 7):
        c.rect(x, 3, x + 3, 6, (70, 68, 66))                      # joist ends
    for gx in range(x0, x1, 5):                                   # snapped ceiling edge
        c.rect(gx, CEIL - 1, gx + 3, CEIL + 2 + r.randint(0, 5), TILE)
    for wx in (x0 + 6, x1 - 8):
        c.line(wx, 4, wx + r.randint(-4, 4), 30 + r.randint(0, 12), (28, 28, 28))


def debris(c, x0, x1, n=120):
    r = c.rnd
    for _ in range(n):
        x, y = r.randrange(x0, x1), r.randrange(FLOOR_Y + 2, H)
        c.px(x, y, r.choice([(200, 198, 190), (150, 150, 146), (110, 86, 60), (70, 104, 178)]))
    for _ in range(n // 8):
        x, y = r.randrange(x0, x1), r.randrange(FLOOR_Y + 8, H - 4)
        th.slab(c, x, y, r.randint(3, 7), r.randint(2, 3), r.uniform(-0.4, 0.4),
                r.choice(["tile", "wall", "concrete", "pillar"]), 0.95)


def finish(c, light, name):
    soft = light.copy()
    soft[:, 1:-1] = (light[:, :-2] + 2 * light[:, 1:-1] + light[:, 2:]) / 4
    src = np.clip(c.img.astype(np.float32) * soft[..., None], 0, 255).astype(np.uint8)
    (OUT / "source").mkdir(exist_ok=True)
    Image.fromarray(src, "RGB").save(OUT / "source" / (name.replace("bg_", "").replace(".png", "") + "_src.png"))
    c.save(name, soft, colors=200)


# ------------------------------------------------------------------ the elevator room (ground floor)
def lobby():
    W = 320
    c = Canvas(W, 2512)
    r = c.rnd
    light = np.full((H, W), 0.74, np.float32)
    ceiling(c, light, vents=[120, 220])
    wall(c)
    for x in range(W):                                           # pale vinyl tile floor
        for y in range(FLOOR_Y, H):
            col = (196, 194, 186) if (x // 12 + (y - FLOOR_Y) // 6) % 2 else (184, 182, 174)
            if x % 12 == 0 or (y - FLOOR_Y) % 6 == 0:
                col = (160, 158, 150)
            c.px(x, y, _shade(col, 0.92 + 0.1 * noise(x, y, 6)))
    # the glass doors back out to the main office, the office black beyond them
    gx0, gx1 = 136, 184
    c.rect(gx0 - 3, DT - 6, gx1 + 3, FLOOR_Y, (150, 156, 160))
    c.rect(gx0, DT - 3, gx1, FLOOR_Y, (16, 18, 22))
    c.rect(159, DT - 3, 161, FLOOR_Y, (150, 156, 160))
    for gx in (gx0 + 6, 166):                                    # glare streaks
        c.line(gx, DT + 4, gx + 10, DT + 18, (70, 80, 88))
    c.line(172, DT + 30, 178, DT + 24, (180, 196, 206))           # the crack from outside
    c.line(172, DT + 30, 168, DT + 40, (180, 196, 206))
    c.line(172, DT + 30, 180, DT + 36, (180, 196, 206))
    c.rect(gx0 - 3, DT + 34, gx0 - 1, DT + 40, (24, 24, 26))      # card reader on the inside too
    # a corkboard of dorm notices between the doors and the elevator (blank papers)
    c.rect(196, 44, 232, 70, (150, 110, 70))
    c.rect(197, 45, 231, 69, (176, 136, 92))
    th.papers(c, 200, 48, [(236, 232, 214), (230, 150, 160), (236, 214, 70), (150, 200, 220)])
    elevator(c, 262)
    fire_alarm(c, 100, 40)
    # the stairwell on the left: the opening, filled to the ceiling, the heap spilling out and up
    # through a hole in the ceiling (the way up to the 2nd floor)
    c.rect(8, CEIL + 2, 98, FLOOR_Y, (30, 28, 28))
    c.rect(6, CEIL + 2, 8, FLOOR_Y, WHITE_D)
    c.rect(98, CEIL + 2, 100, FLOOR_Y, (150, 148, 140))
    for i in range(10):                                           # the stair stringer, going up left
        y = FLOOR_Y - 8 - i * 9
        c.rect(70 - i * 6, y, 98 - i * 6, y + 2, (110, 108, 104))
    hole_up(c, 18, 92)
    th.heap(c, 0, 108, CEIL - 2, FLOOR_Y + 14, 70, ["wall", "wall", "tile", "concrete", "carpet", "pillar", "base", "wood"])
    th.dust(c, 56, FLOOR_Y + 16, 70, 16)
    debris(c, 0, W, 140)
    yy, xx = np.mgrid[0:H, 0:W]
    light += 0.06 * np.exp(-((xx - 160) / 90.0) ** 2)
    light[:, :8] *= 0.85
    finish(c, light, "bg_boys_lobby.png")


# ------------------------------------------------------------------ the 2nd floor hall
def hall2():
    W = 960
    c = Canvas(W, 2025)
    r = c.rnd
    light = np.full((H, W), 0.72, np.float32)
    ceiling(c, light, vents=[90, 300, 520, 740])
    wall(c)
    carpet(c)
    for i, cx in enumerate(DOORS2):
        door(c, cx, "open" if i == 2 else "shut")
    for px in PILLARS2:
        pillar(c, px)
    fire_alarm(c, PILLARS2[1] + 6, 40)
    fire_alarm(c, PILLARS2[3] + 6, 40)
    elevator(c, 846, pried=True)
    # the end wall: a small room's door under the exit sign, a fire extinguisher cabinet
    c.rect(900, CEIL + 2, 904, FLOOR_Y, WHITE_D)
    door(c, 928)
    exit_sign(c, 921, CEIL + 8)
    c.rect(880, 62, 892, 86, (200, 60, 54))
    c.rect(881, 63, 891, 85, (150, 160, 170))
    c.rect(884, 68, 888, 82, (190, 40, 40))
    for y in range(CEIL + 10, FLOOR_Y - 10, 3):                   # the pillar by the cave-in, its casing split
        c.px(PILLARS2[0] + 8 + (y % 5) - 2, y, (16, 20, 34))
    # the cave-in on the left: the floor gone, the heap from the ground floor coming up through it,
    # the ceiling broken above it too
    hole_up(c, 4, 96)
    for x in range(0, 104):                                       # the wall torn open, jagged edge
        edge = 92 + int(8 * np.sin(x * 0.23)) + int(noise(x, 2, 8) * 8)
        for y in range(CEIL + 2, FLOOR_Y):
            if (x < 70 and y > CEIL + 2) or (x < edge * 0.0 + 70 + (FLOOR_Y - y) * 0.4 and y < edge):
                c.px(x, y, _shade((40, 38, 38), 0.8 + 0.3 * noise(x, y, 1)))
    for x in range(0, 112):                                       # the carpet's torn edge, then the void
        edge = 100 + int(6 * np.sin(x * 0.4)) + int(noise(x, 1, 3) * 6)
        for y in range(FLOOR_Y, H):
            if x < edge - (y - FLOOR_Y) * 0.6:
                c.px(x, y, (16, 14, 14))
    th.heap(c, -10, 108, FLOOR_Y - 46, H, 80, ["wall", "tile", "concrete", "carpet", "pillar", "wood"])
    th.dust(c, 110, FLOOR_Y + 16, 50, 14)
    for _ in range(18):                                           # carpet shreds lifted at the hole's lip
        x = r.randint(80, 118)
        c.line(x, FLOOR_Y + r.randint(2, 30), x + r.randint(-4, 4), FLOOR_Y + r.randint(-4, 6), (104, 84, 76))
    # things the boys left in the hall: a pizza box, a shoe, a bag of chips by a door
    c.rect(300, 126, 318, 130, (196, 160, 110))
    c.rect(300, 126, 318, 127, (220, 190, 140))
    c.rect(612, 120, 620, 132, (236, 232, 222))                   # a box, like by the wall in the photo
    c.rect(621, 122, 626, 132, (80, 170, 60))
    c.rect(500, 130, 508, 134, (50, 50, 54))
    debris(c, 0, W, 260)
    yy, xx = np.mgrid[0:H, 0:W]
    light *= np.clip(0.9 + 0.1 * np.cos(xx / 140.0), 0, 1.2)
    light[:, :6] *= 0.85
    finish(c, light, "bg_dorm2_hall.png")


if __name__ == "__main__":
    lobby()
    hall2()
