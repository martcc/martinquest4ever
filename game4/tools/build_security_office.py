"""Draws assets/gssm/bg_security_office.png: the campus security office, the glass box on the girls' side of the
main office lobby behind the PIN-locked steel door. 256 x 150 pixel art (shown 4x, 1024 wide).

Martin: make it match what it looks like from the outside, small like the side office on the boys' side.
So it is what the lobby shows through the glass (tools/build_main_office.py, the girls'-side block), seen from
inside: the same cool grey walls and grey tile, the dead CCTV monitors on their shelf, the gold badge on a dark
wood plaque, the tall steel gun safe in the right corner, the steel desk with the radio, the blue logbook, a
coffee cup and papers, and the guard's black chair pushed back from it. The hard steel door is in the left wall
(from the lobby it is on the block's side wall, facing in), with the keypad's back plate and an exit button
beside it on this side. A few more security things: a key cabinet hanging open and empty, a campus map
(the U of the school, no text) and a clipboard on the right wall.
Decayed like the rest of the school: grime, a leak, a hole in the ceiling with cables, plaster and papers
on the floor.

Drawn as a small box seen from its open front (one-point perspective), like the side office and the nurse's
office, at the same scale (the party is ~55 px tall here, a desk ~26). No text anywhere.
The way out is the steel door in the left wall (E at it, no glow).
Also writes assets/gssm/security_safe_open.png, the safe standing open and empty, laid over the room once it's opened.
Everything is drawn here in code (no renders), so there are no high-res originals to keep for this room.
Run from game4/:  python tools/build_security_office.py
"""
from pathlib import Path
import random
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
W, H = 256, 150
VX, VY = 128, 70                       # vanishing point
BX0, BX1, BY0, BY1 = 72, 184, 44, 112  # the back wall
RX0, RX1 = 43, 213                     # the room is only this wide (as the side office): black bars either side
img = np.zeros((H, W, 3), np.int16)


WALL = (132, 138, 142)                 # the guards' room as seen through the glass from the lobby
TRIM = (146, 150, 154)
TILE = np.array([104, 106, 108])
CEIL = (206, 208, 206)
STEEL, STEEL_D, STEEL_L = (150, 156, 164), (92, 96, 104), (196, 202, 208)


def rect(x0, y0, x1, y1, col):
    x0, x1 = max(0, int(x0)), min(W, int(x1))
    y0, y1 = max(0, int(y0)), min(H, int(y1))
    if x0 < x1 and y0 < y1:
        img[y0:y1, x0:x1] = col


def px(x, y, col):
    x, y = int(x), int(y)
    if 0 <= x < W and 0 <= y < H:
        img[y, x] = col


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


def depth(x):
    """How much nearer than the back wall a side-wall column is (1 at the back corners)."""
    return abs(x - VX) / (VX - BX0)


def wy(x, y):
    """A height on the back wall (y), carried along the side wall to column x."""
    return VY + (y - VY) * max(1.0, depth(x))


def side(x):
    return x < BX0 or x >= BX1


def side_quad(xa, xb, ya, yb, col):
    """A flat thing on a side wall, between back-wall heights ya..yb, columns xa..xb."""
    for x in range(xa, xb):
        rect(x, wy(x, ya), x + 1, wy(x, yb), col)



