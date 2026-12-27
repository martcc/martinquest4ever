"""Draws assets/gssm/bg_rotunda.png: the MAIN OFFICE (the school's front lobby, "the center office"),
448 x 150 pixel art (shown 4x, 1792 wide). It picks up where the Vishnu hallway ends (bg_west_hall.png's
last 76 px are the start of this lobby: blue walls, navy band, the brick column, the front desk).
Built from the tour video: 0:20 (Martin's pick, the office doorway onto a yellow room) and the same lobby
at 2:14-2:22. References in MartinQuest4Ever_Handoff/2_project_files/hallway/video_ref.

Modelled normally, as Martin asked: the game darkens it later (no windows reach it from the hall; a torch
scene). No text anywhere: the "where smart is fun" banner hangs blank.

Things in data/gssm_level.json line up with it (bg x = level x / 4): from the hallway (left edge) 35,
the pile of bodies 265, the front doors 296 (the pile outside holds them shut), the east hall 415.
Run from game4/:  python tools/build_main_office.py
"""
from pathlib import Path
import random
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
W, H = 608, 150                                                        # wide enough that the two dorm sides mirror each other
CEIL, FLOOR_Y = 16, 112
rnd = random.Random(20)
nrng = np.random.default_rng(20)
img = np.zeros((H, W, 3), np.int16)


def rect(x0, y0, x1, y1, col):
    x0, x1 = max(0, int(x0)), min(W, int(x1))
    y0, y1 = max(0, int(y0)), min(H, int(y1))
    if x0 < x1 and y0 < y1:
        img[y0:y1, x0:x1] = col


def px(x, y, col):
    if 0 <= x < W and 0 <= y < H:
        img[int(y), int(x)] = col


def line(x0, y0, x1, y1, col):
    n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
    for i in range(n):
        t = i / max(1, n - 1)
        px(round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t), col)


def shade(x0, y0, x1, y1, k):
    x0, x1 = max(0, int(x0)), min(W, int(x1))
    y0, y1 = max(0, int(y0)), min(H, int(y1))
    if x0 < x1 and y0 < y1:
        img[y0:y1, x0:x1] = np.clip(img[y0:y1, x0:x1] * k, 0, 255)


CLOTH = [(40, 44, 60), (70, 76, 96), (96, 70, 56), (60, 70, 50), (120, 116, 108), (150, 140, 120), (30, 30, 34),
         (110, 40, 40), (200, 196, 186), (70, 90, 130)]
SKIN = [(176, 136, 104), (140, 100, 72), (100, 70, 52), (196, 160, 130)]


