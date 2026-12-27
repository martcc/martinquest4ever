"""THE HALLWAY past the blue double doors (Martin, 2026-12-24): the first floor of the teacher rooms.
Martin's photo and his walk-along video (IMG_1969): the camera faces the wall side-on, like every GSSM
room. Pale blue walls, a navy baseboard, tall wood doors set in thick navy steel frames, a white glossy
tile floor with a navy band running along the wall and navy stripes crossing it, drop ceiling with
panel lights, a map poster and paper notices on the walls. Classrooms on both sides in the real school;
here only the far side shows. Four doors:
  1  buried: the ceiling came down in front of it                       (not accessible)
  2  Godwin's room, hanging open                                        -> godwin_class
  3  caved in: the frame buckled under a fallen beam, the door crushed  (not accessible)
  4  Mrs. Bunn's room, the last one                                     -> bunn_room
At the end of the hallway a flight of stairs going straight back, away from the camera (normal to x),
seen through a wide opening in the back wall (ray-cast in one-point perspective), and past it the end
wall of the hall turning toward us. On the left, the inside of the decayed blue double doors back to
the blue room. Decayed like the rest of the school; the rubble is made of the hall's own materials
(blue-painted drywall, ceiling tiles in their bent grid, white floor tile with navy stripe, wood, the
navy steel frames, concrete) plus dirt. No people, no text anywhere.

Draws assets/gssm/bg_teacher_hall.png, 640 x 150, shown 4x (level x = bg x * 4). Party ~52 px tall,
feet at y 134, back wall meets the floor at y 112. Things in data/gssm_level.json line up with it:
  way back to the blue room: E at the cut-off left edge, door 1 112, Godwin 216, door 3 320, Mrs. Bunn 424, stairs 532.
Also writes the unscaled full-res render to assets/gssm/source/teacher_hall_src.png (before quantize).
Run from game4/:  python tools/build_teacher_hall.py
"""
from pathlib import Path
import sys
import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_blue_wing import Canvas, H, CEIL, FLOOR_Y, OUT, _shade, EARTH, STONES  # noqa: E402

W = 640
BLUE = (156, 182, 204)
BLUE_D = (128, 152, 176)
NAVY = (34, 46, 98)
NAVY_D = (22, 30, 66)
WOOD = (166, 104, 52)
WOOD_D = (120, 72, 34)
FLOOR = (226, 228, 224)
TILE, TBAR = (214, 214, 208), (176, 176, 170)
GYPSUM = (222, 218, 206)
DOORS = [112, 216, 320, 424]          # door centres (bg px)
DW, DT = 34, 46                       # door leaf width, door top (tall: ~1.3x the party, as in the video)
ST0, ST1, STT = 500, 564, 30          # the stair opening in the back wall
VX, VY = 532.0, 56.0                  # vanishing point for the stairs and the end wall
EX = 600.0                            # the hall's end wall plane (back-plane px)


