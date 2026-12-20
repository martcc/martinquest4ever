"""Pixel stand-in backgrounds for chapter 1: the ruined GSSM.

Every area in data/gssm_level.json gets one background, drawn at 1/4 size (150 px tall) and shown
4x with nearest filtering, so it matches the pixel look of the sprites. Doors, bodies, loot and
props are drawn where the level data puts them, so moving a thing in the JSON and re-running this
keeps the picture in step.

Enemy tokens for the battles are pixelated from Martin's D&D tokens:

    python3 tools/build_gssm_art.py                       (backgrounds only)
    python3 tools/build_gssm_art.py --tokens <dnd folder>  (also rebuilds assets/gssm/tokens/)

The art is placeholder: it is meant to be replaced by real photos restyled to pixel art.
"""
import json
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "gssm"
H = 150
SCALE = 4
WALL_BOTTOM = 112   # where the back wall meets the floor
FEET = 134          # where characters stand (screen y 536)

C = {
    "outline": (20, 14, 16),
    "sky0": (22, 14, 20), "sky1": (70, 34, 30), "sky2": (128, 66, 38), "glow": (186, 104, 46),
    "smoke": (52, 40, 40), "smoke2": (38, 30, 32),
    "brick": (96, 54, 44), "brick2": (80, 44, 38), "brick3": (110, 64, 50), "mortar": (58, 46, 42),
    "scorch": (34, 26, 26), "concrete": (92, 88, 80), "concrete2": (70, 66, 62),
    "window": (18, 16, 22), "fire": (220, 120, 40), "fire2": (250, 190, 80),
    "grass": (62, 64, 38), "grass2": (48, 50, 30), "dirt": (74, 60, 46), "path": (104, 98, 88), "path2": (88, 82, 74),
    "wall": (128, 118, 96), "wall2": (112, 102, 84), "wall_low": (86, 78, 64), "trim": (62, 56, 48),
    "stain": (96, 80, 58), "blood": (110, 20, 22), "blood2": (74, 14, 18),
    "tile": (86, 82, 74), "tile2": (74, 70, 64), "wood": (124, 86, 52), "wood2": (106, 72, 44), "wood3": (140, 100, 62),
    "door": (70, 52, 40), "door2": (54, 40, 32), "metal": (104, 110, 116), "metal2": (78, 84, 92),
    "locker": (64, 88, 110), "locker2": (50, 70, 90), "skin": (150, 128, 110), "skin2": (120, 100, 90),
    "cloth": (60, 62, 70), "cloth2": (88, 70, 60), "cloth3": (110, 110, 118), "white": (196, 190, 176),
    "dark": (30, 26, 28), "stone": (150, 138, 116), "stone2": (124, 112, 94), "roof": (66, 64, 70), "roof2": (54, 52, 58), "green": (46, 74, 56), "blue": (60, 92, 130), "banana": (220, 196, 60),
}


def lowx(x):
    return int(round(x / SCALE))