def body_lump(cx, cy, s=1.0, dim=1.0):
    """One body in a heap: a torso in clothes, a head, an arm or leg thrown out."""
    w, h = int(rnd.randint(9, 14) * s), int(rnd.randint(4, 6) * s)
    col = tuple(int(c * dim) for c in rnd.choice(CLOTH))
    rect(cx - w // 2, cy - h // 2, cx + w // 2, cy + h // 2, col)
    rect(cx - w // 2 + 1, cy - h // 2 - 1, cx + w // 2 - 1, cy - h // 2, col)
    rect(cx - w // 2, cy + h // 2 - 1, cx + w // 2, cy + h // 2, tuple(int(v * 0.7) for v in col))
    sk = tuple(int(c * dim) for c in rnd.choice(SKIN))
    hx = cx + (w // 2 + 1 if rnd.random() < 0.5 else -w // 2 - 4)
    rect(hx, cy - 2, hx + 3, cy + 1, sk)                               # head
    a = rnd.uniform(-2.8, -0.3)
    ln = rnd.randint(4, 8)
    line(cx, cy, cx + int(ln * np.cos(a)), cy + int(ln * np.sin(a)), rnd.choice([sk, col]))

BLUE = (150, 178, 202)
NAVY = (30, 48, 120)
BRICK = (150, 72, 52)
MORTAR = (178, 150, 130)
WOOD = (92, 64, 40)
GLASS = (226, 234, 232)

# ------------------------------------------------------------------ layout (Martin's sketch of the lobby)
# Back wall, in line: the window onto the BOYS' elevator lobby (left), the big window to the outside
# with the front doors in it (centre), the window onto the GIRLS' elevator lobby (right). The front desk
# stands in the middle of the floor in front of the big window: it's drawn on its own layer
# (fg_rotunda.png) in front of the party, so they walk behind it.
BOYS0, BOYS1 = 16, 227                                # runs right up to the back hallway's cage
WIN0 = 122                                                             # the elevator window starts here; a small office before it
MID0, MID1 = 224, 384
GIRLS0, GIRLS1 = 381, 592
MIDC = (MID0 + MID1) // 2

# ------------------------------------------------------------------ ceiling: white panels, a raised coffer over the middle
rect(0, 0, W, CEIL, (220, 220, 214))
for x in range(0, W, 12):
    rect(x, 0, x + 1, CEIL - 2, (196, 196, 190))
rect(0, 7, W, 8, (196, 196, 190))
for x in range(4, W, 24):                                              # panel lights, dead
    rect(x, 2, x + 9, 5, (186, 190, 194))
    rect(x, 10, x + 9, 13, (186, 190, 194))
rect(MID0 - 6, 0, MID1 + 6, 3, (236, 236, 230))                        # the coffer, stepping up
rect(MID0 - 10, 3, MID1 + 10, 5, (200, 200, 194))
rect(0, CEIL - 2, W, CEIL, (176, 176, 170))

# ------------------------------------------------------------------ walls: pale blue, royal blue over the side windows
ROYAL = (30, 52, 160)
rect(0, CEIL, W, FLOOR_Y, BLUE)
for x0, x1 in ((0, MID0 - 10), (MID1 + 10, W)):
    rect(x0, CEIL, x1, CEIL + 22, ROYAL)
    rect(x0, CEIL + 22, x1, CEIL + 23, (60, 80, 170))
rect(MID0 - 10, CEIL, MID1 + 10, CEIL + 4, (206, 210, 210))
rect(0, FLOOR_Y - 3, W, FLOOR_Y, (60, 64, 80))
for _ in range(900):
    x, y = rnd.randrange(W), rnd.randrange(CEIL, FLOOR_Y)
    shade(x, y, x + 1, y + rnd.randrange(2, 6), rnd.uniform(0.95, 1.03))


def pilaster(x, w=9, y_top=CEIL):
    rect(x - 1, y_top, x + w + 1, FLOOR_Y, (110, 52, 38))
    rect(x, y_top, x + w, FLOOR_Y, BRICK)
    for y in range(y_top, FLOOR_Y):
        if (y - y_top) % 3 == 2:
            rect(x, y, x + w, y + 1, MORTAR)
        else:
            jx = x + (4 if ((y - y_top) // 3) % 2 else 1)
            px(jx, y, MORTAR)
            if jx + 5 < x + w:
                px(jx + 5, y, MORTAR)
    for _ in range(30):
        bx, by = rnd.randrange(x, x + w - 2), rnd.randrange(y_top, FLOOR_Y - 2, 3)
        shade(bx, by, bx + 3, by + 2, rnd.uniform(0.82, 1.1))
    rect(x + w, y_top, x + w + 1, FLOOR_Y, (90, 42, 30))


WTOP = CEIL + 25                                                       # top of the elevator windows: just under the royal band, level with the office blocks (Martin)
BLOND = (168, 172, 176)                                                # brushed steel frames (Martin: not wood)
BLOND_D = (122, 126, 132)


def elevator_window(x0, x1, door_side=1):
    """A big window in steel frames onto a small lobby: one dorm elevator, and the stair door."""
    top = WTOP                                                         # under the royal band: a room sized to the party (Martin)
    rect(x0, top, x1, FLOOR_Y, BLOND)
    ix0, ix1, iy0, iy1 = x0 + 3, x1 - 3, top + 3, FLOOR_Y - 2         # glass nearly to the floor, so the rooms' floor meets the door bottoms
    rect(ix0, iy0, ix1, iy1, (196, 192, 176))                          # the elevator lobby's back wall
    rect(ix0, iy1 - 5, ix1, iy1, (150, 146, 136))                      # its floor
    # one big elevator on the inner side (toward the middle), the stair door right beside it on the outer side
    cs, ce = ix0, ix1
    EW, SW = 26, 24                                                    # the party is the ruler (Martin): ~47 px tall in front
    ex = ce - EW - 8 if door_side > 0 else cs + 4
    et = iy1 - 5 - 40                                                  # a little shorter than the party: they're further back
    rect(ex - 3, et, ex + EW + 3, iy1 - 5, (120, 120, 118))            # the elevator's steel surround
    rect(ex, et + 3, ex + EW, iy1 - 5, (170, 174, 176))                # its doors
    rect(ex + EW // 2 - 1, et + 3, ex + EW // 2 + 1, iy1 - 5, (110, 112, 114))
    for k in range(0, EW, 6):                                          # brushed-steel streaks
        rect(ex + k + 2, et + 5, ex + k + 3, iy1 - 8, (186, 190, 192))
    rect(ex + 3, et + 4, ex + 4, iy1 - 7, (200, 204, 206))
    rect(ex + EW // 2 + 2, et + 4, ex + EW // 2 + 3, iy1 - 7, (200, 204, 206))
    rect(ex + 8, et - 2, ex + EW - 8, et + 1, (40, 40, 44))          # floor indicator, dead
    bx = ex + EW + 5 if door_side < 0 else ex - 9                      # call buttons on the wall beside it
    rect(bx, et + 16, bx + 4, et + 23, (120, 120, 118))
    px(bx + 1, et + 18, (230, 230, 220)); px(bx + 1, et + 21, (230, 230, 220))
    sx0 = ex - SW - 16 if door_side > 0 else ex + EW + 12              # the stair door, close by on the outer side
    sx1 = sx0 + SW
    rect(sx0 - 3, et, sx1 + 3, iy1 - 5, (110, 112, 116))               # its steel frame
    rect(sx0, et + 3, sx1, iy1 - 5, (52, 54, 58))                      # the dark stairwell beyond
    nst = 10
    for k in range(nst):                                               # stairs climbing away in there
        sy = iy1 - 8 - k * 3
        rect(sx0 + 2 + k * 2, sy, sx1, sy + 1, (100, 102, 106))
        rect(sx0 + 2 + k * 2, sy + 1, sx0 + 4 + k * 2, sy + 3, (76, 78, 82))
    line(sx0 + 3, iy1 - 13, sx1 - 2, et + 10, (150, 152, 156))         # handrail
    line(sx0 + 3, iy1 - 14, sx0 + 3, iy1 - 7, (150, 152, 156))
    rect(sx1, et + 3, sx1 + 7, iy1 - 5, (150, 154, 158))               # the door, swung open toward us
    rect(sx1 + 2, et + 6, sx1 + 5, et + 16, (200, 210, 214))           # its little wired window
    rect(sx1 + 5, et + 23, sx1 + 7, et + 25, (90, 92, 96))             # push bar
    bays = max(2, (x1 - x0) // 28)
    for k in range(bays + 1):                                          # the frames
        bx = x0 + (x1 - x0 - 3) * k // bays
        rect(bx, top, bx + 3, FLOOR_Y, BLOND)
        rect(bx + 2, top, bx + 3, FLOOR_Y, BLOND_D)
    rect(x0, iy1, x1, FLOOR_Y, BLOND)                                  # the sill and the panel under it
    rect(x0, iy1, x1, iy1 + 1, BLOND_D)
    for k in range(bays):
        bx0 = x0 + (x1 - x0 - 3) * k // bays + 5
        bx1 = x0 + (x1 - x0 - 3) * (k + 1) // bays - 2
        rect(bx0, iy1 + 3, bx1, FLOOR_Y - 3, (186, 190, 194))
    for x in range(ix0, ix1, 2):                                       # glass sheen
        if (x // 2) % 11 == 0:
            line(x, iy0 + 2, x + 10, iy0 + 22, (232, 236, 232))


pilaster(0, 10)                                                        # flush with the hallway's last pier: one pillar
elevator_window(WIN0, BOYS1, 1)                                        # the boys' side
# the middle: a long hallway going back from the lobby (Martin's note), the front doors small at its far end.
# One-point perspective: the opening in the back wall (O) narrows to the far end wall (I).
CAGE_T = 0.34
OX0, OX1, OY0 = MID0 + 6, MID1 - 6, 30                                 # the opening
IX0, IX1, IY0, IY1 = MIDC - 18, MIDC + 18, 54, 90                      # the far end
rect(OX0 - 3, OY0 - 3, OX1 + 3, FLOOR_Y, BLOND)                         # its frame, the same steel as the cage
for y in range(OY0, FLOOR_Y):
    for x in range(OX0, OX1):
        # where this pixel sits between the opening (t=0) and the far end (t=1), per surface
        if y < IY0:                                                    # ceiling?
            t = (y - OY0) / (IY0 - OY0)
            lx = OX0 + (IX0 - OX0) * t
            rx = OX1 + (IX1 - OX1) * t
            if lx <= x < rx:
                v = 214 - 40 * t
                col = (v, v, v - 4)
                if int(t * 30) % 6 == 0 and abs(x - MIDC) < (rx - lx) * 0.18:
                    col = (186, 190, 194)                              # panel lights down the middle, dead
                img[y, x] = col
                continue
        if y >= IY1:                                                   # floor?
            t = (FLOOR_Y - y) / (FLOOR_Y - IY1)
            lx = OX0 + (IX0 - OX0) * t
            rx = OX1 + (IX1 - OX1) * t
            if lx <= x < rx:
                v = 206 - 50 * t
                col = (v, v, v - 4)
                if abs(t - 0.45) < 0.05:                               # the dark band running across
                    col = (70, 74, 82)
                img[y, x] = col
                continue
        # side walls: how far back along the wall is this column?
        if x < MIDC:
            t = (x - OX0) / (IX0 - OX0)
        else:
            t = (OX1 - 1 - x) / (OX1 - 1 - IX1)
        t = min(max(t, 0.0), 1.0)
        top = OY0 + (IY0 - OY0) * t
        bot = FLOOR_Y + (IY1 - FLOOR_Y) * t
        if top <= y < bot and t < CAGE_T:
            # the first stretch of each wall is the glass cage onto the dorm's elevator room (Martin)
            k = 1.0 - 0.35 * t
            fr = (y - top) / max(1, bot - top)
            col = (186, 178, 152)                                      # the lobby behind the glass
            if fr > 0.97:
                col = (160, 162, 166)                                  # steel base panel
            if fr < 0.06 or abs(fr - 0.97) < 0.02 or int(t * 100) % 9 == 0:
                col = (150, 154, 160)                                  # steel frame / mullions
            if (x + y) % 11 == 0 and 0.1 < fr < 0.7:
                col = (226, 226, 220)                                  # glass sheen
            img[y, x] = tuple(int(v * k) for v in col)
            continue
        if top <= y < bot:
            base = (150, 178, 202) if x < MIDC else (136, 162, 186)    # the far wall's lit side a touch lighter
            k = 1.0 - 0.35 * t
            col = tuple(int(c * k) for c in base)
            if y < top + 8 * (1 - t) + 2:                              # royal blue band along the top
                col = tuple(int(c * k) for c in (30, 52, 160))
            if y > bot - 2 * (1 - t) - 1:
                col = (50, 54, 66)
            img[y, x] = col
# the far end: the front doors, glass, daylight, the bodies pressed against them outside
rect(IX0, IY0, IX1, IY1, (96, 98, 102))
rect(IX0 + 1, IY0 + 1, IX1 - 1, IY1, GLASS)
for _ in range(90):
    x, y = rnd.randrange(IX0 + 1, IX1 - 1), rnd.randrange(IY0 + 12, IY1)
    px(x, y, rnd.choice([(170, 180, 150), (190, 196, 180), (150, 160, 140)]))
for _ in range(16):
    x = rnd.randrange(IX0 + 2, IX1 - 2)
    y = rnd.randrange(IY0 + 22, IY1)
    if y > IY0 + 18 + abs(x - MIDC) * 0.4:
        body_lump(x, y, 0.5, 0.7)
for x in (IX0 + 1, MIDC - 9, MIDC, MIDC + 9, IX1 - 2):
    rect(x, IY0, x + 1, IY1, (96, 98, 102))
rect(IX0, IY0 + 10, IX1, IY0 + 11, (96, 98, 102))
rect(MIDC - 7, IY0 + 22, MIDC + 7, IY0 + 23, (150, 152, 156))        # push bars
rect(MIDC - 2, IY0 + 6, MIDC + 2, IY0 + 8, (200, 60, 60))            # the exit sign over them
DX0, DX1 = MIDC - 9, MIDC + 9
# --- solid things in the back hallway, drawn as real 3D boxes in the hallway's perspective ---
# hallway space: x -1 (left wall) .. 1 (right wall), y 0 (floor) .. 1 (ceiling), t 0 (mouth) .. 1 (far end)
from PIL import ImageDraw
_OXC, _OW, _OH = (OX0 + OX1 - 1) / 2, (OX1 - 1 - OX0) / 2, FLOOR_Y - OY0
_IXC, _IW, _IH = (IX0 + IX1) / 2, (IX1 - IX0) / 2, IY1 - IY0


def P(x, y, t):
    sx = (_OXC + x * _OW) * (1 - t) + (_IXC + x * _IW) * t
    sy = (FLOOR_Y - y * _OH) * (1 - t) + (IY1 - y * _IH) * t
    return (sx, sy)


def tone(col, k):
    return tuple(max(0, min(255, int(c * k))) for c in col)


_layer = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
_d = ImageDraw.Draw(_layer)


def poly(pts, col):
    _d.polygon([(round(a), round(b)) for a, b in pts], fill=tuple(col))


def box(x0, x1, y0, y1, t0, t1, col):
    """A solid box; only the faces that face the camera get drawn, lit from above and in front."""
    dk = 1.0 - 0.35 * t0
    # side face toward the middle of the hallway (the camera sees it when the box is off to one side)
    if x1 < 0:
        poly([P(x1, y0, t0), P(x1, y0, t1), P(x1, y1, t1), P(x1, y1, t0)], tone(col, 0.55 * dk))
    elif x0 > 0:
        poly([P(x0, y0, t0), P(x0, y0, t1), P(x0, y1, t1), P(x0, y1, t0)], tone(col, 0.55 * dk))
    # top face (the camera is above most things on the floor)
    if y1 < 0.62:
        poly([P(x0, y1, t0), P(x1, y1, t0), P(x1, y1, t1), P(x0, y1, t1)], tone(col, 1.25 * dk))
    elif y0 > 0.62:
        poly([P(x0, y0, t0), P(x1, y0, t0), P(x1, y0, t1), P(x0, y0, t1)], tone(col, 0.4 * dk))
    # front face, facing us
    poly([P(x0, y0, t0), P(x1, y0, t0), P(x1, y1, t0), P(x0, y1, t0)], tone(col, 0.9 * dk))


# the cave-in: a heap that fills the far end to the ceiling and slumps toward us across the floor
RUBC = [(96, 92, 86), (122, 116, 106), (80, 76, 72), (140, 132, 118), (110, 80, 62), (156, 80, 58),
        (176, 172, 164), (150, 178, 202), (70, 70, 74)]
T_FULL, T_TOE = 0.84, 0.58


def heap_h(t):
    return 1.0 if t >= T_FULL else max(0.0, (t - T_TOE) / (T_FULL - T_TOE)) ** 0.8


# its dark mass first, so no gap shows between the chunks
for k in range(60):
    ta, tb = T_TOE + (T_FULL - T_TOE) * k / 60, T_TOE + (T_FULL - T_TOE) * (k + 1) / 60
    poly([P(-1, 0, ta), P(1, 0, ta), P(1, heap_h(ta), ta), P(-1, heap_h(ta), ta)], (34, 32, 32))
    poly([P(-1, heap_h(ta), ta), P(1, heap_h(ta), ta), P(1, heap_h(tb), tb), P(-1, heap_h(tb), tb)], (58, 54, 52))
poly([P(-1, 0, T_FULL), P(1, 0, T_FULL), P(1, 1, T_FULL), P(-1, 1, T_FULL)], (34, 32, 32))
chunks = []
for _ in range(1100):
    t = rnd.uniform(T_TOE + 0.01, 0.95)
    hh = heap_h(t)
    x = rnd.uniform(-1.0, 0.95)
    y = hh * (1 - rnd.random() ** 3) if t < T_FULL else rnd.uniform(0, 0.96)
    w = rnd.uniform(0.05, 0.22) * (1.3 if t < 0.7 else 1.0)
    h = rnd.uniform(0.03, 0.09)
    dd = rnd.uniform(0.01, 0.035)
    chunks.append((t, x, y, w, h, dd, rnd.choice(RUBC)))
for _ in range(7):                                                     # slabs of ceiling and a bent beam
    t = rnd.uniform(0.66, 0.8)
    x = rnd.uniform(-0.9, 0.3)
    chunks.append((t, x, heap_h(t) * 0.8, rnd.uniform(0.35, 0.6), 0.04, 0.03, rnd.choice([(176, 172, 164), (150, 146, 140), (70, 70, 74)])))
chunks.sort(key=lambda c: -c[0])                                       # far first
for t, x, y, w, h, dd, col in chunks:
    box(x, min(1.0, x + w), y, min(1.0, y + h), t - dd, t, col)

# a little blue sofa bench against each wall, halfway down: back, seat, two arms
SOFA, SOFA_TOP, SOFA_SIDE = (58, 88, 170), (92, 124, 200), (36, 56, 116)
for s in (-1, 1):
    ta, tb = 0.40, 0.58
    wall, front = s * 1.0, s * 0.74
    back = s * 0.9
    lo, hi = (min(wall, front), max(wall, front))
    blo, bhi = (min(wall, back), max(wall, back))
    poly([P(lo, 0, ta - 0.01), P(hi, 0, ta - 0.01), P(hi, 0, tb + 0.01), P(lo, 0, tb + 0.01)], (60, 62, 66))  # its shadow
    box(blo, bhi, 0.04, 0.30, ta, tb, SOFA)                            # the back cushion against the wall
    box(lo, hi, 0.0, 0.03, ta + 0.01, tb - 0.01, (40, 40, 44))         # legs/base
    box(lo, hi, 0.03, 0.13, ta, tb, SOFA)                              # the seat
    box(lo, hi, 0.03, 0.19, tb - 0.02, tb, SOFA)                       # far arm
    box(lo, hi, 0.03, 0.19, ta, ta + 0.02, SOFA)                       # near arm

# the security door, the only door in the hallway, set in the glass cage on each side; and the card
# reader beside it where you tapped in, standing proud of the frame so it reads
def wall_quad(s, ta, tb, ya, yb, col, off=0.0):
    x = s * (1.0 - off)
    poly([P(x, ya, ta), P(x, ya, tb), P(x, yb, tb), P(x, yb, ta)], col)


DT0, DT1, DH = 0.12, 0.25, 0.58                                        # door ~ the party's height (Martin)
for s in (-1, 1):
    k = 1.0 - 0.3 * DT0
    st = lambda c, m=1.0: tone(c, k * m)
    wall_quad(s, DT0 - 0.014, DT1 + 0.014, 0.0, DH + 0.035, st((92, 96, 104)))      # the heavy frame
    wall_quad(s, DT0 - 0.006, DT1 + 0.006, 0.0, DH + 0.01, st((60, 62, 68)))        # its shadowed reveal
    wall_quad(s, DT0, DT1, 0.0, DH, st((128, 88, 54)))                              # the door leaf, wood
    for j in range(6):                                                              # the grain
        tg = DT0 + (DT1 - DT0) * (j + 0.5) / 6
        wall_quad(s, tg, tg + 0.004, 0.0, DH, st((112, 76, 46)))
    wall_quad(s, DT0, DT1, DH - 0.03, DH, st((158, 114, 74)))                       # light catching its top
    wall_quad(s, DT0 + 0.012, DT1 - 0.012, 0.33, 0.52, st((110, 76, 46)))         # upper panel, pressed in
    wall_quad(s, DT0 + 0.012, DT1 - 0.012, 0.52, 0.53, st((150, 108, 68)))
    wall_quad(s, DT0 + 0.012, DT1 - 0.012, 0.11, 0.26, st((110, 76, 46)))           # lower panel, pressed in
    wall_quad(s, DT0 + 0.012, DT1 - 0.012, 0.26, 0.27, st((150, 108, 68)))
    wall_quad(s, DT0, DT1, 0.0, 0.08, st((112, 116, 124)))                          # kick plate
    wall_quad(s, DT0, DT1, 0.08, 0.087, st((168, 172, 178)))
    # pull handle: a bar standing off the door on the side nearest us
    hx0, hx1 = (min(s * 1.0, s * 0.965), max(s * 1.0, s * 0.965))
    box(hx0, hx1, 0.25, 0.34, DT0 + 0.012, DT0 + 0.02, (60, 62, 68))
    # the card reader: a chunky black box on the frame, a pale tap pad and a red light
    rx0, rx1 = (min(s * 1.0, s * 0.93), max(s * 1.0, s * 0.93))
    RT0, RT1 = DT0 - 0.06, DT0 - 0.032
    box(rx0, rx1, 0.31, 0.44, RT0, RT1, (40, 42, 48))
    wall_quad(s, RT0 + 0.004, RT1 - 0.004, 0.32, 0.4, (120, 128, 140), off=0.07)  # tap pad, facing the hall
    wall_quad(s, RT0 + 0.008, RT1 - 0.008, 0.34, 0.37, (156, 164, 176), off=0.07)
    wall_quad(s, RT0 + 0.008, RT1 - 0.008, 0.415, 0.435, (200, 50, 46), off=0.07)  # its light, still red
    poly([P(rx0, 0.31, RT0), P(rx1, 0.31, RT0), P(rx1, 0.44, RT0), P(rx0, 0.44, RT0)], (58, 60, 68))   # face to us

img[:] = np.array(_layer, dtype=np.int16)
# the blank banner, hung at the mouth of the hallway
for i in range(61):                                                    # its left wire has snapped: it swings down at a slant
    x = MIDC - 30 + i
    dy = int((60 - i) * 0.3)
    rect(x, CEIL + 6 + dy, x + 1, CEIL + 17 + dy - (i % 13 == 0), (24, 128, 140))
    px(x, CEIL + 6 + dy, (60, 170, 180))
    if i < 6 and i % 2:
        px(x, CEIL + 17 + dy, (24, 128, 140))                           # a frayed corner
line(MIDC - 26, 4, MIDC - 25, 12, (70, 70, 74))                         # the snapped wire, curling
px(MIDC - 24, 13, (70, 70, 74))
line(MIDC + 26, 4, MIDC + 26, CEIL + 6, (70, 70, 74))
# ------------------------------------------------------------------ floor: glossy white tile, grey bands, the navy mat
TILE = np.array([214, 214, 210])
for y in range(FLOOR_Y, H):
    rect(0, y, W, y + 1, TILE * (0.92 + 0.08 * (y - FLOOR_Y) / (H - FLOOR_Y)))
for _ in range(1400):
    x, y = rnd.randrange(W), rnd.randrange(FLOOR_Y, H)
    px(x, y, rnd.choice([(200, 200, 196), (222, 222, 218), (190, 190, 186)]))
for y0, y1 in ((FLOOR_Y + 15, FLOOR_Y + 21),):                       # the wide dark band across the lobby
    rect(0, y0, W, y1, (70, 74, 82))
    rect(0, y0 - 1, W, y0, (150, 150, 150))
    rect(0, y1, W, y1 + 1, (150, 150, 150))
for x in range(0, W + 40, 18):
    line(x, FLOOR_Y, x - 12, H, (200, 200, 196))
rect(0, FLOOR_Y, W, FLOOR_Y + 2, (90, 92, 98))
rect(DX0 - 10, FLOOR_Y + 3, DX1 + 10, FLOOR_Y + 12, (26, 36, 80))                # navy mat at the front doors
for x, y in ((40, FLOOR_Y + 8), (190, FLOOR_Y + 24), (380, FLOOR_Y + 10)):   # reflections of the glass
    rect(x, y, x + 10, y + 1, (236, 236, 232))

# the office block: a solid box standing out in front of the glass, from the pillar to the glass box. We see its
# front (with a strip window) and, since we look from the middle of the room, its side wall running back to the
# glass, where its wood door is, facing in
from PIL import ImageDraw as _ID
OB0, OB1 = BOYS0 - 6, WIN0 - 16                                        # its front face
OB_BOT = FLOOR_Y + 10                                                  # it stands nearer us, so its foot is lower
OT = CEIL + 23                                                         # its top tucks right under the royal band: one line, no second stripe (Martin)
BACK_T = WTOP                                                          # its side wall meets the glass at the window's top
VK = 66 / (OB_BOT - OT)                                                # doors keep the party's size on the taller wall
_l = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
_dd = _ID.Draw(_l)
_dd.polygon([(OB1, OT), (WIN0, BACK_T), (WIN0, FLOOR_Y), (OB1, OB_BOT)], fill=(80, 84, 92))   # its shadow side... base
_dd.polygon([(OB1, OT), (WIN0, BACK_T), (WIN0, FLOOR_Y), (OB1, OB_BOT)], fill=(150, 168, 188))  # side wall, facing in
_dd.polygon([(OB1, OB_BOT - 3), (WIN0, FLOOR_Y - 2), (WIN0, FLOOR_Y), (OB1, OB_BOT)], fill=(60, 64, 76))  # its base
_dd.rectangle([OB0, OT, OB1 - 1, OB_BOT - 1], fill=(176, 196, 214))   # the front, pale
_dd.line([(OB0, OT), (OB1 - 1, OT)], fill=(120, 140, 160))            # a thin trim where it meets the band
_dd.rectangle([OB0, OB_BOT - 4, OB1 - 1, OB_BOT - 1], fill=(60, 64, 76)) # base
_dd.line([(OB1 - 1, OT), (OB1 - 1, OB_BOT - 1)], fill=(206, 220, 232))   # the lit corner
# the wood door on the side wall, in perspective
def _sw(f, v):                                                         # f: 0 front .. 1 back, v: 0 floor .. 1 top
    x = OB1 + (WIN0 - OB1) * f
    top = OT + (BACK_T - OT) * f
    bot = OB_BOT + (FLOOR_Y - OB_BOT) * f
    return (x, bot - (bot - top) * v * VK)
_dd.polygon([_sw(0.1, 0), _sw(0.92, 0), _sw(0.92, 0.85), _sw(0.1, 0.85)], fill=(84, 86, 94))    # frame   # a little higher (Martin)
_dd.polygon([_sw(0.18, 0), _sw(0.85, 0), _sw(0.85, 0.82), _sw(0.18, 0.82)], fill=(128, 88, 54))  # wood leaf
for g in (0.36, 0.52, 0.68):
    _dd.line([_sw(g, 0.02), _sw(g, 0.7)], fill=(112, 76, 46))
_dd.polygon([_sw(0.28, 0.48), _sw(0.76, 0.48), _sw(0.76, 0.72), _sw(0.28, 0.72)], fill=(110, 76, 46))
_dd.polygon([_sw(0.28, 0.08), _sw(0.76, 0.08), _sw(0.76, 0.36), _sw(0.28, 0.36)], fill=(110, 76, 46))
_dd.polygon([_sw(0.22, 0.34), _sw(0.3, 0.34), _sw(0.3, 0.38), _sw(0.22, 0.38)], fill=(190, 180, 140))  # knob
# the strip window across the front: a band of glass at eye level, the office dim inside
WX0, WX1, WY0, WY1 = OB0 + 6, OB1 - 6, 74, 82
_dd.rectangle([WX0 - 2, WY0 - 2, WX1 + 1, WY1 + 1], fill=BLOND)
_dd.rectangle([WX0, WY0, WX1 - 1, WY1 - 1], fill=(150, 146, 132))
for yy in range(WY0, WY0 + 3, 2):                                      # blinds, half down
    _dd.line([(WX0, yy), (WX1 - 1, yy)], fill=(186, 182, 170))
for mx in range(WX0 + 16, WX1, 16):                                    # mullions
    _dd.line([(mx, WY0), (mx, WY1 - 1)], fill=BLOND)
_dd.rectangle([WX0 + 3, WY1 - 4, WX0 + 10, WY1 - 1], fill=(90, 86, 80))   # a filing cabinet, a monitor, a lamp
_dd.rectangle([WX0 + 22, WY1 - 6, WX0 + 27, WY1 - 2], fill=(40, 40, 44))
_dd.rectangle([WX1 - 10, WY1 - 5, WX1 - 8, WY1 - 1], fill=(60, 60, 64))
_dd.line([(WX0 + 30, WY0 + 1), (WX0 + 34, WY1 - 2)], fill=(214, 216, 210))  # glass sheen
img[:] = np.array(_l, dtype=np.int16)
def front_pillar(x, w):
    """A brick pillar standing flush with the office blocks' fronts: same top, same foot."""
    pilaster(x, w, CEIL - 5)
    hh = OB_BOT - (FLOOR_Y - 4)
    img[FLOOR_Y - 4:OB_BOT, x:x + w] = img[FLOOR_Y - 4 - hh:FLOOR_Y - 4, x:x + w]
    rect(x, OB_BOT - 4, x + w, OB_BOT, (60, 64, 76))


front_pillar(0, 10)                                                    # the pillar shared with the hallway
img[:, GIRLS0 - 0:GIRLS1 + 6] = img[:, BOYS0 - 6:BOYS1][:, ::-1]                   # the girls' side: the boys' side mirrored
# the office by the boys' side (left) is open: no door, just a doorway through its side wall; and a bigger window
_l = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
_dd = _ID.Draw(_l)
_dd.polygon([_sw(0.1, 0), _sw(0.92, 0), _sw(0.92, 0.85), _sw(0.1, 0.85)], fill=(110, 116, 128))   # the opening's reveal
# through the doorway: the room inside, in the same perspective as everything else. Its back wall sits in
# the glass's plane (foot at FLOOR_Y), its floor comes toward us under the opening, the desk and cabinet are
# boxes against that wall, and we see their tops and the sides that face us
_room = Image.new("RGB", (W, H), (150, 146, 132))
_rd = _ID.Draw(_room)
_rd.rectangle([0, FLOOR_Y, W, H], fill=(118, 114, 104))                # floor, in front of the back wall
_rd.rectangle([0, FLOOR_Y, W, FLOOR_Y], fill=(84, 80, 72))             # where floor meets wall
_rd.rectangle([0, FLOOR_Y - 3, W, FLOOR_Y - 1], fill=(110, 104, 92))   # skirting
for yy in range(FLOOR_Y + 2, H, 3):                                    # floor tile lines, closer = further apart
    _rd.line([(0, yy), (W, yy)], fill=(108, 104, 96))
_ox0 = int(_sw(0.88, 0)[0]) - 30                                       # the room runs off to the left of the opening
def _box(x0, x1, ybot, h, d, front, top, side):
    """A box whose front face is at ybot (nearer = lower); depth d recedes up and to the left."""
    _rd.polygon([(x0, ybot - h), (x1, ybot - h), (x1 - d, ybot - h - d), (x0 - d, ybot - h - d)], fill=top)
    _rd.polygon([(x1, ybot - h), (x1, ybot), (x1 - d, ybot - d), (x1 - d, ybot - h - d)], fill=side)
    _rd.rectangle([x0, ybot - h, x1 - 1, ybot - 1], fill=front)
bx = int(_sw(0.5, 0)[0])
_box(bx - 26, bx - 6, FLOOR_Y + 4, 8, 4, (96, 84, 70), (128, 114, 94), (76, 66, 54))        # a desk
_box(bx - 4, bx + 4, FLOOR_Y + 2, 20, 3, (96, 92, 86), (124, 120, 112), (72, 70, 66))        # filing cabinet
_rd.line([(bx - 4, FLOOR_Y - 9), (bx + 3, FLOOR_Y - 9)], fill=(70, 66, 60))
_rd.rectangle([bx - 20, FLOOR_Y - 30, bx - 10, FLOOR_Y - 23], fill=(170, 160, 120))           # notices on the back wall
_rd.rectangle([bx - 20, FLOOR_Y - 30, bx - 10, FLOOR_Y - 30], fill=(140, 130, 96))
# the doorway itself: the room shows only through its opening
_mask = Image.new("L", (W, H), 0)
_ID.Draw(_mask).polygon([_sw(0.16, 0), _sw(0.88, 0), _sw(0.88, 0.81), _sw(0.16, 0.81)], fill=255)
_l.paste(_room, (0, 0), _mask)
# the wall's thickness, seen on the far jamb and the head of the opening
_dd.polygon([_sw(0.84, 0), _sw(0.88, 0), _sw(0.88, 0.81), _sw(0.84, 0.81)], fill=(176, 196, 214))
_dd.polygon([_sw(0.16, 0.77), _sw(0.88, 0.77), _sw(0.88, 0.81), _sw(0.16, 0.81)], fill=(120, 136, 152))
WX0, WX1, WY0, WY1 = OB0 + 6, OB1 - 6, 68, 96
_dd.rectangle([WX0 - 2, WY0 - 2, WX1 + 1, WY1 + 1], fill=BLOND)
_dd.rectangle([WX0, WY0, WX1 - 1, WY1 - 1], fill=(150, 146, 132))
for yy in range(WY0, WY0 + 7, 2):                                     # blinds, part way down
    _dd.line([(WX0, yy), (WX1 - 1, yy)], fill=(186, 182, 170))
for mx in range(WX0 + 16, WX1, 16):
    _dd.line([(mx, WY0), (mx, WY1 - 1)], fill=BLOND)
_dd.rectangle([WX0 + 3, WY1 - 12, WX0 + 12, WY1 - 1], fill=(90, 86, 80))   # filing cabinet
_dd.line([(WX0 + 3, WY1 - 7), (WX0 + 12, WY1 - 7)], fill=(70, 66, 60))
_dd.rectangle([WX0 + 24, WY1 - 6, WX0 + 50, WY1 - 1], fill=(96, 84, 70))   # a desk, a box on it, a chair
_dd.rectangle([WX0 + 30, WY1 - 8, WX0 + 34, WY1 - 6], fill=(120, 124, 128))   # a small locked box on the desk (no computer: Martin)
_dd.rectangle([WX0 + 54, WY1 - 10, WX0 + 60, WY1 - 1], fill=(50, 52, 60))
_dd.rectangle([WX1 - 12, WY0 + 8, WX1 - 4, WY0 + 14], fill=(170, 160, 120))  # a notice board
_dd.line([(WX0 + 30, WY0 + 1), (WX0 + 38, WY1 - 2)], fill=(214, 216, 210))  # glass sheen
_dd.line([(WX1 - 30, WY0 + 1), (WX1 - 24, WY1 - 2)], fill=(214, 216, 210))
img[:] = np.array(_l, dtype=np.int16)
# the girls'-side block is the security guards' office: all glass in a steel frame, a hard steel door on its
# side wall (facing in) with a 3D keypad beside it; inside, a badge on the wall and a gun safe behind the desk.
# Drawn here in the boys' side coordinates on a copy, then mirrored across onto the girls' side.
_sec = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
_sd = _ID.Draw(_sec)
STEEL, STEEL_D, STEEL_L = (150, 156, 164), (92, 96, 104), (196, 202, 208)
# inside the glass: the guards' room
_in = Image.new("RGB", (W, H), (132, 138, 142))
_id = _ID.Draw(_in)
_id.rectangle([0, FLOOR_Y + 2, W, H], fill=(104, 106, 108))           # its floor
_id.rectangle([0, FLOOR_Y - 1, W, FLOOR_Y + 1], fill=(90, 92, 96))    # skirting
for yy in range(FLOOR_Y + 5, H, 4):
    _id.line([(0, yy), (W, yy)], fill=(96, 98, 100))
# CCTV monitors on the back wall, all dead
for i, mx in enumerate((OB0 + 62, OB0 + 73)):
    _id.rectangle([mx, 74, mx + 9, 80], fill=(34, 36, 40)); _id.rectangle([mx + 1, 75, mx + 8, 79], fill=(48, 54, 60))
    _id.line([(mx + 2, 76), (mx + 4, 76)], fill=(70, 78, 86))
_id.rectangle([OB0 + 60, 81, OB0 + 84, 82], fill=(80, 82, 86))         # their shelf
# the badge: a gold shield on a dark wood plaque
bxp = OB0 + 46
_id.rectangle([bxp - 1, 72, bxp + 6, 80], fill=(70, 46, 30)); _id.rectangle([bxp - 1, 72, bxp + 6, 72], fill=(104, 72, 48))
_id.polygon([(bxp + 1, 74), (bxp + 4, 74), (bxp + 5, 76), (bxp + 3, 79), (bxp + 2, 79), (bxp, 76)], fill=(236, 190, 56))
_id.point([(bxp + 2, 75), (bxp + 3, 75), (bxp + 2, 76)], fill=(255, 228, 120))
_id.line([(bxp + 1, 74), (bxp + 4, 74)], fill=(255, 236, 150))# the gun safe: a tall dark steel box against the back wall, dial and handle on its door
gx0, gx1, gtop = OB0 + 10, OB0 + 24, 80                                # a safe up to the party's shoulder
_id.polygon([(gx1, gtop), (gx1 + 4, gtop - 3), (gx1 + 4, FLOOR_Y - 2), (gx1, FLOOR_Y + 1)], fill=(42, 44, 50))   # side
_id.polygon([(gx0, gtop), (gx0 + 4, gtop - 3), (gx1 + 4, gtop - 3), (gx1, gtop)], fill=(84, 88, 96))             # top
_id.rectangle([gx0, gtop, gx1, FLOOR_Y + 1], fill=(58, 62, 70))
_id.rectangle([gx0 + 2, gtop + 2, gx1 - 2, FLOOR_Y - 1], fill=(66, 70, 78))
_id.ellipse([gx0 + 5, gtop + 7, gx0 + 9, gtop + 11], fill=(170, 172, 176)); _id.point([(gx0 + 7, gtop + 8)], fill=(40, 40, 44))
for k in range(3):                                                     # its spoked handle
    _id.line([(gx0 + 7, gtop + 16), (gx0 + 7 + (k - 1) * 3, gtop + 19 - abs(k - 1) * 3)], fill=(176, 178, 182))
_id.line([(gx0 + 3, gtop + 5), (gx0 + 3, FLOOR_Y - 6)], fill=(48, 50, 56))   # hinge edge
# the desk in front of it: a steel desk, its top and front, a radio and a logbook on it
dx0, dx1, dtop = OB0 + 3, OB0 + 50, FLOOR_Y - 10
_id.polygon([(dx0, dtop), (dx0 + 4, dtop - 4), (dx1 + 4, dtop - 4), (dx1, dtop)], fill=(150, 154, 160))
_id.polygon([(dx1, dtop), (dx1 + 4, dtop - 4), (dx1 + 4, FLOOR_Y + 6), (dx1, FLOOR_Y + 10)], fill=(70, 74, 82))
_id.rectangle([dx0, dtop, dx1, FLOOR_Y + 10], fill=(96, 102, 112))
_id.rectangle([dx0 + 3, dtop + 3, dx1 - 3, dtop + 6], fill=(84, 90, 100))
_id.rectangle([dx0 + 8, dtop - 8, dx0 + 12, dtop - 3], fill=(30, 30, 34)); _id.line([(dx0 + 11, dtop - 13), (dx0 + 11, dtop - 8)], fill=(30, 30, 34))
_id.rectangle([dx0 + 20, dtop - 4, dx0 + 30, dtop - 3], fill=(40, 60, 110))
_id.rectangle([dx0 + 34, dtop - 6, dx0 + 40, dtop - 3], fill=(200, 196, 186))   # a coffee cup... and papers
# the guard's chair, pushed back, in front of the desk
_id.rectangle([OB0 + 64, FLOOR_Y - 18, OB0 + 72, FLOOR_Y], fill=(34, 34, 40))
_id.rectangle([OB0 + 62, FLOOR_Y, OB0 + 74, FLOOR_Y + 3], fill=(40, 40, 46))
_id.line([(OB0 + 68, FLOOR_Y + 3), (OB0 + 68, FLOOR_Y + 8)], fill=(28, 28, 32))
# the glass: everything inside seen through a faint blue-grey tint
_ia = np.array(_in, dtype=np.float32) * 0.86 + np.array([170, 196, 212], np.float32) * 0.14
_in = Image.fromarray(np.clip(_ia, 0, 255).astype(np.uint8))
_gm = Image.new("L", (W, H), 0)
GT, GB = OT + 8, OB_BOT - 8                                            # glass between the top rail and the kick plate
_ID.Draw(_gm).rectangle([OB0, GT, OB1 - 1, GB - 1], fill=255)
_sec.paste(_in, (0, 0), _gm)
# the steel frame: head, sill, posts and mullions
_sd.rectangle([OB0, OT, OB1 - 1, GT - 1], fill=STEEL); _sd.line([(OB0, OT), (OB1 - 1, OT)], fill=STEEL_L)
_sd.line([(OB0, GT - 1), (OB1 - 1, GT - 1)], fill=STEEL_D)
_sd.rectangle([OB0, GB, OB1 - 1, OB_BOT - 1], fill=STEEL_D); _sd.line([(OB0, GB), (OB1 - 1, GB)], fill=STEEL_L)
for mx in [OB0, OB0 + 32, OB0 + 64, OB1 - 3]:
    _sd.rectangle([mx, OT, mx + 2, OB_BOT - 1], fill=STEEL)
    _sd.line([(mx, GT), (mx, GB)], fill=STEEL_L); _sd.line([(mx + 2, GT), (mx + 2, GB)], fill=STEEL_D)
_sd.rectangle([OB0, 98, OB1 - 1, 99], fill=STEEL)                      # a transom bar at desk height
for sx in (OB0 + 12, OB0 + 44, OB0 + 76):                              # sheen on each pane
    _sd.line([(sx, GT + 3), (sx + 6, GT + 18)], fill=(214, 224, 230))
    _sd.line([(sx + 4, GT + 3), (sx + 8, GT + 11)], fill=(200, 212, 220))
# the side wall facing in: steel, with the hard steel door and the keypad
_sd.polygon([(OB1, OT), (WIN0, BACK_T), (WIN0, FLOOR_Y), (OB1, OB_BOT)], fill=(128, 134, 142))
_sd.polygon([(OB1, OB_BOT - 3), (WIN0, FLOOR_Y - 2), (WIN0, FLOOR_Y), (OB1, OB_BOT)], fill=(60, 64, 76))
_sd.line([(OB1, OT), (OB1, OB_BOT - 1)], fill=STEEL_L)
_sd.polygon([_sw(0.3, 0), _sw(0.94, 0), _sw(0.94, 0.88), _sw(0.3, 0.88)], fill=(70, 74, 82))     # heavy frame
_sd.polygon([_sw(0.36, 0), _sw(0.9, 0), _sw(0.9, 0.84), _sw(0.36, 0.84)], fill=(112, 118, 126))  # the steel leaf
_sd.polygon([_sw(0.36, 0.72), _sw(0.9, 0.72), _sw(0.9, 0.84), _sw(0.36, 0.84)], fill=(102, 108, 116))
_sd.polygon([_sw(0.36, 0), _sw(0.9, 0), _sw(0.9, 0.12), _sw(0.36, 0.12)], fill=(92, 98, 106))   # kick plate
for v in (0.16, 0.6, 0.7):                                             # rivets along its edges
    for f in (0.42, 0.84):
        x, y = _sw(f, v); _sd.point([(int(x), int(y))], fill=STEEL_L)
_sd.polygon([_sw(0.4, 0.36), _sw(0.5, 0.36), _sw(0.5, 0.39), _sw(0.4, 0.39)], fill=(186, 190, 196))  # push bar
_sd.polygon([_sw(0.4, 0.33), _sw(0.44, 0.33), _sw(0.44, 0.42), _sw(0.4, 0.42)], fill=(60, 62, 70))    # lock
# the keypad: a solid box standing off the wall at the door's front side, buttons on its face
kx, ky = _sw(0.14, 0.46)
kx, ky = int(kx), int(ky)
_sd.polygon([(kx - 1, ky - 9), (kx + 2, ky - 10), (kx + 2, ky), (kx - 1, ky + 1)], fill=(40, 42, 48))   # its edge, toward the front
_sd.polygon([(kx - 1, ky - 9), (kx + 6, ky - 9), (kx + 8, ky - 10), (kx + 2, ky - 10)], fill=(96, 100, 108))  # its top
_sd.rectangle([kx + 2, ky - 9, kx + 7, ky], fill=(58, 62, 70))        # its face
_sd.rectangle([kx + 3, ky - 8, kx + 6, ky - 7], fill=(60, 110, 90))   # a little screen
for r in range(3):
    for cc in range(2):
        _sd.point([(kx + 3 + cc * 2, ky - 5 + r * 2)], fill=(186, 190, 196))
_sd.point([(kx + 6, ky - 9)], fill=(220, 50, 40))                      # red light: locked
_sd.line([(kx + 8, ky - 9), (kx + 8, ky)], fill=(30, 32, 36))          # its shadow on the wall
# mirror the whole block across onto the girls' side
_sa = np.array(_sec, dtype=np.int16)
for bx in range(OB0, WIN0):
    img[:, GIRLS0 + BOYS1 - 1 - bx] = _sa[:, bx]
front_pillar(598, 10)
rect(488, CEIL + 4, 496, CEIL + 12, (230, 230, 226))                   # the clock, on the royal blue
px(492, CEIL + 7, (30, 30, 34)); px(492, CEIL + 6, (30, 30, 34)); px(493, CEIL + 8, (30, 30, 34))

# ------------------------------------------------------------------ the pile, in the middle of the office
PX = MIDC                                                              # drawn here only to be lifted into the desk
_before = img.copy()
for layer in range(9):                                                 # bottom of the heap up
    n = 9 - layer
    for _ in range(n):
        u = rnd.uniform(-1, 1)
        x = int(PX + u * (30 - layer * 3))
        y = FLOOR_Y + 22 - layer * 4 + rnd.randint(-1, 1)
        body_lump(x, y, 1.0, 0.85 + 0.02 * layer)
pile_mask = np.any(img != _before, axis=2)
pile_rgb = img.copy()
img[:] = _before                                                      # the pile now lives in the desk (foreground)
PILE_DY = -10
# ------------------------------------------------------------------ wear
for _ in range(30):
    cx_, cy_ = rnd.randrange(W), rnd.randrange(CEIL + 10, FLOOR_Y - 8)
    for _ in range(50):
        x, y = int(nrng.normal(cx_, 7)), int(nrng.normal(cy_, 4))
        if CEIL + 10 <= y < FLOOR_Y and not (MID0 <= x < MID1 and y >= 27) and not ((BOYS0 <= x < BOYS1 or GIRLS0 <= x < GIRLS1) and y >= CEIL + 26):
            shade(x, y, x + 1, y + 1, 0.86)
for _ in range(260):
    x, y = rnd.randrange(W), rnd.randrange(FLOOR_Y + 2, H)
    px(x, y, rnd.choice([(170, 168, 162), (140, 138, 132)]))

# ------------------------------------------------------------------ decay: the lobby after the fall, to match the rest of the school
drnd = random.Random(404)


_CRACKS = True
_HOLES = False                                                           # Martin: cracks yes, but no punched-through holes
def _crack(cx, cy, x0, y0, x1, y1, n=8, reach=16, hole=False):
    """A spider crack in a pane: rays out from the impact, a broken ring round it, kept inside the pane."""
    def ok(x, y):
        return x0 <= x < x1 and y0 <= y < y1
    for k in range(n):
        a = 2 * np.pi * k / n + drnd.uniform(-0.3, 0.3)
        x, y = float(cx), float(cy)
        ln = drnd.randint(reach // 2, reach)
        for _ in range(ln):
            a += drnd.uniform(-0.25, 0.25)
            x += np.cos(a); y += np.sin(a)
            if not ok(int(x), int(y)):
                break
            if _CRACKS: px(int(x), int(y), (226, 232, 234))
    for r in (3, 6):
        for k in range(18):
            if drnd.random() < 0.6:
                a = 2 * np.pi * k / 18
                x, y = int(cx + r * np.cos(a)), int(cy + r * 0.8 * np.sin(a))
                if ok(x, y):
                    if _CRACKS: px(x, y, (210, 216, 220))
    if hole:
        for y in range(cy - 3, cy + 4):
            for x in range(cx - 3, cx + 4):
                if (x - cx) ** 2 + (y - cy) ** 2 <= 9 + drnd.randint(-2, 2) and ok(x, y):
                    if _HOLES: img[y, x] = (36, 38, 42)


def _stain(x, y0, w, ln):
    """A water stain running down a wall from a leak in the ceiling: a soft brownish tide, fading."""
    for yy in range(y0, min(FLOOR_Y, y0 + ln)):
        f = (yy - y0) / ln
        ww = max(1, int(w * (1 - 0.5 * f)))
        for xx in range(x - ww, x + ww + 1):
            if 0 <= xx < W:
                e = abs(xx - x) / (ww + 0.5)
                k = 1 - 0.16 * (1 - f) * (1 - e * e)
                img[yy, xx] = (img[yy, xx] * np.array([k, k * 0.96, k * 0.86])).astype(np.int16)
        if yy == y0 + ln - 1:
            img[yy, x - ww:x + ww + 1] = (img[yy, x - ww:x + ww + 1] * 0.86).astype(np.int16)   # the tide line

def _debris(cx, cy, spread, count):
    for _ in range(count):
        x = int(drnd.gauss(cx, spread)); y = int(drnd.gauss(cy, 2.5))
        y = max(FLOOR_Y + 1, min(H - 12, y))
        w, h = drnd.randint(1, 4), drnd.randint(1, 2)
        col = drnd.choice([(204, 202, 194), (184, 182, 174), (150, 146, 140), (110, 108, 104), (88, 86, 82)])
        rect(x, y, x + w, y + h, col)
        rect(x, y + h, x + w, y + h + 1, (96, 94, 90))                  # its little shadow


# grime over everything: soft blotches, and heavier toward the floor
gk = np.ones((H, W), np.float32)
for _ in range(70):
    cx_, cy_ = drnd.randrange(W), drnd.randrange(CEIL, FLOOR_Y)
    r = drnd.randint(6, 18)
    y0_, y1_, x0_, x1_ = max(0, cy_ - r), min(H, cy_ + r), max(0, cx_ - 2 * r), min(W, cx_ + 2 * r)
    yy, xx = np.mgrid[y0_:y1_, x0_:x1_]
    d = ((xx - cx_) / (2.0 * r)) ** 2 + ((yy - cy_) / float(r)) ** 2
    gk[y0_:y1_, x0_:x1_] *= 1 - 0.07 * np.clip(1 - d, 0, 1)
yy, xx = np.mgrid[0:H, 0:W]
gk *= 1 - 0.07 * np.clip((yy - 60) / 52.0, 0, 1) * (yy < FLOOR_Y)
img[:] = (img * (0.93 * gk)[..., None]).astype(np.int16)
for y in range(FLOOR_Y - 8, FLOOR_Y):                                   # dirt banked against the walls' feet
    img[y] = (img[y] * (0.97 - 0.012 * (y - FLOOR_Y + 8))).astype(np.int16)

# the ceiling has come apart: a few ragged holes (dark void, a duct, cables hanging out), a panel hanging by a corner
for (hx, hw) in ((30, 20), (196, 14), (420, 22), (540, 12)):
    for x in range(hx, hx + hw):
        top_ = drnd.randint(0, 2); bot_ = CEIL - 3 - drnd.randint(0, 5)
        rect(x, top_, x + 1, bot_, (40, 38, 36))
        if drnd.random() < 0.5:
            px(x, bot_, (150, 148, 140))                                # a broken edge of panel
    rect(hx + 2, 2, hx + hw - 2, 4, (80, 82, 84))                       # a duct up in the dark
    for c in range(2):                                                  # cables sagging out
        x0c = hx + 3 + c * (hw - 7)
        ln = 10 + c * 7
        for i in range(ln):
            px(x0c + int(2 * np.sin(i / 4.0 + c)), CEIL - 4 + i, (34, 34, 38))
for (hx, side) in ((96, 1), (480, -1)):                                 # a panel hanging down by one corner
    rect(hx, 0, hx + 12, CEIL - 3, (40, 38, 36))
    for i in range(12):
        drop = (i if side > 0 else 11 - i)
        rect(hx + i, CEIL - 3 + drop // 2, hx + i + 1, CEIL + 2 + drop, (196, 194, 186))
        px(hx + i, CEIL + 2 + drop, (140, 138, 132))
# a light fixture swung down on its cable
line(250, 2, 252, 18, (30, 30, 34))
for i in range(14):
    rect(244 + i, 18 + i // 3, 245 + i, 21 + i // 3, (186, 190, 194))
    px(244 + i, 21 + i // 3, (120, 124, 128))

# leaks: water stains down the walls and the pillars
for (sx, sy, sw, sl) in ((40, CEIL - 5, 5, 46), (88, CEIL - 5, 4, 70), (432, WTOP, 4, 30), (552, CEIL - 5, 5, 54), (604, CEIL, 3, 60)):
    _stain(sx, sy, sw, sl)

# cracked glass: the elevator windows on both sides, the security office, the boys' office window
_crack(150, 64, WIN0 + 3, WTOP + 3, BOYS1 - 3, FLOOR_Y - 2, n=9, reach=20)
_crack(208, 90, WIN0 + 3, WTOP + 3, BOYS1 - 3, FLOOR_Y - 2, n=7, reach=12, hole=True)
_crack(400, 76, GIRLS0 + 3, WTOP + 3, 485 - 3, FLOOR_Y - 2, n=8, reach=18)
_crack(462, 60, GIRLS0 + 3, WTOP + 3, 485 - 3, FLOOR_Y - 2, n=6, reach=10)
_CRACKS = False                                                         # Martin: not this one, on the security glass
_crack(530, 60, 503, 20, 595, 112, n=10, reach=22, hole=True)
_CRACKS = True
_crack(580, 100, 503, OT + 8, 595, OB_BOT - 8, n=6, reach=10)
_CRACKS = False                                                         # Martin: not on the boys' office window either
_crack(70, 52, 16, 38, 100, 74, n=7, reach=14)
_CRACKS = True

# a smeared bloody handprint dragged down the security glass, and a dried trail across the floor toward the desk
for i in range(18):
    x = 560 + i // 6; y = 76 + i
    rect(x - 2, y, x + 2 + (i < 4) * 2, y + 1, (98, 24, 22) if i % 3 else (124, 34, 30))
for (fx, fy) in ((556, 74), (558, 73), (561, 73), (563, 74)):           # the fingers
    rect(fx, fy - 4, fx + 1, fy, (110, 28, 26))
for i in range(60):
    x = 470 - i * 2 + drnd.randint(-1, 1); y = FLOOR_Y + 6 + int(5 * np.sin(i / 9.0))
    if drnd.random() < 0.85:
        rect(x, y, x + 2, y + 1 + (i % 4 == 0), drnd.choice([(92, 24, 22), (110, 30, 26), (80, 22, 20)]))

# what came down: ceiling tile, plaster and glass on the floor, under the holes and the cracked panes
for (dx, cnt) in ((36, 30), (100, 18), (200, 30), (428, 30), (484, 18), (544, 26), (150, 14), (400, 14), (530, 20)):
    _debris(dx + 6, FLOOR_Y + 5, 7, cnt)
for _ in range(40):                                                     # glass, glinting
    x, y = drnd.randrange(120, 600), drnd.randrange(FLOOR_Y + 1, FLOOR_Y + 14)
    if not (MID0 - 10 < x < MID1 + 10):
        px(x, y, (220, 230, 234))
# a fallen ceiling panel lying flat, and papers drifted everywhere
rect(96, FLOOR_Y + 9, 116, FLOOR_Y + 13, (196, 194, 186)); rect(96, FLOOR_Y + 13, 116, FLOOR_Y + 14, (120, 118, 112))
rect(492, FLOOR_Y + 3, 508, FLOOR_Y + 6, (196, 194, 186)); rect(492, FLOOR_Y + 6, 508, FLOOR_Y + 7, (120, 118, 112))
for _ in range(26):
    x, y = drnd.randrange(8, W - 8), drnd.randrange(FLOOR_Y + 2, H - 4)
    rect(x, y, x + drnd.randint(3, 6), y + 1, drnd.choice([(228, 224, 210), (214, 208, 170), (200, 206, 214)]))
# a puddle under the worst leak, dark and flat
for y in range(FLOOR_Y + 2, FLOOR_Y + 7):
    w = 14 - abs(y - FLOOR_Y - 4) * 3
    img[y, 86 - w:86 + w] = (img[y, 86 - w:86 + w] * np.array([0.62, 0.66, 0.7])).astype(np.int16)
for _ in range(16):                                                     # grit and chips out on the near floor too
    _debris(drnd.randrange(10, W - 10), drnd.randrange(FLOOR_Y + 14, H - 14), 4, 5)
# the girls' elevator room has caved in (Martin): its roof came down, a slab and a heap of rubble fill it behind
# the glass, so there is no getting in there. The steel posts of the window stay standing in front of it.
CX0, CX1, CY0, CY1 = 384, 483, WTOP + 3, 108                                  # the room, seen through the glass
_keep = img.copy()
crnd = random.Random(77)
img[CY0:CY1, CX0:CX1] = (_keep[CY0:CY1, CX0:CX1] * 0.5).astype(np.int16)   # the room behind, its stairs and elevator, in dusty dark
for y in range(CY0, CY0 + 20):                                          # a little grey light falling in from above
    for x in range(CX0 + 30, CX0 + 70):
        if crnd.random() < 0.25 * (1 - (y - CY0) / 20):
            img[y, x] = (img[y, x] + np.array([30, 30, 28])).astype(np.int16)
# the heap: big broken chunks of concrete, ceiling tile, brick and plaster, highest on the left, dark crevices between
def _htop(x):
    return CY1 - int(44 * (1 - (x - CX0) / (CX1 - CX0)) ** 0.8) - 10
for x in range(CX0, CX1):
    rect(x, _htop(x) + 2, x + 1, CY1, (58, 56, 54))
chunks = []
for _ in range(300):
    x = crnd.randrange(CX0 - 2, CX1)
    y = crnd.randint(_htop(max(CX0, min(CX1 - 1, x))), CY1)
    chunks.append((y, x))
chunks.sort()
_pre = img.copy()
_cl = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)); _cd = _ID.Draw(_cl)
for (y, x) in chunks:
    w, h = crnd.randint(4, 11), crnd.randint(3, 6)
    base = crnd.choice([(150, 146, 138), (138, 134, 126), (118, 114, 108), (190, 188, 180), (166, 160, 150), (128, 70, 52)])
    sk = crnd.randint(-2, 2)
    pts = [(x, y), (x + w, y + sk), (x + w + 1, y + h), (x - 1, y + h + 1)]
    _cd.polygon(pts, fill=tuple(int(c * 0.72) for c in base))                   # its shadowed body
    _cd.polygon([(x, y), (x + w, y + sk), (x + w - 1, y + sk + 2), (x + 1, y + 2)], fill=base)   # its lit top
    _cd.line([(x - 1, y + h + 1), (x + w + 1, y + h)], fill=(44, 42, 40))       # the crevice under it
img[:] = np.array(_cl, dtype=np.int16)
img[:, :CX0] = _pre[:, :CX0]; img[:, CX1:] = _pre[:, CX1:]; img[CY1:] = _pre[CY1:]   # the heap stays inside the room
for x in range(CX0, CX1):                                               # keep the heap inside its profile
    img[CY0:max(CY0, _htop(x) - 2), x] = (_keep[CY0:max(CY0, _htop(x) - 2), x] * 0.5).astype(np.int16)
# the roof slab, broken off and lying across the heap from the top right down to the left
for i in range(CX1 - CX0):
    x = CX1 - 1 - i
    yt = CY0 + 2 + int(i * 0.4)
    th = 8 + (i % 7 == 0)
    rect(x, yt, x + 1, yt + th, (146, 142, 134))
    px(x, yt, (180, 176, 168))
    rect(x, yt + th, x + 1, yt + th + 3, (84, 82, 78))
    if i % 9 == 0:
        px(x, yt + 3, (118, 114, 108))
for _ in range(9):                                                      # rebar bent out of the broken concrete
    x, y = crnd.randrange(CX0 + 6, CX1 - 6), crnd.randrange(CY0 + 20, CY1 - 10)
    ln = crnd.randint(5, 12)
    dx = crnd.choice([-1, 1])
    for k in range(ln):
        px(x + dx * k // 2, y - k, (70, 52, 40))
for _ in range(30):                                                     # dust hanging in the air
    x, y = crnd.randrange(CX0, CX1), crnd.randrange(CY0, CY1)
    img[y, x] = (img[y, x] * 0.6 + np.array([160, 156, 148]) * 0.4).astype(np.int16)
# the ceiling over it has gone: a ragged hole, panels hanging down into the gap, the blue band above the window sagging
for x in range(381, 486):
    if 392 <= x < 476:
        rect(x, 2 + crnd.randint(0, 2), x + 1, CEIL - 2 - crnd.randint(0, 4), (36, 34, 32))
    if crnd.random() < 0.3:
        px(x, CEIL - 2, (150, 148, 140))
for (hx, d) in ((392, 1), (430, -1), (466, 1)):
    for i in range(10):
        drop = i if d > 0 else 9 - i
        rect(hx + i, CEIL - 3 + drop // 2, hx + i + 1, CEIL + 2 + drop, (190, 188, 180))
band = _keep[CEIL:CEIL + 11, 381:486].copy()                            # the royal blue band over the window, bowed down
for i in range(105):
    sag = int(7 * np.sin(np.pi * i / 104))
    img[CEIL:CEIL + 11 + sag, 381 + i] = img[CEIL, 381 + i]
    img[CEIL + sag:CEIL + 11 + sag, 381 + i] = band[:, i]
    img[CEIL:CEIL + sag, 381 + i] = (36, 34, 32)
# the window's steel posts still stand in front of it all
for c0 in (381, 415, 449, 483):
    img[CEIL + 11:FLOOR_Y, c0:c0 + 3] = _keep[CEIL + 11:FLOOR_Y, c0:c0 + 3]
img[CY1:FLOOR_Y, 381:486] = _keep[CY1:FLOOR_Y, 381:486]                 # and the sill
_debris(430, FLOOR_Y + 4, 16, 40)                                       # what spilled out under the window

# the boys' elevator room has caved in too (Martin), but only over the stairs: the elevator stays clear. The
# rubble has come down through a hole in the ceiling and heaped up into a ramp you could climb to the 2nd floor.
BX0, BX1, BY0, BY1 = WIN0 + 3, 188, WTOP + 3, FLOOR_Y - 7              # over the stair door (buried), stopping at the elevator's frame
_bkeep = img.copy()
brnd = random.Random(91)
def _btop(x):                                                           # the ramp: up at the ceiling hole on the left, down to the floor at the right
    if x < 150:                                                         # over the stairs: buried nearly to the ceiling
        return int(BY0 + 4 + 8 * (x - BX0) / (150 - BX0))
    if x < 182:                                                         # its shoulder slumps: the stair door shows over it, a clear gap (Martin)
        return int(BY0 + 12 + 34 * ((x - 150) / (182 - 150)) ** 0.7)
    return int(BY0 + 46 + (BY1 - BY0 - 46) * (x - 182) / (BX1 - 182))    # its face, dropping to the floor beside the elevator
for x in range(BX0, BX1):                                               # the dark mass under the chunks
    rect(x, _btop(x) + 2, x + 1, BY1, (56, 54, 52))
_bc = []
for _ in range(220):
    x = brnd.randrange(BX0 - 2, BX1 - 2)
    y = brnd.randint(_btop(max(BX0, min(BX1 - 1, x))), BY1)
    _bc.append((y, x))
_bc.sort()
_bl = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)); _bd = _ID.Draw(_bl)
for (y, x) in _bc:
    w, h = brnd.randint(4, 10), brnd.randint(3, 5)
    base = brnd.choice([(150, 146, 138), (138, 134, 126), (118, 114, 108), (190, 188, 180), (166, 160, 150), (128, 70, 52)])
    sk = brnd.randint(-1, 1)
    _bd.polygon([(x, y), (x + w, y + sk), (x + w + 1, y + h), (x - 1, y + h + 1)], fill=tuple(int(c * 0.72) for c in base))
    _bd.polygon([(x, y), (x + w, y + sk), (x + w - 1, y + sk + 2), (x + 1, y + 2)], fill=base)
    _bd.line([(x - 1, y + h + 1), (x + w + 1, y + h)], fill=(44, 42, 40))
for k in range(6):                                                      # broken slabs lying flat up the slope: footholds, a way up
    sx = BX1 - 2 - k * 4 if k < 3 else BX1 - 14 - (k - 3) * 14
    sy = _btop(sx) - 1
    _bd.rectangle([sx - 7, sy, sx + 3, sy + 1], fill=(176, 172, 164))
    _bd.rectangle([sx - 7, sy + 2, sx + 3, sy + 3], fill=(96, 92, 86))
img[:] = np.array(_bl, dtype=np.int16)
img[:, :BX0] = _bkeep[:, :BX0]; img[:, BX1 + 2:] = _bkeep[:, BX1 + 2:]; img[BY1 + 1:] = _bkeep[BY1 + 1:]
for x in range(BX0, BX1 + 2):                                           # keep it inside its profile
    t = _btop(min(x, BX1 - 1)) - 2
    if t > BY0:
        img[BY0:t, x] = _bkeep[BY0:t, x]
# the hole it fell through, at the top of the room: dark, ragged, a hanging ceiling panel, cables, bent rebar
for x in range(BX0, BX0 + 44):
    d = 5 + int(3 * np.sin(x * 0.7)) + brnd.randint(0, 2) - max(0, x - BX0 - 32) // 2
    if d > 0:
        rect(x, BY0, x + 1, BY0 + d, (30, 28, 26))
        px(x, BY0 + d, (150, 148, 140))
for i in range(9):                                                      # a panel hanging down from the hole's edge
    rect(BX0 + 30 + i, BY0 + 3 + i // 2, BX0 + 31 + i, BY0 + 6 + i, (190, 188, 180))
for c in range(3):                                                      # cables
    x0c = BX0 + 6 + c * 9
    for i in range(6 + c * 3):
        px(x0c + int(1.5 * np.sin(i / 3.0 + c)), BY0 + 5 + i, (34, 34, 38))
for _ in range(6):
    x, y = brnd.randrange(BX0 + 4, BX1 - 14), brnd.randrange(BY0 + 10, BY1 - 6)
    if y >= _btop(x) + 3:
        for k in range(brnd.randint(4, 8)):
            px(x + k // 2, y - k, (70, 52, 40))
for _ in range(24):                                                     # dust in the air
    x, y = brnd.randrange(BX0, BX1), brnd.randrange(BY0, BY1)
    img[y, x] = (img[y, x] * 0.6 + np.array([160, 156, 148]) * 0.4).astype(np.int16)
for c0 in (WIN0, WIN0 + 34, WIN0 + 68):                                 # the window's steel posts stay in front
    img[WTOP:FLOOR_Y, c0:c0 + 3] = _bkeep[WTOP:FLOOR_Y, c0:c0 + 3]
img[WTOP:BY0, BX0:BX1] = _bkeep[WTOP:BY0, BX0:BX1]                      # and its head rail
_debris(150, FLOOR_Y + 4, 12, 26)                                       # what spilled out under the window

out = np.clip(img * 0.92 * np.array([1.0, 0.98, 0.95]), 0, 255).astype(np.uint8)   # "normal for now"
im = Image.fromarray(out, "RGB").quantize(colors=96, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
# the dead, scattered round the desk: realistic renders pixelated like the pile (sources and steps in
# MartinQuest4Ever_work/office_bodies/SOURCES.md). Pasted after the quantize so they keep their own colours.
BODIES = [("bodies_b_03", 150, 136), ("bodies_a_04", 192, 124), ("bodies_a_03", 214, 129), ("bodies_a_02", 258, 122),
          ("bodies_b_05", 334, 121), ("bodies_b_02", 372, 135), ("bodies_b_01", 418, 128), ("bodies_a_01", 470, 137)]
im = im.convert("RGBA")
# so many dead at the desk they overflow it (Martin): banked up against both ends of the desk and spilling
# out toward us, on the floor behind the party so they walk over them. Far ones first. (name, x, foot y, mirrored)
BANK = [("bodies_a_05", 212, 128, False), ("bodies_b_05", 358, 127, True), ("bodies_b_04", 194, 140, True),
        ("bodies_a_04", 382, 136, True), ("bodies_a_03", 226, 139, False), ("bodies_b_01", 362, 140, True),
        ("bodies_b_02", 176, 153, False), ("bodies_b_03", 390, 153, True), ("bodies_a_02", 214, 155, True),
        ("bodies_a_01", 342, 155, False)]
from PIL import ImageOps as _IOb
for name, bx, by, mir in [(n_, x_, y_, False) for n_, x_, y_ in BODIES] + BANK:
    sp = Image.open(ROOT / "assets" / "gssm" / "office_bodies" / f"{name}.png").convert("RGBA")
    if mir:
        sp = _IOb.mirror(sp)
    im.alpha_composite(sp, (bx, by - sp.height))
im = im.convert("RGB")
dest = ROOT / "assets" / "gssm" / "bg_rotunda.png"
im.save(dest)
print("wrote", dest)

# ------------------------------------------------------------------ the front desk, its own layer in front of the party
# fg_rotunda.png: the same size as the background, clear except the desk. The level draws it over the
# party (scripts/gssm/level.gd, "fg_<area>.png"), so you walk behind it. An island of dark wood, the
# way it stands in the tour at 0:20: a long front with angled ends, a navy top.
fg = np.zeros((H, W, 4), np.int16)


def frect(x0, y0, x1, y1, col):
    x0, x1 = max(0, int(x0)), min(W, int(x1))
    y0, y1 = max(0, int(y0)), min(H, int(y1))
    if x0 < x1 and y0 < y1:
        fg[y0:y1, x0:x1, :3] = col
        fg[y0:y1, x0:x1, 3] = 255


# the front desk, flat (2D) and pulled toward the camera so the bottom of the frame cuts its front in half;
# the courtyard's pile of bodies (the same cut-out asset, tools/build_gssm_courtyard_painted.py) heaped on it
import sys as _sys
_sys.path.insert(0, str(ROOT / "tools"))
import build_gssm_courtyard_painted as _court
_court.PILE_W = 168                                                    # bodies the size of the ones on the floor (Martin)
_pile = _court.pixel_pile()

TOP, FACE = 118, 124                                                   # its top surface, then the front (cut off)
HALF, SIDE = 46, 14                                                    # front half-width, angled end width
PB = 142                                                                # the heap sinks behind the front so heads show over it
_pa = np.array(_pile, np.int16)
py0, px0 = PB - _pile.height, MIDC - _pile.width // 2
# the heap is wider than the desk: what spills past its ends lies on the floor behind the party (background)
_bgp = Image.open(ROOT / "assets" / "gssm" / "bg_rotunda.png").convert("RGBA")
_bga = _bgp.load()
for y in range(_pile.height):
    for x in range(_pile.width):
        if _pa[y, x, 3] and 0 <= py0 + y < H and 0 <= px0 + x < W and abs(px0 + x - MIDC) >= HALF + SIDE:
            _bga[px0 + x, py0 + y] = tuple(int(c) for c in _pa[y, x, :3]) + (255,)
            continue
        if _pa[y, x, 3] and 0 <= py0 + y < H and 0 <= px0 + x < W:
            fg[py0 + y, px0 + x, :3] = _pa[y, x, :3]
            fg[py0 + y, px0 + x, 3] = 255
_bgp.save(ROOT / "assets" / "gssm" / "bg_rotunda.png")
_pile_fg = fg.copy()                                                   # kept so the bodies keep their own palette
for y in range(TOP, FACE):                                             # the top surface, seen from a little above
    k = (y - TOP) / (FACE - TOP)
    w0 = HALF + SIDE * k
    for x in range(int(MIDC - w0), int(MIDC + w0)):
        if not (fg[y, x, 3] and y < TOP + 3):                          # the heap's bottom rests on it
            fg[y, x, :3] = (36, 44, 70) if y > TOP else (60, 72, 110)
            fg[y, x, 3] = 255
for y in range(FACE, H):                                               # the angled ends
    frect(MIDC - HALF - SIDE, y, MIDC - HALF, y + 1, (62, 42, 28))
    frect(MIDC + HALF, y, MIDC + HALF + SIDE, y + 1, (54, 36, 24))
frect(MIDC - HALF, FACE, MIDC + HALF, H, (92, 64, 40))                 # the front
for x in range(MIDC - HALF + 3, MIDC + HALF - 3, 18):                  # its panels, running out of frame
    frect(x, FACE + 4, x + 15, H, (104, 74, 48))
    frect(x, FACE + 4, x + 15, FACE + 5, (70, 48, 30))
    frect(x + 14, FACE + 4, x + 15, H, (70, 48, 30))
for ex0, ex1 in ((MIDC - HALF - SIDE + 3, MIDC - HALF - 3), (MIDC + HALF + 3, MIDC + HALF + SIDE - 3)):
    frect(ex0, FACE + 4, ex1, H, (70, 48, 32))
frect(MIDC - HALF - SIDE, FACE, MIDC + HALF + SIDE, FACE + 2, (30, 34, 52))   # the top's lip
frect(MIDC - HALF, FACE, MIDC - HALF + 1, H, (40, 28, 18))             # the corners
frect(MIDC + HALF - 1, FACE, MIDC + HALF, H, (40, 28, 18))
for _ in range(60):                                                    # scuffs and dust
    x, y = rnd.randrange(MIDC - HALF - SIDE, MIDC + HALF + SIDE), rnd.randrange(FACE + 2, H)
    if fg[y, x, 3]:
        fg[y, x, :3] = np.clip(fg[y, x, :3] * rnd.uniform(0.8, 1.15), 0, 255)
rgb = np.clip(fg[..., :3] * 0.92 * np.array([1.0, 0.98, 0.95]), 0, 255).astype(np.uint8)
q = np.array(Image.fromarray(rgb, "RGB").quantize(colors=64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB"))
out_fg = np.dstack([q, np.where(fg[..., 3] > 0, 255, 0).astype(np.uint8)])
_keep = (_pile_fg[..., 3] > 0) & np.all(fg[..., :3] == _pile_fg[..., :3], axis=2)
out_fg[_keep, :3] = _pile_fg[_keep, :3]                                  # the pile, ungraded, as in the courtyard
# the ones draped over the desk's front edge sit in front of the party, like the desk; the rest of the
# overflow is on the floor in the background, so the party walks over them. Far ones first. (name, x, foot y, mirrored)
from PIL import ImageOps as _IO
OVERFLOW = [("bodies_a_01", 266, 134, True), ("bodies_b_04", 298, 138, False)]     # draped over the desk's front: in front

_ofg = Image.fromarray(out_fg.astype(np.uint8), "RGBA")
for name, bx, by, mir in OVERFLOW:
    sp = Image.open(ROOT / "assets" / "gssm" / "office_bodies" / f"{name}.png").convert("RGBA")
    if mir:
        sp = _IO.mirror(sp)
    _ofg.alpha_composite(sp, (bx, by - sp.height))
out_fg = np.array(_ofg)
out_fg[out_fg[..., 3] == 0, :3] = 0
dest = ROOT / "assets" / "gssm" / "fg_rotunda.png"
Image.fromarray(out_fg, "RGBA").save(dest)
print("wrote", dest)
