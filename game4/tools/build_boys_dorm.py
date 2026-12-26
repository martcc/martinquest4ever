"""The boys' dorm (Martin, 2026-12-25): the way up past the RA Keycard door in the main office.

Martin's photo of the 3rd-floor boys' hall: white walls, deep maroon box pillars standing out from the
wall every couple of doors, honey-wood doors in maroon frames with a black card reader beside each one,
a brown carpet, a white drop ceiling with square vents, an exit sign at the far end. "The 2nd floor is
the same, it's just blue": here the pillars and frames are blue. Layout after his D&D session 2 map:
  ELEVATOR ROOM (ground floor, through the wood door): a white room, the stairwell on the left caved in and
                buried (the rubble goes up through the ceiling: that's the way up), the elevator on the
                right, the door back out to the main office cut off at the right edge.
  2ND FLOOR HALL: the cave-in on the left (the party climbs up out of it), a long run of dorm doors,
                the elevator and a small end room on the right.
Decayed like the rest of the school. No people, no text anywhere.

Draws, 150 px tall, shown 4x (level x = bg x * 4):
  assets/gssm/bg_boys_lobby.png   320 x 150   rubble 52, elevator 262, office door 300 (cut off)
  assets/gssm/bg_dorm2_hall.png   960 x 150   rubble 56, pickle room 236, white bedroom 372, rubble wall 398
  assets/gssm/bg_pickle_room.png  256 x 150   door 42
  assets/gssm/bg_white_room.png   256 x 150   door 42 (+ white_room_ladder.png at bg x 230)
  assets/gssm/bg_dorm3_hall.png  1288 x 150   rubble cave-in, Martin's door, 12 rubbled doors, lounge, ladder hatch, elevator, cut off right
  assets/gssm/bg_dorm3_girls.png  320 x 150   the girls' side: door 150, rubble 214
  assets/gssm/bg_pit_room.png     256 x 150   door 42, ladder 172
  assets/gssm/bg_lounge3.png      480 x 150   the 3rd floor lounge: tables, snacks, printer 402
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
BLUE = (78, 96, 136)          # the 2nd floor's slate-blue pillars and door frames (2nd-floor photo;
BLUE_L = (110, 128, 166)       # the 3rd floor's are maroon)
BLUE_D = (48, 62, 96)
WOOD = (204, 152, 84)
WOOD_D = (168, 118, 58)
CARPET = (128, 104, 94)
TILE, TBAR = (220, 220, 214), (182, 182, 176)
STEEL = (150, 154, 158)
DW, DT = 30, 50               # door leaf width, door top
# 2nd floor, after Martin's session 2 map ("floor 2 NO LADDER"): the hall runs 22 squares, map x 210-1750
# -> bg 0-960. Cave-ins at both ends, the pickle room (dark green) above map x 280-980, the white bedroom
# below map x 420-840, the elevator in the top wall at map x 1330-1470, the hall pinched to one square at
# map x 1540-1610 and a last stretch past it.
GREEN_DOOR, WHITE_DOOR = 236, 372             # the two rooms' doors (both drawn on the back wall)
DOORS2 = []                                    # no other doors on floor 2 (Martin: just Dera's and Sanjeev's)
PILLARS2 = [130, 300]                          # box pillars
RUBBLE2 = 398                                  # past Sanjeev's room the hall is rubble, wall to wall (Martin)
PINCH = (826, 872)                             # the narrow neck
HOLE = (66, 131, 66, 15)                       # the 2nd floor's hole: centre x, y, half width, half height
HOLE_LIP = 143                                 # the near lip from this row down (dorm2_hole_front.png)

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


def carpet2_px(x, y):
    n = noise(x // 2, y, 21)
    m = noise(x // 3 + y * 7, y // 2, 13)
    col = (58, 74, 104) if (n + 0.4 * m) < 0.62 else (118, 112, 76)
    if m < 0.08:
        col = (40, 52, 80)
    return _shade(col, 0.88 + 0.16 * noise(x, y, 9))


def carpet2(c):
    """The 2nd floor carpet (Martin's 2nd-floor photo): a navy and olive-khaki weave in short horizontal
    dashes, darker right at the wall."""
    for x in range(c.W):
        for y in range(FLOOR_Y, H):
            c.px(x, y, carpet2_px(x, y))
    for x in range(0, c.W):
        c.px(x, FLOOR_Y, (36, 44, 64))
        c.px(x, FLOOR_Y + 1, (50, 62, 88))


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
    # the way back out to the main office: a wood door at the right end, cut off by the edge of the screen
    # (Martin, 2026-12-26; no glass doors), standing open, the office black beyond it
    D0 = 300
    c.rect(D0 - 3, DT - 4, W, FLOOR_Y, (122, 88, 54))              # frame
    c.rect(D0 - 3, DT - 4, W, DT - 3, (150, 112, 72))
    c.rect(D0, DT - 1, W, FLOOR_Y, (14, 14, 16))                   # the dark office
    c.rect(D0, DT - 1, D0 + 4, FLOOR_Y, (150, 106, 64))            # the leaf, swung open against the jamb
    c.rect(D0 + 4, DT - 1, D0 + 5, FLOOR_Y, (100, 70, 42))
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
    W = 448
    c = Canvas(W, 2025)
    r = c.rnd
    light = np.full((H, W), 0.72, np.float32)
    ceiling(c, light, vents=[90, 300])
    wall(c)
    carpet2(c)
    for cx in DOORS2:
        door(c, cx)
    # Dera's room: a shut door like Sanjeev's (Martin), a jar smashed on the threshold, pickles spilled out under it
    door(c, GREEN_DOOR)
    for _ in range(10):
        x, y = r.randint(GREEN_DOOR - 20, GREEN_DOOR + 24), r.randint(FLOOR_Y + 2, FLOOR_Y + 14)
        c.rect(x, y, x + 3, y + 1, (100, 120, 40))                  # pickles spilled out
    c.rect(GREEN_DOOR + 4, FLOOR_Y + 6, GREEN_DOOR + 18, FLOOR_Y + 12, (120, 112, 60))   # brine
    c.rect(GREEN_DOOR - 2, FLOOR_Y + 4, GREEN_DOOR + 4, FLOOR_Y + 9, (190, 200, 170))   # jar shards
    # the white bedroom: shut, its card reader the only one still lit
    door(c, WHITE_DOOR)
    c.px(WHITE_DOOR + DW // 2 + 8, DT + 27, (60, 200, 80))
    for px in PILLARS2:
        pillar(c, px)
    # what the boys hung on the walls (2nd-floor photo): a blue and yellow flag, a blue banner, posters
    c.rect(270, 30, 292, 60, (60, 90, 170))                      # flag: blue over yellow, a bit torn
    c.rect(270, 45, 292, 60, (220, 190, 50))
    for x in range(270, 292, 3):
        c.px(x, 60, (24, 22, 20))
    c.rect(322, 46, 334, 64, (40, 36, 44))                       # a dark poster
    c.rect(324, 48, 332, 56, (150, 60, 60))
    c.rect(100, FLOOR_Y - 4, RUBBLE2, FLOOR_Y - 2, BLUE_D)     # the blue baseboard
    for y in range(CEIL + 10, FLOOR_Y - 10, 3):                   # the pillar by the cave-in, its casing split
        c.px(PILLARS2[0] + 8 + (y % 5) - 2, y, (16, 20, 34))
    fire_alarm(c, PILLARS2[1] + 6, 40)
    # past Sanjeev's room the hall is rubble, floor to ceiling (Martin): the ceiling broken open above it
    hole_up(c, RUBBLE2 + 6, W)
    c.rect(RUBBLE2, CEIL + 2, W, FLOOR_Y, (34, 32, 32))
    th.heap(c, RUBBLE2 - 14, W + 30, CEIL - 2, FLOOR_Y + 14, 60, ["wall", "wall", "tile", "concrete", "carpet", "pillar", "wood"])
    th.dust(c, RUBBLE2 - 20, FLOOR_Y + 16, 50, 14)
    # the cave-in on the left: the floor gone, the heap from the ground floor coming up through it,
    # the ceiling broken above it too
    hole_up(c, 4, 96)
    for x in range(0, 104):                                       # the wall torn open, jagged edge
        edge = 92 + int(8 * np.sin(x * 0.23)) + int(noise(x, 2, 8) * 8)
        for y in range(CEIL + 2, FLOOR_Y):
            if (x < 70 and y > CEIL + 2) or (x < 70 + (FLOOR_Y - y) * 0.4 and y < edge):
                c.px(x, y, _shade((40, 38, 38), 0.8 + 0.3 * noise(x, y, 1)))
    # the hole in the floor (Martin): a ragged ellipse in the carpet, seen from above and in front. The far
    # rim shows the slab's broken edge (concrete, rebar), the heap from the ground floor comes up through
    # it, and the near lip (rows from HOLE_LIP down, also a front decal) hides the party's legs in the hole.
    hx, hy, ha, hb = HOLE
    def inside(x, y):
        rag = 0.06 * np.sin(x * 0.9) + 0.05 * noise(x, y, 4)
        return ((x - hx) / ha) ** 2 + ((y - hy) / hb) ** 2 < 1.0 - rag
    for x in range(0, hx + ha + 2):
        for y in range(FLOOR_Y, H):
            if inside(x, y):
                c.px(x, y, _shade((14, 12, 12), 0.8 + 0.3 * noise(x, y, 2)))
    for x in range(0, hx + ha + 2):                               # the slab's edge along the far rim
        ys = [y for y in range(FLOOR_Y, H) if inside(x, y)]
        if not ys:
            continue
        top = ys[0]
        for y in range(top, min(top + 5, ys[-1])):
            c.px(x, y, _shade((150, 146, 138) if y > top else (110, 106, 100), 0.85 + 0.25 * noise(x, y, 7)))
        if x % 9 == 3:                                            # rebar sticking out of the break
            c.line(x, top + 2, x + r.randint(-3, 3), top + 9 + r.randint(0, 5), (120, 70, 50))
    th.heap(c, 24, 102, FLOOR_Y - 36, hy + 5, 64, ["wall", "tile", "concrete", "carpet", "pillar", "wood"])
    th.dust(c, 120, FLOOR_Y + 16, 40, 12)
    for x in range(0, hx + ha + 2):                               # the near lip, drawn over the heap's foot
        for y in range(HOLE_LIP, H):
            if not inside(x, y):
                c.px(x, y, carpet2_px(x, y))
        ys = [y for y in range(FLOOR_Y, H) if inside(x, y)]
        if ys and ys[-1] >= HOLE_LIP - 1:                          # torn carpet and the slab's top along the lip
            yl = max(HOLE_LIP, ys[-1] - 1)
            c.px(x, yl, (88, 70, 62))
            c.px(x, min(H - 1, yl + 1), (170, 166, 158))
    for _ in range(26):                                           # carpet shreds lifted round the rim
        t_ = r.uniform(-1.4, 1.4)
        x = int(hx + ha * np.sin(t_))
        y = int(hy - hb * np.cos(t_) * r.choice([1, -1]))
        c.line(x, y, x + r.randint(-4, 4), y + r.randint(-3, 3), (104, 84, 76))
    c.rect(318, 126, 336, 130, (196, 160, 110))                   # a pizza box
    c.rect(318, 126, 336, 127, (220, 190, 140))
    debris(c, 0, W, 120)
    yy, xx = np.mgrid[0:H, 0:W]
    light *= np.clip(0.9 + 0.1 * np.cos(xx / 140.0), 0, 1.2)
    light[:, :6] *= 0.85
    finish(c, light, "bg_dorm2_hall.png")
    bg = Image.open(OUT / "bg_dorm2_hall.png").convert("RGBA")
    bg.crop((0, HOLE_LIP, HOLE[0] + HOLE[2] + 4, H)).save(OUT / "dorm2_hole_front.png")   # the near lip


# ------------------------------------------------------------------ the two rooms off the 2nd floor
RW = 256                      # small rooms: 1024 level px, the door at 42 (level 170)
DRW = 304                     # the dorm rooms, a little longer (Martin): 1216 level px


def room_shell(c, wall_col, floor_fn, light, hall_door=True):
    ceiling(c, light, vents=[120])
    for x in range(c.W):
        for y in range(CEIL + 2, FLOOR_Y - 4):
            c.px(x, y, _shade(wall_col, 0.94 + 0.08 * noise(x, y, 2)))
        for y in range(FLOOR_Y, H):
            c.px(x, y, floor_fn(x, y))
    c.rect(0, FLOOR_Y - 4, c.W, FLOOR_Y, (60, 52, 48))
    if not hall_door:     # dorm rooms: the way out is the cut-off left edge (Martin, 2026-12-25)
        return
    # the way out, the inside of the door, standing open onto the black hall
    c.rect(42 - DW // 2 - 3, DT - 3, 42 + DW // 2 + 3, FLOOR_Y, BLUE)
    c.rect(42 - DW // 2, DT, 42 + DW // 2, FLOOR_Y, (14, 14, 16))
    c.rect(42 + DW // 2 - 6, DT, 42 + DW // 2, FLOOR_Y, _shade(WOOD, 0.7))


CREAM = (224, 216, 196)
OAK, OAK_D, OAK_L = (196, 150, 86), (150, 108, 56), (220, 178, 112)
VINYL = (206, 198, 178)


def vinyl(x, y):
    """The rooms' floor: pale beige vinyl tile, a faint grid."""
    if x % 16 == 0 or (y - FLOOR_Y) % 8 == 0:
        return (184, 176, 156)
    return _shade(VINYL, 0.94 + 0.08 * noise(x, y, 4))


def oak_box(c, x0, y0, x1, y1, drawers=0, doors=0):
    """Honey-oak dorm furniture: a box with a lit top edge and either drawers or two doors."""
    c.rect(x0, y0, x1, y1, OAK)
    c.rect(x0, y0, x1, y0 + 2, OAK_L)
    c.rect(x1 - 1, y0, x1, y1, OAK_D)
    for i in range(drawers):
        dy0 = y0 + 4 + i * ((y1 - y0 - 6) // drawers)
        dy1 = dy0 + (y1 - y0 - 6) // drawers - 2
        c.rect(x0 + 2, dy0, x1 - 3, dy1, _shade(OAK, 1.06))
        c.rect(x0 + 2, dy1, x1 - 3, dy1 + 1, OAK_D)
        c.rect((x0 + x1) // 2 - 2, (dy0 + dy1) // 2, (x0 + x1) // 2 + 2, (dy0 + dy1) // 2 + 1, (90, 70, 40))
    if doors:
        m = (x0 + x1) // 2
        c.rect(m, y0 + 3, m + 1, y1 - 1, OAK_D)
        c.rect(m - 3, y0 + 8, m - 2, y0 + 14, (200, 200, 196))
        c.rect(m + 2, y0 + 8, m + 3, y0 + 14, (200, 200, 196))


def decay(c, light):
    """Every room falling apart a little differently (its own seed): cracks running across the wall,
    peeling paint, water stains under the ceiling, a ceiling tile or two gone, grime along the floor."""
    r = c.rnd
    for _ in range(r.randint(2, 4)):                               # cracks: a wandering line with a branch
        x, y = r.randint(60, 240), r.randint(CEIL + 4, 40)
        for _ in range(r.randint(14, 40)):
            c.px(x, y, (120, 112, 96))
            if r.random() < 0.15:
                bx, by = x, y
                for _ in range(r.randint(3, 8)):
                    bx += r.choice((-1, 1))
                    by += 1
                    c.px(bx, by, (140, 132, 116))
            x += r.choice((-1, 0, 1))
            y += 1
            if y >= FLOOR_Y - 5:
                break
    for _ in range(r.randint(2, 5)):                               # paint peeling off in flakes
        x, y = r.randint(60, 246), r.randint(CEIL + 6, FLOOR_Y - 14)
        w, h = r.randint(3, 8), r.randint(2, 5)
        c.rect(x, y, x + w, y + h, (196, 190, 176))
        c.rect(x, y + h, x + w, y + h + 1, (160, 152, 136))
    for _ in range(r.randint(1, 3)):                               # water stains from the ceiling down
        x, w = r.randint(50, 230), r.randint(8, 22)
        for y in range(CEIL + 2, CEIL + 2 + r.randint(10, 30)):
            for xx in range(x, x + w):
                if noise(xx, y, 41) < 0.55 - (y - CEIL) * 0.012:
                    c.img[y, xx] = np.clip(c.img[y, xx] * 0.88 + np.array([150, 120, 80]) * 0.12, 0, 255)
    for _ in range(r.randint(0, 2)):                               # a ceiling tile gone, the dark above
        tx = r.randrange(5, c.W // 12 - 1) * 12
        c.rect(tx + 1, 1 if r.random() < 0.5 else 8, tx + 12, 7 if r.random() < 0.5 else CEIL, (30, 28, 26))
    for x in range(c.W):                                           # grime along the baseboard
        if noise(x, 3, 43) < 0.4:
            c.px(x, FLOOR_Y, (120, 110, 90))
            c.px(x, FLOOR_Y + 1, (150, 140, 120))


EW = DRW - 24                  # where the back wall turns into the end wall (dorm rooms)


def end_window(c, light, blocked=False):
    """The room's end wall on the right, turning toward the camera, almost all one giant window (Martin,
    2026-12-25), daylight pouring in: bright panes, a cracked one, shafts of light falling down-left across
    the floor and the furniture, the room warmer and brighter toward it."""
    r = c.rnd
    W = c.W
    for x in range(EW, W):
        s = (x - EW) / (W - EW)
        top, bot = CEIL + 2 - (CEIL + 2) * s * 0.9, FLOOR_Y + (H - FLOOR_Y) * s * 0.9
        for y in range(0, H):
            if y < top:
                col = TILE
            elif y < bot:
                col = _shade(CREAM, 0.86)
            else:
                continue
            c.px(x, y, col)
        wt, wb = top + (bot - top) * 0.08, bot - (bot - top) * 0.16
        if x > EW + 2 and x < W - 1:
            for y in range(int(wt), int(wb)):
                v = (y - wt) / max(1, wb - wt)
                c.px(x, y, (236 - int(30 * v), 240 - int(26 * v), 236 - int(10 * v)))   # sky, washed out
            c.px(x, int(wt), (250, 250, 246))
            c.px(x, int(wb), (170, 164, 150))
            c.px(x, int(bot) - 1, (60, 52, 48))
    for mx in (EW + 3, EW + 11, EW + 18):                          # mullions
        s = (mx - EW) / (W - EW)
        top, bot = CEIL + 2 - (CEIL + 2) * s * 0.9, FLOOR_Y + (H - FLOOR_Y) * s * 0.9
        c.rect(mx, int(top + (bot - top) * 0.08), mx + 1, int(bot - (bot - top) * 0.16), (200, 200, 196))
    cx, cy = EW + 14, 60                                           # one pane cracked
    for dx, dy in ((1, -2), (-1, 2), (2, 1), (-2, -1)):
        x, y = cx, cy
        for _ in range(r.randint(4, 9)):
            x += dx // abs(dx) if r.random() < 0.7 else 0
            y += dy // abs(dy) if r.random() < 0.7 else 0
            c.px(x, y, (150, 160, 166))
    if blocked:
        rubble_window(c)
        return
    c.rect(EW, CEIL + 2, EW + 1, FLOOR_Y, (246, 242, 230))         # the corner, lit
    # the light, cast for real: every pixel of the back wall (and what stands against it) and of the floor
    # is traced back toward the sun; if the ray leaves the room through a pane of the window (not the frame,
    # a mullion or the middle rail) it is sunlit. So the patches on the wall and floor are the window's
    # own shape, panes and mullions (no cross rail: Martin), stretched along the sun's direction.
    sun_light(c, light)


def rubble_window(c):
    """The end window blocked solid with rubble from the collapse (Martin, 2026-12-26: so the pickle room is
    pitch black): broken slabs and chunks of concrete packed into the frame, dark gaps between them, bits
    of rebar, dust spilling down the sill. No daylight, no sun on the walls."""
    r = c.rnd
    W = c.W
    pts = []
    for x in range(EW + 2, W - 1):
        s = (x - EW) / (W - EW)
        top, bot = CEIL + 2 - (CEIL + 2) * s * 0.9, FLOOR_Y + (H - FLOOR_Y) * s * 0.9
        wt, wb = top + (bot - top) * 0.08, bot - (bot - top) * 0.16
        for y in range(int(wt) + 1, int(wb)):
            pts.append((x, y))
    xs = np.array([p[0] for p in pts]); ys = np.array([p[1] for p in pts])
    n = 34
    cx = np.array([r.uniform(EW, W) for _ in range(n)]); cy = np.array([r.uniform(ys.min(), ys.max()) for _ in range(n)])
    tone = [r.uniform(0.55, 1.0) for _ in range(n)]
    d = (xs[:, None] - cx[None]) ** 2 * 1.6 + (ys[:, None] - cy[None]) ** 2
    o = np.argsort(d, 1)
    near, d1, d2 = o[:, 0], np.take_along_axis(d, o[:, :1], 1)[:, 0], np.take_along_axis(d, o[:, 1:2], 1)[:, 0]
    base = np.array([112, 108, 102])
    for i, (x, y) in enumerate(pts):
        k = near[i]
        if np.sqrt(d2[i]) - np.sqrt(d1[i]) < 1.1:
            col = (26, 24, 24)                                     # the gaps between chunks
        else:
            lit = 1.12 if (x - cx[k]) + (y - cy[k]) < -2 else (0.82 if (x - cx[k]) + (y - cy[k]) > 3 else 1.0)
            col = tuple(int(v) for v in np.clip(base * tone[k] * lit * r.uniform(0.94, 1.06), 0, 255))
        c.px(x, y, col)
    for _ in range(4):                                             # rebar sticking out
        x, y = r.randint(EW + 3, W - 3), r.randint(int(ys.min()) + 4, int(ys.max()) - 4)
        for j in range(r.randint(3, 6)):
            c.px(x + (j if r.random() < 0.5 else 0), y - j, (120, 70, 44))
    for x in range(EW + 2, W - 1):                                 # dust spilled down under the sill
        s = (x - EW) / (W - EW)
        top, bot = CEIL + 2 - (CEIL + 2) * s * 0.9, FLOOR_Y + (H - FLOOR_Y) * s * 0.9
        wb = int(bot - (bot - top) * 0.16)
        for y in range(wb, wb + r.randint(1, 4)):
            c.px(x, y, (150, 146, 138))
    c.rect(EW, CEIL + 2, EW + 1, FLOOR_Y, _shade(CREAM, 0.7))      # the corner, in shadow


# the sun: per 1 px travelled to the left the light drops SUN_DY px and comes SUN_DZ px back toward the wall
SUN_DY, SUN_DZ = 0.42, 0.34
WIN_Y = (CEIL + 2 + 0.08 * (FLOOR_Y - CEIL - 2), CEIL + 2 + 0.84 * (FLOOR_Y - CEIL - 2))   # pane band, wall height


def _end_wall_z(x):
    """Depth (floor px toward the camera) of a column of the end wall drawn at screen x."""
    return (x - EW) / (DRW - EW) * (H - FLOOR_Y) * 0.9


def _in_pane(Y, Z):
    zl, zr = _end_wall_z(EW + 3), _end_wall_z(DRW - 1)
    if not (WIN_Y[0] + 0.6 < Y < WIN_Y[1] - 0.6 and zl + 0.4 < Z < zr - 0.4):
        return False
    for mx in (EW + 11, EW + 18):                                  # mullions
        if abs(Z - _end_wall_z(mx + 0.5)) < 0.8:
            return False
    return True


def sun_light(c, light):
    lit = np.zeros((H, c.W), np.float32)
    for y in range(CEIL + 2, H):
        for x in range(0, EW):
            t = EW - x
            if y < FLOOR_Y:                      # on the back wall (z = 0) or furniture against it
                Y, Z = y - SUN_DY * t, SUN_DZ * t
            else:                                # on the floor, depth z
                Y, Z = FLOOR_Y - SUN_DY * t, (y - FLOOR_Y) / 0.9 + SUN_DZ * t
            if _in_pane(Y, Z):
                lit[y, x] = 1.0
    # soft 1 px edge (penumbra), then light it: brighter and warmer where the sun falls
    soft = lit.copy()
    soft[1:-1, 1:-1] = (lit[1:-1, 1:-1] * 4 + lit[:-2, 1:-1] + lit[2:, 1:-1] + lit[1:-1, :-2] + lit[1:-1, 2:]) / 8
    light += 0.34 * soft
    c.img[:] = np.clip(c.img + soft[..., None] * np.array([22, 14, 0]), 0, 255).astype(np.int16)
    yy, xx = np.mgrid[0:H, 0:c.W]
    light += 0.10 * np.exp(-((xx - c.W) / 80.0) ** 2)             # the room a touch brighter near the window


def dorm_room(c, light, bed_x=(190, 230), window_blocked=False):
    """What every dorm room had (Martin's photos of his room): cream walls, beige vinyl tile, the sink
    vanity, the bathroom door to the suite (the hall is through the cut-off left edge), the end wall a giant window, an oak desk with a drawer
    pedestal and a chair, an oak wardrobe, and a lofted oak bed frame. Returns nothing; rooms add on top."""
    room_shell(c, CREAM, vinyl, light, hall_door=False)
    decay(c, light)
    # the sink vanity right inside the door: white counter, oak cabinet, a mirror and light over it
    c.rect(66, 58, 92, 78, (170, 184, 190))                        # mirror
    c.rect(66, 58, 92, 59, (220, 230, 234))
    hx, hy = 74 + c.rnd.randint(-3, 6), 64 + c.rnd.randint(-2, 6)  # the mirror cracked from one hit
    for dx, dy in ((1, -1), (1, 1), (-1, 1), (-1, -1), (1, 0), (0, 1)):
        x, y = hx, hy
        for i in range(c.rnd.randint(4, 12)):
            x += dx if c.rnd.random() < 0.8 else 0
            y += dy if c.rnd.random() < 0.8 else 0
            if 66 <= x < 92 and 59 <= y < 78:
                c.px(x, y, (226, 236, 240))
    c.rect(hx - 1, hy - 1, hx + 1, hy + 1, (90, 100, 106))
    c.rect(64, 54, 94, 57, (236, 232, 222))                        # light bar
    oak_box(c, 64, 88, 94, FLOOR_Y + 1, doors=1)
    c.rect(62, 84, 96, 89, (238, 236, 230))                        # counter
    c.rect(74, 85, 84, 87, (200, 204, 206))                        # basin
    c.rect(78, 80, 80, 85, (170, 172, 176))                        # tap
    # the bathroom door between the rooms of the suite, shut, where the hall door used to be drawn
    bx = 42 - DW // 2
    c.rect(bx - 3, DT - 3, bx + DW + 3, FLOOR_Y, BLUE)
    th.wood_leaf(c, bx, bx + DW, top=DT, bottom=FLOOR_Y, k=0.95)
    c.rect(bx + DW - 6, DT + 32, bx + DW - 3, DT + 35, (190, 190, 186))   # knob
    # the little divider island beside the vanity, up to the bottom of the mirror: a stub of wall, cream, a lit face and dark side
    c.rect(100, 78, 108, FLOOR_Y + 2, _shade(CREAM, 1.02))
    c.rect(100, 78, 101, FLOOR_Y + 2, (240, 234, 220))
    c.rect(108, 78, 111, FLOOR_Y + 1, _shade(CREAM, 0.72))
    c.rect(100, 78, 111, 80, (244, 240, 230))
    c.rect(100, FLOOR_Y - 3, 111, FLOOR_Y + 2, (60, 52, 48))
    end_window(c, light, blocked=window_blocked)
    if bed_x:
        bunk_bed(c, *bed_x)


def bunk_bed(c, b0, b1, quilts=((44, 58, 96), (128, 40, 50)), seed=0):
    """A full-length oak bunk bed against the back wall, seen side on, no ladder (Martin). Scaled to the
    door (62 px = 80 in), so a twin XL is ~62 px long: lower bunk about knee high, upper about shoulder
    high, a guard rail along the top. Grain in the oak, bolts in the rails, rounded mattresses with
    piping, quilts draping over the rails with folds, a shadow cast on the wall behind."""
    r = c.rnd
    top = 40
    def grain(x0, y0, x1, y1, base):
        for x in range(x0, x1):
            for y in range(y0, y1):
                k = 0.93 + 0.1 * noise(x * 3, y // 4 + seed * 17, 11) + (0.05 if (x + y // 7) % 3 == 0 else 0)
                c.px(x, y, _shade(base, k))
    # the bed's shadow on the wall behind it: down and right, away from the window light
    for (x0, y0, x1, y1) in ((b0 + 3, 45, b1 + 3, 50), (b0 + 3, 54, b1 + 3, 70), (b0 + 3, 84, b1 + 3, 103)):
        y0, y1, x0, x1 = max(0, y0), min(FLOOR_Y, y1), max(0, x0), min(c.W, x1)
        c.img[y0:y1, x0:x1] = (c.img[y0:y1, x0:x1] * 0.84).astype(np.int16)
    # the gloom under the top bunk, on the wall over the lower mattress
    for y in range(76, 86):
        c.img[y, b0 + 5:b1 - 5] = (c.img[y, b0 + 5:b1 - 5] * (0.72 + 0.025 * (y - 76))).astype(np.int16)
    # the dark gap under the lower bunk, the slats above it, a storage bin and sneakers shoved under
    c.rect(b0 + 5, 103, b1 - 5, FLOOR_Y + 1, (50, 42, 38))
    for sx in range(b0 + 7, b1 - 6, 6):
        c.rect(sx, 103, sx + 3, 105, (78, 60, 42))
    c.rect(b0 + 9, 104, b0 + 28, FLOOR_Y + 1, (66, 86, 110))         # a plastic bin, lid on
    c.rect(b0 + 9, 104, b0 + 28, 105, (100, 124, 150))
    c.rect(b0 + 16, 106, b0 + 21, 107, (40, 54, 70))
    c.rect(b1 - 22, FLOOR_Y - 3, b1 - 15, FLOOR_Y + 1, (226, 222, 214))   # sneakers
    c.rect(b1 - 22, FLOOR_Y, b1 - 15, FLOOR_Y + 1, (150, 40, 40))
    c.rect(b1 - 14, FLOOR_Y - 2, b1 - 8, FLOOR_Y + 1, (210, 206, 198))
    for (ry, mt, q, drape) in ((96, 86, quilts[0], 0), (66, 56, quilts[1], 1)):
        # mattress: the dorm-issue blue-grey vinyl, rounded ends, piping, a fitted sheet over the top
        m0, m1 = b0 + 5, b1 - 5
        MAT = (122, 140, 150)
        c.rect(m0, mt, m1, ry + 3, MAT)
        c.rect(m0, mt + 1, m1, mt + 2, _shade(MAT, 1.18))
        c.rect(m0, ry + 1, m1, ry + 2, _shade(MAT, 0.8))
        c.rect(m0, mt - 1, m1, mt + 1, (236, 236, 238))                      # the sheet over the top
        c.px(m0, mt - 1, _shade(CREAM, 0.9)); c.px(m1 - 1, mt - 1, _shade(CREAM, 0.9))
        # the pillow: plump and rounded, a dent in it, a shaded underside
        for x in range(m0 + 1, m0 + 13):
            hgt = 5 - (1 if x in (m0 + 1, m0 + 12) else 0) - (1 if x in (m0 + 6, m0 + 7) else 0)
            c.rect(x, mt - 1 - hgt, x + 1, mt, (242, 242, 244))
            c.px(x, mt - 1 - hgt, (252, 252, 252))
            c.px(x, mt - 1, (206, 206, 212))
        c.px(m0 + 4, mt - 4, (222, 222, 228)); c.px(m0 + 9, mt - 3, (222, 222, 228))
        # the quilt: lumpy on top where it's bunched, shaded down its face, hanging over the side rail
        q0 = m0 + 14
        hang = ry + 5
        for x in range(q0, m1 + 1):
            t = (x - q0) / max(1, m1 - q0)
            lump = int(round(1.6 * np.sin(t * 7.0 + seed) + 1.2 * np.sin(t * 15 + 1)))
            qt = mt - 2 - max(0, lump)
            for y in range(qt, hang):
                k = 1.25 if y == qt else (1.0 - 0.18 * (y - qt) / max(1, hang - qt))
                c.px(x, y, _shade(q, k))
        c.rect(q0, mt - 2, q0 + 2, hang, _shade(q, 1.3))                     # the turned-back edge
        c.rect(q0 + 2, mt - 1, q0 + 3, hang, _shade(q, 0.62))
        for n, fx in enumerate(range(q0 + 7, m1 - 1, 6)):                     # folds falling diagonally
            ln = 4 + (n * 5 + seed) % 6
            for k in range(ln):
                c.px(fx - k // 3, hang - 1 - k, _shade(q, 0.66))
                c.px(fx + 1 - k // 3, hang - 1 - k, _shade(q, 1.12))
        for x in range(q0, m1 + 1):                                          # a soft wavy hem
            if (x * 7 + seed) % 5 < 2:
                c.px(x, hang, _shade(q, 0.8))
        if q == quilts[0]:                                                   # plaid on the bottom quilt
            for x in range(q0 + 4, m1, 8):
                c.rect(x, mt, x + 1, hang - 1, _shade(q, 1.22))
            c.rect(q0 + 3, mt + 4, m1, mt + 5, _shade(q, 1.22))
        if drape:                                                            # the top quilt slid off the foot end
            c.rect(m1 - 10, ry, m1 + 2, ry + 15, q)
            c.rect(m1 - 10, ry, m1 - 9, ry + 15, _shade(q, 1.25))
            c.rect(m1 - 5, ry + 2, m1 - 4, ry + 15, _shade(q, 0.7))
            for x in range(m1 - 10, m1 + 2):
                if x % 3:
                    c.px(x, ry + 15, _shade(q, 0.8))
        # side rail: oak with grain, a chamfered top, two bolts at each end, a shadow under it
        rr = ry + 4
        grain(m0, rr, m1, rr + 5, OAK)
        c.rect(m0, rr, m1, rr + 1, OAK_L)
        c.rect(m0, rr + 4, m1, rr + 5, OAK_D)
        for bx in (m0 + 2, m1 - 3):
            c.px(bx, rr + 2, (110, 100, 90))
        c.rect(m0, rr + 5, m1, rr + 6, _shade((70, 56, 40), 1.0))
    # posts, near side: grain, beveled edges, turned finials on top, rubber feet
    for px in (b0, b1 - 5):
        grain(px, top, px + 5, FLOOR_Y + 2, OAK)
        c.rect(px, top, px + 1, FLOOR_Y + 2, OAK_L)
        c.rect(px + 4, top, px + 5, FLOOR_Y + 2, OAK_D)
        c.rect(px - 1, FLOOR_Y, px + 6, FLOOR_Y + 2, (60, 50, 44))
        c.rect(px + 1, top - 4, px + 4, top, OAK_L)                     # finial
        c.rect(px, top - 3, px + 5, top - 1, OAK)
        c.rect(px + 1, top - 3, px + 2, top - 1, (236, 200, 140))
        c.rect(px - 1, top, px + 6, top + 1, OAK_D)
        for jy in (70, 100):                                            # the joints where the rails bolt on
            c.rect(px + 1, jy, px + 4, jy + 1, OAK_D)
            c.px(px + 2, jy + 2, (100, 90, 80))
    # the guard rail the length of the top bunk, a hand's width over the quilt
    c.rect(b0 + 5, 43, b1 - 5, 47, OAK)
    c.rect(b0 + 5, 43, b1 - 5, 44, OAK_L)
    c.rect(b0 + 5, 46, b1 - 5, 47, OAK_D)
    c.img[47:49, b0 + 5:b1 - 5] = (c.img[47:49, b0 + 5:b1 - 5] * 0.85).astype(np.int16)


def single_bed(c, b0, b1, quilt, seed=0, head_left=True):
    """One oak twin bed, not bunked (Joseph and Dera's: two of these, Martin), seen side on: a tall
    headboard post end, a low footboard, the mattress about knee high, pillow, a quilt draped over the
    side, the dark gap under it with stuff shoved in."""
    r = c.rnd
    hx0, hx1 = (b0, b0 + 5) if head_left else (b1 - 5, b1)
    fx0, fx1 = (b1 - 5, b1) if head_left else (b0, b0 + 5)
    m0, m1 = b0 + 5, b1 - 5
    ry, mt = 96, 86
    # shadow on the wall behind
    c.img[mt - 6:103, b0 + 3:min(c.W, b1 + 3)] = (c.img[mt - 6:103, b0 + 3:min(c.W, b1 + 3)] * 0.86).astype(np.int16)
    c.rect(m0, 103, m1, FLOOR_Y + 1, (50, 42, 38))                 # under the bed
    for sx in range(m0 + 2, m1 - 1, 6):
        c.rect(sx, 103, sx + 3, 105, (78, 60, 42))
    c.rect(m0 + 26, 105, m0 + 42, FLOOR_Y + 1, (120, 100, 70))      # a cardboard box shoved under
    c.rect(m0 + 26, 105, m0 + 42, 106, (150, 126, 90))
    MAT = (122, 140, 150)
    c.rect(m0, mt, m1, ry + 3, MAT)
    c.rect(m0, mt + 1, m1, mt + 2, _shade(MAT, 1.18))
    c.rect(m0, mt - 1, m1, mt + 1, (236, 236, 238))
    p0 = m0 + 1 if head_left else m1 - 13
    for x in range(p0, p0 + 12):
        hgt = 5 - (1 if x in (p0, p0 + 11) else 0) - (1 if x in (p0 + 5, p0 + 6) else 0)
        c.rect(x, mt - 1 - hgt, x + 1, mt, (242, 242, 244))
        c.px(x, mt - 1 - hgt, (252, 252, 252))
        c.px(x, mt - 1, (206, 206, 212))
    q0, q1 = (m0 + 14, m1 + 1) if head_left else (m0 - 1, m1 - 14)
    hang = ry + 5
    for x in range(q0, q1):
        t = (x - q0) / max(1, q1 - q0)
        lump = int(round(1.6 * np.sin(t * 7.0 + seed) + 1.2 * np.sin(t * 15 + 1)))
        qt = mt - 2 - max(0, lump)
        for y in range(qt, hang):
            k = 1.25 if y == qt else (1.0 - 0.18 * (y - qt) / max(1, hang - qt))
            c.px(x, y, _shade(quilt, k))
    ex = q0 if head_left else q1 - 2
    c.rect(ex, mt - 2, ex + 2, hang, _shade(quilt, 1.3))
    for n, fx in enumerate(range(q0 + 6, q1 - 2, 6)):
        ln = 4 + (n * 5 + seed) % 6
        for k in range(ln):
            c.px(fx - k // 3, hang - 1 - k, _shade(quilt, 0.66))
            c.px(fx + 1 - k // 3, hang - 1 - k, _shade(quilt, 1.12))
    for x in range(q0, q1):
        if (x * 7 + seed) % 5 < 2:
            c.px(x, hang, _shade(quilt, 0.8))
    # side rail
    for x in range(m0, m1):
        for y in range(ry + 4, ry + 9):
            c.px(x, y, _shade(OAK, 0.93 + 0.1 * noise(x * 3, y // 4 + seed * 17, 11)))
    c.rect(m0, ry + 4, m1, ry + 5, OAK_L)
    c.rect(m0, ry + 8, m1, ry + 9, OAK_D)
    for bx in (m0 + 2, m1 - 3):
        c.px(bx, ry + 6, (110, 100, 90))
    # the headboard end: a tall post with a panel; the footboard end: a low post
    for (x0, x1, top) in ((hx0, hx1, 64), (fx0, fx1, 80)):
        for x in range(x0, x1):
            for y in range(top, FLOOR_Y + 2):
                c.px(x, y, _shade(OAK, 0.93 + 0.1 * noise(x * 3, y // 4 + seed * 7, 11)))
        c.rect(x0, top, x0 + 1, FLOOR_Y + 2, OAK_L)
        c.rect(x1 - 1, top, x1, FLOOR_Y + 2, OAK_D)
        c.rect(x0 - 1, top - 2, x1 + 1, top, OAK_L)
        c.rect(x0 - 1, FLOOR_Y, x1 + 1, FLOOR_Y + 2, (60, 50, 44))
    # the headboard panel, seen edge on as it runs back to the wall: a thin darker board beside the post
    px0 = hx1 if head_left else hx0 - 2
    c.rect(px0, 66, px0 + 2, ry + 4, OAK_D)


def chair(c, x, seat=(36, 44, 80)):
    c.rect(x, 96, x + 12, 99, OAK)
    c.rect(x + 1, 96, x + 11, 98, seat)
    c.rect(x + 10, 80, x + 12, 99, OAK)
    c.rect(x + 9, 82, x + 12, 90, seat)
    c.rect(x, 99, x + 2, FLOOR_Y + 3, OAK_D)
    c.rect(x + 10, 99, x + 12, FLOOR_Y + 3, OAK_D)


def desk(c, x0, x1):
    c.rect(x0, 84, x1, 87, OAK_L)
    c.rect(x0, 87, x0 + 2, FLOOR_Y + 2, OAK_D)
    oak_box(c, x1 - 16, 87, x1, FLOOR_Y + 2, drawers=3)


JUICE_H = 10                         # shin deep, in bg px
JUICE_FRONT_Y = 134 - JUICE_H        # the surface where the party's feet are (feet at y 134)
JUICE = (150, 160, 68)


def juice(c):
    """Pickle juice over everything below the waterline: cloudy yellow-green, what's under it faint and
    dark, ripples, a foam line where it meets the walls and furniture, pickles and a jar floating."""
    r = c.rnd
    W = c.W
    wl = np.full(W, FLOOR_Y - JUICE_H, np.float32)
    for x in range(EW, W):                                  # up the end wall, in perspective
        sc = (x - EW) / (W - EW)
        wl[x] = FLOOR_Y + (H - FLOOR_Y) * sc * 0.9 - JUICE_H * (1 + sc * 0.6)
    src = c.img.copy()
    for x in range(W):
        top = int(wl[x])
        for y in range(top, H):
            d = y - top
            depth = d / max(1, H - top)
            under = src[y, x].astype(np.float32)
            a = 0.66 + 0.2 * depth                        # murkier nearer the camera
            col = under * (1 - a) * 0.5 + np.array(JUICE) * a * (0.95 + 0.06 * noise(x // 8, y // 3, 41))
            # the room reflected in it, upside down, fading out away from the wall
            ry = top - 1 - d
            if ry > CEIL:
                rk = 0.32 * max(0.0, 1 - depth * 2.2)
                col = col * (1 - rk) + src[ry, x].astype(np.float32) * rk * 0.9
            # ripples: long thin horizontal glints, broken up
            w = np.sin(y * 2.1 + np.sin(x * 0.045 + y * 0.6) * 2.4)
            if w > 0.96 and noise(x // 5, y, 13) > 0.4:
                col = col * 0.55 + np.array([216, 222, 150]) * 0.45
            elif w < -0.97:
                col = col * 0.86
            c.img[y, x] = np.clip(col, 0, 255).astype(np.int16)
        if (x + r.randint(0, 1)) % 3:                       # the foam line
            c.px(x, top, (214, 218, 164))
        c.px(x, top + 1, _shade(JUICE, 1.12))
    # pickles bobbing, a jar on its side half under, a lid
    for _ in range(30):
        x, y = r.randint(40, EW - 8), r.randint(FLOOR_Y - JUICE_H + 4, H - 4)
        sz = 1 + (y - (FLOOR_Y - JUICE_H)) / 30          # bigger nearer the camera
        ln, th_ = int(4 * sz) + 1, max(2, int(1.6 * sz))
        c.rect(x - 1, y + th_, x + ln + 1, y + th_ + 1, _shade(JUICE, 0.7))   # its shadow ring
        c.rect(x, y, x + ln, y + th_, (70, 96, 26))
        c.rect(x + 1, y, x + ln - 1, y + 1, (130, 156, 52))
        for k in range(1, ln - 1, 2):
            c.px(x + k, y + th_ - 1, (54, 76, 20))                   # bumps
        c.px(x + 1, y, (176, 196, 96))
    for (x, y) in ((150, 128), (238, 140)):
        c.rect(x, y - 4, x + 10, y, (176, 186, 120))
        c.rect(x + 10, y - 4, x + 12, y, (200, 180, 60))
        c.rect(x - 1, y, x + 13, y + 1, (210, 214, 160))
    c.rect(96, 136, 102, 138, (200, 180, 60))


def pickle_room():
    """Joseph and Dera's room (Martin, 2026-12-25): Joseph spilled pickles everywhere one day. A dorm room
    like the rest, flooded shin deep in pickle juice (Martin), pickles and jars floating in it."""
    c = Canvas(DRW, 731)
    r = c.rnd
    light = np.full((H, DRW), 0.7, np.float32)
    dorm_room(c, light, bed_x=None, window_blocked=True)          # the window rubbled up: pitch black (Martin)
    single_bed(c, 114, 176, (60, 110, 70), seed=2, head_left=True)      # Joseph's: pickle green
    single_bed(c, 216, 278, (150, 100, 40), seed=5, head_left=False)    # Dera's
    desk(c, 178, 214)
    chair(c, 184, (120, 30, 40))
    # pickle jars lined up on the desk and the vanity, some tipped
    for jx in (184, 192, 200):
        c.rect(jx, 76, jx + 6, 84, (150, 160, 90))
        c.rect(jx, 74, jx + 6, 76, (200, 180, 60))
        c.rect(jx + 2, 78, jx + 4, 83, (90, 110, 40))
    c.rect(84, 80, 94, 84, (150, 160, 90))                         # one tipped on the vanity
    # the room flooded shin deep in pickle juice (Martin): a flat surface everything stands in. Shin height
    # is JUICE_H px over the floor wherever you stand, so the waterline runs along the back wall at
    # FLOOR_Y - JUICE_H and every leg, post and door bottom goes under it. Characters stand with their feet
    # at y 134, so for them the surface is at 134 - JUICE_H: pickle_room_juice_front.png (rows from there
    # down, drawn in front of them) hides their feet and shins.
    juice(c)
    finish(c, light, "bg_pickle_room.png")
    bg = Image.open(OUT / "bg_pickle_room.png").convert("RGBA")
    bg.crop((0, JUICE_FRONT_Y, DRW, H)).save(OUT / "pickle_room_juice_front.png")


def white_room():
    """Ben and Sanjeev's room (Martin, 2026-12-25): a dorm room like the rest, their AI master computer
    (generated on Diffus, white_room_master_take1.png) standing where a desk would be, beside the bunk bed.
    In the corner by the window a ceiling hatch, shut: once the AI system is accessed the ladder comes
    down out of it (decal white_room_ladder.png at bg x 256) and leads up to the 3rd floor."""
    c = Canvas(DRW, 733)
    r = c.rnd
    light = np.full((H, DRW), 0.74, np.float32)
    dorm_room(c, light, bed_x=(194, 258))
    # the master computer stands centred between the island and the bed: a decal (white_room_master_take1.png,
    # or white_room_master_destroyed.png once it's beaten); only its shadow is on the floor here
    sw = 45
    sx = (111 + 194) // 2 - sw // 2
    c.img[FLOOR_Y:FLOOR_Y + 2, sx + 6:sx + sw - 6] = (c.img[FLOOR_Y:FLOOR_Y + 2, sx + 6:sx + sw - 6] * 0.6).astype(np.int16)
    # the corner: a ceiling hatch, shut
    c.rect(258, 2, 278, 6, (196, 196, 190))
    c.rect(258, 6, 278, 7, (150, 150, 146))
    for _ in range(8):
        x, y = r.randint(60, 278), r.randint(FLOOR_Y + 4, H - 6)
        c.rect(x, y, x + 6, y + 4, (240, 238, 226))
    for _ in range(5):
        x, y = r.randint(60, 278), r.randint(FLOOR_Y + 6, H - 6)
        c.line(x, y, x + r.randint(5, 9), y + r.randint(-2, 2), (90, 92, 98))
    finish(c, light, "bg_white_room.png")
    # the ladder down out of the hatch, once the AI system's been accessed (decal at bg x 256, y 0)
    d = Canvas(24, 1, alpha=True)
    d.rect(2, 0, 22, 4, (20, 18, 18))                               # the hatch open above
    for x in (4, 19):
        d.rect(x, 0, x + 2, FLOOR_Y + 6, (150, 154, 158))
        d.rect(x, 0, x + 1, FLOOR_Y + 6, (196, 200, 204))
    for y in range(8, FLOOR_Y + 4, 8):
        d.rect(4, y, 21, y + 2, (140, 144, 148))
        d.rect(4, y, 21, y + 1, (186, 190, 194))
    d.save("white_room_ladder.png")


def _chunks(c, pts, base, n, gap=(26, 24, 24), spread=(0.55, 1.0)):
    """Fill pts with broken chunks (a Voronoi of n pieces): dark gaps between them, each chunk lit on its
    upper-left face and shadowed on its lower-right, like rubble_window's slabs."""
    r = c.rnd
    xs = np.array([p[0] for p in pts]); ys = np.array([p[1] for p in pts])
    cx = np.array([r.uniform(xs.min(), xs.max()) for _ in range(n)]); cy = np.array([r.uniform(ys.min(), ys.max()) for _ in range(n)])
    tone = [r.uniform(*spread) for _ in range(n)]
    d = (xs[:, None] - cx[None]) ** 2 * 1.6 + (ys[:, None] - cy[None]) ** 2
    o = np.argsort(d, 1)
    near, d1, d2 = o[:, 0], np.take_along_axis(d, o[:, :1], 1)[:, 0], np.take_along_axis(d, o[:, 1:2], 1)[:, 0]
    base = np.array(base)
    for i, (x, y) in enumerate(pts):
        k = near[i]
        if np.sqrt(d2[i]) - np.sqrt(d1[i]) < 1.1:
            col = gap
        else:
            lit = 1.12 if (x - cx[k]) + (y - cy[k]) < -2 else (0.82 if (x - cx[k]) + (y - cy[k]) > 3 else 1.0)
            col = tuple(int(v) for v in np.clip(base * tone[k] * lit * r.uniform(0.94, 1.06), 0, 255))
        c.px(x, y, col)


def collapsed_end_wall(c, light):
    """Martin's room (Martin, 2026-12-26): the end wall, window and all, has fallen out. That's the rubble
    piled against the caf's back doors and windows. A ragged hole open to the washed-out sky, the campus
    far off, the heap of the wall far below; broken concrete and brick round its edge, rebar, plaster
    dust down the corner, slabs of it on the floor. Wind (the area's ambience)."""
    r = c.rnd
    W = c.W
    jag, v = [], 2
    for y in range(H):                                             # the ragged edge, wandering
        v = min(7, max(0, v + r.choice((-2, -1, 0, 0, 1, 2))))
        jag.append(v)
    horizon = CEIL + 2 + int((FLOOR_Y - CEIL - 2) * 0.66)
    edge_pts, rubble_pts = [], []
    for x in range(EW, W):
        s = (x - EW) / (W - EW)
        top, bot = CEIL + 2 - (CEIL + 2) * s * 0.9, FLOOR_Y + (H - FLOOR_Y) * s * 0.9
        for y in range(max(0, int(top) - 2), int(bot) - 1):
            hx = EW + 6 + jag[y]
            if x < hx - 6:
                continue
            if x < hx:
                edge_pts.append((x, y))                            # broken concrete round the hole
            elif y < horizon:
                k = (y - top) / max(1, horizon - top)
                c.px(x, y, (206 + int(30 * k), 212 + int(26 * k), 214 + int(16 * k)))   # sky, washed out
            else:
                rubble_pts.append((x, y))                          # the heap, far below
    # the campus far off, pale in the haze, along the horizon
    for bx, bw, bh in ((EW + 8, 5, 9), (EW + 14, 3, 14), (EW + 18, 5, 7)):
        for x in range(bx, min(W, bx + bw)):
            for y in range(horizon - bh, horizon):
                if x >= EW + 6 + jag[y]:
                    c.px(x, y, (178, 184, 188) if (x + y) % 5 else (196, 200, 202))
    _chunks(c, rubble_pts, (104, 98, 92), 26, gap=(40, 36, 34), spread=(0.5, 0.95))
    _chunks(c, edge_pts, (196, 188, 172), 34, gap=(96, 90, 84), spread=(0.78, 1.05))
    for _ in range(18):                                            # brick showing through the broken edge
        x, y = r.choice(edge_pts)
        c.rect(x, y, x + 1, y, (150, 84, 62) if r.random() < 0.6 else (118, 64, 48))
    for _ in range(4):                                             # rebar sticking out over the drop
        x, y = r.choice(edge_pts)
        for j in range(r.randint(3, 6)):
            c.px(min(W - 1, x + j), y - (j // 2) * (1 if r.random() < 0.5 else -1), (120, 70, 44))
    for y in range(CEIL + 2, FLOOR_Y):                             # plaster dust down the corner
        if r.random() < 0.5:
            c.px(EW - 1 + r.randint(-1, 1), y, (196, 190, 176))
    for _ in range(150):                                           # the wall's grit and slabs fallen in on the floor
        x, y = r.randrange(EW - 46, W), r.randrange(FLOOR_Y + 2, H)
        if r.random() < 1.0 - (W - x) / 70.0:
            c.px(x, y, r.choice([(200, 198, 190), (170, 164, 152), (150, 150, 146), (140, 80, 60)]))
    for _ in range(5):
        x, y = r.randrange(EW - 26, W - 2), r.randrange(FLOOR_Y + 6, H - 4)
        th.slab(c, x, y, r.randint(4, 8), r.randint(2, 4), r.uniform(-0.5, 0.5), "concrete", 0.95)


def martin_room():
    """Martin's room (Martin, 2026-12-25: same layout, bunk beds), dressed from his photos of it: the gaming
    PC on the desk with a red desk chair, posters and drawings taped up over it, the striped sombrero
    hanging off the bed post, sticky notes on the bathroom door, a grey rug, checkered bedding. Abandoned
    like the rest: the screen dark, things knocked over."""
    c = Canvas(DRW, 735)
    r = c.rnd
    light = np.full((H, DRW), 0.72, np.float32)
    dorm_room(c, light, bed_x=(194, 258))
    # checkered bedding over the bottom bunk's quilt (the grey check from the photo)
    for y in range(84, 102):
        for x in range(213, 254):
            if c.img[y, x][2] > c.img[y, x][0] + 20:              # the blue quilt's pixels
                k = 1.18 if ((x // 3) + (y // 3)) % 2 else 0.86
                c.px(x, y, _shade((128, 128, 134), k))
    # the desk with the gaming PC: wide monitor, tower, keyboard, headphones
    desk(c, 120, 176)
    c.rect(128, 64, 158, 82, (26, 28, 34))                          # monitor
    c.rect(130, 66, 156, 80, (18, 26, 44))
    c.rect(131, 67, 138, 68, (40, 60, 96))                          # a glint on the dead screen
    c.rect(141, 82, 145, 84, (26, 28, 34))
    c.rect(136, 83, 150, 84, (40, 42, 48))
    c.rect(134, 82, 154, 84, (60, 62, 68))                          # keyboard
    c.rect(161, 66, 170, 84, (30, 30, 36))                          # PC tower, a blue fan ring, dark
    c.rect(163, 70, 168, 75, (40, 56, 90))
    c.rect(122, 78, 126, 84, (40, 40, 44))                          # headphones on their stand
    c.rect(121, 76, 127, 78, (40, 40, 44))
    chair(c, 140, (150, 40, 44))                                    # the red desk chair
    # posters and drawings taped up on the wall over the desk
    c.rect(118, 28, 134, 52, (30, 28, 40))                          # a dark poster
    c.rect(121, 31, 131, 44, (70, 60, 110))
    c.rect(121, 46, 131, 48, (180, 176, 170))
    c.rect(138, 26, 154, 48, (60, 40, 70))                          # a colourful one: purple, flowers
    for _ in range(14):
        x, y = r.randint(139, 152), r.randint(27, 46)
        c.px(x, y, ((220, 90, 120), (240, 200, 80), (120, 180, 220))[r.randint(0, 2)])
    for (x, y) in ((160, 34), (170, 30), (176, 44), (158, 50), (168, 52)):   # drawings and notes taped up
        c.rect(x, y, x + 8, y + 10, (238, 236, 230))
        c.px(x + 2, y + 3, (60, 90, 160)); c.px(x + 4, y + 5, (200, 70, 70)); c.px(x + 5, y + 3, (60, 60, 60))
        c.px(x, y, (220, 210, 150)); c.px(x + 7, y, (220, 210, 150))
    c.rect(170, 31, 178, 41, (238, 236, 230))
    # sticky notes on the bathroom door
    for (x, y, col) in ((32, 70, (240, 220, 90)), (38, 74, (120, 200, 230)), (44, 70, (240, 140, 170)),
                        (35, 80, (140, 220, 120)), (46, 82, (240, 220, 90))):
        c.rect(x, y, x + 4, y + 4, col)
    # the sombrero, black and white bands, hanging off the bed's head post
    hx, hy = 196, 50
    c.rect(hx - 9, hy + 6, hx + 10, hy + 8, (236, 232, 220))        # brim
    c.rect(hx - 8, hy + 7, hx + 9, hy + 8, (40, 38, 36))
    c.rect(hx - 4, hy - 2, hx + 5, hy + 6, (236, 232, 220))         # crown
    for y in (hy, hy + 3):
        c.rect(hx - 4, y, hx + 5, y + 1, (40, 38, 36))
    # the grey rug, seen flat on the floor, and a few things knocked down
    for y in range(FLOOR_Y + 8, FLOOR_Y + 30):
        sk = (y - FLOOR_Y) * 0.5
        for x in range(int(110 - sk), int(186 + sk)):
            if 0 <= x < c.W:
                c.px(x, y, _shade((128, 126, 124), 0.9 + 0.15 * noise(x, y, 7)))
    for _ in range(6):
        x, y = r.randint(60, 270), r.randint(FLOOR_Y + 4, H - 6)
        c.rect(x, y, x + 6, y + 4, (240, 238, 226))
    collapsed_end_wall(c, light)
    finish(c, light, "bg_martin_room.png")


# ------------------------------------------------------------------ the 3rd floor (Martin's photo: maroon)
MAROON = ((112, 28, 40), (140, 50, 60), (70, 16, 26))
BLUES = (BLUE, BLUE_L, BLUE_D)


def trim(cols):
    """The pillars and door frames take these colours from here on (2nd floor blue, 3rd floor maroon)."""
    global BLUE, BLUE_L, BLUE_D
    BLUE, BLUE_L, BLUE_D = cols


# Floor 3 as Martin laid it out (2026-12-26): the ladder from Sanjeev's room comes up through a hole in the
# hall floor. All the way to the left, one door: Martin's room (an easter egg). Between it and the lounge's
# double doors, a run of dorm doors caved in with rubble (no way in). Then the hatch, then the elevator on
# the right, the same one as in the ground floor's elevator room. The hall ends in a wall at both ends.
OFF3 = 80                                      # the hall goes on a bit left of Martin's door, into rubble (Martin)
MARTIN3 = 50 + OFF3                            # Martin's door, the last one before the rubble on the left
SETS3 = 3                                      # the run of 4 rubbled doors and a pillar, three times over (Martin)
SET_W3 = 264
SH3 = SET_W3 * (SETS3 - 1)                     # everything past the run moves right by this much
RUBBLE_DOORS3 = [OFF3 + 124 + g * SET_W3 + i * 64 for g in range(SETS3) for i in range(4)]   # buried in rubble
LOUNGE3 = OFF3 + 430 + SH3                            # the lounge's double doors (the printer)
PILLARS3 = [OFF3 + 80 + g * SET_W3 for g in range(SETS3 + 1)] + [OFF3 + 470 + SH3]
HATCH3 = (OFF3 + 534 + SH3, 136, 22, 7)               # the ladder's hole in the floor: centre x, y, half w, half h
HATCH_LIP = 136                                # the near lip from this row down (dorm3_hatch_front.png)
ELEV3 = OFF3 + 604 + SH3
GIRLS_W3 = 320                                 # the girls' side, its own short stretch past the right edge (Martin)
GIRLS_DOOR3 = 150                              # the one door on the girls' side: the empty room
RUBBLE3 = 214                                  # then rubble, wall to wall
W3 = OFF3 + 680 + SH3                          # the hall runs off the right edge a little past the elevator


def rubble_door(c, cx, seed):
    """A dorm door caved in: the frame still up, the leaf smashed in, rubble packed into the doorway to
    the lintel and spilling out across the carpet."""
    x0, x1 = cx - DW // 2, cx + DW // 2
    c.rect(x0 - 3, DT - 3, x1 + 3, FLOOR_Y, BLUE)
    c.rect(x0 - 3, DT - 3, x1 + 3, DT - 2, BLUE_L)
    c.rect(x1 + 2, DT - 3, x1 + 3, FLOOR_Y, BLUE_D)
    c.rect(x0, DT, x1, FLOOR_Y, (20, 18, 18))                     # the dark behind
    th.wood_leaf(c, x0, x0 + 9, top=DT + 4, bottom=FLOOR_Y, k=0.7)  # what's left of the leaf, knocked in
    for i in range(6):                                            # cracks in the wall over the frame
        c.px(cx - 6 + i * 2, DT - 5 - (i % 3), (150, 148, 140))
    r = c.rnd
    lean = (-6, 5, -3, 7)[seed % 4]                                # each one slumped its own way
    peak = DT + (8, 0, 14, 4)[seed % 4]
    th.heap(c, x0 - 10 + lean, x1 + 12 + lean, peak, FLOOR_Y + 12, 54,
            ["wall", "wall", "tile", "concrete", "pillar", "wood", "carpet"])
    for _ in range(3):                                            # slabs and boards jammed across the frame
        th.slab(c, cx + r.randint(-8, 8), r.randint(DT + 4, FLOOR_Y - 20), r.randint(10, 18), r.randint(2, 4),
                r.uniform(-0.7, 0.7), r.choice(["wall", "wood", "tile"]), 0.9)
    th.dust(c, cx + lean, FLOOR_Y + 12, 30, 9)
    c.rect(x1 + 6, DT + 26, x1 + 10, DT + 34, (24, 24, 26))       # the card reader, dead
    c.px(x1 + 8, DT + 27, (90, 30, 30))


def hatch(c):
    """The hole the ladder comes up through: carpet and slab torn open, black below, the ladder's top
    sticking up out of it against the wall."""
    hx, hy, ha, hb = HATCH3
    for x in range(hx - ha - 2, hx + ha + 3):
        for y in range(hy - hb - 2, hy + hb + 3):
            d = ((x - hx) / ha) ** 2 + ((y - hy) / hb) ** 2 + 0.25 * (noise(x, y, 7) - 0.5)
            if d < 1.0:
                c.px(x, y, (10, 9, 9) if d < 0.78 else (70, 60, 56))
            elif d < 1.25:
                c.px(x, y, (150, 128, 114) if y > hy else (96, 84, 78))   # torn carpet, the slab's edge
    for x in (hx - 8, hx + 7):                                     # the ladder's rails
        c.rect(x, FLOOR_Y - 12, x + 2, hy + 2, (150, 154, 158))
        c.rect(x, FLOOR_Y - 12, x + 1, hy + 2, (196, 200, 204))
    for y in range(FLOOR_Y - 8, hy + 2, 7):
        c.rect(hx - 8, y, hx + 9, y + 2, (140, 144, 148))
    debris(c, hx - ha - 10, hx + ha + 10, 30)


def end_wall(c, x0, x1):
    """The hall stops in a plain wall (the edge of the screen): a shadowed strip."""
    c.rect(x0, CEIL + 2, x1, FLOOR_Y, WHITE_D)


def double_door(c, cx, half=24):
    """The lounge's double doors (Martin): two honey-oak leaves in one maroon frame, a mullion between,
    a narrow glass panel and a lever on each, the same inside and out."""
    x0, x1 = cx - half, cx + half
    c.rect(x0 - 3, DT - 6, x1 + 3, FLOOR_Y, BLUE)
    c.rect(x0 - 3, DT - 6, x1 + 3, DT - 5, BLUE_L)
    c.rect(x1 + 2, DT - 6, x1 + 3, FLOOR_Y, BLUE_D)
    th.wood_leaf(c, x0, cx - 1, top=DT - 3, bottom=FLOOR_Y, k=0.95)
    th.wood_leaf(c, cx + 1, x1, top=DT - 3, bottom=FLOOR_Y, k=0.9)
    c.rect(cx - 1, DT - 3, cx + 1, FLOOR_Y, BLUE_D)                  # where the leaves meet
    for gx in (x0 + 6, cx + 7):                                     # a narrow wired window in each
        c.rect(gx, DT + 4, gx + 6, DT + 24, (34, 38, 40))
        c.rect(gx, DT + 4, gx + 6, DT + 5, (110, 120, 124))
        for gy in range(DT + 7, DT + 24, 4):
            c.px(gx + 3, gy, (80, 88, 92))
    c.rect(cx - 6, DT + 30, cx - 4, DT + 36, (176, 178, 180))         # levers
    c.rect(cx + 4, DT + 30, cx + 6, DT + 36, (176, 178, 180))
    c.rect(x0 + 2, FLOOR_Y - 8, cx - 3, FLOOR_Y - 2, (150, 140, 120))  # kick plates
    c.rect(cx + 3, FLOOR_Y - 8, x1 - 2, FLOOR_Y - 2, (150, 140, 120))


def hall3():
    W = W3
    trim(MAROON)
    c = Canvas(W, 3033)
    light = np.full((H, W), 0.72, np.float32)
    ceiling(c, light, vents=[60 + k * 150 for k in range(W3 // 150)])
    wall(c)
    carpet(c)
    for px in PILLARS3:
        pillar(c, px)
    door(c, MARTIN3, "shut")
    for (dx, dy, col) in ((-8, 70, (240, 220, 90)), (-3, 74, (120, 200, 230)), (2, 69, (240, 140, 170))):
        c.rect(MARTIN3 + dx, dy, MARTIN3 + dx + 4, dy + 4, col)  # Martin's door: sticky notes
    for i, cx in enumerate(RUBBLE_DOORS3):
        rubble_door(c, cx, i)
    double_door(c, LOUNGE3)                                       # the lounge (same doors as inside)
    for g in range(SETS3):
        fire_alarm(c, OFF3 + 160 + g * SET_W3, 40)
    fire_alarm(c, OFF3 + 500 + SH3, 40)
    exit_sign(c, OFF3 + 300, CEIL + 8)
    elevator(c, ELEV3)
    hatch(c)
    # left of Martin's door the hall caves in too: rubble floor to ceiling, the ceiling broken open above it
    LR = OFF3 - 2
    hole_up(c, 0, LR - 6)
    c.rect(0, CEIL + 2, LR, FLOOR_Y, (34, 32, 32))
    th.heap(c, -30, LR + 14, CEIL - 2, FLOOR_Y + 14, 60, ["wall", "wall", "tile", "concrete", "carpet", "pillar", "wood"])
    th.dust(c, LR + 20, FLOOR_Y + 16, 50, 14)
    debris(c, 0, W, 240)
    yy, xx = np.mgrid[0:H, 0:W]
    light *= np.clip(0.9 + 0.1 * np.cos(xx / 140.0), 0, 1.2)
    light[:, :6] *= 0.8
    light[:, -6:] *= 0.8
    finish(c, light, "bg_dorm3_hall.png")
    bg = Image.open(OUT / "bg_dorm3_hall.png").convert("RGBA")
    hx, hy, ha, hb = HATCH3
    bg.crop((hx - ha - 6, HATCH_LIP, hx + ha + 6, H)).save(OUT / "dorm3_hatch_front.png")   # the near lip
    trim(BLUES)


def girls_hall3():
    """The girls' side of the 3rd floor, past the right edge of the boys' hall (Martin, 2026-12-26): the same
    hall with a red carpet, one door (the empty room, the easter egg), then rubble wall to wall."""
    W = GIRLS_W3
    trim(MAROON)
    c = Canvas(W, 3035)
    light = np.full((H, W), 0.72, np.float32)
    ceiling(c, light, vents=[60, 200])
    wall(c)
    for x in range(W):                                             # the red carpet
        for y in range(FLOOR_Y, H):
            c.px(x, y, _shade((130, 46, 50), 0.88 + 0.14 * noise(x, y, 9)))
    pillar(c, 70)
    fire_alarm(c, 40, 40)
    door(c, GIRLS_DOOR3, "shut")
    c.rect(GIRLS_DOOR3 + 26, 50, GIRLS_DOOR3 + 42, 70, (236, 232, 222))   # a blank notice
    hole_up(c, RUBBLE3 + 6, W)
    c.rect(RUBBLE3, CEIL + 2, W, FLOOR_Y, (34, 32, 32))
    th.heap(c, RUBBLE3 - 14, W + 30, CEIL - 2, FLOOR_Y + 14, 60, ["wall", "wall", "tile", "concrete", "carpet", "pillar", "wood"])
    th.dust(c, RUBBLE3 - 20, FLOOR_Y + 16, 50, 14)
    debris(c, 0, W, 90)
    yy, xx = np.mgrid[0:H, 0:W]
    light *= np.clip(0.9 + 0.1 * np.cos(xx / 140.0), 0, 1.2)
    finish(c, light, "bg_dorm3_girls.png")
    trim(BLUES)


def pit_room():
    """The room on the 3rd floor the hidden ladder comes up into: the floor's back half gone into a dark
    pit, the top of the ladder sticking up out of it. White walls, the hall carpet."""
    trim(MAROON)
    c = Canvas(RW, 3034)
    r = c.rnd
    light = np.full((H, RW), 0.7, np.float32)
    room_shell(c, WHITE, lambda x, y: _shade(CARPET, 0.9 + 0.14 * noise(x, y, 9)), light)
    # the pit: a ragged black hole across the floor, its far lip against the wall
    for x in range(110, 236):
        lip = FLOOR_Y + 2 + int(3 * np.sin(x * 0.3) + noise(x, 1, 2) * 3)
        far = FLOOR_Y + 20 + int(6 * np.sin(x * 0.12) + noise(x, 2, 5) * 4) - (8 if x < 130 or x > 220 else 0)
        for y in range(lip, max(lip, far)):
            c.px(x, y, (12, 10, 10) if y > lip + 1 else (80, 64, 58))
        c.px(x, max(lip, far), (150, 124, 112))                     # the near torn edge, lit
    # the ladder's top, poking up out of the pit
    for x in (164, 179):
        c.rect(x, FLOOR_Y - 18, x + 2, FLOOR_Y + 16, (150, 154, 158))
        c.rect(x, FLOOR_Y - 18, x + 1, FLOOR_Y + 16, (196, 200, 204))
    for y in range(FLOOR_Y - 14, FLOOR_Y + 14, 8):
        c.rect(164, y, 181, y + 2, (140, 144, 148))
    # things fallen in: a chair at the edge, cables
    c.rect(214, 98, 230, 100, (80, 60, 44))
    c.rect(214, 100, 216, FLOOR_Y + 2, (70, 54, 40))
    c.line(100, 80, 126, FLOOR_Y + 4, (30, 30, 30))
    debris(c, 60, 250, 60)
    finish(c, light, "bg_pit_room.png")
    trim(BLUES)


def empty_room():
    """The room on the girls' side past the elevator (Martin, 2026-12-26): completely empty, unfurnished,
    just bare walls and the giant end window, and at the far end one desk with a single sheet of
    paper on it (the close-up: tools/build_never_paper.py)."""
    trim(MAROON)
    c = Canvas(DRW, 1226)
    light = np.full((H, DRW), 0.72, np.float32)
    room_shell(c, CREAM, vinyl, light, hall_door=False)
    decay(c, light)
    # no bathroom door: just bare wall (Martin); the way out is the cut-off left edge
    # bare walls: pale squares where posters were
    for (x0, y0, w, h) in ((120, 44, 16, 22), (150, 50, 12, 16), (196, 40, 22, 14)):
        c.rect(x0, y0, x0 + w, y0 + h, _shade(CREAM, 1.05))
        c.px(x0 + 1, y0 + 1, (150, 146, 140))                       # a tack hole
        c.px(x0 + w - 2, y0 + 1, (150, 146, 140))
    end_window(c, light)
    desk(c, 236, 272)                                              # the one desk, by the window
    finish(c, light, "bg_empty_room.png")
    # the sheet of paper on the desk top, drawn over the finished picture so the sun doesn't wash it out
    im = Image.open(OUT / "bg_empty_room.png").convert("RGB")
    px = im.load()
    def put(x0, y0, x1, y1, col):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                px[x, y] = col
    put(241, 82, 258, 82, (96, 88, 80))                          # its far edge
    put(241, 83, 258, 84, (255, 255, 255))                       # the sheet, lying on the desk top
    put(257, 81, 259, 81, (255, 255, 255))                       # its corner curling up
    put(260, 81, 260, 82, (96, 88, 80))
    put(240, 83, 240, 84, (96, 88, 80))
    for x in range(243, 256, 2):                                 # the writing, from here just scratches
        px[x, 83] = (30, 30, 40)
    put(241, 85, 258, 85, (110, 86, 54))                         # its shadow on the desk's edge
    im.save(OUT / "bg_empty_room.png")
    trim(BLUES)


# ------------------------------------------------------------------ the 3rd floor lounge (the printer, the mecha fights)
LW3 = 480                                      # two screens wide: 1920 level px
LOUNGE_WALL = (222, 214, 192)                  # Martin's lounge photo: warm cream walls
TABLE, TABLE_L, TABLE_D = (64, 66, 72), (92, 94, 102), (36, 36, 40)   # the dark grey curved tables
CHROME = (168, 172, 178)
PRINTER3 = 402                                 # the printer, where the spell came out
PRINTER_CROP3 = (PRINTER3 + 2, 64, PRINTER3 + 29, 96)   # what changes once the paper's taken


def snack(c, x, y, r):
    """One piece of party junk on a table or the floor: chip bags, candy, a box, a bottle, a wrapper."""
    kind = r.choice(("bag", "bag", "bag", "candy", "candy", "box", "bottle", "wrapper", "cup", "soda", "sack"))
    col = r.choice(((220, 60, 50), (240, 200, 60), (60, 140, 220), (70, 170, 80), (230, 120, 40),
                    (150, 60, 160), (240, 240, 236)))
    if kind == "bag":
        w, h = r.randint(6, 10), r.randint(7, 10)
        c.rect(x, y - h, x + w, y, col)
        c.px(x, y - h, _shade(col, 0.8))                         # a crimped corner
        c.rect(x, y - h, x + w, y - h + 1, _shade(col, 1.25))
        c.rect(x + 1, y - h // 2 - 1, x + w - 1, y - h // 2 + 1, (250, 246, 230))   # the label
        c.rect(x + w - 1, y - h, x + w, y, _shade(col, 0.6))
    elif kind == "candy":
        c.rect(x, y - 2, x + 3, y, col)
        c.px(x - 1, y - 1, _shade(col, 0.8))
        c.px(x + 3, y - 1, _shade(col, 0.8))
    elif kind == "box":
        w, h = r.randint(6, 9), r.randint(11, 17)
        c.rect(x, y - h, x + w, y, col)
        c.rect(x + w - 1, y - h, x + w, y, _shade(col, 0.6))
        c.rect(x + 1, y - h + 2, x + w - 2, y - h + 5, (250, 220, 120))
    elif kind == "bottle":
        c.rect(x, y - 9, x + 3, y, (70, 40, 24))
        c.rect(x + 1, y - 12, x + 2, y - 9, (70, 40, 24))
        c.rect(x, y - 6, x + 3, y - 4, (230, 220, 200))
        c.px(x, y - 8, (150, 110, 80))
    elif kind == "wrapper":
        c.rect(x, y - 1, x + 4, y, col)
        c.px(x + 1, y - 2, (240, 240, 236))
    elif kind == "soda":                                          # a two-liter
        c.rect(x, y - 14, x + 4, y, (40, 30, 26))
        c.rect(x + 1, y - 17, x + 3, y - 14, (40, 30, 26))
        c.rect(x + 1, y - 18, x + 3, y - 17, col)
        c.rect(x, y - 9, x + 4, y - 6, col)
        c.px(x, y - 13, (110, 90, 80))
    elif kind == "sack":                                          # a white plastic grocery bag, slumped
        c.rect(x, y - 7, x + 11, y, (232, 232, 228))
        c.rect(x + 2, y - 10, x + 9, y - 7, (232, 232, 228))
        c.rect(x + 1, y - 2, x + 11, y, (196, 196, 192))
        c.px(x + 3, y - 11, (232, 232, 228))
        c.px(x + 8, y - 11, (232, 232, 228))
    else:
        c.rect(x, y - 6, x + 5, y, (236, 236, 232))
        c.rect(x, y - 6, x + 5, y - 5, (200, 60, 60))


def lounge_table(c, x0, x1, top, r, n_snacks=14):
    """A long dark grey table, its front edge bowed (the curved ones in the photo), chrome legs on casters."""
    c.rect(x0, top, x1, top + 3, TABLE)
    c.rect(x0, top, x1, top + 1, TABLE_L)
    mid = (x0 + x1) / 2
    for x in range(x0, x1):                                      # the curved front edge sags in the middle
        bow = int(round(2 * (1 - ((x - mid) / ((x1 - x0) / 2)) ** 2)))
        c.rect(x, top + 3, x + 1, top + 4 + bow, TABLE_D)
        if noise(x, top, 61) < 0.12:                             # scratches on the top
            c.px(x, top + 1, (120, 122, 128))
    for lx in (x0 + 3, x1 - 5):
        c.rect(lx, top + 4, lx + 2, FLOOR_Y + 8, CHROME)
        c.rect(lx + 1, top + 4, lx + 2, FLOOR_Y + 8, (120, 124, 130))
        c.rect(lx - 2, FLOOR_Y + 8, lx + 4, FLOOR_Y + 9, (110, 114, 120))
        c.rect(lx - 2, FLOOR_Y + 9, lx, FLOOR_Y + 11, (30, 30, 32))      # casters
        c.rect(lx + 2, FLOOR_Y + 9, lx + 4, FLOOR_Y + 11, (30, 30, 32))
    c.rect(x0 + 5, top + 14, x1 - 5, top + 15, (110, 114, 120))     # the crossbar
    for _ in range(n_snacks):
        snack(c, r.randint(x0 + 2, x1 - 9), top, r)


def black_chair(c, x, tipped=False):
    """A black plastic stacking chair on chrome legs."""
    if tipped:                                                   # knocked over on its back
        c.rect(x, FLOOR_Y + 12, x + 16, FLOOR_Y + 16, (28, 28, 30))
        c.rect(x + 12, FLOOR_Y + 2, x + 15, FLOOR_Y + 13, (28, 28, 30))
        c.rect(x + 2, FLOOR_Y + 8, x + 12, FLOOR_Y + 9, CHROME)
        return
    c.rect(x, 98, x + 12, 101, (28, 28, 30))
    c.rect(x + 9, 82, x + 12, 99, (28, 28, 30))
    c.rect(x + 9, 82, x + 10, 99, (54, 54, 58))
    c.rect(x + 1, 101, x + 2, FLOOR_Y + 6, CHROME)
    c.rect(x + 10, 101, x + 11, FLOOR_Y + 6, CHROME)


def printer(c, x, paper=True):
    """The lounge's big office printer on its stand: a beige box, a dark paper tray, a little lit screen,
    and one sheet sitting in the output tray (the Memory Unlock spell)."""
    c.rect(x, 92, x + 30, FLOOR_Y + 4, (90, 90, 94))             # the stand, a cabinet
    c.rect(x, 92, x + 30, 93, (120, 120, 126))
    c.rect(x + 29, 92, x + 30, FLOOR_Y + 4, (60, 60, 64))
    c.rect(x + 2, 98, x + 28, 99, (60, 60, 64))
    c.rect(x + 2, 104, x + 28, 105, (60, 60, 64))
    c.rect(x + 2, 64, x + 28, 92, (214, 210, 198))               # the printer body
    c.rect(x + 2, 64, x + 28, 66, (232, 228, 216))
    c.rect(x + 27, 64, x + 28, 92, (170, 166, 154))
    c.rect(x + 4, 84, x + 26, 90, (80, 80, 84))                  # paper drawer
    c.rect(x + 13, 86, x + 17, 87, (170, 170, 170))
    c.rect(x + 4, 70, x + 18, 76, (60, 60, 64))                  # the output slot, dark
    # the one sheet (the spell), hanging straight down out of the slot over the front (Martin);
    # paper=False: the slot empty, for once it's taken (lounge3_printer_empty.png)
    if paper:
        c.rect(x + 5, 72, x + 17, 93, (250, 250, 248))
        c.rect(x + 5, 72, x + 17, 74, (226, 226, 220))                # where it comes out of the slot
        c.rect(x + 16, 74, x + 17, 93, (204, 204, 198))               # its shaded edge
        c.rect(x + 5, 93, x + 17, 94, (60, 60, 64))                   # its shadow on the stand
        for ly in range(77, 91, 2):                                   # lines of print
            c.rect(x + 7, ly, x + 7 + (9 if ly % 4 else 6), ly + 1, (70, 70, 80))
    c.rect(x + 20, 68, x + 26, 72, (30, 50, 40))                 # the little screen, still lit
    c.rect(x + 21, 69, x + 25, 70, (120, 220, 150))
    c.px(x + 22, 73, (90, 230, 90))                              # the ready light
    c.px(x + 24, 73, (230, 160, 60))



def table_button(name, cx=453, top=78):
    """The big red button on the round table right of the printer (Martin): a heavy industrial
    emergency stop, not a toy. A gunmetal housing bolted to the table, a hazard-striped band, a chrome
    collar and a wide red mushroom head, worn and scuffed, its cable running off the back of the table.
    Painted onto the finished picture (pixel by pixel) so the light pass and the palette cut keep its red."""
    im = Image.open(OUT / name).convert("RGB")
    px = im.load()
    K = {
        "k": (18, 18, 20),    # outline
        "g": (58, 60, 66),    # housing
        "G": (84, 88, 96),    # housing lit edge
        "d": (40, 42, 46),    # housing shade
        "y": (196, 160, 40),  # hazard yellow (dulled)
        "b": (30, 28, 26),    # hazard black
        "c": (150, 154, 160), # collar chrome
        "C": (196, 200, 206), # collar highlight
        "r": (150, 22, 24),   # red body
        "R": (186, 34, 32),   # red lit
        "h": (214, 76, 66),   # red highlight
        "s": (96, 14, 18),    # red shade
        "w": (232, 150, 140), # specular
        "o": (110, 106, 100), # bolt
    }
    rows = [
        "......kkkkkkkk......",
        "....kkhwwRRRRrrk....",
        "...khwhRRRRRRrrrk...",
        "..khhRRRRRRRRrrrsk..",
        "..kRRRRRRRrrrrrssk..",
        "..ksrrrrrrrrrrsssk..",
        "...kssssssssssssk...",
        "....kCCCccccccck....",
        "....kcccccccccdk....",
        ".kkkkkkkkkkkkkkkkkk.",
        ".kGGGGGGGGGGGGGGGgk.",
        ".kgybbyybbyybbyybdk.",
        ".kgbyybbyybbyybbydk.",
        ".kgoggggggggggggodk.",
        ".kgggggggggggggggdk.",
        "kkkkkkkkkkkkkkkkkkkk",
    ]
    x0, y0 = cx - len(rows[0]) // 2, top - len(rows)
    for yy, row in enumerate(rows):
        for xx, ch in enumerate(row):
            if ch != ".":
                px[x0 + xx, y0 + yy] = K[ch]
    for xx in range(x0 + 1, x0 + len(rows[0]) - 1):            # its shadow on the table top
        px[xx, top] = (30, 30, 34)
    # the cable, out the back right, over the table edge and down the post to the floor
    cx1 = x0 + len(rows[0])
    for xx in range(cx1, cx1 + 4):
        px[xx, top - 3] = (22, 22, 24)
    for yy in range(top - 3, top + 4):
        px[cx1 + 4, yy] = (22, 22, 24)
    for yy in range(top + 4, FLOOR_Y + 9):
        px[cx1 + 4, yy] = (22, 22, 24)
    for xx in range(cx1 + 4, cx1 + 11):                          # lying on the carpet, curling away
        px[xx, FLOOR_Y + 9 + (1 if xx > cx1 + 7 else 0)] = (22, 22, 24)
    im.save(OUT / name)


def lounge3(paper=True):
    """The 3rd floor lounge behind the hall's double doors (Martin, 2026-12-26), from his lounge photo:
    warm cream walls, maroon frames on oak doors, a whiteboard, brown carpet, the long dark grey curved
    tables buried in party snacks, black chairs. No banner (Martin). The printer stands on the right with
    the spell in its tray. This is where the mecha fights happen, so the middle of the floor is open, the
    tables shoved back. The way out is the cut-off left edge, like the dorm rooms."""
    trim(MAROON)
    W = LW3
    c = Canvas(W, 4417)
    r = c.rnd
    light = np.full((H, W), 0.8, np.float32)
    ceiling(c, light, vents=[96, 330])
    for x in range(W):
        for y in range(CEIL + 2, FLOOR_Y - 4):
            c.px(x, y, _shade(LOUNGE_WALL, 0.94 + 0.08 * noise(x, y, 2)))
    c.rect(0, FLOOR_Y - 4, W, FLOOR_Y, (88, 36, 40))              # maroon rubber baseboard (the photo)
    c.rect(0, FLOOR_Y - 4, W, FLOOR_Y - 3, (120, 56, 60))
    carpet(c)
    for (fx0, fx1) in ((150, 190), (390, 430)):                   # the fluorescent panels, the light under them
        c.rect(fx0, 1, fx1, 7, (244, 244, 236))
        c.rect(fx0, 6, fx1, 7, (200, 200, 190))
    decay(c, light)
    # the wall comes forward on the left (the corner in the photo): a shadowed return
    c.rect(0, CEIL + 2, 10, FLOOR_Y, _shade(LOUNGE_WALL, 0.8))
    # the whiteboard, wiped half clean, grey ghosts of old writing
    c.rect(20, 34, 74, 76, (150, 154, 160))
    c.rect(22, 36, 72, 74, (236, 238, 236))
    for _ in range(40):
        gx, gy = r.randint(24, 66), r.randint(38, 70)
        c.rect(gx, gy, gx + r.randint(2, 6), gy + 1, (200, 204, 206))
    c.rect(22, 74, 72, 76, (130, 134, 140))                      # the marker ledge
    c.rect(30, 73, 36, 74, (40, 80, 200))
    c.rect(40, 73, 45, 74, (200, 40, 40))
    double_door(c, LW3 // 2)                                         # the double doors (Martin), like the hall side
    # thermostat, fire alarm strobe, a light switch, an outlet (the photo)
    c.rect(198, 68, 204, 76, (232, 228, 220))
    c.rect(199, 70, 203, 72, (120, 124, 120))
    fire_alarm(c, 330, 34)
    c.rect(272, 72, 275, 77, (236, 232, 224))
    c.rect(190, 100, 193, 104, (236, 232, 224))
    # posters' pale squares and tape where the banner hung once (no banner: Martin)
    c.rect(134, 36, 178, 64, (120, 84, 52))                       # a cork board, flyers curling off it
    c.rect(136, 38, 176, 62, (176, 132, 84))
    for (fx, fy, fw, fh, fc) in ((139, 40, 9, 12, (240, 236, 220)), (151, 41, 10, 8, (250, 220, 120)),
                                 (163, 39, 10, 13, (170, 210, 240)), (144, 53, 12, 8, (240, 170, 180)),
                                 (160, 54, 9, 7, (240, 236, 220))):
        c.rect(fx, fy, fx + fw, fy + fh, fc)
        c.px(fx + fw // 2, fy, (200, 40, 40))
        for ly in range(fy + 3, fy + fh - 1, 2):
            c.rect(fx + 1, ly, fx + fw - 2, ly + 1, _shade(fc, 0.8))
    for (px0, py0, w, h) in ((356, 38, 22, 28),):
        c.rect(px0, py0, px0 + w, py0 + h, _shade(LOUNGE_WALL, 1.05))
        c.rect(px0, py0, px0 + 2, py0 + 1, (220, 210, 170))
        c.rect(px0 + w - 2, py0, px0 + w, py0 + 1, (220, 210, 170))
    # the tall round grey table on the right (the photo), and the printer past it
    c.rect(436, 78, 470, 81, TABLE)
    c.rect(436, 78, 470, 79, TABLE_L)
    c.rect(452, 81, 455, FLOOR_Y + 6, (40, 40, 44))
    c.rect(444, FLOOR_Y + 6, 463, FLOOR_Y + 8, (40, 40, 44))
    printer(c, PRINTER3, paper)
    # the long curved tables, shoved back to the walls, buried in snacks (the photo), chairs about
    lounge_table(c, 16, 92, 100, r, 0)
    lounge_table(c, 330, 386, 100, r, 0)
    black_chair(c, 150)
    black_chair(c, 200, tipped=True)
    black_chair(c, 372, tipped=True)
    for _ in range(18):                                           # scorch marks and dents from the fights
        sx, sy = r.randint(120, 380), r.randint(FLOOR_Y + 12, H - 6)
        for k in range(r.randint(6, 18)):
            c.px(sx + r.randint(-4, 4), sy + r.randint(-2, 2), (60, 44, 38))
    debris(c, 0, W, 60)
    yy, xx = np.mgrid[0:H, 0:W]
    for fc in (170, 410):                                         # pools of light under the panels
        light += 0.16 * np.exp(-((xx - fc) / 70.0) ** 2)
    light[:, :10] *= 0.8
    if paper:
        finish(c, light, "bg_lounge3.png")
        table_button("bg_lounge3.png")
        trim(BLUES)
        lounge3(paper=False)
        return
    finish(c, light, "bg_lounge3_nopaper.png")                    # scratch: only the printer is kept
    bg = Image.open(OUT / "bg_lounge3_nopaper.png").convert("RGBA")
    bg.crop(PRINTER_CROP3).save(OUT / "lounge3_printer_empty.png")
    (OUT / "bg_lounge3_nopaper.png").unlink()
    (OUT / "source" / "lounge3_nopaper_src.png").rename(OUT / "source" / "lounge3_printer_empty_src.png")
    trim(BLUES)


if __name__ == "__main__":
    lobby()
    hall2()
    pickle_room()
    white_room()
    martin_room()
    hall3()
    girls_hall3()
    pit_room()
    empty_room()
    lounge3()