class Canvas:
    def __init__(self, w, seed):
        self.w = w
        self.img = Image.new("RGB", (w, H), C["dark"])
        self.d = ImageDraw.Draw(self.img)
        self.r = random.Random(seed)

    def rect(self, x0, y0, x1, y1, c):
        self.d.rectangle([min(x0, x1), min(y0, y1), max(x0, x1), max(y0, y1)], fill=c)

    def px(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < H:
            self.img.putpixel((x, y), c)

    def speckle(self, x0, y0, x1, y1, c, density):
        for _ in range(int((x1 - x0 + 1) * (y1 - y0 + 1) * density)):
            self.px(self.r.randint(x0, x1), self.r.randint(y0, y1), c)

    def vgrad(self, x0, y0, x1, y1, stops):
        """Dithered vertical gradient through a list of colours."""
        n = len(stops) - 1
        for y in range(y0, y1 + 1):
            t = (y - y0) / max(1, y1 - y0) * n
            i = min(int(t), n - 1)
            f = t - i
            for x in range(x0, x1 + 1):
                thresh = ((x * 7 + y * 13) % 16) / 16.0   # ordered dither
                self.px(x, y, stops[i + 1] if f > thresh else stops[i])


# ------------------------------------------------------------------ shared pieces

def bricks(cv, x0, y0, x1, y1, burnt=0.0):
    cv.rect(x0, y0, x1, y1, C["mortar"])
    for row, y in enumerate(range(y0, y1 + 1, 4)):
        off = 0 if row % 2 else 4
        for x in range(x0 - off, x1 + 1, 8):
            col = cv.r.choice([C["brick"], C["brick"], C["brick2"], C["brick3"]])
            if cv.r.random() < burnt:
                col = C["scorch"]
            cv.rect(max(x0, x), y, min(x1, x + 6), min(y1, y + 2), col)


def scorch_marks(cv, x0, y0, x1, y1, n):
    for _ in range(n):
        cx, cy = cv.r.randint(x0, x1), cv.r.randint(y0, y1)
        for _ in range(60):
            cv.px(cx + int(cv.r.gauss(0, 4)), cy - abs(int(cv.r.gauss(0, 7))), C["scorch"])


def window(cv, x, y, w, h, fire=False):
    cv.rect(x - 1, y - 1, x + w, y + h, C["concrete2"])
    cv.rect(x, y, x + w - 1, y + h - 1, C["window"])
    if fire:
        cv.rect(x, y + h // 2, x + w - 1, y + h - 1, C["fire"])
        for i in range(w):
            if cv.r.random() < 0.5:
                cv.px(x + i, y + h // 2 - 1, C["fire"])
            if cv.r.random() < 0.4:
                cv.px(x + i, y + h - 2, C["fire2"])
    # broken glass shards
    for _ in range(3):
        cv.px(x + cv.r.randint(0, w - 1), y + cv.r.randint(0, h - 1), C["metal"])


def door(cv, x, w=20, h=46, open_=True, bottom=WALL_BOTTOM, sign=True):
    x0 = x - w // 2
    cv.rect(x0 - 2, bottom - h - 2, x0 + w + 1, bottom, C["trim"])
    cv.rect(x0, bottom - h, x0 + w - 1, bottom, C["window"] if open_ else C["door"])
    if open_:
        # door hanging open into the dark
        cv.rect(x0, bottom - h, x0 + 4, bottom, C["door2"])
        cv.rect(x0 + 2, bottom - h + 6, x0 + 3, bottom - h + 14, C["window"])
    else:
        cv.rect(x0 + 3, bottom - h + 5, x0 + w - 4, bottom - h + 16, C["window"])
        cv.px(x0 + w - 4, bottom - h // 2, C["metal"])
    if sign:
        cv.rect(x - 9, bottom - h - 9, x + 8, bottom - h - 4, C["white"])
        cv.rect(x - 8, bottom - h - 8, x + 7, bottom - h - 5, C["concrete"])


def body(cv, x, y, shirt=None, head_left=True):
    """A body lying on the floor, side on."""
    shirt = shirt or cv.r.choice([C["cloth"], C["cloth2"], C["cloth3"], C["blue"], C["green"]])
    s = -1 if head_left else 1
    cv.rect(x - 9, y - 3, x + 9, y, shirt)                       # torso + legs
    cv.rect(x - 3 * s, y - 2, x - 10 * s, y, C["cloth"])
    hx = x + 12 * s
    cv.rect(hx - 2, y - 4, hx + 2, y, C["skin2"])                # head
    cv.px(hx, y - 4, C["dark"])
    for i in range(cv.r.randint(5, 11)):                         # blood pool
        cv.px(x + cv.r.randint(-12, 12), y + 1, C["blood2"] if i % 3 else C["blood"])
    cv.rect(x - 1, y - 5, x + 2, y - 3, C["skin2"])              # arm flung up


def body_pile(cv, x, y, w, h):
    """A heap of bodies: overlapping limbs, clothes and heads, with blood seeping out."""
    for i in range(int(w * h / 10)):
        t = cv.r.random()
        bx = x + int(cv.r.uniform(-w / 2, w / 2) * (1 - t * 0.6))
        by = y - int(t * h)
        kind = cv.r.random()
        if kind < 0.55:
            col = cv.r.choice([C["cloth"], C["cloth2"], C["cloth3"], C["blue"], C["green"], C["white"]])
            ln = cv.r.randint(4, 9)
            if cv.r.random() < 0.5:
                cv.rect(bx, by, bx + ln, by + 2, col)
            else:
                cv.rect(bx, by, bx + 2, by + ln // 2, col)
        elif kind < 0.85:
            cv.rect(bx, by, bx + cv.r.randint(3, 6), by + 1, cv.r.choice([C["skin"], C["skin2"]]))
        else:
            cv.rect(bx, by, bx + 2, by + 2, C["skin2"])
            cv.px(bx + 1, by + 1, C["dark"])
    for _ in range(w * 2):
        cv.px(x + int(cv.r.gauss(0, w / 2.5)), y + cv.r.randint(1, 4), cv.r.choice([C["blood"], C["blood2"]]))
    # flies
    for _ in range(8):
        cv.px(x + cv.r.randint(-w // 2, w // 2), y - h - cv.r.randint(2, 10), C["dark"])


def hall_floor(cv, wood=False):
    if wood:
        cv.vgrad(0, WALL_BOTTOM, cv.w - 1, H - 1, [C["wood2"], C["wood"], C["wood3"]])
        for y in range(WALL_BOTTOM + 3, H, 5):
            cv.rect(0, y, cv.w - 1, y, C["wood2"])
        for x in range(0, cv.w, 37):
            cv.rect(x, WALL_BOTTOM, x, H - 1, C["wood2"])
    else:
        for yi, y in enumerate(range(WALL_BOTTOM, H, 6)):
            for xi, x in enumerate(range(-((yi * 3) % 12), cv.w, 12)):
                cv.rect(x, y, x + 11, y + 5, C["tile"] if (xi + yi) % 2 else C["tile2"])
    cv.rect(0, WALL_BOTTOM, cv.w - 1, WALL_BOTTOM + 1, C["trim"])
    cv.speckle(0, WALL_BOTTOM + 2, cv.w - 1, H - 1, C["scorch"], 0.03)
    # ash and debris
    for _ in range(cv.w // 6):
        x = cv.r.randint(0, cv.w - 1)
        y = cv.r.randint(WALL_BOTTOM + 3, H - 2)
        cv.rect(x, y, x + cv.r.randint(1, 3), y + cv.r.randint(0, 1), cv.r.choice([C["concrete2"], C["dark"], C["wall_low"]]))


def interior_wall(cv, top=14):
    cv.vgrad(0, 0, cv.w - 1, top, [C["dark"], C["scorch"]])        # ceiling void
    cv.rect(0, top, cv.w - 1, WALL_BOTTOM - 1, C["wall"])
    cv.speckle(0, top, cv.w - 1, WALL_BOTTOM - 1, C["wall2"], 0.25)
    cv.rect(0, 74, cv.w - 1, WALL_BOTTOM - 1, C["wall_low"])          # lower wall paint
    cv.rect(0, 73, cv.w - 1, 73, C["trim"])
    # ceiling tiles, some fallen
    for x in range(0, cv.w, 16):
        cv.rect(x, top, x + 15, top + 3, C["concrete"] if cv.r.random() > 0.25 else C["window"])
        cv.rect(x, top, x, top + 3, C["trim"])
    # stains and scorch
    for _ in range(cv.w // 40):
        x = cv.r.randint(0, cv.w)
        for _ in range(90):
            cv.px(x + int(cv.r.gauss(0, 5)), top + 4 + abs(int(cv.r.gauss(0, 18))), C["stain"])
    scorch_marks(cv, 0, 40, cv.w - 1, 100, cv.w // 60)
    # cracks
    for _ in range(cv.w // 50):
        x, y = cv.r.randint(0, cv.w), cv.r.randint(20, 100)
        for _ in range(cv.r.randint(6, 16)):
            cv.px(x, y, C["trim"])
            x += cv.r.choice([-1, 0, 1])
            y += 1


def hanging_light(cv, x, broken):
    cv.rect(x, 14, x, 20, C["metal2"])
    cv.rect(x - 5, 21, x + 5, 22, C["metal"] if not broken else C["metal2"])
    if broken:
        cv.rect(x - 5, 22, x - 5, 26, C["metal2"])


def lockers(cv, x0, x1, top=50):
    for x in range(x0, x1, 9):
        open_ = cv.r.random() < 0.2
        cv.rect(x, top, x + 8, WALL_BOTTOM - 1, C["locker2"])
        cv.rect(x + 1, top + 1, x + 7, WALL_BOTTOM - 2, C["window"] if open_ else C["locker"])
        if not open_:
            for v in (4, 6, 8):
                cv.rect(x + 2, top + v, x + 6, top + v, C["locker2"])
            cv.px(x + 6, top + 26, C["metal"])
        if cv.r.random() < 0.15:
            cv.rect(x + 1, top + cv.r.randint(10, 40), x + 7, top + cv.r.randint(41, 55), C["scorch"])


def sparkle_spot(cv, x):
    """Leave room on the floor for a hidden item (the glint is drawn by the game)."""
    pass


# ------------------------------------------------------------------ areas

FONT3 = {  # 3x5 pixel letters for signs
    "A": ["010", "101", "111", "101", "101"], "B": ["110", "101", "110", "101", "110"],
    "C": ["011", "100", "100", "100", "011"], "D": ["110", "101", "101", "101", "110"],
    "E": ["111", "100", "110", "100", "111"], "F": ["111", "100", "110", "100", "100"],
    "G": ["011", "100", "101", "101", "011"], "H": ["101", "101", "111", "101", "101"],
    "I": ["111", "010", "010", "010", "111"], "L": ["100", "100", "100", "100", "111"],
    "M": ["101", "111", "111", "101", "101"], "N": ["110", "101", "101", "101", "101"],
    "O": ["010", "101", "101", "101", "010"], "R": ["110", "101", "110", "101", "101"],
    "S": ["011", "100", "010", "001", "110"], "T": ["111", "010", "010", "010", "010"],
    "U": ["101", "101", "101", "101", "111"], "V": ["101", "101", "101", "101", "010"],
    "Y": ["101", "101", "010", "010", "010"], "'": ["010", "010", "000", "000", "000"],
    " ": ["000", "000", "000", "000", "000"],
}


def sign_text(cv, cx, y, text, col, missing=()):
    """Centred 3x5 letters; indexes in missing have fallen off the wall."""
    x = cx - (len(text) * 4 - 1) // 2
    for i, ch in enumerate(text):
        if i not in missing:
            for r, row in enumerate(FONT3.get(ch, FONT3[" "])):
                for c, bit in enumerate(row):
                    if bit == "1":
                        cv.px(x + c, y + r, col)
        elif ch != " ":
            cv.px(x + 1, y + 4, C["scorch"])   # just the bolt holes left
        x += 4


def stone(cv, x0, y0, x1, y1):
    """Cream cast stone in courses, like the Center Lobby tower."""
    cv.rect(x0, y0, x1, y1, C["stone"])
    for y in range(y0 + 3, y1, 4):
        cv.rect(x0, y, x1, y, C["stone2"])
    for row, y in enumerate(range(y0, y1, 4)):
        for x in range(x0 + (row % 2) * 5, x1, 10):
            cv.px(x, y + 1, C["stone2"])
            cv.px(x, y + 2, C["stone2"])


def gable(cv, cx, half, top, base, stepped=False):
    """A pointed stone parapet, the GSSM tower tops."""
    for i in range(half + 1):
        y = top + i * (base - top) // max(1, half)
        if stepped:
            y = top + (i // 3) * 3 * (base - top) // max(1, half)
        cv.rect(cx - i, y, cx - i, base, C["stone"])
        cv.rect(cx + i, y, cx + i, base, C["stone"])
        cv.px(cx - i, y, C["white"])
        cv.px(cx + i, y, C["white"])


def gssm_window(cv, x, y, w=4, h=6, fire=False, white=True):
    """White-framed sash window."""
    cv.rect(x - 1, y - 1, x + w, y + h, C["white"] if white else C["stone2"])
    cv.rect(x, y, x + w - 1, y + h - 1, C["window"])
    cv.px(x + w // 2 - (1 if w > 3 else 0), y + h // 2, C["concrete2"])
    if fire:
        cv.rect(x, y + h // 2, x + w - 1, y + h - 1, C["fire"])
        cv.px(x + cv.r.randint(0, w - 1), y + h - 2, C["fire2"])
        for k in range(1, 6):     # soot licking up the wall
            cv.px(x + cv.r.randint(0, w - 1), y - k, C["scorch"])
    elif cv.r.random() < 0.3:
        cv.px(x + cv.r.randint(0, w - 1), y + cv.r.randint(0, h - 1), C["metal"])   # broken glass


def dormer(cv, x, y, broken=False):
    """Arched white dormer sticking out of the grey roof."""
    cv.rect(x, y + 2, x + 6, y + 10, C["white"])
    cv.rect(x + 1, y + 1, x + 5, y + 1, C["white"])
    cv.rect(x + 2, y, x + 4, y, C["white"])
    cv.rect(x + 2, y + 3, x + 4, y + 9, C["window"])
    cv.px(x + 3, y + 2, C["window"])
    if broken:
        cv.rect(x + 3, y, x + 6, y + 4, C["sky1"])
        cv.px(x + 4, y + 6, C["fire"])


def burnt_tree(cv, x, base, h):
    cv.rect(x, base - h, x + 1, base, C["dark"])
    for b in range(5):
        by = base - h + 3 + b * (h // 6)
        d = 1 if b % 2 else -1
        for i in range(cv.r.randint(4, 9)):
            cv.px(x + d * i, by - i // 2, C["dark"])
    for _ in range(14):   # a few dead leaves hanging on
        cv.px(x + int(cv.r.gauss(0, 5)), base - h + cv.r.randint(0, h // 2), C["dirt"])


def shrub(cv, x, base, w, h, burnt):
    for yy in range(h):
        half = int(w / 2 * (1 - abs(yy - h * 0.55) / h))
        for xx in range(-half, half + 1):
            if cv.r.random() < 0.85:
                c = cv.r.choice([C["green"], C["grass2"], C["grass"]])
                if cv.r.random() < burnt:
                    c = cv.r.choice([C["dark"], C["scorch"], C["dirt"]])
                cv.px(x + xx, base - yy, c)


def draw_courtyard(cv, things):
    """The main building of the real campus seen across the courtyard lawn: three floors of brick over a
    glass ground floor, grey roof with arched dormers, and the cream stone Center Lobby tower in the middle
    with the flagpole and the curved SOUTH CAROLINA GOVERNOR'S SCHOOL sign. Burnt out, with the teachers
    piled up against the lobby doors."""
    cv.vgrad(0, 0, cv.w - 1, 84, [C["sky0"], C["sky1"], C["sky2"], C["glow"]])
    for _ in range(cv.w // 12):    # smoke clouds
        cx, cy = cv.r.randint(0, cv.w), cv.r.randint(2, 40)
        for _ in range(70):
            cv.px(cx + int(cv.r.gauss(0, 9)), cy + int(cv.r.gauss(0, 3)), cv.r.choice([C["smoke"], C["smoke2"]]))
    pile_x = lowx(next(t["x"] for t in things if t["id"] == "pile"))
    gym_x = lowx(next(t["x"] for t in things if t["id"] == "gym_door"))
    doors_x = lowx(next(t["x"] for t in things if t["id"] == "front_doors"))
    cx = doors_x
    base = 106                      # where the main building meets the lawn (it's set back)
    x0, x1 = 40, cv.w - 41
    # ---- grey roof with dormers
    cv.rect(x0 + 4, 30, x1 - 4, 41, C["roof"])
    for y in range(30, 42, 3):
        cv.rect(x0 + 4, y, x1 - 4, y, C["roof2"])
    for hx in (x0 + 70, x1 - 90):                 # holes burnt through the roof
        cv.rect(hx, 31, hx + 14, 38, C["dark"])
        for i in range(15):
            if cv.r.random() < 0.6:
                cv.px(hx + i, 31 + cv.r.randint(0, 1), C["fire"])
            if cv.r.random() < 0.3:
                cv.px(hx + i, 30, C["fire2"])
    for dx in range(x0 + 14, x1 - 10, 34):
        if abs(dx + 3 - cx) > 50:
            dormer(cv, dx, 22, broken=cv.r.random() < 0.3)
    cv.rect(x0, 42, x1, 43, C["white"])          # cornice
    # ---- brick floors and the glass ground floor
    bricks(cv, x0, 44, x1, 91, burnt=0.12)
    cv.rect(x0, 92, x1, base, C["window"])
    for x in range(x0, x1, 6):
        cv.rect(x, 92, x, base, C["metal2"])
    cv.rect(x0, 91, x1, 91, C["white"])
    for bay in range(x0, x1, 40):                # pilasters between the bays
        cv.rect(bay, 44, bay + 1, 91, C["brick3"])
    for row in (47, 63, 79):
        for wx in range(x0 + 5, x1 - 5, 10):
            if abs(wx + 2 - cx) < 46:
                continue
            gssm_window(cv, wx, row, fire=cv.r.random() < 0.12)
    scorch_marks(cv, x0, 46, x1, 90, 22)
    # ---- the Center Lobby tower: three stone blocks, the middle one tallest
    tl, tr = cx - 42, cx + 42
    stone(cv, tl, 26, cx - 22, base)
    stone(cv, cx + 22, 26, tr, base)
    stone(cv, cx - 21, 18, cx + 21, base)
    gable(cv, cx - 32, 10, 18, 26)
    gable(cv, cx + 32, 10, 18, 26)
    gable(cv, cx, 21, 8, 18, stepped=True)
    for wy in (30, 40, 50):
        for wx in (tl + 4, tl + 11, tr - 14, tr - 7):
            gssm_window(cv, wx, wy, w=3, h=5, white=False, fire=(wy == 40 and wx == tr - 7))
        for wx in (cx - 9, cx + 5):
            gssm_window(cv, wx, wy - 8, w=4, h=5, white=False)
    cv.rect(cx - 19, 24, cx - 14, 60, C["window"])   # tall glass stair windows
    cv.rect(cx + 14, 24, cx + 19, 60, C["window"])
    for y in range(26, 60, 4):
        cv.rect(cx - 19, y, cx - 14, y, C["metal2"])
        cv.rect(cx + 14, y, cx + 19, y, C["metal2"])
    cv.rect(cx - 17, 30, cx - 15, 40, C["fire"])     # one stairwell still burning
    cv.px(cx - 16, 34, C["fire2"])
    cv.rect(cx - 30, 60, cx + 30, 60, C["dark"])     # balcony railing
    for x in range(cx - 30, cx + 31, 2):
        cv.rect(x, 60, x, 63, C["dark"])
    # curved lobby drum with the school's name on it
    cv.rect(cx - 26, 64, cx + 26, 91, C["stone"])
    cv.rect(cx - 24, 63, cx + 24, 63, C["stone"])
    for y in range(66, 91, 4):
        cv.rect(cx - 26, y, cx + 26, y, C["stone2"])
    for edge in (cx - 26, cx - 25, cx + 25, cx + 26):    # shading on the curve
        cv.rect(edge, 64, edge, 91, C["stone2"])
    sign_text(cv, cx, 66, "GOVERNOR'S SCHOOL", C["blue"], missing=(3, 12))
    for wx in range(cx - 20, cx + 20, 8):
        cv.rect(wx, 78, wx + 3, 82, C["window"])
    cv.rect(cx - 18, 91, cx + 18, 97, C["white"])
    sign_text(cv, cx, 92, "CENTER LOBBY", C["window"], missing=(7,))
    cv.rect(cx - 16, 98, cx + 15, base, C["window"])     # lobby glass doors
    for x in range(cx - 16, cx + 16, 4):
        cv.rect(x, 98, x, base, C["metal2"])
    # flagpole with what's left of the flag
    cv.rect(cx - 30, 14, cx - 30, base, C["metal"])
    for i in range(9):
        for j in range(5 - i // 3):
            if cv.r.random() < 0.8:
                cv.px(cx - 29 + i, 15 + j + (i % 3 == 0), C["blood"] if j % 2 else C["white"])
    # ---- the side wings of the U come forward on both edges
    for (wx0, wx1) in ((0, 150), (cv.w - 130, cv.w - 1)):
        cv.rect(wx0, 18, wx1, 30, C["roof"])
        for y in range(18, 31, 3):
            cv.rect(wx0, y, wx1, y, C["roof2"])
        for vx in range(wx0 + 8, wx1 - 6, 26):          # white box vents on the roof
            cv.rect(vx, 12, vx + 8, 18, C["white"])
            cv.rect(vx + 1, 14, vx + 7, 17, C["window"])
        cv.rect(wx0, 31, wx1, 32, C["white"])
        bricks(cv, wx0, 33, wx1, WALL_BOTTOM - 4, burnt=0.2)
        for row in (40, 70):
            for wx in range(wx0 + 8, wx1 - 8, 16):
                if abs(wx + 4 - gym_x) < 16 and row == 70:
                    continue
                gssm_window(cv, wx, row, w=7, h=12, fire=cv.r.random() < 0.18)
        scorch_marks(cv, wx0, 34, wx1, 100, 10)
    cv.rect(150, 18, 152, WALL_BOTTOM - 4, C["concrete2"])
    cv.rect(cv.w - 133, 18, cv.w - 131, WALL_BOTTOM - 4, C["concrete2"])
    door(cv, gym_x, w=22, h=40, open_=True, bottom=WALL_BOTTOM - 4, sign=False)
    cv.rect(gym_x - 12, 60, gym_x + 11, 66, C["white"])
    sign_text(cv, gym_x, 61, "GYM", C["window"])
    # ---- lawn, hedges and the front walk
    cv.rect(153, base, cv.w - 134, WALL_BOTTOM - 4, C["grass2"])
    cv.rect(0, WALL_BOTTOM - 4, cv.w - 1, H - 1, C["grass2"])
    cv.speckle(0, base, cv.w - 1, H - 1, C["grass"], 0.3)
    cv.speckle(0, base, cv.w - 1, H - 1, C["dirt"], 0.22)
    for hx in list(range(cx - 70, cx - 34, 8)) + list(range(cx + 38, cx + 74, 8)):
        shrub(cv, hx, base + 1, 7, 9, burnt=0.45)       # pointed shrubs by the lobby
    for hx in range(160, cv.w - 140, 5):
        if abs(hx - cx) > 80:
            shrub(cv, hx, base + 1, 5, 4, burnt=0.5)     # low hedge along the building
    cv.rect(0, 126, cv.w - 1, 141, C["path2"])
    cv.speckle(0, 126, cv.w - 1, 141, C["path"], 0.4)
    for x in range(0, cv.w, 15):
        cv.rect(x, 126, x, 141, C["mortar"])
    cv.rect(cx - 18, base + 1, cx + 18, 125, C["path2"])   # front walk up to the lobby
    cv.speckle(cx - 18, base + 1, cx + 18, 125, C["path"], 0.4)
    for _ in range(18):
        x, y = cv.r.randint(0, cv.w), 126
        for _ in range(16):
            cv.px(x, y, C["dark"])
            x += cv.r.choice([-1, 0, 1])
            y += 1
    for tx in (30, 175, 230, 420, 470, 610):            # the young trees, burnt to sticks
        burnt_tree(cv, tx, 122, 46)
    for _ in range(40):
        x = cv.r.randint(0, cv.w)
        cv.rect(x, 118 + cv.r.randint(0, 6), x + cv.r.randint(1, 4), 124, cv.r.choice([C["brick2"], C["concrete2"]]))
    body_pile(cv, (pile_x + doors_x) // 2, 125, 120, 50)


def draw_gym(cv, things):
    cv.vgrad(0, 0, cv.w - 1, 12, [C["dark"], C["scorch"]])
    cv.rect(0, 12, cv.w - 1, WALL_BOTTOM - 1, C["concrete2"])
    # cinder block wall
    for row, y in enumerate(range(12, WALL_BOTTOM, 6)):
        for x in range(-(row % 2) * 8, cv.w, 16):
            cv.rect(x, y, x + 14, y + 4, C["concrete"] if cv.r.random() > 0.1 else C["wall2"])
    cv.rect(0, 70, cv.w - 1, 76, C["blue"])                     # school stripe
    cv.rect(0, 77, cv.w - 1, 78, C["white"])
    scorch_marks(cv, 0, 30, cv.w - 1, 100, 20)
    # high windows, blown out
    for x in range(30, cv.w, 70):
        window(cv, x, 20, 30, 10)
    # beams and broken lights
    for x in range(0, cv.w, 64):
        hanging_light(cv, x + 32, cv.r.random() < 0.6)
    # bleachers (right half)
    bx0, bx1 = 300, 450
    for i in range(7):
        y = 60 + i * 7
        cv.rect(bx0 + i * 3, y, bx1, y + 2, C["wood3"])
        cv.rect(bx0 + i * 3, y + 3, bx1, y + 6, C["wood2"])
    for x in range(bx0, bx1, 14):
        cv.rect(x, 60, x + 1, WALL_BOTTOM, C["metal2"])
    # scoreboard
    cv.rect(220, 26, 262, 46, C["dark"])
    cv.rect(222, 28, 260, 44, C["window"])
    for i, x in enumerate((226, 234, 246, 254)):
        cv.rect(x, 32, x + 4, 40, C["fire"] if i != 2 else C["window"])
    # volleyball net (center)
    nx = 190
    cv.rect(nx, 60, nx + 1, WALL_BOTTOM + 14, C["metal"])
    for y in range(66, 84, 3):
        cv.rect(nx - 30, y, nx + 30, y, C["white"] if y < 82 else C["dark"])
    for x in range(nx - 30, nx + 31, 3):
        cv.rect(x, 66, x, 81, C["white"])
    cv.rect(nx - 30, 66, nx - 15, 81, C["window"])              # torn net
    # cage in the corner
    for x in range(10, 50, 4):
        cv.rect(x, 50, x, WALL_BOTTOM, C["metal2"])
    for y in range(50, WALL_BOTTOM, 6):
        cv.rect(10, y, 50, y, C["metal2"])
    # weight racks
    rx = lowx(next(t["x"] for t in things if t["id"] == "racks"))
    cv.rect(rx - 14, 64, rx - 12, WALL_BOTTOM + 8, C["metal"])
    cv.rect(rx + 12, 64, rx + 14, WALL_BOTTOM + 8, C["metal"])
    for i in range(10):                                         # bent bar
        cv.rect(rx - 18 + i * 4, 74 + abs(5 - i), rx - 15 + i * 4, 75 + abs(5 - i), C["metal2"])
    cv.rect(rx - 22, 70, rx - 19, 84, C["dark"])
    cv.rect(rx + 19, 76, rx + 22, 90, C["dark"])
    # volleyball bin
    vx = lowx(next(t["x"] for t in things if t["id"] == "volley_bin"))
    cv.rect(vx - 9, 100, vx + 9, WALL_BOTTOM + 14, C["metal2"])
    cv.rect(vx - 8, 101, vx + 8, WALL_BOTTOM + 13, C["dark"])
    for i in range(5):
        cv.rect(vx - 7 + i * 3, 98, vx - 5 + i * 3, 100, C["white"])
    hall_floor(cv, wood=True)
    # court lines
    cv.rect(0, 128, cv.w - 1, 128, C["white"])
    cv.rect(nx, WALL_BOTTOM, nx, H - 1, C["white"])
    # doors
    for t in things:
        if t["kind"] == "door":
            door(cv, lowx(t["x"]), w=22, h=46)
    # a body under the bleachers
    body(cv, 400, 124)
    # blood smear across the floor
    for i in range(120):
        cv.px(240 + i, 136 + int(2 * (i % 9 == 0)), C["blood2"] if i % 4 else C["blood"])


def draw_hall(cv, things, lockers_ok=True, dark=False):
    interior_wall(cv)
    if lockers_ok:
        doors = sorted(lowx(t["x"]) for t in things if t["kind"] == "door")
        last = 0
        for dx in doors + [cv.w + 30]:
            if dx - 16 - (last + 16) > 18:
                lockers(cv, last + 16, dx - 16)
            last = dx
    for x in range(30, cv.w, 80):
        hanging_light(cv, x, cv.r.random() < 0.7)
    hall_floor(cv)
    for t in things:
        if t["kind"] == "door":
            door(cv, lowx(t["x"]), w=22, h=50)
        elif t["kind"] == "body":
            body(cv, lowx(t["x"]), FEET - 4, head_left=cv.r.random() < 0.5)
        elif t["kind"] == "stairs":
            sx = lowx(t["x"])
            cv.rect(sx - 26, 30, sx + 26, WALL_BOTTOM, C["window"])
            for i in range(10):
                cv.rect(sx - 26 + i * 5, WALL_BOTTOM - i * 8 - 4, sx + 26, WALL_BOTTOM - i * 8, C["concrete2"])
                cv.rect(sx - 26 + i * 5, WALL_BOTTOM - i * 8 - 4, sx + 26, WALL_BOTTOM - i * 8 - 4, C["concrete"])
            cv.rect(sx - 28, 30, sx - 27, WALL_BOTTOM, C["trim"])
            cv.rect(sx + 26, 30, sx + 28, WALL_BOTTOM, C["trim"])
            for i in range(5):                                   # banana peels
                cv.rect(sx - 20 + i * 9, WALL_BOTTOM - i * 16 - 6, sx - 18 + i * 9, WALL_BOTTOM - i * 16 - 5, C["banana"])
    if dark:
        darken(cv, 0.55)
    # blood trail along the hall
    y = 140
    for x in range(0, cv.w, 2):
        if cv.r.random() < 0.25:
            cv.px(x, y, C["blood2"])
        y = max(130, min(146, y + cv.r.choice([-1, 0, 0, 1])))


def draw_rotunda(cv, things):
    interior_wall(cv, top=8)
    # big round room: columns and the office counter
    for x in range(40, cv.w, 90):
        cv.rect(x, 8, x + 9, WALL_BOTTOM, C["concrete"])
        cv.rect(x + 7, 8, x + 9, WALL_BOTTOM, C["concrete2"])
    cv.rect(70, 84, 180, WALL_BOTTOM + 2, C["wood2"])            # office counter
    cv.rect(70, 82, 180, 84, C["wood3"])
    cv.rect(160, 34, 300, 46, C["white"])                        # MAIN OFFICE sign
    cv.rect(162, 36, 298, 44, C["blue"])
    hall_floor(cv)
    doors_x = lowx(next(t["x"] for t in things if t["id"] == "front_doors"))
    door(cv, doors_x, w=30, h=50, open_=False, sign=False)
    for t in things:
        if t["kind"] == "door":
            door(cv, lowx(t["x"]), w=22, h=50)
    pile_x = lowx(next(t["x"] for t in things if t["id"] == "pile"))
    body_pile(cv, pile_x, 132, 64, 40)
    # the white scrap (the hint) in the pile
    cv.rect(pile_x + 6, 112, pile_x + 9, 114, C["white"])
    cv.rect(pile_x + 7, 115, pile_x + 8, 116, C["white"])


ROOM_PROPS = {}


def prop(name):
    def wrap(f):
        ROOM_PROPS[name] = f
        return f
    return wrap


@prop("lockers")
def _p_lockers(cv, things):
    lockers(cv, 70, cv.w - 10, top=40)
    for x in (120, 190):
        cv.rect(x, 118, x + 40, 120, C["wood3"])                 # benches
        cv.rect(x + 2, 121, x + 3, 128, C["metal2"])
        cv.rect(x + 37, 121, x + 38, 128, C["metal2"])


@prop("computers")
def _p_computers(cv, things):
    for x in range(70, cv.w - 20, 40):
        cv.rect(x, 96, x + 34, 98, C["wood3"])
        cv.rect(x + 2, 99, x + 3, 118, C["metal2"])
        cv.rect(x + 31, 99, x + 32, 118, C["metal2"])
        cv.rect(x + 8, 80, x + 24, 94, C["dark"])
        cv.rect(x + 9, 81, x + 23, 93, C["window"] if x != 150 else C["cloth3"])
        if x != 150:
            for _ in range(5):                                   # cracked screens
                cv.px(x + cv.r.randint(9, 23), cv.r.randint(81, 93), C["metal"])
        cv.rect(x + 14, 95, x + 18, 95, C["dark"])


@prop("robotics")
def _p_robotics(cv, things):
    cv.rect(180, 30, 250, 70, C["white"])                        # whiteboard
    cv.rect(181, 31, 249, 69, C["cloth3"])
    for i in range(30):                                         # scribble
        cv.px(196 + i, 44 + int(6 * ((i % 7) / 7)), C["dark"])
    cv.rect(140, 104, 180, 120, C["wood2"])                      # the chest
    cv.rect(140, 102, 180, 104, C["wood3"])
    cv.rect(158, 108, 162, 112, C["banana"])
    for x in (80, 100):                                         # half-built robots
        cv.rect(x, 96, x + 12, 116, C["metal2"])
        cv.rect(x + 3, 88, x + 9, 95, C["metal"])
        cv.px(x + 5, 91, C["fire"])


@prop("caf")
def _p_caf(cv, things):
    for x in range(70, cv.w - 20, 60):
        cv.rect(x, 104, x + 44, 106, C["metal"])
        cv.rect(x + 4, 107, x + 5, 120, C["metal2"])
        cv.rect(x + 39, 107, x + 40, 120, C["metal2"])
        cv.rect(x + 10, 102, x + 18, 103, C["cloth3"])          # trays
    cv.rect(190, 30, 245, 80, C["metal2"])                       # serving window
    cv.rect(192, 32, 243, 78, C["window"])


@prop("shop")
def _p_shop(cv, things):
    cv.rect(60, 40, cv.w - 20, 42, C["wood2"])                   # shelf
    cv.rect(60, 70, cv.w - 20, 72, C["wood2"])
    for _ in range(26):                                         # bags everywhere
        x, y = cv.r.randint(60, cv.w - 30), cv.r.choice([30, 60, 104, 112])
        col = cv.r.choice([C["cloth"], C["cloth2"], C["blue"], C["green"]])
        cv.rect(x, y, x + 9, y + 9, col)
        cv.rect(x + 3, y - 2, x + 6, y - 1, C["dark"])


@prop("classroom")
def _p_classroom(cv, things):
    cv.rect(110, 26, 230, 66, C["trim"])                         # chalkboard
    cv.rect(112, 28, 228, 64, C["green"])
    for i in range(40):
        cv.px(120 + i * 2, 36 + (i % 3), C["white"])
    cv.rect(170, 28, 228, 64, C["scorch"])                       # burnt half
    for x in range(60, cv.w - 20, 34):
        cv.rect(x, 108, x + 20, 110, C["wood3"])                 # desks
        cv.rect(x + 2, 111, x + 3, 122, C["metal2"])
        cv.rect(x + 17, 111, x + 18, 122, C["metal2"])
    cv.rect(196, 98, 236, 101, C["wood"])                        # teacher's desk
    cv.rect(198, 102, 234, 120, C["wood2"])


@prop("dorm")
def _p_dorm(cv, things):
    for x in (80, 160):
        cv.rect(x, 104, x + 56, 112, C["white"])                 # beds
        cv.rect(x, 113, x + 56, 120, C["wood2"])
        cv.rect(x, 96, x + 4, 120, C["wood2"])
        cv.rect(x + 6, 100, x + 16, 104, C["cloth3"])


@prop("music")
def _p_music(cv, things):
    px = 160
    cv.rect(px - 26, 84, px + 26, 104, C["dark"])                # piano
    cv.rect(px - 24, 98, px + 24, 100, C["white"])
    for x in range(px - 24, px + 24, 3):
        cv.px(x, 98, C["dark"])
    cv.rect(px - 24, 105, px - 22, 120, C["dark"])
    cv.rect(px + 22, 105, px + 24, 120, C["dark"])
    for x in (60, 220):                                         # music stands
        cv.rect(x, 80, x + 10, 88, C["metal2"])
        cv.rect(x + 5, 89, x + 5, 120, C["metal2"])


def draw_room(cv, things, kind):
    interior_wall(cv)
    hall_floor(cv, wood=kind in ("music",))
    ROOM_PROPS[kind](cv, things)
    for t in things:
        if t["kind"] == "door":
            door(cv, lowx(t["x"]), w=22, h=50, sign=False)
        elif t["kind"] == "body":
            body(cv, lowx(t["x"]), FEET - 4)
    darken(cv, 0.18)


def darken(cv, amount):
    """Rooms are darker than the halls: only a little light gets in."""
    px = cv.img.load()
    for y in range(H):
        for x in range(cv.w):
            r, g, b = px[x, y]
            # a vignette towards the edges
            e = abs(x - cv.w / 2) / (cv.w / 2)
            k = 1.0 - amount * (0.5 + 0.5 * e)
            px[x, y] = (int(r * k), int(g * k), int(b * k))


def build_backgrounds():
    level = json.loads((ROOT / "data" / "gssm_level.json").read_text())
    OUT.mkdir(parents=True, exist_ok=True)
    for i, (aid, area) in enumerate(level["areas"].items()):
        w = lowx(area["width"])
        cv = Canvas(w, seed=1000 + i)
        things = area["things"]
        if aid == "courtyard":
            draw_courtyard(cv, things)
        elif aid == "gym":
            draw_gym(cv, things)
        elif aid == "rotunda":
            draw_rotunda(cv, things)
        elif "room" in area:
            draw_room(cv, things, area["room"])
        else:
            draw_hall(cv, things)
        cv.img.save(OUT / f"bg_{aid}.png")
        print("wrote", f"bg_{aid}.png", cv.img.size)


# ------------------------------------------------------------------ battle tokens

TOKENS = {
    # id: (file in the D&D folder, crop box as fractions of the image, or None for the whole token)
    "coach": "session 0-1/gssm assets/coach o connor.png",
    "mabel": "session 0-1/gssm assets/Mabel Volleyball.png",
    "miya": "session 0-1/gssm assets/Miya Volleyball.png",
    "monkey": "session 2/monkey dungeon/dr. monkey.png",
    "joseph": "players/joseph token.png",
    "sanjeev": "players/sanjeev token.png",
    "ben": "players/benjamin token.png",
}
TOKEN_PX = 44


def build_tokens(dnd: Path):
    """Pixelates each round D&D token to 44 px, cuts it out as a clean circle (no background
    pixels at all outside it) and puts it on a little tabletop stand."""
    out = OUT / "tokens"
    out.mkdir(parents=True, exist_ok=True)
    for tid, rel in TOKENS.items():
        src = Image.open(dnd / rel).convert("RGBA")
        small = src.resize((TOKEN_PX, TOKEN_PX), Image.LANCZOS)
        # Quantize to a small palette so it reads as pixel art.
        rgb = small.convert("RGB").quantize(colors=24, method=Image.Quantize.MEDIANCUT).convert("RGB")
        img = Image.new("RGBA", (TOKEN_PX, TOKEN_PX + 6), (0, 0, 0, 0))
        r = TOKEN_PX / 2 - 0.5
        for y in range(TOKEN_PX):
            for x in range(TOKEN_PX):
                d = ((x - r) ** 2 + (y - r) ** 2) ** 0.5
                if d <= r - 1:
                    img.putpixel((x, y), rgb.getpixel((x, y)) + (255,))
                elif d <= r + 0.3:
                    img.putpixel((x, y), C["outline"] + (255,))
        # stand
        for y in range(TOKEN_PX, TOKEN_PX + 6):
            w = 8 + (y - TOKEN_PX) * 2
            for x in range(TOKEN_PX // 2 - w // 2, TOKEN_PX // 2 + w // 2):
                img.putpixel((x, y), (C["metal2"] if y < TOKEN_PX + 5 else C["outline"]) + (255,))
        img.save(out / f"{tid}.png")
        print("wrote", f"tokens/{tid}.png")


if __name__ == "__main__":
    build_backgrounds()
    if "--tokens" in sys.argv:
        build_tokens(Path(sys.argv[sys.argv.index("--tokens") + 1]))