def noise(x, y, s=0):
    return ((((x // 2) * 92821) ^ ((y // 3) * 68917) ^ s) % 97) / 97.0


# ------------------------------------------------------------------ rubble made of the hall itself
def mat_color(mat, u, v, w, h, seed):
    n = ((int(u) * 73856093) ^ (int(v) * 19349663) ^ seed) & 1023
    g = 0.93 + 0.12 * (n / 1023.0)
    if mat == "wall":                     # blue-painted drywall
        return _shade(BLUE if v > 1.5 else BLUE_D, g)
    if mat == "base":                     # a piece of wall with the navy baseboard on it
        return _shade(NAVY if v > h - 3 else BLUE, g)
    if mat == "tile":                     # ceiling tile in its bent grid
        if int(u) % 11 == 0 or int(v) % 11 == 0:
            return TBAR
        return _shade(TILE, g - (0.1 if n % 7 == 0 else 0))
    if mat == "floor":                    # heaved floor tile, navy stripe
        if int(u) % 9 == 0 or int(v) % 9 == 0:
            return (170, 170, 166)
        if 3 <= v < 6:
            return _shade(NAVY, g)
        return _shade(FLOOR, g)
    if mat == "wood":
        return _shade(WOOD if int(v) % 4 else WOOD_D, g)
    if mat == "steel":                    # the navy door frames / a beam
        return _shade(NAVY if v > 1 else (70, 84, 140), g)
    if mat == "shadow":
        return (40, 40, 44)
    if mat == "concrete":
        return _shade((136, 134, 128), g * (0.88 if n % 5 == 0 else 1.0))
    return _shade((120, 120, 118), g)


def slab(c, cx, cy, w, h, ang, mat, k=1.0, mask=None, jag=1.0):
    r = c.rnd
    seed = r.randrange(1 << 20)
    ca, sa = np.cos(ang), np.sin(ang)
    R = int(np.hypot(w, h) / 2) + 3
    edge = [r.uniform(0, jag) for _ in range(64)]
    for y in range(int(cy) - R, int(cy) + R + 1):
        for x in range(int(cx) - R, int(cx) + R + 1):
            if not (0 <= x < c.W and 0 <= y < H) or (mask is not None and not mask(x, y)):
                continue
            dx, dy = x - cx, y - cy
            u, v = dx * ca + dy * sa + w / 2, -dx * sa + dy * ca + h / 2
            bu, bv = edge[int(v * 3) % 64], edge[int(u * 3 + 17) % 64]
            if not (bu <= u < w - edge[int(v * 5 + 9) % 64] and bv <= v < h - edge[int(u * 5 + 31) % 64]):
                continue
            col = mat_color(mat, u, v, w, h, seed)
            near = min(u - bu, v - bv, w - u, h - v)
            if mat in ("wall", "base") and near < 0.8:
                col = GYPSUM                                  # snapped drywall: the white core
            elif v - bv < 1.0:
                col = _shade(col, 1.16)
            elif h - v < 1.4:
                col = _shade(col, 0.55)
            c.px(x, y, _shade(col, k))


def heap(c, x0, x1, peak_y, bottom, n, mats, seed_dirt=True):
    """A rubble heap between x0 and x1, a rounded top peaking at peak_y, packed in dirt."""
    r = c.rnd
    mid, half = (x0 + x1) / 2, (x1 - x0) / 2
    top = lambda x: bottom - (bottom - peak_y) * max(0.0, 1 - abs((x - mid) / half) ** 2.2) ** 0.55 + 2 * np.sin(x * 0.7)
    if seed_dirt:
        for x in range(int(x0), int(x1)):
            for y in range(max(0, int(top(x))), bottom):
                d = noise(x, y, 5)
                col = EARTH[int(d * len(EARTH)) % len(EARTH)] if d > 0.72 else ((150, 148, 142) if d > 0.4 else (122, 120, 114))
                c.px(x, y, _shade(col, 0.82 + 0.15 * d))
    mk = lambda x, y: x0 - 1 <= x <= x1 + 1 and y >= top(x) - 3 and y < bottom + 2
    pts = []
    for _ in range(n):
        x = r.uniform(x0 + 3, x1 - 3)
        pts.append((r.uniform(top(x), bottom), x))
    pts.sort()
    for y, x in pts:
        slab(c, x, y, r.randint(9, 20), r.randint(4, 9), r.uniform(-0.7, 0.7), r.choice(mats),
             0.95 - 0.25 * max(0.0, (bottom - y) / 60), mk)


# ------------------------------------------------------------------ pieces of the hall
def door_frame(c, cx, open_=0, closed=True):
    x0, x1 = cx - DW // 2, cx + DW // 2
    c.rect(x0 - 4, DT - 4, x1 + 4, FLOOR_Y, NAVY)                    # thick navy steel frame
    c.rect(x0 - 4, DT - 4, x1 + 4, DT - 3, (70, 84, 140))
    c.rect(x0 - 4, DT - 4, x0 - 3, FLOOR_Y, (60, 74, 130))
    c.rect(x1 + 3, DT - 4, x1 + 4, FLOOR_Y, NAVY_D)
    c.rect(x0 - 1, DT - 1, x1 + 1, FLOOR_Y, NAVY_D)                  # the recess
    return x0, x1


def wood_leaf(c, x0, x1, top=DT, bottom=FLOOR_Y, k=1.0):
    r = c.rnd
    c.rect(x0, top, x1, bottom, _shade(WOOD, k))
    for y in range(top, bottom):                                      # grain
        for i in range(3):
            gx = x0 + 2 + ((y * 5 + i * 37) // 3) % max(1, x1 - x0 - 4)
            if (y + i * 7) % 5:
                c.px(gx, y, _shade(WOOD_D, k * 1.05))
    c.rect(x0, top, x1, top + 1, _shade((196, 134, 76), k))
    c.rect(x1 - 1, top, x1, bottom, _shade(WOOD_D, k * 0.8))
    for _ in range(40):                                               # scuffs, water stains near the bottom
        x, y = r.randint(x0, x1 - 2), r.randint(bottom - 16, bottom - 1)
        c.px(x, y, _shade((96, 66, 40), k))


def handle(c, x, y):
    c.rect(x, y, x + 2, y + 5, (176, 178, 180))                      # lever handle and plate
    c.rect(x - 3, y + 1, x + 2, y + 2, (200, 202, 204))


def plaque(c, x, y):                                                 # room sign, no text: navy with a pale blob
    c.rect(x, y, x + 7, y + 6, NAVY)
    c.rect(x + 2, y + 2, x + 5, y + 4, (190, 200, 214))


def papers(c, x, y, cols):
    for i, col in enumerate(cols):
        px, py = x + i * 7 + (i % 2), y + (i % 2) * 3
        c.rect(px, py, px + 6, py + 8, col)
        for ly in range(py + 2, py + 7, 2):                           # scribbles, not letters
            c.rect(px + 1, ly, px + 4 + (ly % 2), ly + 1, _shade(col, 0.72))
        c.px(px + 3, py, (200, 60, 60))                               # tack


# ------------------------------------------------------------------ the stairs, ray-cast into the opening
def stairs(c, light):
    RISE, Z0, DZ, N, ZB = 6.5, 1.06, 0.085, 11, 2.7
    BF = float(FLOOR_Y)
    ground = lambda z: BF if z < Z0 else BF - RISE * min(N, int((z - Z0) / DZ) + 1)
    ceil_ = lambda z: STT - 46.0 * max(0.0, z - 1.25)
    line = lambda z: BF - RISE * (z - Z0) / DZ                         # the pitch of the flight
    WALL_S = (118, 142, 166)
    for x in range(ST0, ST1):
        for y in range(STT, FLOOR_Y + 1):
            z, prev_below = 1.0, True
            hit, hz = None, ZB
            while z < ZB:
                px, py = VX + (x - VX) * z, VY + (y - VY) * z
                if px < ST0 or px >= ST1:
                    hit, hz = ("lwall" if px < ST0 else "rwall"), z
                    break
                if py >= ground(z):
                    tread = ground(z - 0.006) == ground(z) or z < Z0 + 0.001
                    hit, hz = ("tread" if tread else "riser"), z
                    break
                if py <= ceil_(z):
                    hit, hz = "ceil", z
                    break
                z += 0.006
            if hit is None:
                hit = "back"
            px, py = VX + (x - VX) * hz, VY + (y - VY) * hz
            fade = max(0.22, 1.35 - 0.6 * hz)                         # darker the farther up
            if hit in ("lwall", "rwall"):
                col = _shade(WALL_S, 0.9 + 0.08 * noise(x, y) - (0.12 if hit == "rwall" else 0))
                if hz > Z0 - 0.04 and abs(py - (line(hz) - 20)) < 1.3 * hz:  # handrail along the wall
                    col = (150, 156, 164)
                elif abs(py - (ground(hz) - 3)) < 1.2 * hz:            # a navy stringer along the steps
                    col = NAVY
            elif hit == "tread":
                col = _shade((196, 196, 190), 0.95 + 0.08 * noise(x, y, 3))
                if hz > Z0 and ((hz - Z0) % DZ) < 0.012:
                    col = (70, 72, 76)                                 # the dark nosing strip
            elif hit == "riser":
                col = _shade((168, 168, 162), 0.92)
            elif hit == "ceil":
                col = (150, 154, 156)
            else:
                col = (60, 66, 76)                                     # the landing wall up top
            c.px(x, y, _shade(col, fade))
            light[y, x] = 1.0
    # grit and a few chunks on the steps, the opening's navy frame
    r = c.rnd
    for _ in range(40):
        x, y = r.randint(ST0 + 4, ST1 - 4), r.randint(FLOOR_Y - 40, FLOOR_Y - 1)
        if tuple(c.img[y, x]) != (0, 0, 0):
            c.rect(x, y, x + r.randint(1, 3), y + 1, r.choice([(110, 106, 98), (90, 70, 50), (160, 160, 154)]))
    c.rect(ST0 - 4, STT - 4, ST1 + 4, STT, NAVY)
    c.rect(ST0 - 4, STT - 4, ST0, FLOOR_Y, NAVY)
    c.rect(ST1, STT - 4, ST1 + 4, FLOOR_Y, NAVY)
    c.rect(ST0 - 4, STT - 4, ST1 + 4, STT - 3, (70, 84, 140))


# ------------------------------------------------------------------ the left end wall with the blue doors
LX, VXL = 72.0, 150.0                 # the end wall's plane; the vanishing point the left end is seen from


def left_end(c):
    """The hall's left end wall, facing down the hall (its normal along x), in one-point perspective
    like the right end. The decayed blue double doors back to the blue room are set in it: one leaf shut,
    paint flaking, its window smashed; the other hanging open on a broken hinge, the blue room beyond."""
    r = c.rnd
    S0, S1 = 1.12, 1.78                                   # the doors' near/far edges in depth along the wall
    SM = (S0 + S1) / 2
    for x in range(0, int(LX) + 1):
        s = (VXL - x) / (VXL - LX)
        ytop, ybot = VY + (CEIL + 3 - VY) * s, VY + (FLOOR_Y - VY) * s
        ytile = VY + (10 - VY) * s
        for y in range(0, H):
            py = VY + (y - VY) / s                         # height on the back-wall scale
            if y < ytile:
                col = _shade(TILE, 0.88)
            elif y < ytop:
                col = _shade((132, 156, 178), 0.9)
            elif y >= ybot:
                continue                                    # floor stays as drawn
            elif y >= ybot - 4 * s:
                col = NAVY
            else:
                col = _shade(BLUE_D, 0.93 + 0.07 * noise(x, y))
                frame = (S0 - 0.05 <= s <= S1 + 0.05) and DT - 4 <= py
                inside = S0 <= s <= S1 and py >= DT
                if frame and not inside:
                    col = (150, 154, 160)                   # steel frame
                elif inside and s < SM:                     # the shut leaf
                    col = (40, 70, 150) if noise(x, y, 9) > 0.12 else (120, 80, 56)
                    if DT + 5 <= py <= DT + 22 and S0 + 0.05 <= s <= SM - 0.05:
                        col = (36, 40, 48) if noise(x, y, 4) > 0.2 else (190, 200, 206)   # smashed window
                    if DT + 30 <= py <= DT + 32:
                        col = (190, 192, 196)               # push bar
                    if s > SM - 0.025:
                        col = (26, 46, 104)                 # the meeting edge
                elif inside:                                # the open half: the blue room beyond
                    col = (150, 176, 200)                   # the blue room's wall across the way
                    if DT + 14 <= py <= DT + 40 and s < S1 - 0.12:
                        col = (226, 228, 224)               # the end of its whiteboard
                    if py > FLOOR_Y - 10:
                        col = (32, 40, 86) if py < FLOOR_Y - 6 else (206, 204, 196)
                    if py < DT + 4:
                        col = (206, 206, 200)
            c.px(x, y, col)
    c.line(int(LX), CEIL + 3, int(LX), FLOOR_Y, (110, 132, 156))        # the corner
    # the floor in front of the end wall: plain tile, a navy band along the end wall's foot
    for x in range(0, int(LX) + 30):
        s_ = (VXL - x) / (VXL - LX)
        yb = VY + (FLOOR_Y - VY) * s_
        for y in range(max(FLOOR_Y, int(yb)), H):
            k = 0.88 + 0.12 * (y - FLOOR_Y) / (H - FLOOR_Y)
            if x < LX or y < FLOOR_Y + 5 + (x - LX) * 0 :
                pass
            if x < LX:
                c.px(x, y, _shade(FLOOR, k))
    for y in range(FLOOR_Y, H):                              # the band along the end wall, in perspective
        x_band = LX + 8 - (y - FLOOR_Y) * 0.55
        c.rect(int(x_band), y, int(x_band) + 4, y + 1, NAVY)
    for _ in range(90):                                     # grit at the sill
        x, y = r.randint(0, int(LX) + 20), r.randint(FLOOR_Y + 14, H - 1)
        c.rect(x, y, x + r.randint(1, 3), y + 1, r.choice([(150, 146, 136), (120, 116, 108), (110, 86, 60)]))


# ------------------------------------------------------------------ the two wrecked doors
def piece(c, x, y, w, h, ang, mat, k=1.0):
    """One piece of wreckage with its own shadow under it, so a pile reads as separate pieces."""
    slab(c, x + 1, y + 1.5, w, h, ang, "shadow", k)
    slab(c, x, y, w, h, ang, mat, k)


def dust(c, cx, cy, rx, ry, k=0.25):
    """Pale plaster dust settled on the floor in a wide low fan."""
    for y in range(max(FLOOR_Y, int(cy - ry)), min(H, int(cy + ry))):
        for x in range(max(0, int(cx - rx)), min(c.W, int(cx + rx))):
            d = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
            if d < 1 and noise(x, y, 11) < (1 - d) * 1.1:
                a = k * (1 - d)
                c.img[y, x] = np.clip(c.img[y, x] * (1 - a) + np.array([214, 210, 198]) * a, 0, 255)


def ceiling_panel(c, top, bot, missing):
    """A section of the drop ceiling still hanging in its bent grid: a quad from the top edge (two points)
    to the bottom edge, tiles in rows, some fallen out (the wall and door behind show, darker)."""
    (ax, ay), (bx, by) = top
    (cx, cy), (dx, dy) = bot
    for v in np.linspace(0, 1, 120):
        lx, ly = ax + (cx - ax) * v, ay + (cy - ay) * v
        rx, ry = bx + (dx - bx) * v, by + (dy - by) * v
        n = int(max(abs(rx - lx), 1) * 2)
        for u in np.linspace(0, 1, n):
            x, y = int(lx + (rx - lx) * u), int(ly + (ry - ly) * u)
            gu, gv = u * 3, v * 5                                   # 3 x 5 tiles
            if (int(gu), int(gv)) in missing:
                continue
            if min(gu % 1, 1 - gu % 1) < 0.05 or min(gv % 1, 1 - gv % 1) < 0.04:
                col = (150, 152, 152)
            else:
                col = _shade(TILE, (0.8 + 0.15 * v) * (0.94 + 0.08 * noise(x, y, 7)))
                if noise(x, y, 3) < 0.05:
                    col = (150, 136, 112)                           # water stain
            c.px(x, y, col)


def collapse_door1(c):
    r = c.rnd
    cx = DOORS[0]
    x0, x1 = cx - DW // 2 - 4, cx + DW // 2 + 4
    # the hole in the ceiling: the void, a joist and a duct, wires
    c.rect(x0 - 10, 0, x1 + 10, CEIL + 3, (24, 22, 22))
    c.rect(x0 - 10, 3, x1 + 10, 6, (70, 70, 72))                    # a joist above
    c.rect(x0 + 2, 7, x0 + 22, 12, (120, 124, 128))                 # a bent duct
    c.rect(x0 + 2, 11, x0 + 22, 12, (80, 82, 86))
    for gx in range(x0 - 6, x1 + 8, 6):                             # snapped bulkhead edge
        c.rect(gx, CEIL + 1, gx + 3, CEIL + 3 + r.randint(0, 4), (132, 156, 178))
    for wx in (x1 + 2, x1 + 6):
        c.line(wx, 6, wx + r.randint(-3, 3), 34 + r.randint(0, 10), (30, 30, 30))
    # the ceiling section, still hanging from the right, its free end down on the floor before the door
    ceiling_panel(c, ((x1 + 8, CEIL + 3), (x1 - 22, CEIL + 4)), ((x0 + 22, FLOOR_Y + 6), (x0 - 12, FLOOR_Y - 4)),
                  {(1, 1), (0, 3), (2, 2)})
    # a light fixture hanging on its wires
    c.line(x0 - 4, CEIL + 3, x0 - 8, 44, (30, 30, 30))
    c.line(x0 + 8, CEIL + 3, x0 + 10, 50, (30, 30, 30))
    for t in range(4):
        c.line(x0 - 9, 44 + t, x0 + 11, 50 + t, (196, 198, 200) if t < 3 else (120, 124, 128))
    # the pile in front: big flat pieces lying low, others leaning on the door, dark gaps between
    dust(c, cx, FLOOR_Y + 14, 52, 16)
    pts = []
    for _ in range(26):
        x = r.gauss(cx, 16)
        y = FLOOR_Y + r.uniform(-14, 14)
        pts.append((y, x))
    pts.sort()
    for y, x in pts:
        low = y > FLOOR_Y
        mat = r.choice(["tile", "tile", "tile", "wall", "base", "concrete", "floor"])
        w, h = (r.randint(12, 22), r.randint(3, 5)) if low else (r.randint(8, 16), r.randint(5, 10))
        ang = r.uniform(-0.18, 0.18) if low else r.uniform(-0.9, 0.9)
        piece(c, x, y, w, h, ang, mat, 0.95 if low else 0.82)
    for _ in range(70):                                             # crumbs and tile chips around it
        x, y = int(r.gauss(cx, 26)), r.randint(FLOOR_Y + 2, H - 6)
        c.rect(x, y, x + r.randint(1, 3), y + 1, r.choice([(200, 200, 194), (150, 150, 146), (120, 140, 160), (110, 86, 60)]))


def crushed_door3(c):
    r = c.rnd
    cx = DOORS[2]
    x0, x1 = cx - DW // 2, cx + DW // 2
    # the hole the beam came through, the header bent down by it, the leaf buckled inward under it
    c.rect(x0 - 26, 0, x0 - 4, CEIL + 3, (24, 22, 22))
    c.rect(x0 - 26, CEIL + 1, x0 - 4, CEIL + 3, (100, 120, 140))
    for y in range(DT - 4, DT + 6):                                  # bent header
        c.line(x0 - 4, y, x1 + 4, y + int((y - DT + 4) * 0.4) + 3, NAVY_D if y < DT + 2 else (36, 26, 18))
    for y in range(DT + 6, FLOOR_Y):                                 # the leaf pushed in along a crease
        crease = x0 + (y - DT) * 0.45
        c.rect(int(crease), y, x1, y + 1, _shade(WOOD, 0.62))
        c.px(int(crease), y, (220, 170, 120))
    c.rect(x0, DT + 6, x1, DT + 9, (16, 14, 14))                     # the gap the leaf tore from
    # the beam: a steel I-beam, flange light on top, web in shadow, from the ceiling to the floor
    A, B = (x0 - 22, 2), (x1 + 14, FLOOR_Y + 8)
    for t in range(9):
        col = (150, 158, 172) if t == 0 else ((92, 100, 116) if t < 2 else ((58, 62, 74) if t < 7 else (34, 36, 44)))
        c.line(A[0] + t, A[1], B[0] + t, B[1], col)
    for k in range(6):                                               # rust and rivets on it
        t = r.uniform(0.1, 0.9)
        x, y = A[0] + (B[0] - A[0]) * t, A[1] + (B[1] - A[1]) * t
        c.px(int(x), int(y) + 1, (120, 80, 56))
    # what it brought down: a smaller pile at its foot and against the door, dust
    dust(c, cx + 10, FLOOR_Y + 12, 40, 12)
    pts = sorted((FLOOR_Y + r.uniform(-10, 12), r.gauss(cx + 12, 12)) for _ in range(16))
    for y, x in pts:
        low = y > FLOOR_Y
        piece(c, x, y, r.randint(8, 18), r.randint(3, 7), r.uniform(-0.6, 0.6) if not low else r.uniform(-0.15, 0.15),
              r.choice(["concrete", "concrete", "tile", "wall", "steel"]), 0.9 if low else 0.8)


# ------------------------------------------------------------------ the whole hall
def build():
    c = Canvas(W, 61)
    r = c.rnd
    light = np.full((H, W), 0.74, np.float32)
    # ceiling: drop tiles, panel lights (dead), holes where tiles fell
    c.rect(0, 0, W, 10, TILE)
    for x in range(0, W, 12):
        c.rect(x, 0, x + 1, 10, TBAR)
    c.rect(0, 5, W, 6, TBAR)
    for x in range(18, W - 40, 72):
        c.rect(x, 1, x + 23, 5, (186, 190, 196))
        c.rect(x + 1, 2, x + 22, 4, (150, 156, 164))
    for x in (60, 96, 108, 168, 288, 300, 372, 456, 480):
        c.rect(x + 1, 0, x + 12, 5 if x % 2 else 10, (30, 30, 32))
    c.line(102, 5, 96, 15, (190, 190, 184))                           # a tile hanging by a corner
    c.line(103, 5, 97, 15, (160, 160, 154))
    c.rect(0, 10, W, CEIL + 2, (132, 156, 178))                       # bulkhead
    c.rect(0, CEIL + 2, W, CEIL + 3, (96, 116, 138))
    # back wall
    c.rect(0, CEIL + 3, W, FLOOR_Y, BLUE)
    for _ in range(1400):
        x, y = r.randrange(W), r.randrange(CEIL + 3, FLOOR_Y)
        c.shade(x, y, x + 1, y + r.randrange(2, 6), r.uniform(0.94, 1.04))
    for _ in range(9):                                                 # damp streaks from the ceiling
        x = r.randrange(W)
        c.shade(x, CEIL + 3, x + r.randint(3, 9), r.randint(30, 80), 0.9)
    for _ in range(6):                                                 # cracks
        x, y = r.randrange(W), r.randint(CEIL + 4, 60)
        for _ in range(r.randint(8, 18)):
            nx, ny = x + r.randint(-2, 2), y + r.randint(1, 3)
            c.line(x, y, nx, ny, (98, 118, 140))
            x, y = nx, ny
    c.rect(0, FLOOR_Y - 4, W, FLOOR_Y, NAVY)                          # navy baseboard
    # floor: white glossy tile, navy band along the wall, navy stripes crossing toward us
    for y in range(FLOOR_Y, H):
        c.rect(0, y, W, y + 1, _shade(FLOOR, 0.88 + 0.12 * (y - FLOOR_Y) / (H - FLOOR_Y)))
    for _ in range(2200):
        x, y = r.randrange(W), r.randrange(FLOOR_Y, H)
        c.px(x, y, r.choice([(204, 206, 202), (214, 216, 212), (190, 192, 188)]))
    for y in (FLOOR_Y + 13, FLOOR_Y + 24):
        c.rect(0, y, W, y + 1, (200, 202, 198))
    c.rect(0, FLOOR_Y + 5, W, FLOOR_Y + 9, NAVY)                      # the band along the wall
    c.rect(0, FLOOR_Y + 9, W, FLOOR_Y + 10, NAVY_D)
    for sx in (40, 176, 372, 476):                                          # crossing stripes, skewed into depth
        for y in range(FLOOR_Y, H):
            k = (y - FLOOR_Y) * 0.34
            c.rect(sx - k, y, sx + 7 - k * 0.7, y + 1, NAVY)
    for y in range(FLOOR_Y + 2, H, 3):                                 # gloss: the lights' reflections
        for x in range(30, W, 72):
            if r.random() < 0.6:
                c.rect(x + (y % 5), y, x + 8 + (y % 5), y + 1, (238, 240, 238))
    # the four classroom doors
    for i, cx in enumerate(DOORS):
        x0, x1 = door_frame(c, cx)
        plaque(c, x1 + 7, DT + 8)
        if i == 1:      # Godwin's: hanging open, the dim classroom beyond
            c.rect(x0, DT, x1, FLOOR_Y, (44, 46, 50))
            for y in range(DT + 4, FLOOR_Y):
                kk = (y - DT) / (FLOOR_Y - DT)
                c.rect(x0 + 6, y, x1, y + 1, (int(58 + 40 * kk), int(60 + 38 * kk), int(58 + 30 * kk)))
            c.rect(x0 + 8, DT + 12, x1, DT + 26, (40, 56, 46))         # a board on the far wall
            c.rect(x0 + 10, FLOOR_Y - 18, x1 - 2, FLOOR_Y - 16, (130, 96, 62))  # a desk
            c.rect(x0 + 11, FLOOR_Y - 16, x0 + 12, FLOOR_Y - 6, (80, 80, 84))
            for y in range(DT, FLOOR_Y + 4):                           # the leaf swung out, sagging
                t = (y - DT) / (FLOOR_Y - DT)
                c.rect(x0 - 1, y + int(3 * t), x0 + 6 + int(3 * t), y + 1 + int(3 * t), _shade(WOOD, 0.8 - 0.1 * t))
                c.px(x0 + 6 + int(3 * t), y + int(3 * t), WOOD_D)
            handle(c, x0 + 4, DT + 34)
        elif i == 3:    # Mrs. Bunn's: shut, notices still taped to it
            wood_leaf(c, x0, x1)
            c.rect(x0 + 3, DT + 6, x0 + 7, DT + 22, (170, 176, 180))   # the narrow window
            c.rect(x0 + 4, DT + 7, x0 + 6, DT + 21, (40, 44, 50))
            papers(c, x0 + 9, DT + 8, [(236, 232, 214), (220, 220, 230)])
            handle(c, x1 - 5, DT + 34)
        else:           # buried (1) / crushed (3): drawn closed, the rubble goes on after
            wood_leaf(c, x0, x1, k=0.85)
            c.rect(x0 + 3, DT + 6, x0 + 7, DT + 22, (170, 176, 180))
            c.rect(x0 + 4, DT + 7, x0 + 6, DT + 21, (24, 26, 30))
            handle(c, x1 - 5, DT + 34)
    # the walls between: map poster, bulletin papers, a trash can, a fire alarm
    c.rect(150, 40, 190, 72, (196, 198, 196))                         # map poster (no words)
    c.rect(151, 41, 189, 71, (236, 238, 234))
    for y in range(48, 66):                                             # one green landmass, no names
        for x in range(155, 186):
            e = ((x - 170) / 15) ** 2 + ((y - 56) / (8 + (x - 155) * 0.08)) ** 2 + 0.25 * np.sin(x * 0.9 + y)
            if e < 1:
                c.px(x, y, [(70, 168, 40), (120, 190, 50), (50, 130, 40), (190, 210, 60)][int(noise(x, y) * 4)])
    c.rect(158, 66, 168, 69, (200, 200, 196))                          # the inset boxes in the corner
    c.rect(176, 66, 186, 69, (200, 200, 196))
    c.rect(151, 41, 189, 45, (60, 80, 150))
    c.line(150, 40, 158, 52, (150, 150, 146))                          # a corner torn loose, hanging
    c.rect(150, 40, 156, 46, BLUE)
    papers(c, 254, 52, [(236, 214, 70), (230, 150, 160), (150, 200, 220)])
    papers(c, 360, 48, [(236, 232, 214), (236, 214, 70)])
    c.rect(268, 96, 280, FLOOR_Y + 2, (54, 56, 60))                   # trash can, knocked askew
    c.rect(268, 96, 280, 98, (80, 82, 86))
    c.rect(458, 36, 464, 42, (190, 40, 40))                            # fire alarm
    c.rect(460, 38, 462, 40, (240, 230, 220))
    # the stair opening, then the end wall turning toward us
    stairs(c, light)
    for x in range(int(EX), W):
        s = (x - VX) / (EX - VX)
        ytop, ybot = VY + (CEIL + 3 - VY) * s, VY + (FLOOR_Y - VY) * s
        for y in range(0, H):
            if y < ytop:
                c.px(x, y, _shade((132, 156, 178), 0.92) if y > VY + (10 - VY) * s else _shade(TILE, 0.9))
            elif y < ybot - 4 * s:
                c.px(x, y, _shade(BLUE_D, 0.95 + 0.06 * noise(x, y)))
            elif y < ybot:
                c.px(x, y, NAVY)
        c.px(x, int(ybot), (150, 152, 150))
    c.rect(int(EX), CEIL + 3, int(EX) + 1, FLOOR_Y, (186, 206, 222))   # the corner, lit edge
    # (the left end is a cut-off: the hall runs off the screen, E at the edge goes back to the blue room)
    collapse_door1(c)
    crushed_door3(c)
    # debris along the floor, dirt tracked in from the blue room
    for _ in range(200):
        x, y = r.randrange(W), r.randrange(FLOOR_Y + 2, H)
        c.px(x, y, r.choice([(170, 170, 164), (150, 150, 146), (110, 86, 60), (196, 200, 210)]))
    for _ in range(26):
        x, y = r.randrange(80, W - 60), r.randrange(FLOOR_Y + 8, H - 4)
        slab(c, x, y, r.randint(3, 7), r.randint(2, 3), r.uniform(-0.4, 0.4),
             r.choice(["tile", "wall", "concrete", "floor"]), 0.95)
    for _ in range(90):
        x = int(abs(r.gauss(40, 60)))
        y = r.randrange(FLOOR_Y + 2, H)
        c.rect(x, y, x + r.randint(1, 3), y + 1, (110, 86, 60))
    # light: dim, a pool by Godwin's open door and under the one light hanging on; darker at the ends
    yy, xx = np.mgrid[0:H, 0:W]
    light *= np.clip(0.85 + 0.15 * np.exp(-((xx - 300) / 220.0) ** 2), 0, 1.2)
    light += 0.10 * np.exp(-((xx - 216) / 50.0) ** 2 - ((yy - 125) / 30.0) ** 2)
    light[:, :12] *= 0.85
    soft = light.copy()
    soft[:, 1:-1] = (light[:, :-2] + 2 * light[:, 1:-1] + light[:, 2:]) / 4
    src = np.clip(c.img.astype(np.float32) * soft[..., None], 0, 255).astype(np.uint8)
    (OUT / "source").mkdir(exist_ok=True)
    Image.fromarray(src, "RGB").save(OUT / "source" / "teacher_hall_src.png")
    c.save("bg_teacher_hall.png", soft, colors=200)
    return c


if __name__ == "__main__":
    build()