def render(open_safe):
    """Draws the room into img; open_safe draws the gun safe standing open and empty. Returns (out, q):
    the picture before and after the palette squeeze."""
    global img, rnd, nrng
    rnd = random.Random(88)
    nrng = np.random.default_rng(88)
    img = np.zeros((H, W, 3), np.int16)
    # ------------------------------------------------------------------ ceiling: drop-ceiling panels running back
    for y in range(0, BY0):
        rect(0, y, W, y + 1, CEIL)
    for i in range(-14, 26):
        bx = BX0 + i * 12
        line(VX + (bx - VX) * (VY - 0) / (VY - BY0), 0, bx, BY0, (184, 186, 186))
    for yb in (BY0 - 1, 21, 9):
        rect(0, yb, W, yb + 1, (184, 186, 186))
    for x0_ in (98, 142):                                                  # panel lights, dead
        rect(x0_, 27, x0_ + 16, 31, (180, 186, 190))
        rect(x0_, 31, x0_ + 16, 32, (152, 158, 162))
    rect(BX0, BY0 - 2, BX1, BY0, (170, 172, 172))

    # ------------------------------------------------------------------ floor: plain grey tile, as through the glass
    for y in range(BY1, H):
        rect(0, y, W, y + 1, TILE * (0.92 + 0.08 * (y - BY1) / (H - BY1)))
    for _ in range(800):                                                   # speckle
        x, y = rnd.randrange(W), rnd.randrange(BY1, H)
        img[y, x] = np.clip(img[y, x] * rnd.uniform(0.9, 1.06), 0, 255)
    for i in range(-20, 32):                                               # grout, running to the back
        bx = BX0 + i * 11
        line(bx, BY1, VX + (bx - VX) * (H - VY) / (BY1 - VY), H, (94, 96, 98))
    for yb in (BY1 + 4, BY1 + 10, BY1 + 18, BY1 + 29, BY1 + 44):         # and across, wider as they come near
        rect(0, yb, W, yb + 1, (94, 96, 98))

    # ------------------------------------------------------------------ walls: cool grey, a light trim along the top, a dark skirting
    for x in range(W):
        if side(x):
            top, bot = wy(x, BY0), wy(x, BY1)
            k = 0.84 if x < BX0 else 0.88                                  # the side walls catch less light
        else:
            top, bot, k = BY0, BY1, 1.0
        for y in range(max(0, int(top)), min(H, int(bot))):
            img[y, x] = [int(c * k) for c in WALL]
        for y in range(max(0, int(top)), min(H, int(wy(x, BY0 + 2)) if side(x) else BY0 + 2)):
            img[y, x] = [int(c * k) for c in TRIM]
        sk0 = wy(x, BY1 - 3) if side(x) else BY1 - 3
        for y in range(max(0, int(sk0)), min(H, int(bot))):
            img[y, x] = [int(c * k) for c in (88, 90, 96)]
    rect(BX0, BY0, BX0 + 1, BY1, (110, 116, 120))                          # the back corners
    rect(BX1 - 1, BY0, BX1, BY1, (116, 120, 126))
    for _ in range(700):                                                   # old paint, uneven
        x, y = rnd.randrange(W), rnd.randrange(0, H)
        if y < BY1 + 30 and 100 < img[y, x, 2] < 160:
            shade(x, y, x + 1, y + rnd.randrange(2, 6), rnd.uniform(0.95, 1.03))

    # ------------------------------------------------------------------ the CCTV monitors on their shelf, all dead (as from the lobby), the recorder under it
    for i, mx in enumerate((80, 94)):
        rect(mx, 60, mx + 12, 70, (34, 36, 40))                            # the casing
        rect(mx + 1, 61, mx + 11, 69, (48, 54, 60))                        # the dead screen
        rect(mx + 2, 62, mx + 5, 63, (70, 78, 86))                         # a dull reflection
        rect(mx + 4, 70, mx + 8, 71, (30, 32, 36))                         # its foot
    line(96, 61, 100, 66, (90, 98, 106)); line(100, 66, 99, 68, (90, 98, 106))   # one screen cracked
    px(101, 65, (90, 98, 106))
    rect(78, 71, 108, 73, (80, 82, 86)); rect(78, 73, 108, 74, (60, 62, 66))   # the shelf
    for bx_ in (80, 105):                                                  # its brackets
        line(bx_, 74, bx_, 78, (70, 72, 76)); line(bx_, 78, bx_ + 2, 74, (70, 72, 76))
    rect(84, 75, 102, 79, (30, 30, 34)); rect(84, 75, 102, 76, (54, 54, 60))     # the recorder box hanging under it
    px(86, 77, (90, 30, 30))                                               # its power light, off
    for k in range(3):                                                     # cables down the wall to the floor
        line(88 + k * 4, 79, 89 + k * 3, BY1 - 3, (40, 40, 44))

    # ------------------------------------------------------------------ the badge: a gold shield on a dark wood plaque (as from the lobby)
    bxp, byp = 114, 58
    rect(bxp, byp, bxp + 12, byp + 14, (70, 46, 30)); rect(bxp, byp, bxp + 12, byp + 1, (104, 72, 48))
    rect(bxp + 11, byp, bxp + 12, byp + 14, (50, 32, 20)); rect(bxp, byp + 13, bxp + 12, byp + 14, (50, 32, 20))
    SHIELD = [(bxp + 3, byp + 3), (bxp + 9, byp + 3), (bxp + 10, byp + 6), (bxp + 8, byp + 10),
              (bxp + 6, byp + 11), (bxp + 4, byp + 10), (bxp + 2, byp + 6)]
    for y in range(byp + 3, byp + 12):                                     # filled shield
        xs = []
        for i in range(len(SHIELD)):
            (x1, y1), (x2, y2) = SHIELD[i], SHIELD[(i + 1) % len(SHIELD)]
            if (y1 <= y < y2) or (y2 <= y < y1):
                xs.append(x1 + (y - y1) * (x2 - x1) / (y2 - y1))
        if len(xs) >= 2:
            rect(round(min(xs)), y, round(max(xs)) + 1, y + 1, (226, 180, 52))
    rect(bxp + 3, byp + 3, bxp + 10, byp + 4, (255, 232, 140))             # its top edge catching the light
    px(bxp + 6, byp + 6, (170, 120, 30)); px(bxp + 5, byp + 7, (170, 120, 30)); px(bxp + 7, byp + 7, (170, 120, 30))   # the star
    px(bxp + 6, byp + 7, (255, 228, 120)); px(bxp + 4, byp + 5, (255, 236, 160))
    rect(bxp + 3, byp + 15, bxp + 9, byp + 16, (60, 62, 66))               # a little plate under it (blank)

    # ------------------------------------------------------------------ the gun safe: a tall dark steel box in the right corner, dial and spoked handle
    gx0, gx1, gtop, gd = 156, 176, 62, 5
    rect(gx0, gtop, gx1, BY1 + 4, (58, 62, 70))                            # its door face
    rect(gx0 - gd, gtop - gd + 1, gx0, BY1 + 4, (40, 42, 48))              # its side, toward the middle
    for i in range(gd):
        rect(gx0 - i, gtop - i, gx1 - i, gtop - i + 1, (84, 88, 96))       # its top, seen from below a little (no: just its lip)
    rect(gx0 - gd, gtop - gd, gx1 - gd, gtop - gd + 1, (100, 104, 112))
    rect(gx0 + 2, gtop + 2, gx1 - 2, BY1 + 2, (66, 70, 78))                # the inset door
    rect(gx0 + 2, gtop + 2, gx1 - 2, gtop + 3, (86, 90, 98))
    rect(gx1 - 3, gtop + 2, gx1 - 2, BY1 + 2, (46, 48, 54))
    for y in (gtop + 8, BY1 - 6):                                          # hinges on its right edge
        rect(gx1 - 3, y, gx1 - 1, y + 3, (38, 40, 44))
    DCX, DCY = gx0 + 10, gtop + 14                                         # the dial
    for y in range(DCY - 3, DCY + 4):
        for x in range(DCX - 3, DCX + 4):
            d = (x - DCX) ** 2 + (y - DCY) ** 2
            if d <= 10:
                px(x, y, (176, 178, 182) if d > 2 else (130, 132, 136))
    px(DCX, DCY - 2, (40, 40, 44)); px(DCX - 1, DCY - 3, (220, 222, 226))
    HCX, HCY = gx0 + 10, gtop + 26                                         # the spoked handle
    for a in (0.3, 2.4, 4.5):
        line(HCX, HCY, HCX + round(4 * np.cos(a)), HCY + round(4 * np.sin(a)), (176, 178, 182))
        px(HCX + round(4 * np.cos(a)), HCY + round(4 * np.sin(a)), (210, 212, 216))
    px(HCX, HCY, (90, 92, 96))
    rect(gx0 + 4, gtop + 36, gx1 - 4, gtop + 37, (50, 54, 60))             # a seam low on the door
    rect(gx0 - gd, BY1 + 4, gx1, BY1 + 6, (70, 72, 74))                    # its shadow on the tile
    if open_safe:
        # Martin: it opens when you look in it (2 Pistol Ammo). Its door has swung out to the right on its
        # hinges, and inside it is empty: a bare top shelf (where the ammo was) and a rack with no guns in it.
        rect(gx0 + 1, gtop + 1, gx1 - 1, BY1 + 3, (22, 24, 28))            # the dark inside
        rect(gx0 + 2, gtop + 2, gx1 - 2, BY1 + 2, (34, 36, 42))            # its back wall
        rect(gx0 + 1, gtop + 1, gx0 + 2, BY1 + 3, (46, 48, 54))            # the left wall's thickness, lit
        rect(gx0 + 2, gtop + 12, gx1 - 2, gtop + 13, (88, 92, 100))        # the top shelf, empty
        rect(gx0 + 2, gtop + 13, gx1 - 2, gtop + 14, (16, 16, 20))
        px(gx0 + 5, gtop + 11, (60, 56, 40)); px(gx0 + 6, gtop + 11, (60, 56, 40))   # a dusty ring where the box sat
        rect(gx0 + 2, gtop + 22, gx1 - 2, gtop + 24, (70, 74, 82))         # the gun rack's top bar, its clips empty
        for cx_ in (gx0 + 5, gx0 + 10, gx0 + 15):
            rect(cx_, gtop + 24, cx_ + 1, gtop + 26, (110, 114, 120))
            rect(cx_ - 1, BY1 - 1, cx_ + 2, BY1, (16, 16, 20))           # the slots in the bottom rack
        rect(gx0 + 2, BY1 - 2, gx1 - 2, BY1 - 1, (70, 74, 82))             # the bottom rack
        rect(gx0 + 2, BY1, gx1 - 2, BY1 + 2, (28, 30, 34))
        # the door, swung open toward us and to the right: we see its inner face at a slant, the bolt-work showing
        DW = 9
        for i in range(DW):
            x = gx1 + i
            t0, t1 = gtop - 1 + i * 0.35, BY1 + 4 + i * 0.6                # nearer = taller and lower
            rect(x, t0, x + 1, t1, (78, 82, 90) if i < DW - 1 else (40, 42, 48))
            if 1 <= i <= DW - 3:
                rect(x, t0 + 3, x + 1, t1 - 3, (96, 100, 108))             # the inner panel
        for i in (2, 4, 6):                                                # the bolts sticking out of its edge, and the bar
            x = gx1 + i
            for v in (12, 26, 40):
                px(x, gtop + v + i * 0.4, (190, 194, 200))
            rect(x, gtop + 26 + i * 0.4, x + 1, gtop + 27 + i * 0.4, (60, 62, 68))
        rect(gx1 - 1, gtop + 8, gx1 + 1, gtop + 11, (38, 40, 44)); rect(gx1 - 1, BY1 - 6, gx1 + 1, BY1 - 3, (38, 40, 44))   # hinges

    # ------------------------------------------------------------------ the desk: a steel desk with a grey top (as from the lobby), the radio, the logbook,
    # a coffee cup and papers on it
    DX0, DX1, DT, DF, DB = 108, 150, 96, 100, 122
    for y in range(DT, DF):                                                # its top, seen from a little above
        t = (y - DT) / (DF - DT)
        rect(DX0 + 3 - 3 * t, y, DX1 - 3 + 3 * t, y + 1, (150, 154, 160))
    rect(DX0, DF, DX1, DF + 2, (112, 116, 124))                            # the lip
    rect(DX0, DF + 2, DX1, DB, (96, 102, 112))                             # steel body
    rect(DX0 + 2, DF + 3, DX1 - 2, DF + 6, (84, 90, 100))                  # the long drawer
    rect(DX0 + 18, DF + 4, DX0 + 24, DF + 5, (170, 174, 180))
    rect(DX0, DF + 6, DX0 + 14, DB, (104, 110, 120))                       # the drawer pedestal
    for yy in (DF + 11, DF + 16):
        rect(DX0 + 1, yy, DX0 + 13, yy + 1, (78, 84, 92))
    for yy in (DF + 8, DF + 13, DF + 18):
        rect(DX0 + 5, yy, DX0 + 9, yy + 1, (170, 174, 180))
    rect(DX0 + 14, DF + 6, DX1 - 2, DB, (52, 54, 60))                      # the knee hole, dark
    rect(DX1 - 2, DF + 2, DX1, DB, (76, 80, 88))
    rect(DX0, DB - 1, DX1, DB, (70, 74, 82))
    for x in range(DX0 - 1, DX1 + 1):
        px(x, DB, (82, 84, 86))
    # the radio: a black handset standing in its charger, antenna up
    rect(DX0 + 5, DT - 4, DX0 + 11, DT + 1, (40, 40, 44))
    rect(DX0 + 6, DT - 10, DX0 + 10, DT - 3, (28, 28, 32)); rect(DX0 + 7, DT - 9, DX0 + 9, DT - 7, (60, 62, 66))
    line(DX0 + 9, DT - 15, DX0 + 9, DT - 10, (28, 28, 32))
    px(DX0 + 7, DT - 10, (120, 40, 34))
    # the blue logbook, open, and loose papers
    rect(DX0 + 15, DT - 1, DX0 + 27, DT + 2, (40, 60, 110)); rect(DX0 + 16, DT - 2, DX0 + 21, DT, (226, 222, 210))
    rect(DX0 + 21, DT - 2, DX0 + 26, DT, (214, 210, 198)); line(DX0 + 21, DT - 2, DX0 + 21, DT, (150, 146, 136))
    rect(DX0 + 29, DT, DX0 + 35, DT + 2, (226, 222, 210)); rect(DX0 + 31, DT - 1, DX0 + 37, DT + 1, (214, 210, 198))
    # the coffee cup, a ring of old coffee beside it
    rect(DX1 - 9, DT - 5, DX1 - 4, DT + 1, (200, 196, 186)); rect(DX1 - 9, DT - 5, DX1 - 4, DT - 4, (90, 60, 40))
    rect(DX1 - 4, DT - 3, DX1 - 3, DT - 1, (200, 196, 186))
    px(DX1 - 13, DT + 1, (110, 86, 66)); px(DX1 - 12, DT + 2, (110, 86, 66))

    # ------------------------------------------------------------------ the guard's chair: black, pushed back from the desk and turned a little
    CX = 92
    rect(CX, 88, CX + 10, 104, (34, 34, 40)); rect(CX + 1, 89, CX + 9, 90, (54, 54, 62))   # its back
    rect(CX + 4, 104, CX + 6, 108, (28, 28, 32))
    rect(CX - 1, 107, CX + 12, 111, (40, 40, 46)); rect(CX - 1, 107, CX + 12, 108, (60, 60, 68))   # seat
    rect(CX + 4, 111, CX + 6, 118, (28, 28, 32))                           # stem
    line(CX - 1, 121, CX + 11, 121, (28, 28, 32)); line(CX + 5, 118, CX - 1, 121, (28, 28, 32))
    line(CX + 5, 118, CX + 11, 121, (28, 28, 32)); line(CX + 5, 118, CX + 5, 122, (28, 28, 32))
    for wx in (CX - 2, CX + 5, CX + 11):
        px(wx, 122, (20, 20, 22))
    rect(CX - 2, 112, CX, 113, (40, 40, 46)); rect(CX + 11, 112, CX + 13, 113, (40, 40, 46))   # arm rests
    rect(CX - 2, 109, CX - 1, 113, (40, 40, 46)); rect(CX + 12, 109, CX + 13, 113, (40, 40, 46))
    for x in range(CX - 2, CX + 13):
        px(x, 123, (82, 84, 86))

    # ------------------------------------------------------------------ the right wall: the key cabinet hanging open and empty, the campus map, a clipboard
    KX0, KX1 = 188, 196                                                     # the key cabinet: a shallow steel box
    side_quad(KX0, KX1, 58, 74, (110, 116, 124))
    for x in range(KX0 + 1, KX1 - 1):
        for r_ in (62, 66, 70):
            if x % 2 == 0:
                px(x, wy(x, r_), (186, 190, 196))                          # the hooks, every one empty
    side_quad(KX0, KX0 + 1, 58, 74, (80, 84, 92))
    side_quad(KX1 - 1, KX1, 58, 74, (80, 84, 92))
    for x in range(KX0 - 4, KX0):                                          # its door, swung open toward us
        rect(x, wy(KX0, 58) - (KX0 - x) * 0.6, x + 1, wy(KX0, 74) + (KX0 - x) * 0.6, (126, 132, 140))
    rect(KX0 - 4, wy(KX0, 66), KX0 - 3, wy(KX0, 66) + 2, (60, 62, 66))
    MX0, MX1 = 200, 211                                                     # the campus map: the school's U, no text
    side_quad(MX0, MX1, 54, 82, (214, 212, 200))
    for x in range(MX0 + 2, MX1 - 2):
        rect(x, wy(x, 58), x + 1, wy(x, 61), (150, 120, 110))              # the top of the U
    for x in (MX0 + 2, MX0 + 3, MX1 - 4, MX1 - 3):
        rect(x, wy(x, 58), x + 1, wy(x, 76), (150, 120, 110))              # its arms
    for x in range(MX0 + 5, MX1 - 5):
        rect(x, wy(x, 64), x + 1, wy(x, 74), (130, 170, 110))              # the courtyard
    px(MX0 + 6, wy(MX0 + 6, 70), (200, 40, 40))                            # a red "you are here" dot
    side_quad(MX0, MX0 + 1, 54, 82, (120, 120, 116))
    side_quad(MX1 - 1, MX1, 54, 82, (120, 120, 116))
    for x in range(190, 196):                                              # a clipboard lower down, a sheet on it
        rect(x, wy(x, 80), x + 1, wy(x, 92), (150, 116, 70))
    for x in range(191, 195):
        rect(x, wy(x, 82), x + 1, wy(x, 91), (226, 222, 210))
        px(x, wy(x, 80), (176, 176, 180))

    # ------------------------------------------------------------------ the left wall: the hard steel door (the way out), the keypad's back plate,
    # and an exit button
    DA, DB_, DTOP = 50, 64, 50                                              # door columns, top height (back-wall units)
    for x in range(DA - 2, DB_ + 2):                                       # the heavy frame
        rect(x, wy(x, DTOP - 3), x + 1, wy(x, BY1), (70, 74, 82))
    for x in range(DA, DB_):                                               # the steel leaf
        rect(x, wy(x, DTOP), x + 1, wy(x, BY1), (112, 118, 126))
        rect(x, wy(x, BY1 - 9), x + 1, wy(x, BY1), (92, 98, 106))          # its kick plate
        rect(x, wy(x, 78), x + 1, wy(x, 80), (102, 108, 116))              # a panel line
    for x in (DA, DB_ - 1):
        rect(x, wy(x, DTOP), x + 1, wy(x, BY1), (92, 96, 104))
    for x in (DA + 2, DB_ - 3):                                            # rivets along its edges
        for v in (54, 66, 92, 104):
            px(x, wy(x, v), STEEL_L)
    for x in range(DA + 3, DB_ - 3):                                       # the push bar
        rect(x, wy(x, 84), x + 1, wy(x, 86), (186, 190, 196))
    for x in (DA + 3, DB_ - 4):
        rect(x, wy(x, 83), x + 1, wy(x, 87), (130, 134, 140))
    for x in range(DB_ - 5, DB_ - 2):                                      # the lock
        rect(x, wy(x, 72), x + 1, wy(x, 76), (60, 62, 70))
    for x in range(DA, DB_):                                               # the line of dark under it (the lobby is black)
        px(x, wy(x, BY1) - 1, (40, 42, 48))
    PX0, PX1 = 68, 71                                                      # beside it: the keypad's back plate and the exit button
    for x in range(PX0, PX1):
        rect(x, wy(x, 78), x + 1, wy(x, 86), (58, 62, 70))
        rect(x, wy(x, 78), x + 1, wy(x, 79), (96, 100, 108))
    px(PX0 + 1, wy(PX0 + 1, 80), (220, 50, 40))                            # its light: red, like outside before the PIN
    for x in range(PX0, PX1):
        rect(x, wy(x, 89), x + 1, wy(x, 92), (200, 196, 180))              # the exit button's plate
    px(PX0 + 1, wy(PX0 + 1, 90), (60, 140, 80))

    # ------------------------------------------------------------------ the light: dim, the lobby outside is black; a bit brighter in the middle
    lk = np.ones((H, W), np.float32) * 0.8
    yy, xx = np.mgrid[0:H, 0:W]
    d_mid = np.hypot((xx - 128) / 110.0, (yy - 92) / 70.0)
    lk += 0.18 * np.clip(1 - d_mid, 0, 1)

    # ------------------------------------------------------------------ decay
    drnd = random.Random(606)
    gk = np.ones((H, W), np.float32)
    for _ in range(28):
        cx_, cy_ = drnd.randrange(W), drnd.randrange(0, BY1 + 10)
        r = drnd.randint(5, 14)
        y0_, y1_, x0_, x1_ = max(0, cy_ - r), min(H, cy_ + r), max(0, cx_ - 2 * r), min(W, cx_ + 2 * r)
        yg, xg = np.mgrid[y0_:y1_, x0_:x1_]
        d = ((xg - cx_) / (2.0 * r)) ** 2 + ((yg - cy_) / float(r)) ** 2
        gk[y0_:y1_, x0_:x1_] *= 1 - 0.09 * np.clip(1 - d, 0, 1)
    img[:] = (img * (gk * lk)[..., None]).astype(np.int16)
    for y in range(BY1 - 6, BY1):                                          # dirt along the back wall's foot
        img[y, BX0:BX1] = (img[y, BX0:BX1] * (0.97 - 0.012 * (y - BY1 + 6))).astype(np.int16)


    def stain(x, y0, w, ln):
        for yy_ in range(y0, y0 + ln):
            f = (yy_ - y0) / ln
            ww = max(1, int(w * (1 - 0.5 * f)))
            for xx_ in range(x - ww, x + ww + 1):
                if 0 <= xx_ < W and 0 <= yy_ < H:
                    e = abs(xx_ - x) / (ww + 0.5)
                    k = 1 - 0.18 * (1 - f) * (1 - e * e)
                    img[yy_, xx_] = (img[yy_, xx_] * np.array([k, k * 0.96, k * 0.84])).astype(np.int16)


    stain(142, BY0, 4, 34)                                                 # a leak down the back wall, between the badge and the safe
    stain(110, BY0, 2, 12)
    for x in range(76, 92):                                                # a hole in the ceiling, cables hanging out
        top_ = drnd.randint(1, 3); bot_ = 14 - drnd.randint(0, 3)
        rect(x, top_ + 3, x + 1, bot_, (34, 32, 30))
        if drnd.random() < 0.5:
            px(x, bot_, (150, 148, 140))
    for c, (x0c, ln) in enumerate(((80, 14), (88, 22))):
        for i in range(ln):
            px(x0c + int(2 * np.sin(i / 4.0 + c)), 12 + i, (30, 30, 34))
    for _ in range(60):                                                    # plaster and bits of ceiling on the floor under it
        x = int(drnd.gauss(84, 12)); y = int(drnd.gauss(BY1 + 16, 6))
        if BY1 + 1 <= y < H - 6 and not (CX - 3 <= x < CX + 14 and y < 124):
            rect(x, y, x + drnd.randint(1, 2), y + 1, drnd.choice([(196, 194, 186), (170, 168, 160), (120, 118, 112)]))
    rect(70, 132, 80, 134, (182, 180, 172)); rect(70, 134, 80, 135, (90, 90, 88))   # the fallen tile
    for (x, y, w_, h_, col) in ((118, 128, 7, 2, (226, 222, 210)), (138, 134, 6, 2, (214, 210, 198)),   # papers off the desk
                                (160, 127, 5, 1, (226, 222, 210)), (102, 138, 6, 2, (220, 216, 204))):
        rect(x, y, x + w_, y + h_, col)
        rect(x, y + h_, x + w_, y + h_ + 1, (84, 84, 86))
    for _ in range(140):                                                   # dust and grit
        x, y = rnd.randrange(W), rnd.randrange(BY1 + 2, H)
        img[y, x] = np.clip(img[y, x] * rnd.uniform(0.8, 0.92), 0, 255)

    out = np.clip(img * np.array([0.98, 1.0, 1.02]), 0, 255).astype(np.uint8)
    q = np.array(Image.fromarray(out, "RGB").quantize(colors=112, method=Image.Quantize.MEDIANCUT,
                                                      dither=Image.Dither.NONE).convert("RGB"))
    # the small bright things keep their own colours (the palette squeeze would grey them): the badge, the
    # keypad lights, the map's dot, the blue logbook
    for x0_, y0_, x1_, y1_ in ((bxp, byp, bxp + 12, byp + 14), (PX0, int(wy(PX0, 78)), PX1, int(wy(PX0, 93))),
                               (MX0, int(wy(MX1, 54)), MX1, int(wy(MX1, 82))), (DX0 + 15, DT - 2, DX0 + 27, DT + 2)):
        q[y0_:y1_, x0_:x1_] = out[y0_:y1_, x0_:x1_]
    return out, q

out, q = render(False)
q[:, :RX0] = 0
q[:, RX1:] = 0
dest = ROOT / "assets" / "gssm" / "bg_security_office.png"
Image.fromarray(q, "RGB").save(dest)
print("wrote", dest)
# the safe standing open and empty, as a layer over the room once it's been opened ("security_office/safe"):
# only the pixels that changed, in their own unsqueezed colours, transparent everywhere else
out_open, _ = render(True)
changed = np.any(out_open != out, axis=2)
layer = np.zeros((H, W, 4), np.uint8)
layer[changed, :3] = out_open[changed]
layer[changed, 3] = 255
dest = ROOT / "assets" / "gssm" / "security_safe_open.png"
Image.fromarray(layer, "RGBA").save(dest)
print("wrote", dest)
