"""The way out of the MAIN OFFICE's right side (Martin, 2026-12-24): the east hall end of the lobby has
caved in, and a huge hole in the rubble opens onto a long dirt tunnel. The tunnel comes out in the
MAIN HALL (the tour video "The Candid GSSM" at 0:24-0:25: white walls, red-brick pilasters, a long row
of windows over a low wall with a navy ledge and trophies on it, wood doors, a teal accent wall), and at
the hall's right end an open doorway cuts off into the BLUE ROOM (Martin's two photos: pale blue walls,
a navy baseboard, a long whiteboard, small high pedestal tables, white speckled terrazzo, blue mats,
and the glass double doors on the right: the courtyard's front doors, with the pile of bodies pressed
against them from outside). No people from the photos, no sign, no text anywhere.

Draws, all 150 px tall, shown 4x like every GSSM background:
  assets/gssm/rotunda_cavein.png   704 x 150, laid over bg_rotunda.png (a decal); x 608-704 carries the
                                   main office on past its old right end, into the tunnel
  assets/gssm/bg_dirt_tunnel.png   800 x 150
  assets/gssm/bg_main_hall.png     512 x 150
  assets/gssm/bg_blue_room.png     320 x 150
Scale: the party stands ~52 bg px tall with their feet at y 134; the back walls meet the floor at y 112.
Things in data/gssm_level.json line up with it (level x = bg x * 4):
  rotunda: tunnel mouth 634 (walk in at the right).  dirt_tunnel: office end 30, hall end 770.
  main_hall: tunnel hole 36, doorway to the blue room 486.  blue_room: doorway 20, glass doors 276.
Run from game4/:  python tools/build_blue_wing.py
"""
from pathlib import Path
import random
import sys
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(Path(__file__).resolve().parent))
OUT = ROOT / "assets" / "gssm"
H, CEIL, FLOOR_Y = 150, 16, 112


class Canvas:
    def __init__(self, w, seed, alpha=False):
        self.W = w
        self.img = np.zeros((H, w, 3), np.int16)
        self.a = np.zeros((H, w), np.uint8) if alpha else None
        self.rnd = random.Random(seed)

    def rect(self, x0, y0, x1, y1, col):
        x0, x1 = max(0, int(x0)), min(self.W, int(x1))
        y0, y1 = max(0, int(y0)), min(H, int(y1))
        if x0 < x1 and y0 < y1:
            self.img[y0:y1, x0:x1] = col
            if self.a is not None:
                self.a[y0:y1, x0:x1] = 255

    def px(self, x, y, col):
        if 0 <= x < self.W and 0 <= y < H:
            self.img[int(y), int(x)] = col
            if self.a is not None:
                self.a[int(y), int(x)] = 255

    def line(self, x0, y0, x1, y1, col):
        n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
        for i in range(n):
            t = i / max(1, n - 1)
            self.px(round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t), col)

    def shade(self, x0, y0, x1, y1, k):
        x0, x1 = max(0, int(x0)), min(self.W, int(x1))
        y0, y1 = max(0, int(y0)), min(H, int(y1))
        if x0 < x1 and y0 < y1:
            self.img[y0:y1, x0:x1] = np.clip(self.img[y0:y1, x0:x1] * k, 0, 255)

    def save(self, name, light=None, colors=96):
        out = self.img.astype(np.float32)
        if light is not None:
            out = out * light[..., None]
        out = np.clip(out, 0, 255).astype(np.uint8)
        im = Image.fromarray(out, "RGB").quantize(colors=colors, method=Image.Quantize.MEDIANCUT,
                                                   dither=Image.Dither.NONE).convert("RGB")
        if self.a is not None:
            im.putalpha(Image.fromarray(self.a, "L"))
        im.save(OUT / name)
        print("wrote", OUT / name)


BRICK, MORTAR = (150, 72, 52), (178, 150, 130)
STONES = [(120, 120, 118), (100, 100, 98), (140, 138, 132), (84, 80, 76), (150, 150, 144), (70, 64, 58)]
EARTH = [(96, 74, 50), (86, 66, 46), (104, 80, 54), (80, 62, 42), (110, 86, 58)]


def pilaster(c, x, w=9, y_top=CEIL, y_bot=FLOOR_Y):
    c.rect(x - 1, y_top, x + w + 1, y_bot, (110, 52, 38))
    c.rect(x, y_top, x + w, y_bot, BRICK)
    for y in range(y_top, y_bot):
        if (y - y_top) % 3 == 2:
            c.rect(x, y, x + w, y + 1, MORTAR)
        else:
            jx = x + (4 if ((y - y_top) // 3) % 2 else 1)
            c.px(jx, y, MORTAR)
            if jx + 5 < x + w:
                c.px(jx + 5, y, MORTAR)
    for _ in range(30):
        bx, by = c.rnd.randrange(x, x + w - 2), c.rnd.randrange(y_top, y_bot - 2, 3)
        c.shade(bx, by, bx + 3, by + 2, c.rnd.uniform(0.82, 1.1))
    c.rect(x + w, y_top, x + w + 1, y_bot, (90, 42, 30))


def chunk(c, x, y, w, h, tone, k=1.0):
    col = tuple(int(v * k) for v in tone)
    c.rect(x, y, x + w, y + h, col)
    c.rect(x, y, x + w, y + 1, tuple(min(255, int(v * k) + 24) for v in tone))
    c.rect(x, y + h - 1, x + w, y + h, tuple(int(v * k * 0.45) for v in tone))
    c.rect(x + w - 1, y, x + w, y + h, tuple(int(v * k * 0.6) for v in tone))


def front_post(fc, x, top, k=1.0, w=6, bottom=H, lean=0):
    """A shoring post on the near side of a tunnel, drawn on a front layer (in front of the party, who
    pass behind it): rough timber, lit edge on the left, dark right side, knots, a notch at the top."""
    r = fc.rnd
    for y in range(top, bottom):
        dx = int(lean * (y - top) / max(1, bottom - top))
        for i in range(w):
            col = (120, 86, 52) if i == 0 else ((92, 66, 40) if i < w - 2 else (52, 36, 22))
            if i not in (0, w - 1) and (y * 7 + i * 3) % 23 == 0:
                col = (70, 50, 30)                                   # grain
            fc.px(x + dx + i, y, _shade(col, k))
    for _ in range(3):                                               # knots
        ky = r.randint(top + 6, bottom - 6)
        fc.rect(x + 2, ky, x + 4, ky + 2, _shade((58, 40, 24), k))
    fc.rect(x - 2, top, x + w + 2, top + 4, _shade((104, 74, 44), k))   # the block under the beam
    fc.rect(x - 2, top + 3, x + w + 2, top + 4, _shade((48, 34, 20), k))


# =================================================================== 1. the cave-in at the main office's right end
# Martin's note (2026-12-24): the rubble has to be made of what the office around it is made of, plus dirt.
# So the heap is built from big recognisable pieces of the lobby itself, sampled from bg_rotunda.png:
# slabs of the royal blue band, the pale blue-grey wall, drop-ceiling tiles still in their bent T-bar grid,
# a fluorescent light, the brick pilaster toppled in mortared lumps, the glass storefront's aluminium frames
# and glass, the cream floor tiles and navy border tiles heaved up, a desk, a chair and a monitor from the
# offices, a duct, wires, and earth: the whole heap is packed in dirt that came down from above.
ROT_BLUE, ROT_BLUE_D = (26, 44, 128), (18, 30, 92)
ROT_WALL = (124, 144, 159)
ROT_TILE, ROT_TBAR = (187, 183, 173), (148, 152, 152)
ROT_FLOOR, ROT_BORDER = (178, 174, 166), (60, 66, 82)
ROT_BRICK, ROT_MORTAR = (122, 56, 40), (150, 132, 116)
ALU, GLASS = (150, 156, 160), (170, 196, 206)
GYPSUM = (214, 210, 198)


def _shade(col, k):
    return tuple(int(max(0, min(255, v * k))) for v in col)


def mat_color(mat, u, v, w, h, r, seed):
    """Colour of a material at local (u, v) inside a w x h piece."""
    n = ((int(u) * 73856093) ^ (int(v) * 19349663) ^ seed) & 1023
    grain = 0.93 + 0.12 * (n / 1023.0)
    if mat == "band":                      # royal blue band with a strip of the pale wall under it
        if v > h * 0.62:
            return _shade(ROT_WALL, grain)
        if abs(v - h * 0.62) < 0.8:
            return _shade(ROT_BLUE_D, 1.0)
        return _shade(ROT_BLUE, grain)
    if mat == "wall":                      # painted gypsum board; the white core shows at the broken edges
        return _shade(ROT_WALL, grain)
    if mat == "tile":                      # drop-ceiling tile in its grid
        if int(u) % 12 == 0 or int(v) % 12 == 0:
            return ROT_TBAR
        return _shade(ROT_TILE, grain - (0.08 if n % 7 == 0 else 0))
    if mat == "brick":                     # a lump of the pilaster, still mortared
        row = int(v) // 3
        if int(v) % 3 == 2 or (int(u) + (3 if row % 2 else 0)) % 7 == 0:
            return _shade(ROT_MORTAR, grain)
        return _shade(ROT_BRICK, grain * (0.9 + 0.1 * ((row * 5 + int(u) // 7) % 3)))
    if mat == "floor":                     # heaved-up floor: cream tiles, a navy border row
        if int(u) % 10 == 0 or int(v) % 10 == 0:
            return (120, 116, 108)
        if int(v) // 10 == 0 and int(u) // 10 % 2 == 0:
            return _shade(ROT_BORDER, grain)
        return _shade(ROT_FLOOR, grain)
    if mat == "concrete":
        return _shade((132, 130, 124), grain * (0.9 if n % 5 == 0 else 1.0))
    if mat == "desk":                      # an office desk top, laminate with a dark edge
        if v < 2:
            return (70, 52, 38)
        return _shade((150, 116, 80), grain)
    if mat == "glass":
        if (int(u) + int(v)) % 9 == 0:
            return (226, 236, 238)
        return _shade(GLASS, grain)
    return _shade((120, 120, 118), grain)


def slab(c, cx, cy, w, h, ang, mat, k, mask=None, jag=1.0):
    """A rotated, ragged-edged piece of material centred at (cx, cy)."""
    r = c.rnd
    seed = r.randrange(1 << 20)
    ca, sa = np.cos(ang), np.sin(ang)
    R = int(np.hypot(w, h) / 2) + 3
    edge = [r.uniform(0, jag) for _ in range(64)]
    for y in range(int(cy) - R, int(cy) + R + 1):
        for x in range(int(cx) - R, int(cx) + R + 1):
            if not (0 <= x < c.W and 0 <= y < H):
                continue
            if mask is not None and not mask(x, y):
                continue
            dx, dy = x - cx, y - cy
            u, v = dx * ca + dy * sa + w / 2, -dx * sa + dy * ca + h / 2
            bite_u = edge[int(v * 3) % 64]
            bite_v = edge[int(u * 3 + 17) % 64]
            if not (bite_u <= u < w - edge[int(v * 5 + 9) % 64] and bite_v <= v < h - edge[int(u * 5 + 31) % 64]):
                continue
            col = mat_color(mat, u, v, w, h, r, seed)
            near_edge = min(u - bite_u, v - bite_v, w - u, h - v)
            if mat in ("wall", "band") and near_edge < 0.8:
                col = GYPSUM                          # the white gypsum core at a snapped edge
            elif v - bite_v < 1.0:
                col = _shade(col, 1.18)               # lit top edge
            elif h - v < 1.4:
                col = _shade(col, 0.55)               # underside in shadow
            c.px(x, y, _shade(col, k))


def cavein():
    """Martin's note (2026-12-24): the tunnel runs along the floor, the way the party walks, not into the
    back wall, and it mustn't cover the glass office. So the main office now goes on past its old right
    end (bg x 608 -> 704): the heap of the lobby's own materials and dirt is piled against the back wall
    beside the brick pilaster and fills the ceiling, and under it a dug tunnel runs off to the right,
    seen side on like the dirt tunnel itself: dirt back wall, dirt floor, timber shoring, going dark.
    Everything left of x 598 (the glass office) is left alone."""
    W = 704
    c = Canvas(W, 41, alpha=True)
    r = c.rnd
    bg = np.array(Image.open(OUT / "bg_rotunda.png").convert("RGB")).astype(np.int16)
    E = 608                             # where the old background ends
    M0 = 634                            # the tunnel mouth: the party walks in here
    HEAP0 = 598                         # where the heap starts against the back wall

    def roof(x):                        # underside of the rubble over the tunnel
        return 56 + int(4 * np.clip((x - M0) / 70, 0, 1)) + int(1.5 * np.sin(x * 0.35))

    def heap_top(x):                    # the heap against the back wall, left of the mouth
        t = (x - HEAP0) / 10.0
        if t <= 0:
            return H
        return int(max(0, FLOOR_Y + 2 - 116 * min(1.0, t) ** 0.6))

    def in_tunnel(x, y):
        return x >= M0 + JAGX[int(y) % len(JAGX)] and y >= roof(x)

    JAGX = [r.choice([-2, -1, 0, 0, 1, 2, 3]) for _ in range(H)]

    def in_rubble(x, y):                # the mass: the heap left of the mouth and everything over the tunnel
        if in_tunnel(x, y):
            return False
        if x >= M0 - 4:
            return True
        return y >= heap_top(x) and y <= FLOOR_Y + 2

    def depth_k(y):
        return 0.92 - 0.28 * max(0.0, (y - 56) / 56) - 0.12 * (y < 22)

    # 0. the lobby floor carries on past the old edge (copied from the floor just left of it)
    for x in range(E, M0 + 4):
        src = 560 + (x - E) % 36
        c.img[FLOOR_Y:H, x] = bg[FLOOR_Y:H, src]
        if c.a is not None:
            c.a[FLOOR_Y:H, x] = 255

    # 1. the tunnel, side on: dirt back wall, dirt floor, shoring, darker the further in
    for x in range(M0 - 4, W):
        fall = 1.0 - 0.8 * np.clip((x - M0) / 66, 0, 1) ** 0.8
        for y in range(0, H):
            if not in_tunnel(x, y):
                continue
            n = (((x // 3) * 92821) ^ ((y // 2) * 68917)) % 97 / 97.0
            if y < FLOOR_Y:
                band = int((y + 3 * np.sin(x / 9.0)) // 6) % 3
                col = _shade(EARTH[band + (1 if n > 0.8 else 0)], 0.62 + 0.1 * n)
            else:
                col = _shade(EARTH[int(n * 2) + 2], 0.78 + 0.12 * n - 0.1 * ((y - FLOOR_Y) / 38))
            c.px(x, y, _shade(col, fall))
    for _ in range(70):                                  # stones in the tunnel wall and floor
        x, y = r.randint(M0, W - 1), r.randint(58, H - 2)
        if in_tunnel(x, y):
            fall = 1.0 - 0.8 * np.clip((x - M0) / 66, 0, 1) ** 0.8
            c.rect(x, y, x + r.randint(1, 3), y + 1, _shade(r.choice(STONES), 0.7 * fall))
    for px_ in (654, 690):                                # shoring: two posts and a cap beam each
        fall = 1.0 - 0.8 * np.clip((px_ - M0) / 66, 0, 1) ** 0.8
        top = roof(px_)
        for x0 in (px_ - 7, px_ + 5):
            c.rect(x0, top, x0 + 3, FLOOR_Y + 1, _shade((112, 82, 50), fall))
            c.rect(x0 + 2, top, x0 + 3, FLOOR_Y + 1, _shade((70, 50, 30), fall))
        c.rect(px_ - 10, top, px_ + 11, top + 3, _shade((120, 88, 54), fall))
        c.rect(px_ - 10, top + 2, px_ + 11, top + 3, _shade((66, 46, 28), fall))
    for x in range(M0, W):                                # the tunnel floor's front edge, worn smooth
        fall = 1.0 - 0.8 * np.clip((x - M0) / 66, 0, 1) ** 0.8
        c.px(x, FLOOR_Y, _shade(EARTH[3], 0.6 * fall))

    # 2. the rubble mass: packed earth first
    for x in range(HEAP0 - 4, W):
        for y in range(H):
            if in_rubble(x, y):
                n = (((x // 4) * 92821) ^ ((y // 3) * 68917)) % 97 / 97.0
                col = EARTH[int(n * 3) + (1 if ((x * 7 + y * 13) % 11 == 0) else 0)]
                c.px(x, y, _shade(col, depth_k(y) * (0.9 + 0.1 * n) * 0.85))

    # 3. the big pieces of the lobby, packed into it
    mk = lambda x, y: in_rubble(x, y)
    plan = ([("band", 34, 13)] * 5 + [("wall", 28, 14)] * 6 + [("tile", 25, 13)] * 7 + [("brick", 15, 10)] * 6
            + [("floor", 22, 9)] * 3 + [("concrete", 18, 10)] * 5 + [("desk", 26, 5)] * 1 + [("glass", 10, 7)] * 3)
    plan = plan + plan[::2]
    pieces = []
    for mat, w, h in plan:
        for _ in range(60):
            x, y = r.uniform(HEAP0 + 2, W + 6), r.uniform(-4, FLOOR_Y + 2)
            if in_rubble(int(min(W - 1, x)), int(y)):
                break
        pieces.append((y, x, mat, w * r.uniform(1.0, 1.4), h * r.uniform(1.0, 1.4)))
    pieces.sort()
    for y, x, mat, w, h in pieces:
        ang = r.uniform(-0.45, 0.45) + (r.choice([-1, 1]) * r.uniform(0.6, 1.0) if r.random() < 0.2 else 0)
        slab(c, x, y, w, h, ang, mat, depth_k(y), mk)
        if r.random() < 0.6:                 # dirt caught on top of the piece
            for i in range(r.randint(1, 3)):
                dx = int(x + r.uniform(-w / 2, w / 2))
                dy = int(y - h / 2 + r.uniform(-2, 1))
                cw = r.randint(3, 7)
                for j in range(cw):
                    th = int(2.2 * np.sin(np.pi * (j + 0.5) / cw)) + 1
                    for k_ in range(th):
                        if in_rubble(dx + j, dy - k_):
                            c.px(dx + j, dy - k_, _shade(EARTH[(j + k_) % 2 * 2], depth_k(dy) * (1.1 if k_ == th - 1 else 0.95)))

    # 4. things you can name in it: the ceiling grid sagging off the top, a fluorescent light, wires,
    #    a bent storefront frame, a chair, a length of duct
    for i in range(4):
        y0 = 4 + i * 6
        c.line(HEAP0 - 6 + i * 3, y0 + 10, HEAP0 + 30, y0, ROT_TBAR)
        c.line(HEAP0 - 6 + i * 3, y0 + 11, HEAP0 + 30, y0 + 1, (96, 98, 98))
    lx, ly = 662, 30
    slab(c, lx, ly, 26, 6, 0.25, "concrete", 0.95, lambda x, y: True, jag=0.2)
    for t in range(4, 22, 2):
        c.px(lx + int((t - 13) * np.cos(0.25)), ly + int((t - 13) * np.sin(0.25)), (236, 238, 232))
    fx, fy = 606, 92
    c.line(fx, fy, fx + 22, fy - 30, ALU)
    c.line(fx + 1, fy, fx + 23, fy - 30, (96, 100, 104))
    for yy in range(0, 14):
        for xx in range(0, 9):
            X, Y = fx + 5 + xx + yy // 2, fy - 4 - yy
            if in_rubble(X, Y) and (xx + yy) % 11 != 0 and xx < 9 - yy // 4:
                c.px(X, Y, GLASS if (xx * yy) % 13 else (232, 240, 242))
    cx_, cy_ = 616, 102                                    # an office chair on its back
    c.rect(cx_, cy_, cx_ + 12, cy_ + 4, (40, 40, 46))
    c.rect(cx_ + 10, cy_ - 8, cx_ + 13, cy_ + 2, (40, 40, 46))
    c.line(cx_ + 4, cy_ + 4, cx_ + 1, cy_ + 9, (70, 70, 74))
    c.line(cx_ + 6, cy_ + 4, cx_ + 9, cy_ + 9, (70, 70, 74))
    for t in range(0, 24):                                  # a crushed duct across the top
        X, Y = 676 + t, 10 + t // 4
        for d in range(5):
            col = (176, 178, 176) if d == 0 else ((126, 128, 128) if t % 5 else (90, 92, 92))
            c.px(X, Y + d - (1 if t in (9, 10, 11) and d < 2 else 0), _shade(col, 0.9))
    for _ in range(10):                                     # rebar
        x = r.randint(HEAP0 + 6, W - 4)
        y = r.randint(2, 54)
        a = r.uniform(-2.6, -0.5)
        ln = r.randint(6, 14)
        c.line(x, y, x + int(ln * np.cos(a)), y + int(ln * np.sin(a)), (92, 62, 46))
    for _ in range(6):                                      # wires hanging down over the mouth and in
        x, y = r.randint(M0 - 2, W - 6), roof(M0) - 2
        col = r.choice([(30, 30, 30), (170, 40, 30), (200, 180, 60)])
        pts = [(x, y)]
        for _ in range(r.randint(2, 4)):
            x, y = x + r.randint(-2, 2), y + r.randint(2, 4)
            pts.append((x, y))
        for a_, b_ in zip(pts, pts[1:]):
            c.line(*a_, *b_, _shade(col, 1.0 - 0.6 * np.clip((x - M0) / 66, 0, 1)))

    # 5. the lip of the roof over the mouth: a ragged overhang, roots, a timber jammed in as a lintel
    for x in range(M0 - 6, W):
        rt = roof(x)
        for k in range(2):
            if in_rubble(x, rt - 1 - k):
                c.px(x, rt - 1 - k, _shade((52, 40, 30), 1.0 - 0.5 * np.clip((x - M0) / 66, 0, 1)))
    for _ in range(14):                                     # roots and dangling dirt from the roof
        x = r.randint(M0, W - 2)
        y = roof(x)
        for k in range(r.randint(2, 7)):
            c.px(x + (k // 3) * r.choice([-1, 1]), y + k, _shade((70, 52, 34), 1.0 - 0.6 * np.clip((x - M0) / 66, 0, 1)))
    c.rect(M0 - 8, roof(M0) - 4, M0 + 16, roof(M0) - 1, (104, 76, 46))   # the lintel, end on at the mouth
    c.rect(M0 - 8, roof(M0) - 2, M0 + 16, roof(M0) - 1, (50, 36, 22))
    c.rect(M0 - 2, roof(M0) - 1, M0 + 1, FLOOR_Y + 1, (104, 76, 46))      # and the post holding it, at the back
    c.rect(M0, roof(M0) - 1, M0 + 1, FLOOR_Y + 1, (60, 42, 26))

    # 6. dirt bank where the heap meets the floor, dirt slumped down its face, spill across the floor
    for x in range(HEAP0 - 6, M0):
        hgt = int(8 * np.clip((x - HEAP0 + 6) / 20, 0, 1) + 2 * np.sin(x * 0.4))
        for y in range(FLOOR_Y + 2 - hgt, FLOOR_Y + 3):
            n = (((x // 3) * 92821) ^ ((y // 2) * 68917)) % 97 / 97.0
            c.px(x, y, _shade(EARTH[int(n * 3)], 0.76 + 0.12 * (y < FLOOR_Y + 4 - hgt)))
    for _ in range(5):
        x = r.randint(HEAP0 + 4, M0 - 6)
        y = min(FLOOR_Y, heap_top(x) + 2)
        ln = r.randint(14, 34)
        for s_ in range(ln):
            yy = y + s_
            half = 1 + s_ * 0.18
            for xx in range(int(x - half), int(x + half) + 1):
                if in_rubble(xx, yy) and r.random() < 0.85 - 0.5 * s_ / ln:
                    n = (((xx // 2) * 92821) ^ ((yy // 2) * 68917)) % 97 / 97.0
                    c.px(xx, yy, _shade(EARTH[int(n * 4)], depth_k(yy) * (0.85 + 0.2 * n)))
    for _ in range(360):                                    # spill: dirt tracked out, bits of tile, gypsum, glass
        x = r.uniform(560, M0 + 4)
        y = r.uniform(FLOOR_Y + 1, H - 1)
        if r.random() > np.clip((x - 560) / 60, 0, 1):
            continue
        roll = r.random()
        if roll < 0.62:
            col = _shade(r.choice(EARTH), 0.85)
        elif roll < 0.74:
            col = GYPSUM
        elif roll < 0.82:
            col = ROT_TILE
        elif roll < 0.86:
            col = ROT_BLUE
        elif roll < 0.9:
            col = (226, 236, 238)
        else:
            col = r.choice(STONES)
        c.rect(int(x), int(y), int(x) + r.randint(1, 4), int(y) + r.randint(1, 2), col)
    for _ in range(5):                                      # a few lumps on the floor at the front edge
        x, y = r.randint(600, M0 - 4), r.randint(138, 146)
        slab(c, x, y, r.randint(5, 9), r.randint(3, 5), r.uniform(-0.4, 0.4),
             r.choice(["concrete", "brick", "tile", "band"]), 0.8, lambda x, y: True, jag=0.6)
    c.save("rotunda_cavein.png", colors=80)
    # the near-side shoring: posts the party walks behind going into the tunnel (a front decal)
    fc = Canvas(W, 43, alpha=True)
    for x, k in ((646, 0.85), (690, 0.4)):
        front_post(fc, x, roof(x) - 4, k)
    fc.save("rotunda_cavein_front.png", colors=24)


# =================================================================== 2. the long dirt tunnel
def dirt_tunnel():
    W = 800
    c = Canvas(W, 42)
    r = c.rnd
    # tall: the ceiling arches well over the party's heads (a big hole, not the gym crawl)
    ceil = np.zeros(W, int)
    v = 34.0
    for x in range(W):
        v += r.uniform(-0.9, 0.9)
        v = min(42, max(28, v))
        ceil[x] = int(v)
    # earth: packed dirt in layers, with stones, roots and lumps of the building near the office end
    for x in range(W):
        for y in range(H):
            b = int((y + 5 * np.sin(x / 41.0) + 3 * np.sin(x / 13.0 + y / 9.0)) // 11)
            c.img[y, x] = EARTH[b % len(EARTH)]
    for _ in range(9000):
        x, y = r.randrange(W), r.randrange(0, FLOOR_Y)
        c.shade(x, y, x + r.randrange(1, 5), y + 1, r.uniform(0.8, 1.18))
    for _ in range(380):                                  # stones in the dirt
        x, y = r.randrange(W), r.randrange(0, FLOOR_Y - 2)
        w, h = r.randint(2, 6), r.randint(2, 4)
        chunk(c, x, y, w, h, r.choice(STONES), 0.8)
    for _ in range(140):                                  # chunks of the building, thick at the office end
        x = int(abs(r.gauss(0, 140)))
        if x >= W:
            continue
        y = r.randrange(0, FLOOR_Y - 4)
        tone = r.choice([(150, 150, 144), (172, 170, 162), BRICK, (128, 126, 120)])
        chunk(c, x, y, r.randint(5, 14), r.randint(3, 7), tone)
    for _ in range(26):                                   # roots hanging out of the roof and walls
        x = r.randrange(W)
        y0 = r.randint(0, ceil[x])
        y, xx = y0, x
        for _ in range(r.randint(8, 30)):
            c.px(xx, y, (54, 40, 28))
            y += 1
            xx += r.choice([-1, 0, 0, 1])
    # the roof: dark overhang above the arch line
    for x in range(W):
        c.shade(x, 0, x + 1, ceil[x], 0.5)
        c.rect(x, ceil[x], x + 1, ceil[x] + 2, (40, 30, 22))
    # dirt floor, trampled, with a path worn down the middle
    for y in range(FLOOR_Y, H):
        k = 0.8 + 0.2 * (y - FLOOR_Y) / (H - FLOOR_Y)
        c.rect(0, y, W, y + 1, tuple(int(v * k) for v in (110, 86, 60)))
    for _ in range(4000):
        x, y = r.randrange(W), r.randrange(FLOOR_Y, H)
        c.shade(x, y, x + r.randrange(1, 4), y + 1, r.uniform(0.8, 1.15))
    for _ in range(360):
        x, y = r.randrange(W), r.randrange(FLOOR_Y + 1, H)
        c.rect(x, y, x + r.randrange(1, 4), y + r.randrange(1, 3), r.choice(STONES))
    c.rect(0, FLOOR_Y, W, FLOOR_Y + 1, (54, 40, 28))
    for x in range(0, W, 5):                               # footprints along the walking line
        c.px(x + r.randint(0, 2), 128 + r.randint(-1, 1), (80, 60, 42))
        c.px(x + r.randint(0, 2), 138 + r.randint(-1, 1), (80, 60, 42))
    # shoring frames: posts and a cap beam, every so often, some leaning or broken
    frames = []
    for i, x in enumerate(range(90, W - 60, 112)):
        x += r.randint(-8, 8)
        frames.append((x, ceil[x] + 2))
        top = ceil[x] + 2
        lean = r.choice([0, 0, 2, -2])
        for px0 in (x - 22, x + 22):
            for k, col in enumerate(((132, 96, 58), (120, 86, 52), (120, 86, 52), (78, 54, 32))):
                c.line(px0 + k, top, px0 + k + lean, FLOOR_Y + 3, col)
        c.rect(x - 28, top - 2, x + 28, top + 3, (124, 88, 52))
        c.rect(x - 28, top + 2, x + 28, top + 4, (64, 44, 26))
        if i == 3:                                         # one cap beam cracked and sagging
            c.rect(x - 28, top - 2, x + 28, top + 4, (60, 46, 32))
            c.line(x - 28, top, x, top + 9, (124, 88, 52))
            c.line(x - 28, top + 1, x, top + 10, (64, 44, 26))
            c.line(x, top + 9, x + 28, top, (124, 88, 52))
            c.line(x, top + 10, x + 28, top + 1, (64, 44, 26))
            for k in range(4):
                c.px(x - 1 + k % 2, top + 7 + k, (200, 170, 120))
    # heaps of dirt and fallen roof slumped against the wall
    for hx in (120, 270, 470, 560, 700):
        hw, hh = r.randint(20, 34), r.randint(8, 16)
        for x in range(hx - hw, hx + hw):
            t = 1 - abs(x - hx) / hw
            top = int(FLOOR_Y + 3 - hh * np.sqrt(max(0.0, t)))
            for y in range(top, FLOOR_Y + 4):
                c.px(x, y, tuple(int(v * (0.85 + 0.25 * (y - top) / max(1, hh))) for v in r.choice(EARTH)))
        for _ in range(10):
            chunk(c, r.randint(hx - hw + 4, hx + hw - 8), r.randint(FLOOR_Y - hh + 4, FLOOR_Y), r.randint(3, 7), r.randint(2, 4), r.choice(STONES), 0.85)
    # a few things left behind: a shovel, a bucket, a pickaxe, a torn backpack, a dead flashlight
    c.line(150, FLOOR_Y - 28, 162, FLOOR_Y + 4, (120, 86, 52))
    c.rect(160, FLOOR_Y + 1, 168, FLOOR_Y + 6, (140, 144, 150))
    c.rect(330, FLOOR_Y - 6, 339, FLOOR_Y + 3, (110, 112, 116))
    c.rect(331, FLOOR_Y - 8, 338, FLOOR_Y - 6, (130, 128, 124))
    c.line(512, FLOOR_Y + 2, 528, FLOOR_Y - 10, (120, 86, 52))
    c.line(522, FLOOR_Y - 14, 534, FLOOR_Y - 6, (110, 110, 114))
    c.rect(600, FLOOR_Y - 5, 610, FLOOR_Y + 3, (70, 80, 60))
    c.rect(601, FLOOR_Y - 6, 609, FLOOR_Y - 5, (50, 58, 42))
    c.rect(450, FLOOR_Y + 10, 456, FLOOR_Y + 12, (40, 40, 44))
    # cracks to the surface: thin grey daylight falling through, the only light in the middle
    shafts = [200, 420, 640]
    for sx in shafts:
        for y in range(0, ceil[sx] + 2):
            c.rect(sx - 1, y, sx + 2, y + 1, (40, 36, 34))
    # the ends: the office cave-in (left, grey lobby light) and the break into the hall (right)
    for y in range(40, FLOOR_Y + 1):
        half = 16 + 10 * np.sin(min(1.0, (y - 40) / 50) * np.pi / 2) + r.uniform(-2, 2)
        c.rect(0, y, half, y + 1, (150, 178, 202) if y < FLOOR_Y - 8 else (200, 198, 190))
        c.rect(half, y, half + 2, y + 1, (60, 54, 48))
    c.rect(0, 52, 6, 58, (30, 52, 160))
    for y in range(38, FLOOR_Y + 1):
        t = (y - 38) / (FLOOR_Y - 38)
        half = 14 + 14 * np.sin(min(1.0, t * 1.4) * np.pi / 2) + r.uniform(-2, 2)
        cx = 772
        c.rect(cx - half, y, cx + half, y + 1, (226, 226, 220))   # the hall's white wall beyond
        c.rect(cx - half - 2, y, cx - half, y + 1, (60, 54, 48))
        c.rect(cx + half, y, cx + half + 2, y + 1, (60, 54, 48))
    pilaster(c, 778, 8, 46, FLOOR_Y - 8)
    c.rect(758, FLOOR_Y - 8, 800, FLOOR_Y + 1, (200, 198, 190))   # tile floor through the hole
    c.rect(756, 52, 768, 64, (120, 160, 120))                     # a bit of window, trees beyond
    # light: dark, lit from the two ends and the three cracks
    yy, xx = np.mgrid[0:H, 0:W]
    light = np.full((H, W), 0.58)
    for cx, rx, amt in ((6, 140, 0.75), (772, 140, 0.85)):
        g = np.clip(1 - np.hypot((xx - cx) / rx, (yy - 96) / 70), 0, 1)
        light += amt * g ** 1.3
    for sx in shafts:                                     # the falling light, and its pool on the floor
        beam = np.clip(1 - np.abs(xx - sx - (yy * 0.12)) / 9.0, 0, 1) * (yy < 134)
        pool = np.clip(1 - np.hypot((xx - sx - 15) / 30, (yy - 128) / 8), 0, 1)
        light += 0.35 * beam + 0.55 * pool
    light *= 0.8 + 0.2 * np.clip((yy - 20) / 80, 0, 1)
    c.save("bg_dirt_tunnel.png", light * np.ones((H, W)), colors=72)
    # the near side of each frame: one post in front of the party, all the way down the tunnel
    fc = Canvas(W, 44, alpha=True)
    for x, top in frames:
        lx = x - 30
        front_post(fc, lx, top - 2, float(np.clip(light[100, lx + 3], 0.45, 1.1)) * 0.9)
    fc.save("fg_dirt_tunnel.png", colors=32)
    return c


# =================================================================== 3. the main hall (tour video 0:24-0:25)
WHITE = (234, 232, 226)
WOOD_D = (176, 124, 66)
NAVY_LEDGE = (40, 46, 96)
TEAL = (20, 150, 170)


def door(c, x, w=20, top=54, col=WOOD_D, frame=(150, 146, 140)):
    c.rect(x - 2, top - 2, x + w + 2, FLOOR_Y, frame)
    c.rect(x, top, x + w, FLOOR_Y, col)
    c.rect(x + w - 1, top, x + w, FLOOR_Y, tuple(int(v * 0.7) for v in col))
    for y in range(top + 2, FLOOR_Y, 3):                    # wood grain
        c.px(x + 3 + (y * 7) % (w - 6), y, tuple(int(v * 0.86) for v in col))
    c.rect(x + 3, top + 28, x + 5, top + 31, (200, 196, 180))   # handle
    c.rect(x + 3, top + 10, x + 6, top + 22, (60, 66, 70))      # the narrow window in it, dark


def main_hall():
    W = 512
    c = Canvas(W, 43)
    r = c.rnd
    PILS = [60, 132, 204, 276, 348, 420]
    # ceiling: drop tiles, dead panel lights, a few tiles down
    c.rect(0, 0, W, CEIL, (196, 196, 190))
    for x in range(0, W, 12):
        c.rect(x, 0, x + 1, CEIL, (150, 150, 146))
    for y in (5, 11):
        c.rect(0, y, W, y + 1, (150, 150, 146))
    c.rect(0, CEIL - 2, W, CEIL, (120, 120, 116))
    for x in range(30, W - 20, 48):
        c.rect(x, 5, x + 13, 11, (110, 112, 116))
        c.rect(x + 1, 6, x + 12, 7, (136, 138, 142))
    for x in (96, 252, 384):                                 # missing tiles: black holes, a hanging one
        c.rect(x, 0, x + 11, 5, (30, 30, 32))
    c.line(254, 5, 262, 22, (176, 176, 170))
    c.line(255, 5, 263, 22, (150, 150, 146))
    # back wall: white, black baseboard; the teal accent bay
    c.rect(0, CEIL, W, FLOOR_Y, WHITE)
    c.rect(PILS[1] + 10, CEIL, PILS[2], FLOOR_Y, TEAL)
    for _ in range(1200):
        x, y = r.randrange(W), r.randrange(CEIL, FLOOR_Y)
        c.shade(x, y, x + 1, y + r.randrange(2, 6), r.uniform(0.95, 1.03))
    c.rect(0, FLOOR_Y - 3, W, FLOOR_Y, (24, 24, 30))
    # the window bays: glass from y 38 to 78 over a low white wall with the navy ledge, trophies on it
    for a, b in ((PILS[2] + 10, PILS[4]), ):
        c.rect(a, 34, b, 80, (150, 152, 150))                # frame
        for y in range(36, 79):                              # outside: grey sky over trees
            t = (y - 36) / 43
            col = (176 - 30 * t, 184 - 26 * t, 186 - 40 * t) if y < 56 else (72, 100, 70)
            c.rect(a + 2, y, b - 2, y + 1, tuple(int(v) for v in col))
        for _ in range(240):                                 # leaves
            x, y = r.randint(a + 2, b - 3), r.randint(46, 76)
            c.rect(x, y, x + r.randint(2, 5), y + r.randint(1, 3), r.choice([(60, 90, 58), (88, 120, 76), (46, 70, 48)]))
        for x in range(a, b, 24):                            # mullions
            c.rect(x, 34, x + 2, 80, (150, 152, 150))
        c.rect(a, 56, b, 58, (150, 152, 150))
        for k in range(6):                                   # cracked panes
            x = r.randint(a + 6, b - 10)
            c.line(x, 40, x + r.randint(-6, 6), 54, (210, 214, 214))
        c.rect(a - 2, 80, b + 2, 84, NAVY_LEDGE)            # the ledge
        c.rect(a - 2, 84, b + 2, 85, (20, 24, 50))
        c.rect(a, 85, b, FLOOR_Y - 3, (226, 224, 218))      # the low wall under it
        for x in range(a + 8, b - 8, 19):                    # trophies, some knocked over
            if r.random() < 0.3:
                c.rect(x, 77, x + 8, 80, (200, 168, 70))
                continue
            hgt = r.randint(8, 16)
            c.rect(x + 1, 80 - 3, x + 6, 80, (60, 50, 40))
            c.rect(x + 3, 80 - hgt, x + 4, 77, (210, 178, 76))
            c.rect(x + 1, 80 - hgt - 3, x + 6, 80 - hgt, (220, 190, 90))
    # doors and picture frames on the plain walls
    door(c, 82, top=54)
    door(c, 146, top=54)                                      # in the teal bay
    door(c, 436, top=54)
    for x, y in ((100, 48), (110, 46), (360, 50), (372, 48), (384, 50)):
        c.rect(x, y, x + 8, y + 7, (40, 40, 44))
        c.rect(x + 1, y + 1, x + 7, y + 6, r.choice([(90, 110, 130), (140, 120, 90), (110, 130, 100)]))
    c.rect(186, 46, 194, 54, (200, 200, 196))                 # a blank plaque on the teal wall
    for x in PILS:
        pilaster(c, x)
    # the hole where the dirt tunnel broke through the left end of the wall
    for y in range(32, FLOOR_Y + 1):
        t = (y - 32) / (FLOOR_Y - 32)
        half = 14 + 12 * np.sin(min(1.0, t * 1.4) * np.pi / 2) + r.uniform(-2, 2)
        c.rect(30 - half, y, 30 + half, y + 1, (40, 30, 22))
        c.rect(30 - half - 2, y, 30 - half, y + 1, (130, 126, 120))
        c.rect(30 + half, y, 30 + half + 2, y + 1, (130, 126, 120))
    for _ in range(50):
        x, y = r.randint(10, 50), r.randint(40, FLOOR_Y)
        c.rect(x, y, x + 2, y + 1, (70, 54, 38))
    for _ in range(160):                                      # the broken wall and dirt spilled out of it
        x = r.uniform(0, 80)
        y = r.uniform(FLOOR_Y - 10, FLOOR_Y + 20)
        if y < FLOOR_Y - 10 + abs(x - 30) * 0.25:
            continue
        chunk(c, int(x), int(y), r.randint(2, 7), r.randint(2, 4), r.choice([(110, 86, 60), (96, 74, 52)] + STONES[:3] + [WHITE]))
    # the doorway at the right end, cut off into the blue room (wide, brown frame, pale blue beyond)
    D0, D1 = 466, 506
    c.rect(D0 - 3, 40, D1 + 3, FLOOR_Y, (120, 84, 50))
    c.rect(D0, 43, D1, FLOOR_Y, (150, 178, 202))
    c.rect(D0, 43, D1, 47, (200, 202, 200))                   # its ceiling
    c.rect(D0 + 10, 58, D1, 82, (236, 238, 236))              # the end of the whiteboard
    c.rect(D0 + 10, 82, D1, 83, (170, 172, 176))
    c.rect(D0, FLOOR_Y - 4, D1, FLOOR_Y, (40, 48, 90))        # navy baseboard
    c.rect(D0 + 2, 46, D0 + 5, FLOOR_Y, (100, 70, 42))        # the door, swung open against the jamb
    # floor: glossy off-white tile, brown bands at every pilaster, worn
    TILE = np.array([206, 206, 200])
    for y in range(FLOOR_Y, H):
        c.rect(0, y, W, y + 1, TILE * (0.9 + 0.1 * (y - FLOOR_Y) / (H - FLOOR_Y)))
    for _ in range(2400):
        x, y = r.randrange(W), r.randrange(FLOOR_Y, H)
        c.px(x, y, r.choice([(190, 190, 186), (214, 214, 208), (180, 180, 176)]))
    for y in (FLOOR_Y + 6, FLOOR_Y + 15, FLOOR_Y + 27):
        c.rect(0, y, W, y + 1, (184, 184, 178))
    c.rect(0, FLOOR_Y, W, FLOOR_Y + 3, (80, 80, 84))
    for x in PILS:
        for y in range(FLOOR_Y, H):
            k = (y - FLOOR_Y) * 0.22
            c.rect(x - k, y, x + 9 - k * 0.6, y + 1, (118, 74, 58))
    for y in range(FLOOR_Y, H):                               # the doorway's threshold band
        k = (y - FLOOR_Y) * 0.22
        c.rect(D0 - k, y, D1 - k * 0.6, y + 1, (150, 116, 84) if y < FLOOR_Y + 3 else (196, 198, 196))
    for _ in range(80):                                       # dirt tracked out of the tunnel
        x = int(abs(r.gauss(30, 70)))
        y = r.randrange(FLOOR_Y + 2, H)
        c.rect(x, y, x + r.randint(1, 3), y + 1, (110, 86, 60))
    for _ in range(120):                                      # ceiling dust and bits
        x, y = r.randrange(W), r.randrange(FLOOR_Y + 2, H)
        c.px(x, y, r.choice([(170, 170, 164), (150, 150, 146)]))
    # light: daylight through the window bay (behind the camera too), the rest dim
    yy, xx = np.mgrid[0:H, 0:W]
    light = np.full((H, W), 0.62)
    for bx in range(150, 420, 60):
        for y in range(46, H):
            sh = (H - y) * 0.32 + (6 if y < FLOOR_Y else 0)
            a, b = int(bx + sh), int(bx + 34 + sh)
            light[y, max(0, a):max(0, min(W, b))] = 1.0
    win = (xx > PILS[2] + 10) & (xx < PILS[4]) & (yy > 35) & (yy < 79)
    light[win] = 1.0
    soft = light.copy()
    soft[:, 1:-1] = (light[:, :-2] + 2 * light[:, 1:-1] + light[:, 2:]) / 4
    light = soft
    light[:, :70] *= np.clip(0.75 + 0.25 * xx[:, :70] / 70, 0, 1)   # darker at the tunnel hole
    c.save("bg_main_hall.png", light)
    return c


# =================================================================== the whiteboard (Martin's photo, 2026-12-24)
# Martin's own whiteboard photo (MartinQuest4Ever_work/whiteboard_dragon/raw/whiteboard_photo.png), redrawn in
# pixels: the dragon in a T-shirt with a crewmate on it, jeans rolled at the cuffs, clawed hands and feet,
# sunglasses floating over his head, one arm raised toward a little speech note. Around it: a flowchart on the
# left, a sad face, the horned creature in a T-pose up top, the crewmate-cat with the round face, a heart
# scribble, a squiggle graph, a tiny mushroom, and the trig on the right (3 sin(2x-6) = 1 and the rest).
# No people from the photo.
INK = (40, 44, 58)
INK_SOFT = (120, 124, 136)
INK_FAINT = (176, 180, 188)
INK_BLUE = (60, 86, 170)
INK_RED = (176, 72, 76)
INK_GREEN = (60, 140, 80)

# the dragon, redrawn from the photo at board size (board pixels, 33 x 57, top left = 0, 0)
DRAGON = [
    [(12, 6), (8, 4), (4, 4)], [(11, 8), (7, 7), (3, 8)], [(12, 7), (9, 6)],              # horns swept back
    [(12, 6), (15, 5), (20, 5), (23, 6), (26, 8), (26, 9)],                              # brow to snout tip
    [(26, 9), (22, 11), (17, 11)], [(19, 9), (24, 9)],                                   # jaw, mouth
    [(12, 6), (12, 9), (13, 12)],                                                        # back of the head
    [(13, 12), (13, 15)], [(17, 11), (18, 14)],                                          # neck
    [(13, 15), (15, 16), (18, 15)],                                                      # collar
    [(13, 15), (8, 16), (5, 19), (4, 22), (7, 24), (9, 23)],                             # left shoulder, sleeve
    [(18, 15), (22, 16), (25, 20), (26, 24), (23, 25)],                                  # right shoulder, sleeve
    [(9, 23), (9, 34)], [(23, 25), (23, 34)], [(9, 34), (23, 34)],                       # shirt sides, hem
    [(5, 24), (4, 40)], [(8, 25), (7, 40)],                                              # left arm hanging
    [(4, 40), (2, 43)], [(5, 41), (5, 44)], [(7, 40), (8, 43)],                          # clawed hand
    [(25, 25), (27, 32), (31, 24), (31, 21)], [(23, 27), (26, 31), (29, 24), (29, 21)],  # right arm, raised
    [(29, 21), (28, 19)], [(30, 21), (30, 18)], [(31, 21), (32, 19)],                    # its claws
    [(9, 35), (23, 35)],                                                                 # belt
    [(9, 35), (9, 51)], [(23, 35), (23, 51)],                                            # jeans, outside
    [(15, 39), (16, 39)], [(15, 39), (14, 51)], [(16, 39), (17, 51)],                    # inside legs
    [(10, 36), (12, 37)], [(22, 36), (20, 37)],                                          # pockets
    [(8, 49), (14, 49)], [(17, 49), (24, 49)], [(8, 51), (14, 51)], [(17, 51), (24, 51)],  # rolled cuffs
    [(8, 49), (8, 51)], [(24, 49), (24, 51)],
    [(9, 52), (6, 55)], [(13, 52), (14, 55)], [(6, 55), (14, 55)],                       # left foot
    [(17, 52), (16, 55)], [(23, 52), (26, 55)], [(16, 55), (26, 55)],                    # right foot
]
DRAGON_DOTS = [(18, 7), (24, 7),                                                         # eye, nostril
               (6, 56), (9, 56), (12, 56), (14, 56), (16, 56), (19, 56), (22, 56), (26, 56)]   # toe claws
DRAGON_RECTS = [(13, 0, 20, 1), (13, 1, 16, 3), (17, 1, 20, 3)]                          # the floating shades


def whiteboard_drawings(c, B0, BT, B1, BB):
    r = c.rnd

    def poly(pts, col, ox, oy, s):
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            c.line(round(ox + x0 * s), round(oy + y0 * s), round(ox + x1 * s), round(oy + y1 * s), col)

    def scrawl(x, y, n_rows, w, col, gap=3):          # handwriting too small to read
        for row in range(n_rows):
            xx = x + r.randint(0, 2)
            yy = y + row * gap
            end = x + w - r.randint(0, w // 3)
            while xx < end and yy < BB - 1:
                ww = r.randint(1, 3)
                c.rect(xx, yy, xx + ww, yy + 1, col)
                if r.random() < 0.35:
                    c.px(xx + r.randint(0, ww), yy - 1, col)
                xx += ww + 1

    # --- left: the flowchart: little boxes joined by arrows, notes beside them
    fx = B0 + 4
    for i, (bx, by) in enumerate(((fx + 8, BT + 6), (fx + 8, BT + 18), (fx + 8, BT + 30), (fx + 8, BT + 42))):
        c.rect(bx, by, bx + 9, by + 1, INK_SOFT); c.rect(bx, by + 4, bx + 9, by + 5, INK_SOFT)
        c.rect(bx, by, bx + 1, by + 5, INK_SOFT); c.rect(bx + 8, by, bx + 9, by + 5, INK_SOFT)
        c.rect(bx + 2, by + 2, bx + 7, by + 3, INK_FAINT)
        if i < 3:
            c.line(bx + 4, by + 5, bx + 4, by + 11, INK_SOFT)
            c.px(bx + 3, by + 10, INK_SOFT); c.px(bx + 5, by + 10, INK_SOFT)
    c.line(fx + 17, BT + 8, fx + 24, BT + 8, INK_SOFT)
    c.line(fx + 17, BT + 20, fx + 24, BT + 14, INK_SOFT)
    scrawl(fx - 2, BT + 2, 3, 9, INK_SOFT)
    scrawl(fx + 18, BT + 3, 2, 10, INK_SOFT)
    scrawl(fx - 2, BT + 40, 4, 8, INK_FAINT)
    c.rect(fx, BT + 24, fx + 1, BT + 29, INK_GREEN)                    # the green marker stroke
    # a little house up top, like the photo's
    c.line(fx + 26, BT + 4, fx + 28, BT + 2, INK_SOFT); c.line(fx + 28, BT + 2, fx + 30, BT + 4, INK_SOFT)
    c.rect(fx + 26, BT + 4, fx + 31, BT + 7, INK_SOFT); c.rect(fx + 27, BT + 5, fx + 30, BT + 6, (238, 240, 238))
    # the sad face, by the dragon's hand
    sx, sy = fx + 21, BT + 32
    for k in range(14):
        a = k / 14 * 2 * np.pi
        c.px(sx + round(3 * np.cos(a)), sy + round(4 * np.sin(a)), INK_SOFT)
    c.px(sx - 1, sy - 1, INK); c.px(sx + 1, sy - 1, INK)
    c.line(sx - 1, sy + 2, sx + 1, sy + 2, INK_SOFT); c.px(sx - 2, sy + 3, INK_SOFT); c.px(sx + 2, sy + 3, INK_SOFT)
    c.line(sx - 2, sy - 3, sx + 2, sy - 4, INK_SOFT)                   # hair
    # --- the dragon, big and clear
    ox, oy = B0 + 30, BT + 1
    for pts in DRAGON:
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            c.line(ox + x0, oy + y0, ox + x1, oy + y1, INK)
    for x, y in DRAGON_DOTS:
        c.px(ox + x, oy + y, INK)
    for x0, y0, x1, y1 in DRAGON_RECTS:
        c.rect(ox + x0, oy + y0, ox + x1, oy + y1, INK)
    # the crewmate on his shirt: body, visor, backpack, two stubby legs
    c.rect(ox + 12, oy + 21, ox + 17, oy + 22, INK); c.rect(ox + 12, oy + 21, ox + 13, oy + 28, INK)
    c.rect(ox + 16, oy + 21, ox + 17, oy + 28, INK); c.rect(ox + 14, oy + 23, ox + 18, oy + 25, INK_SOFT)
    c.rect(ox + 11, oy + 23, ox + 12, oy + 27, INK); c.rect(ox + 12, oy + 28, ox + 14, oy + 29, INK)
    c.rect(ox + 15, oy + 28, ox + 17, oy + 29, INK); c.rect(ox + 14, oy + 26, ox + 15, oy + 29, INK)
    # the little note he's reaching for
    scrawl(ox + 26, oy + 12, 2, 9, INK_SOFT)
    # --- top middle: the horned creature in a T-pose
    hx, hy = B0 + 82, BT + 3
    c.line(hx - 3, hy, hx - 1, hy + 2, INK_SOFT); c.line(hx + 7, hy, hx + 5, hy + 2, INK_SOFT)      # horns
    c.rect(hx - 1, hy + 2, hx + 6, hy + 3, INK_SOFT); c.rect(hx - 1, hy + 2, hx, hy + 8, INK_SOFT)
    c.rect(hx + 5, hy + 2, hx + 6, hy + 8, INK_SOFT); c.rect(hx - 1, hy + 8, hx + 6, hy + 9, INK_SOFT)
    c.px(hx + 1, hy + 4, INK); c.px(hx + 4, hy + 4, INK); c.line(hx + 1, hy + 6, hx + 4, hy + 6, INK_SOFT)
    c.line(hx - 10, hy + 11, hx + 15, hy + 11, INK_SOFT)                 # arms out
    c.line(hx + 2, hy + 9, hx + 2, hy + 18, INK_SOFT)
    c.line(hx + 2, hy + 18, hx, hy + 24, INK_FAINT); c.line(hx + 2, hy + 18, hx + 5, hy + 24, INK_FAINT)
    # the crewmate-cat with the round face
    kx, ky = B0 + 96, BT + 14
    c.px(kx, ky, INK_SOFT); c.px(kx + 6, ky, INK_SOFT)
    c.rect(kx, ky + 1, kx + 7, ky + 2, INK_SOFT); c.rect(kx, ky + 1, kx + 1, ky + 14, INK_SOFT)
    c.rect(kx + 6, ky + 1, kx + 7, ky + 14, INK_SOFT)
    for k in range(10):
        a = k / 10 * 2 * np.pi
        c.px(kx + 3 + round(2 * np.cos(a)), ky + 5 + round(2 * np.sin(a)), INK_SOFT)
    c.px(kx + 2, ky + 4, INK); c.px(kx + 4, ky + 4, INK)
    c.rect(kx + 1, ky + 13, kx + 3, ky + 16, INK_SOFT); c.rect(kx + 4, ky + 13, kx + 6, ky + 16, INK_SOFT)
    # a squiggle graph, a heart scribble, z = y^2
    gx, gy = B0 + 82, BT + 36
    c.line(gx, gy + 6, gx + 20, gy + 6, INK_FAINT)
    for k in range(18):
        c.px(gx + 1 + k, gy + 3 + round(2 * np.sin(k / 2.5)), INK_SOFT)
    scrawl(gx - 2, gy + 10, 1, 8, INK_SOFT)
    for k in range(16):
        t = k / 16 * 2 * np.pi
        hx_, hy_ = 16 * np.sin(t) ** 3, -(13 * np.cos(t) - 5 * np.cos(2 * t) - 2 * np.cos(3 * t))
        c.px(B0 + 116 + round(hx_ / 4), BT + 40 + round(hy_ / 4), INK_RED)
    c.line(B0 + 113, BT + 37, B0 + 119, BT + 43, INK_RED)
    # --- right: the trig, in rows, a boxed answer at the bottom, a tiny mushroom
    tx = B0 + 124
    scrawl(tx, BT + 3, 4, 30, INK_FAINT)
    scrawl(tx + 4, BT + 18, 5, 26, INK, gap=4)
    c.rect(tx + 6, BT + 40, tx + 34, BT + 41, INK_SOFT); c.rect(tx + 6, BT + 40, tx + 7, BT + 47, INK_SOFT)
    scrawl(tx + 9, BT + 43, 1, 22, INK)
    scrawl(tx - 8, BT + 48, 1, 16, INK_SOFT)
    mx, my = B1 - 8, BB - 7
    c.rect(mx, my, mx + 5, my + 1, INK_SOFT); c.px(mx - 1, my + 1, INK_SOFT); c.px(mx + 5, my + 1, INK_SOFT)
    c.rect(mx - 1, my + 2, mx + 6, my + 3, INK_SOFT); c.rect(mx + 1, my + 3, mx + 2, my + 5, INK_SOFT)
    c.rect(mx + 3, my + 3, mx + 4, my + 5, INK_SOFT)


def decay_board(c, B0, BT, B1, BB):
    """Years after the end: the board's gone yellow-grey and grimy, the ink has faded, wiped smears,
    water ran down it from the ceiling and left tide lines, dust along the top, a crack, the frame dented
    and rusted at the corners, a chunk of the surface laminate peeled off showing the brown board."""
    r = c.rnd
    reg = c.img[BT:BB, B0:B1].astype(np.float32)
    lum = reg.mean(-1, keepdims=True)
    paper = lum > 200
    # yellowed and grimy: the white goes to a dull ivory-grey, darker toward the bottom and the edges
    yy, xx = np.mgrid[BT:BB, B0:B1]
    edge = np.minimum.reduce([xx - B0, B1 - 1 - xx, yy - BT, BB - 1 - yy]).astype(np.float32)
    grime = 0.86 - 0.08 * ((yy - BT) / (BB - BT)) - 0.07 * np.clip(1 - edge / 6, 0, 1)
    yellow = np.array([1.0, 0.97, 0.86])
    reg = np.where(paper, reg * grime[..., None] * yellow, reg)
    # the ink faded: pull every mark part way back toward the board
    board = np.array([206, 200, 178], np.float32)
    reg = np.where(paper, reg, reg * 0.72 + board * 0.28)
    c.img[BT:BB, B0:B1] = np.clip(reg, 0, 255).astype(np.int16)
    # wiped smears: big soft greyish arcs where someone dragged a dry eraser
    for _ in range(9):
        sx, sy = r.randint(B0 + 4, B1 - 24), r.randint(BT + 4, BB - 10)
        w, h = r.randint(12, 26), r.randint(4, 8)
        for y in range(sy, sy + h):
            for x in range(sx, sx + w):
                if r.random() < 0.7:
                    c.shade(x, y, x + 1, y + 1, r.uniform(0.9, 0.96))
    # water stains: tide lines dripping down from the top edge
    for _ in range(6):
        x = r.choice([r.randint(B0 + 4, B0 + 24), r.randint(B0 + 68, B1 - 4)])   # never over the dragon
        ln = r.randint(8, 30)
        for y in range(BT, min(BB, BT + ln)):
            x += r.choice([0, 0, 0, 1, -1]) if y > BT + 3 else 0
            c.shade(x - 1, y, x + 2, y + 1, 0.94)
            if y % 3:
                c.px(x, y, _shade((178, 162, 126), 1.0 if y % 2 else 0.96))
        c.shade(x - 3, BT + ln - 2, x + 4, BT + ln + 1, 0.86)          # a brown tide mark where it stopped
        c.px(x - 2, BT + ln, (140, 118, 86)); c.px(x + 2, BT + ln, (140, 118, 86))
    # mildew speckle in the corners and along the bottom
    for _ in range(260):
        x = r.choice([r.randint(B0, B0 + 14), r.randint(B1 - 14, B1 - 1), r.randint(B0, B1 - 1)])
        y = r.randint(BB - 6, BB - 1) if r.random() < 0.6 else r.randint(BT, BB - 1)
        if r.random() < 0.5:
            c.px(x, y, r.choice([(118, 120, 96), (98, 100, 84), (140, 136, 110)]))
    # dust settled along the top edge of the frame and the tray
    for x in range(B0 - 2, B1 + 2):
        if r.random() < 0.7:
            c.px(x, BT - 2, (196, 190, 174))
        if r.random() < 0.5:
            c.px(x, BB + 1, (180, 174, 160))
    # a crack running across the board from the lower right corner
    x, y = B1 - 3, BB - 2
    while x > B1 - 34 and y > BT + 8:
        c.px(x, y, (92, 88, 78))
        if r.random() < 0.5:
            c.px(x, y + 1, (170, 164, 146))
        x -= 1
        if r.random() < 0.45:
            y -= 1
    # the laminate peeled off in one place, the brown hardboard under it showing
    px0, py0 = B0 + 112, BT + 1
    for y in range(py0, py0 + 9):
        for x in range(px0, px0 + 12 - (y - py0)):
            c.px(x, y, (128, 98, 66) if (x + y) % 4 else (112, 84, 56))
    for k in range(10):
        c.px(px0 + 12 - k, py0 + k - 1, (236, 232, 214))               # the curled edge of the peel
        c.px(px0 + 12 - k, py0 + k, (170, 164, 146))
    # frame: rust bleeding from the corners, the top rail dented, a screw gone
    for cx, cy in ((B0 - 2, BT - 2), (B1, BT - 2), (B0 - 2, BB), (B1, BB)):
        for _ in range(10):
            c.px(cx + r.randint(0, 2), cy + r.randint(0, 2), r.choice([(140, 92, 60), (120, 74, 48), (160, 116, 80)]))
    c.rect(B0 + 60, BT - 2, B0 + 68, BT - 1, (120, 122, 126))
    c.rect(B0 + 61, BT - 1, B0 + 67, BT, (150, 152, 156))


# =================================================================== 4. the blue room (Martin's photos)
BLUE = (150, 178, 202)


def high_table(c, x, top_y=80, w=22):
    c.rect(x - w // 2, top_y, x + w // 2, top_y + 2, (186, 150, 100))      # wood top, edge on
    c.rect(x - w // 2, top_y + 2, x + w // 2, top_y + 3, (120, 96, 66))
    c.rect(x - 1, top_y + 3, x + 1, 124, (176, 180, 184))                  # steel post
    c.rect(x - 3, top_y + 14, x + 3, top_y + 16, (150, 154, 160))
    c.line(x, 124, x - 9, 128, (150, 154, 160))                            # cross foot
    c.line(x, 124, x + 9, 128, (150, 154, 160))
    c.line(x, 124, x - 4, 126, (120, 124, 130))
    c.line(x, 124, x + 5, 125, (120, 124, 130))


def chair(c, x, facing=1):
    c.rect(x, 104, x + 10, 106, (30, 34, 60))                              # navy seat
    c.rect(x + (9 if facing > 0 else 0), 88, x + (10 if facing > 0 else 1), 106, (26, 26, 30))
    c.rect(x + (8 if facing > 0 else 0), 89, x + (11 if facing > 0 else 2), 100, (30, 30, 36))
    for lx in (x, x + 9):
        c.rect(lx, 106, lx + 1, 120, (26, 26, 30))


def blue_room():
    W = 320
    c = Canvas(W, 44)
    r = c.rnd
    # ceiling: white drop tiles, then a grey-blue bulkhead stepping down round the walls
    c.rect(0, 0, W, 10, (214, 214, 208))
    for x in range(0, W, 12):
        c.rect(x, 0, x + 1, 10, (176, 176, 170))
    c.rect(0, 5, W, 6, (176, 176, 170))
    for x in (40, 136, 232):
        c.rect(x, 0, x + 7, 3, (40, 40, 44))                               # missing tiles
    c.rect(0, 10, W, CEIL + 4, (126, 150, 172))                            # bulkhead face
    c.rect(0, CEIL + 4, W, CEIL + 5, (90, 110, 130))
    # back wall: pale blue, navy baseboard; a column steps the wall forward near the doors
    c.rect(0, CEIL + 5, W, FLOOR_Y, BLUE)
    for _ in range(900):
        x, y = r.randrange(W), r.randrange(CEIL + 5, FLOOR_Y)
        c.shade(x, y, x + 1, y + r.randrange(2, 6), r.uniform(0.95, 1.04))
    c.rect(0, FLOOR_Y - 4, W, FLOOR_Y, (32, 40, 86))
    COL0, COL1 = 238, 248
    c.rect(COL0, CEIL + 5, COL1, FLOOR_Y, (162, 188, 210))
    c.rect(COL1, CEIL + 5, COL1 + 1, FLOOR_Y, (118, 140, 162))
    c.rect(COL0, FLOOR_Y - 4, COL1, FLOOR_Y, (32, 40, 86))
    # (the way back to the main hall is the blue double doors in blue_room_west(), left of here)
    # the long whiteboard: aluminium frame, marker tray, and what's drawn on it in Martin's photo
    B0, B1, BT, BB = 34, 196, 32, 90
    c.rect(B0 - 2, BT - 2, B1 + 2, BB + 2, (176, 180, 186))
    c.rect(B0, BT, B1, BB, (238, 240, 238))
    c.rect(B0 - 2, BB + 2, B1 + 2, BB + 4, (150, 154, 160))
    for x, col in ((60, (30, 30, 34)), (64, (180, 40, 40)), (120, (30, 60, 160)), (126, (40, 40, 40))):
        c.rect(x, BB + 1, x + 4, BB + 2, col)                              # markers in the tray
    c.rect(150, BB, 156, BB + 2, (40, 40, 40))                             # the eraser
    # ghosts of years of old marker that never fully wiped off, under what's on it now
    for _ in range(26):
        gx, gy = r.randint(B0 + 2, B1 - 20), r.randint(BT + 2, BB - 4)
        for row in range(r.randint(1, 4)):
            xx = gx
            while xx < gx + r.randint(8, 24) and gy + row * 3 < BB - 1:
                ww = r.randint(1, 3)
                c.rect(xx, gy + row * 3, xx + ww, gy + row * 3 + 1, r.choice([(214, 214, 208), (208, 210, 214), (220, 206, 204)]))
                xx += ww + 1
    whiteboard_drawings(c, B0, BT, B1, BB)
    decay_board(c, B0, BT, B1, BB)
    # wall bits: switch plates, outlets, a fire alarm pull, a thermostat
    for x, y, w, h, col in ((204, 66, 4, 6, (176, 176, 168)), (220, 62, 6, 6, (160, 160, 150)),
                            (172, 98, 4, 5, (196, 186, 150)), (182, 98, 3, 5, (196, 186, 150)),
                            (232, 66, 4, 6, (190, 40, 40)), (232, 84, 4, 4, (190, 40, 40)),
                            (296, 76, 4, 4, (60, 90, 200))):
        c.rect(x, y, x + w, y + h, col)
    # the glass double doors on the right: steel frame, transom, sidelight, push bars; the pile outside
    G0, G1, GT = 254, 316, 26
    c.rect(G0, GT, G1, FLOOR_Y, (196, 192, 180))                           # frame, warm grey
    c.rect(G0 - 2, GT - 4, G0 + 30, GT - 1, (200, 40, 40))                 # (exit light, dark, no letters)
    c.shade(G0 - 2, GT - 4, G0 + 30, GT - 1, 0.5)
    c.rect(G0 + 8, GT - 5, G0 + 20, GT - 1, (150, 40, 40))
    panes = [(G0 + 3, GT + 3, G1 - 3, GT + 18),                              # transom
             (G0 + 3, GT + 22, G0 + 21, FLOOR_Y - 3),                        # left door
             (G0 + 24, GT + 22, G0 + 42, FLOOR_Y - 3),                       # right door
             (G0 + 46, GT + 22, G1 - 3, FLOOR_Y - 3)]                        # sidelight
    for x0, y0, x1, y1 in panes:
        for y in range(y0, y1):                                            # dusk outside
            t = (y - GT) / (FLOOR_Y - GT)
            c.rect(x0, y, x1, y + 1, (int(150 - 70 * t), int(158 - 70 * t), int(170 - 60 * t)))
    c.rect(G0 + 3, GT + 4, G1 - 3, GT + 8, (120, 124, 136))               # a lamp post and the courtyard far off
    c.rect(G1 - 12, GT + 4, G1 - 11, GT + 18, (60, 62, 66))
    c.rect(G1 - 14, GT + 3, G1 - 9, GT + 5, (230, 226, 200))
    # the bodies heaped against the glass are the real pile sprite, pasted in after the quantize:
    # see glass_pile() below
    global DOOR_PANES
    DOOR_PANES = panes
    for x in (G0 + 21, G0 + 42):                                           # mullions between the leaves
        c.rect(x, GT + 18, x + 3, FLOOR_Y, (196, 192, 180))
    c.rect(G0, GT + 18, G1, GT + 22, (196, 192, 180))
    for x0 in (G0 + 3, G0 + 24):                                           # push bars and closers
        c.rect(x0, 72, x0 + 18, 75, (210, 210, 206))
        c.rect(x0, 75, x0 + 18, 76, (130, 130, 126))
        c.rect(x0 + 2, GT + 22, x0 + 8, GT + 25, (150, 150, 146))
    c.rect(G0 + 21, 60, G0 + 24, 90, (176, 176, 170))                      # the centre post, with the chain gone
    c.rect(G0, FLOOR_Y - 2, G1, FLOOR_Y, (150, 146, 136))
    for x0, y0, x1, y1 in panes:                                           # glass glare streaks
        for k in range(0, y1 - y0, 14):
            c.line(x0 + 2, y0 + k + 6, x0 + 6, y0 + k + 1, (210, 216, 222))
    # furniture: the long table and chairs on the left, high tables, the white bin
    c.rect(44, 96, 120, 98, (212, 200, 170))                               # long table top, pale
    c.rect(44, 98, 120, 99, (150, 140, 120))
    c.rect(80, 99, 83, 122, (150, 154, 160))
    c.rect(72, 122, 92, 124, (130, 134, 140))
    chair(c, 34, 1)
    chair(c, 100, -1)
    chair(c, 128, -1)
    c.line(126, 104, 136, 120, (26, 26, 30))                               # one knocked over
    high_table(c, 166)
    high_table(c, 222, 82)
    c.rect(206, 94, 216, 116, (226, 226, 220))                             # the bin, white box, liner sagging
    c.rect(206, 92, 216, 94, (30, 30, 34))
    c.rect(216, 94, 217, 116, (180, 180, 176))
    # floor: white speckled terrazzo, a dark band along the wall, blue mats at the doors, a crack
    for y in range(FLOOR_Y, H):
        k = 0.92 + 0.08 * (y - FLOOR_Y) / (H - FLOOR_Y)
        c.rect(0, y, W, y + 1, tuple(int(v * k) for v in (226, 224, 216)))
    for _ in range(2600):
        x, y = r.randrange(W), r.randrange(FLOOR_Y, H)
        c.px(x, y, r.choice([(196, 194, 186), (208, 204, 196), (180, 178, 172), (214, 210, 200)]))
    c.rect(0, FLOOR_Y, W, FLOOR_Y + 6, (64, 70, 90))                      # the dark border tiles
    for _ in range(300):
        x, y = r.randrange(W), r.randrange(FLOOR_Y, FLOOR_Y + 6)
        c.px(x, y, (92, 96, 110))
    c.rect(0, FLOOR_Y + 6, W, FLOOR_Y + 7, (110, 110, 112))
    # the entrance mat, square under the doors: a rubber border, ribbed navy pile, worn grey down the
    # middle where everyone walked, grit in it, the near left corner curled up
    MT, MB = FLOOR_Y + 1, FLOOR_Y + 15
    for y in range(MT, MB):
        t = (y - MT) / (MB - MT)
        x0, x1 = round(254 - 3 * t), round(316 + 3 * t)          # a touch wider at the front: perspective
        for x in range(x0, x1):
            u = (x - x0) / (x1 - x0)
            if y in (MT, MB - 1) or x in (x0, x1 - 1):
                col = (30, 32, 40)                                  # rubber edge
            elif y in (MT + 1, MB - 2) or x in (x0 + 1, x1 - 2):
                col = (24, 40, 92)
            else:
                rib = (x - x0) % 3 == 0
                col = (34, 56, 120) if rib else (44, 70, 146)
                wear = np.exp(-((u - 0.5) / 0.18) ** 2) * (0.55 + 0.3 * t)
                col = tuple(int(v * (1 - wear) + g * wear) for v, g in zip(col, (88, 92, 104)))
            c.px(x, y, col)
        c.px(x1, y, (150, 148, 140))                                # a sliver of shadow under the right edge
    for _ in range(40):                                             # grit and dried mud tracked in
        x, y = r.randint(258, 312), r.randint(MT + 2, MB - 3)
        c.px(x, y, r.choice([(62, 60, 64), (78, 72, 66), (54, 56, 70)]))
    for k in range(4):                                              # the curled corner
        c.rect(251 + k, MB - 4 + k, 256, MB - 3 + k, (24, 40, 92) if k else (60, 84, 150))
    c.rect(251, MB, 258, MB + 1, (150, 148, 140))
    x, y = 0, 140                                                          # the long crack across the floor
    while x < W:
        c.px(x, y, (176, 172, 164))
        x += 1
        if r.random() < 0.3:
            y = min(H - 2, max(128, y + r.choice([-1, 1])))
    c.line(0, 133, W, 131, (186, 184, 178))                                # a seam line
    # light: grey daylight squeezing past the bodies at the doors, the rest dim
    yy, xx = np.mgrid[0:H, 0:W]
    light = np.full((H, W), 0.66)
    g = np.clip(1 - np.hypot((xx - 280) / 150, (yy - 110) / 80), 0, 1)
    light += 0.4 * g ** 1.3
    gl = np.clip(1 - np.hypot((xx - 10) / 70, (yy - 100) / 60), 0, 1)
    light += 0.25 * gl
    light[GT:FLOOR_Y, G0:G1] = np.maximum(light[GT:FLOOR_Y, G0:G1], 0.95)
    light *= 0.88 + 0.12 * np.clip((yy - 20) / 80, 0, 1)
    c.save("bg_blue_room.png", light)
    glass_pile()
    blue_room_west()
    return c


EXT = 176          # the blue room goes on this far left of the hall doorway (Martin, 2026-12-24)


def blue_room_west():
    """Past the doorway to the main hall the blue room carries on to a wall: on the near side a door to the
    teacher offices, on the far side a stair going up. All of it gone: the office door buried behind a
    heap of the ceiling, a fallen beam and lockers, and the stairs choked with rubble, every tread heaped,
    the top lost in the collapsed ceiling, but the zigzag of the steps and the bent rail still read as
    stairs. Drawn as its own strip and joined onto the left of bg_blue_room.png (everything already in the
    room moves EXT px right; gssm_level.json is laid out to match)."""
    W = EXT
    c = Canvas(W, 45)
    r = c.rnd
    BLUE = (150, 178, 202)
    # ceiling, the same drop tiles and bulkhead as the room, but more of it gone
    c.rect(0, 0, W, 10, (214, 214, 208))
    for x in range(0, W, 12):
        c.rect(x, 0, x + 1, 10, (176, 176, 170))
    c.rect(0, 5, W, 6, (176, 176, 170))
    for x in (4, 16, 28, 64, 100, 148):
        c.rect(x + 1, 0, x + 12, 5 if x != 64 else 10, (34, 32, 32))                 # missing tiles
    c.rect(0, 10, W, CEIL + 4, (126, 150, 172))
    c.rect(0, CEIL + 4, W, CEIL + 5, (90, 110, 130))
    # back wall, navy baseboard, water damage and cracks
    c.rect(0, CEIL + 5, W, FLOOR_Y, BLUE)
    for _ in range(400):
        x, y = r.randrange(W), r.randrange(CEIL + 5, FLOOR_Y)
        c.shade(x, y, x + 1, y + r.randrange(2, 6), r.uniform(0.93, 1.04))
    c.rect(0, FLOOR_Y - 4, W, FLOOR_Y, (32, 40, 86))
    for _ in range(5):                                                              # damp streaks
        x = r.randrange(W)
        c.shade(x, CEIL + 5, x + r.randint(3, 8), r.randint(40, 90), 0.9)
    # floor: the same terrazzo and dark border
    for y in range(FLOOR_Y, H):
        k = 0.92 + 0.08 * (y - FLOOR_Y) / (H - FLOOR_Y)
        c.rect(0, y, W, y + 1, tuple(int(v * k) for v in (226, 224, 216)))
    for _ in range(1100):
        x, y = r.randrange(W), r.randrange(FLOOR_Y, H)
        c.px(x, y, r.choice([(196, 194, 186), (208, 204, 196), (180, 178, 172), (214, 210, 200)]))
    c.rect(0, FLOOR_Y, W, FLOOR_Y + 6, (64, 70, 90))
    for _ in range(120):
        x, y = r.randrange(W), r.randrange(FLOOR_Y, FLOOR_Y + 6)
        c.px(x, y, (92, 96, 110))
    c.rect(0, FLOOR_Y + 6, W, FLOOR_Y + 7, (110, 110, 112))
    c.line(0, 133, W, 132, (186, 184, 178))

    def pieces(n, x0, x1, top_fn, bottom, mats, k0=0.85):
        mk = lambda x, y: x0 - 2 <= x < x1 + 2 and top_fn(x) <= y <= bottom
        pts = []
        for _ in range(n):
            for _ in range(40):
                x, y = r.uniform(x0, x1), r.uniform(0, bottom)
                if mk(int(x), int(y)):
                    break
            pts.append((y, x))
        pts.sort()
        for y, x in pts:
            mat = r.choice(mats)
            w, h = r.randint(8, 18), r.randint(4, 9)
            slab(c, x, y, w, h, r.uniform(-0.6, 0.6), mat, k0 - 0.2 * max(0.0, (y - 60) / 60), mk)

    def dirt_fill(x0, x1, top_fn, bottom, k=0.8):
        for x in range(x0, x1):
            for y in range(max(0, top_fn(x)), bottom):
                n = (((x // 3) * 92821) ^ ((y // 2) * 68917)) % 97 / 97.0
                c.px(x, y, _shade((132, 128, 120) if n > 0.4 else (110, 106, 100), k * (0.9 + 0.15 * n)))

    # ---- the left end of the room, in one-point perspective (vanishing point VX, VY): the end wall faces
    # the way you walk; the stairwell is a block that juts out of it by the corner (its own wall facing
    # the room holds the doorway up the stairs, its front faces us); nearer, on the end wall, the wooden
    # double doors to the offices. Both choked with rubble, the ceiling down over the left end.
    VX, VY = 176.0, 56.0
    BF, BC = float(FLOOR_Y), float(CEIL + 5)                       # floor and ceiling on the back-wall plane
    EX, SX1, S1 = 80.0, 128.0, 1.38                                # end wall plane; stairwell face plane; its front depth
    P = lambda px, py, s: (VX + (px - VX) * s, VY + (py - VY) * s)
    def on_x_plane(X0, x, y):                                     # pixel -> (depth s, back-plane height)
        s = (x - VX) / (X0 - VX)
        return s, VY + (y - VY) / s
    def foot_y(x):                                                # floor line along whatever stands at x
        xf = P(EX, BF, S1)[0]
        xs = P(SX1, BF, S1)[0]
        if x < xf:
            return P(0, BF, (VX - x) / (VX - EX))[1]
        if x < xs:
            return P(0, BF, S1)[1]
        return P(0, BF, (VX - x) / (VX - SX1))[1]
    def noise(x, y):
        return (((x // 2) * 92821) ^ ((y // 3) * 68917)) % 97 / 97.0

    END, SIDE, FRONT = (118, 144, 170), (104, 128, 154), (164, 188, 208)
    XF0, XF1 = P(EX, 0, S1)[0], P(SX1, 0, S1)[0]                  # the stairwell's front face, screen x
    # 1. the end wall, nearer than the stairwell
    for x in range(0, int(XF0) + 1):
        s, _ = on_x_plane(EX, x, 0)
        for y in range(0, H):
            _, py = on_x_plane(EX, x, y)
            if BC <= py <= BF:
                c.px(x, y, _shade(END, 0.93 + 0.07 * noise(x, y) - 0.05 * (s - 1)))
            elif py < BC:
                c.px(x, y, _shade((126, 150, 172), 0.88))           # the bulkhead coming toward us
    # 2. the stairwell's front face (flat to us) and its side facing the room
    y_top, y_bot = P(0, BC, S1)[1], P(0, BF, S1)[1]
    for x in range(int(XF0), int(XF1) + 1):
        for y in range(max(0, int(y_top)), min(H, int(y_bot))):
            c.px(x, y, _shade(FRONT, 0.94 + 0.07 * noise(x, y)))
    for x in range(int(XF1), int(SX1) + 1):
        for y in range(0, H):
            s, py = on_x_plane(SX1, x, y)
            if 1.0 <= s <= S1 and BC <= py <= BF:
                c.px(x, y, _shade(SIDE, 0.92 + 0.07 * noise(x, y)))
    c.line(int(XF0), int(y_top), int(XF0), int(y_bot), (96, 118, 142))       # its edges
    c.line(int(XF1), int(y_top), int(XF1), int(y_bot), (176, 198, 216))
    for x in range(0, int(SX1) + 1):                              # the ceiling line and the baseboard all along
        if x < XF0:
            s = (VX - x) / (VX - EX)
        elif x < XF1:
            s = S1
        else:
            s = (VX - x) / (VX - SX1)
        c.px(x, int(P(0, BC, s)[1]), (90, 110, 130))
        fy = int(P(0, BF, s)[1])
        c.rect(x, fy - int(3 * s), x + 1, fy, (32, 40, 86))
        c.rect(x, fy, x + 1, fy + 2, (64, 70, 90))

    # 3. the doorway up the stairs, in the stairwell's side. Through it you look INTO the stairwell
    # (ray-cast through the block): the flight climbs away from the doorway toward the end wall, risers
    # facing you, and rubble fills it, banked up high at the doorway, thinner up the steps, the top dark.
    SA, SB, SH = 1.02, 1.34, 54.0                                  # depths, height (back-plane px)
    RUN, RISE = 6.0, 8.5                                            # the flight climbs from the doorway to the end wall
    def stair_top(px, s):
        k = int((SX1 - 5 - px) / RUN) + 1
        return BF if px > SX1 - 5 else max(BC + 4, BF - RISE * k)
    def smooth(a, b):                                             # cheap smooth noise in (px, s)
        return 0.5 + 0.25 * np.sin(a * 0.9 + b * 37.0) + 0.25 * np.sin(a * 0.43 - b * 61.0 + 1.3)
    def rubble_top(px, s):
        mound = 16.0 * np.exp(-((SX1 - px) / 8.0) ** 2)            # banked at the foot of the flight
        cover = stair_top(px, s) - (BC + 9 + 3.0 * np.sin(px * 0.45 + 0.6) + 2.0 * np.sin(px * 1.3))   # packed
        return min(stair_top(px, s) - cover, BF - mound)
    stair_hits = {}
    for x in range(int(XF1), int(SX1) + 1):
        s0 = (x - VX) / (SX1 - VX)
        if not (SA <= s0 <= SB):
            continue
        for y in range(0, H):
            py0 = VY + (y - VY) / s0
            if not (BF - SH <= py0 <= BF):
                continue
            col, prev_px, prev_py, s, prev_s = None, SX1, py0, s0, s0
            while s > 0.95:
                s -= 0.0015
                px = VX + (x - VX) / s
                py = VY + (y - VY) / s
                dist = (SX1 - px) / (SX1 - EX)                     # 0 at the doorway, 1 at the end wall
                lit = max(0.3, 1.0 - 0.35 * dist - 0.9 * (SB - s) / (SB - 1.0) * max(0.0, (BF - py) / (BF - BC) - 0.15))
                if py >= rubble_top(px, s):
                    nn = noise(x * 2, y)
                    col = _shade((132, 128, 120) if nn > 0.4 else (110, 106, 100), 0.8 * (0.9 + 0.15 * nn) * lit)
                    stair_hits[(x, y)] = (px, s, lit); break
                if py >= stair_top(px, s):
                    riser = stair_top(prev_px, prev_s) != stair_top(px, s)
                    col = _shade((126, 132, 144) if riser else (206, 206, 198), lit)
                    if not riser and abs(stair_top(px, s + 0.004) - stair_top(px, s)) > 0.01:
                        col = _shade((236, 236, 230), lit)            # the nosing
                    break
                if px <= EX:
                    col = _shade((96, 118, 140), lit * 0.8); break   # the stairwell's far wall
                if s <= 1.0:
                    col = _shade((104, 128, 150), lit * 0.85); break  # its back wall
                if py <= BC:
                    col = _shade((70, 74, 80), lit * 0.6); break      # its ceiling
                prev_px, prev_py, prev_s = px, py, s
            if col is None:
                col = (30, 30, 34)
            c.px(x, y, col)
    for x in range(int(XF1), int(SX1) + 1):                       # the casing round the opening
        for y in range(0, H):
            s, py = on_x_plane(SX1, x, y)
            if SA - 0.015 <= s <= SB + 0.015 and BF - SH - 1.5 <= py <= BF:
                if abs(s - SA) < 0.015 or abs(s - SB) < 0.015 or py < BF - SH:
                    c.px(x, y, (196, 200, 204))
                elif abs(s - SB) < 0.03:
                    c.px(x, y, (84, 104, 126))                    # the jamb's thickness, near side

    mk_in = lambda x, y: (int(x), int(y)) in stair_hits             # slabs on the rubble inside, small and far
    pts = sorted((r.uniform(1.0, SB), r.uniform(EX + 2, SX1)) for _ in range(320))
    for s_, px in pts:
        if rubble_top(px, s_) < stair_top(px, s_) - 1:
            X, Y = P(px, rubble_top(px, s_) + 1.5, s_)
            if (int(X), int(Y)) in stair_hits:
                slab(c, X, Y, r.randint(4, 9), r.randint(2, 4), r.uniform(-0.7, 0.7),
                     r.choice(["tile", "concrete", "wall", "band", "brick"]), 0.8, mk_in)
    # the stairwell's front wall has rotted and broken open: through the hole you see the flight side-on,
    # climbing from the doorway up to the end wall, every step buried in rubble (house style)
    HU, HV, HRU, HRV = (EX + SX1) / 2 + 2, 70.0, 20.0, 26.0     # hole centre and radii, back-plane units
    def in_hole(px, py):
        a = np.arctan2(py - HV, px - HU)
        rr = 1.0 + 0.08 * np.sin(a * 5 + 1.0) + 0.05 * np.sin(a * 11 + 2.0) + 0.03 * np.sin(a * 23)
        return ((px - HU) / HRU) ** 2 + ((py - HV) / HRV) ** 2 < rr * rr
    def prof_cover(px):                                           # rubble lying on each step, in profile
        # the stairwell packed: rubble up to a few px under its ceiling, a lumpy top with a dark gap above
        top = BC + 9 + 3.0 * np.sin(px * 0.45 + 0.6) + 2.0 * np.sin(px * 1.3) + 1.5 * np.sin(px * 2.9)
        return stair_top(px, 0) - top
    hole_hits = {}
    for x in range(int(XF0) + 1, int(XF1)):
        for y in range(0, H):
            px, py = VX + (x - VX) / S1, VY + (y - VY) / S1
            if not in_hole(px, py):
                if in_hole(px + 1.3, py) or in_hole(px - 1.3, py) or in_hole(px, py + 1.3) or in_hole(px, py - 1.3):
                    c.px(x, y, (222, 220, 212))                   # the broken drywall edge
                continue
            st = stair_top(px, 0)
            rt = st - prof_cover(px)
            if py >= rt and py < st + 3:
                nn = noise(x * 2, y)
                c.px(x, y, _shade((132, 128, 120) if nn > 0.4 else (110, 106, 100), 0.78 * (0.9 + 0.15 * nn)))
                hole_hits[(x, y)] = 1
            elif py >= st:
                col = (196, 196, 190)                             # the flight's concrete side
                if py < st + 1.6:
                    col = (226, 226, 218)                         # tread edge
                if stair_top(px + 1.2, 0) != st and py < stair_top(px + 1.2, 0) + 1:
                    col = (88, 92, 100)                           # riser edge
                if py > st + 14:
                    col = (140, 140, 136)                         # the stringer's underside, in shadow
                c.px(x, y, _shade(col, 0.75 + 0.1 * noise(x, y)))
            else:
                dark = np.clip((HV + HRV - py) / (2 * HRV), 0, 1)
                c.px(x, y, _shade((84, 100, 120), 0.8 - 0.3 * dark))     # inside, the stairwell's far wall
                rail = BF - RISE * ((SX1 - 5 - px) / RUN + 1) - 13 + 2.5 * np.exp(-((px - HU) / 5) ** 2)
                if abs(py - rail) < 0.9:
                    c.px(x, y, (160, 166, 172))                   # the handrail, bent where it got hit
    hmk = lambda x, y: (int(x), int(y)) in hole_hits
    for _ in range(110):                                         # broken slabs in the rubble
        px = r.uniform(EX, SX1)
        st = stair_top(px, 0)
        X, Y = P(px, st - prof_cover(px) * r.uniform(0.05, 0.95), S1)
        slab(c, X, Y, r.randint(5, 11), r.randint(3, 6), r.uniform(-0.6, 0.6),
             r.choice(["tile", "concrete", "wall", "wall", "band", "brick", "desk"]), 0.85, hmk)
    for sx in (HU - 9, HU + 7):                                  # snapped studs across the hole
        top = HV + HRV * r.uniform(0.2, 0.5)
        for py in np.arange(HV + HRV * 0.95, top, -0.5):
            X, Y = P(sx, py, S1)
            if in_hole(sx, py):
                c.rect(X, Y, X + 2, Y + 1, (140, 106, 66))
        X, Y = P(sx, top, S1)
        c.px(X, Y - 1, (176, 140, 92))

    # 4. the offices: wooden double doors on the end wall, nearer than the stairwell
    OA, OB, OH = 1.48, 1.8, 46.0
    for x in range(0, int(XF0) + 1):
        for y in range(0, H):
            s, py = on_x_plane(EX, x, y)
            if not (OA - 0.03 <= s <= OB + 0.03 and BF - OH - 3 <= py <= BF):
                continue
            if not (OA <= s <= OB and py >= BF - OH):
                c.px(x, y, (104, 72, 44)); continue                 # the frame
            a, b = (s - OA) / (OB - OA), (BF - py) / OH
            col = (150, 106, 62) if a < 0.5 else (140, 98, 58)
            if abs(a - 0.5) < 0.03:
                col = (70, 46, 28)                                  # the meeting stiles
            for w0 in (0.12, 0.62):                                 # a narrow window in each leaf
                if w0 < a < w0 + 0.16 and 0.55 < b < 0.86:
                    col = (40, 44, 52)
            if (0.38 < a < 0.46 or 0.54 < a < 0.62) and 0.45 < b < 0.5:
                col = (190, 186, 176)                               # pull handles
            if noise(x * 3, y * 5) > 0.9:
                col = _shade(col, 0.75)                             # warped, stained wood
            c.px(x, y, _shade(col, 0.92 - 0.1 * (s - 1)))

    # 5. the ceiling over the left end, in the same perspective: the drop-ceiling grid running back to
    # the end wall, a hole torn in it near the end wall (dark plenum, a joist and a duct showing), tiles
    # hanging down off its edge on their wires, one light fixture swinging by its cable
    def ceil_line(x):
        if x < XF0:
            s = (VX - x) / (VX - EX)
        elif x < XF1:
            s = S1
        else:
            s = (VX - x) / (VX - SX1)
        return P(0, BC, s)[1]
    def hole(px, s):                                              # irregular torn hole
        r0 = 0.5 + 0.18 * np.sin(px * 0.35 + 1.0) + 0.12 * np.sin(s * 28.0)
        return ((px - (EX + 24)) / 9.0) ** 2 + ((s - 1.1) / 0.05) ** 2 < r0
    for x in range(0, int(SX1) + 1):
        for y in range(0, int(ceil_line(x))):
            s = (y - VY) / (BC - VY)
            if s <= 0:
                continue
            px = VX + (x - VX) / s
            if hole(px, s):
                col = (34, 34, 38)                                # the dark above
                if abs((px - EX) % 16 - 8) < 1.2:
                    col = (88, 70, 50)                            # joists up there
                if abs(s - 1.45) < 0.02:
                    col = (110, 114, 118)                         # a duct
                c.px(x, y, _shade(col, 0.9))
                continue
            gx, gs = (px - EX) % 12, s % 0.09
            col = (206, 206, 200)
            n = (int((px - EX) / 12) * 92821 ^ int(s / 0.09) * 68917) % 97 / 97.0
            if n < 0.12:
                col = (40, 38, 38)                                # a tile missing
            elif n < 0.3:
                col = (176, 160, 130)                             # water-stained
            if gx < 1.0 or gs < 0.006:
                col = (160, 160, 156)                             # T-bar
            c.px(x, y, _shade(col, 0.95 - 0.12 * (s - 1)))

    # the rubble heaps, in the house style (packed dirt with broken slabs of the school's own walls,
    # ceiling, tile and brick) but as real 3D piles: each heap is a height field on the floor, ray-cast
    # for its outline and slope shading, then slabs are set on its surface back to front, smaller with depth
    def cast(hfn, x0, x1, y0, blocked):
        hits = {}
        for x in range(max(0, x0), x1):
            for y in range(y0, H):
                s = 2.3
                while s > 1.0:
                    px, py = VX + (x - VX) / s, VY + (y - VY) / s
                    if blocked(px, s) or py > BF + 0.5:
                        break                                     # a wall, or the floor in front of the heap
                    h = hfn(px, s)
                    if h > 0 and py >= BF - h:
                        gx = hfn(px + 1.5, s) - hfn(px - 1.5, s)
                        gs = hfn(px, s + 0.01) - hfn(px, s - 0.01)
                        lit = float(np.clip(1.0 - 0.07 * gx + 0.04 * gs - 0.18 * (py > BF - h + 4), 0.55, 1.12))
                        hits[(x, y)] = (px, s, lit)
                        break
                    s -= 0.004
        return hits
    def paint(hits, hfn, px0, px1, s0, s1, n, size):
        for (x, y), (px, s, lit) in hits.items():
            nn = noise(x * 2, y)
            c.px(x, y, _shade((132, 128, 120) if nn > 0.4 else (110, 106, 100), 0.8 * (0.9 + 0.15 * nn) * lit))
        mk = lambda x, y: (int(x), int(y)) in hits
        pts = []
        for _ in range(n * 6):
            px, s = r.uniform(px0, px1), r.uniform(s0, s1)
            if hfn(px, s) > 3:
                pts.append((s, px))
        r.shuffle(pts)
        for s, px in sorted(pts[:n]):                             # far ones first, near ones over them
            X, Y = P(px, BF - hfn(px, s) + 2, s)
            k = size * s / 1.5
            slab(c, X, Y, max(3, int(r.randint(7, 15) * k)), max(2, int(r.randint(4, 8) * k)),
                 r.uniform(-0.7, 0.7), r.choice(["tile", "concrete", "wall", "wall", "band", "brick", "desk"]),
                 0.85, mk)

    # 6. rubble heaped along the foot of it all: up the office doors to their windows, into the stair door
    def heap_top(x):
        fy = foot_y(min(x, SX1))
        if x < XF0:                                               # against the office doors
            s = (VX - x) / (VX - EX)
            hgt = 4
        elif x < XF1:
            hgt = 16 + 10 * np.clip(1 - (x - XF0) / 12, 0, 1)
        elif x <= SX1:                                            # in the stair doorway
            s = (VX - x) / (VX - SX1)
            hgt = 2
        else:
            hgt = 5 * max(0.0, 1 - (x - SX1) / 10)
        return int(fy - hgt + 2 * np.sin(x * 0.8))
    for x in range(0, int(SX1) + 10):
        lo = int(foot_y(min(x, SX1))) + 5
        for y in range(max(0, heap_top(x)), min(H, lo)):
            n = noise(x * 2, y)
            c.px(x, y, _shade((132, 128, 120) if n > 0.4 else (110, 106, 100), 0.8 * (0.9 + 0.15 * n)))
    hk = lambda x, y: heap_top(x) <= y <= foot_y(min(x, SX1)) + 5
    pts = []
    for _ in range(40):
        for _ in range(40):
            x, y = r.uniform(0, SX1 + 8), r.uniform(0, H)
            if hk(int(x), int(y)):
                break
        pts.append((y, x))
    for y, x in sorted(pts):
        slab(c, x, y, r.randint(7, 15), r.randint(4, 8), r.uniform(-0.6, 0.6),
             r.choice(["tile", "concrete", "wall", "wall", "band", "brick", "desk"]), 0.85, hk)
    # the heap in front of the office doors: piled against the end wall past the handles, spreading out
    # toward the room and toward us
    MS, MW, MH = 1.62, 38.0, 34.0
    def mound_h(px, s):
        d = px - EX
        if d < 0:
            return 0.0
        base = MH * np.exp(-(d / MW) ** 2 * 1.6) * np.exp(-((s - MS) / 0.32) ** 2)
        return base + (2.5 * np.sin(px * 0.7 + s * 30) + 1.5 * np.sin(px * 1.9 - s * 70)) * min(1.0, base / 6) \
            if base > 0.4 else 0.0
    mh = cast(mound_h, 0, int(SX1), 40, lambda px, s: px <= EX)
    paint(mh, mound_h, EX, EX + 60, 1.3, 2.1, 70, 1.0)
    # what came out of the stairwell: spilling out of its doorway onto the floor of the room
    def spill_h(px, s):
        if px < SX1 - 1:
            return 0.0
        base = 34.0 * np.exp(-((px - SX1) / 15.0) ** 2) * np.exp(-((s - (SA + SB) / 2) / 0.16) ** 2)
        return base + 1.5 * np.sin(px * 1.3 + s * 50) * min(1.0, base / 5) if base > 0.4 else 0.0
    sp = cast(spill_h, int(XF1) - 2, int(SX1) + 40, 60, lambda px, s: (px < SX1 and s <= S1) or s < 1.0)
    paint(sp, spill_h, SX1, SX1 + 28, SA - 0.05, SB + 0.08, 22, 0.8)
    # and pouring out of the hole in the stairwell's front wall, down the face onto the floor in front
    def pour_h(px, s):
        if s < S1 - 0.005:
            return 0.0
        base = 40.0 * np.exp(-((px - HU) / 16.0) ** 2) * np.exp(-((s - S1) / 0.12) ** 2)
        return base + 2.0 * np.sin(px * 1.1 + s * 40) * min(1.0, base / 6) if base > 0.4 else 0.0
    po = cast(pour_h, int(XF0) - 10, int(XF1) + 14, 40, lambda px, s: s < S1 - 0.005)
    paint(po, pour_h, HU - 30, HU + 30, S1, S1 + 0.25, 60, 1.0)
    for t in range(0, 26):                                        # a joist rammed into the heap across the doors
        x, y = 2 + t, 82 + int(t * 0.55)
        c.rect(x, y, x + 1, y + 4, (120, 86, 52) if t % 7 else (74, 52, 30))
        c.px(x, y, (150, 112, 70))
    # the back wall between the stairwell and the blue doors: cracked, stained
    x, y = int(XF0) + 8, int(P(0, BC, S1)[1]) + 10
    while y < FLOOR_Y - 10:
        hp, hq = VX + (x - VX) / S1, VY + (y - VY) / S1
        if not in_hole(hp, hq) and not in_hole(hp + 2, hq) and not in_hole(hp - 2, hq):
            c.px(x, y, (100, 120, 140))                           # (the crack runs into the hole's edge)
        y += 1; x += r.choice([0, 1, 1, -1])

    # bits all over the floor
    for _ in range(140):
        x, y = r.randint(0, W - 1), r.randint(FLOOR_Y + 1, H - 2)
        if r.random() < 0.6:
            c.rect(x, y, x + r.randint(1, 3), y + 1, r.choice([(150, 146, 136), (206, 202, 192), (120, 116, 108), (30, 52, 160)]))
    # light: dim, a bit more over by the hall doorway (matches the room's own falloff at its left edge)
    yy, xx = np.mgrid[0:H, 0:W]
    light = np.full((H, W), 0.6)
    gl = np.clip(1 - np.hypot((xx - (W + 10)) / 70, (yy - 100) / 60), 0, 1)
    light += 0.25 * gl + 0.06 * (xx / W)
    light *= 0.88 + 0.12 * np.clip((yy - 20) / 80, 0, 1)
    out = np.clip(c.img.astype(np.float32) * light[..., None], 0, 255).astype(np.uint8)
    strip = Image.fromarray(out, "RGB").quantize(64, method=Image.Quantize.MEDIANCUT,
                                                 dither=Image.Dither.NONE).convert("RGB")
    room = Image.open(OUT / "bg_blue_room.png").convert("RGB")
    joined = Image.new("RGB", (room.width + W, H))
    joined.paste(strip, (0, 0))
    joined.paste(room, (W, 0))
    dc = Canvas(joined.width, 77, alpha=True)                    # the blue doors, across the seam
    blue_doors(dc, dc.rnd)
    arr = np.array(joined).astype(np.float32)
    m = dc.a[..., None] / 255.0
    arr = arr * (1 - m) + np.clip(dc.img.astype(np.float32) * 0.86, 0, 255) * m
    joined = Image.fromarray(arr.astype(np.uint8), "RGB")
    joined.save(OUT / "bg_blue_room.png")
    print("joined the west end onto", OUT / "bg_blue_room.png", joined.size)


def blue_doors(c, r):
    """The decayed blue double doors back to the main hall, drawn onto the joined room (they cross the
    seam between the west strip and the old room)."""
    # ---- blue double doors, decayed but you can go through: one leaf hangs open on a broken hinge
    D0, D1, DT = 140, 204, 50          # wide: from the stairwell nearly to the whiteboard (Martin)
    DM = (D0 + D1) // 2
    c.rect(D0 - 3, DT - 3, D1 + 3, FLOOR_Y, (150, 154, 160))                         # steel frame
    c.rect(D0 - 3, DT - 3, D1 + 3, DT - 2, (180, 184, 190))
    c.rect(DM, DT, D1, FLOOR_Y, (30, 32, 36))                                         # the open half: dark
    for y in range(DT + 6, FLOOR_Y):                                                  # a little hall light beyond
        k = (y - DT) / (FLOOR_Y - DT)
        c.rect(DM + 3, y, D1 - 2, y + 1, (int(70 + 60 * k), int(70 + 58 * k), int(72 + 54 * k)))
    c.rect(D0, DT, DM - 1, FLOOR_Y, (40, 70, 150))                                   # the closed leaf
    c.rect(D0, DT, D0 + 1, FLOOR_Y, (70, 100, 180))
    c.rect(DM - 2, DT, DM - 1, FLOOR_Y, (26, 46, 104))
    c.rect(D0 + 4, DT + 5, DM - 5, DT + 22, (150, 154, 160))                         # its window, smashed
    c.rect(D0 + 5, DT + 6, DM - 6, DT + 21, (36, 40, 48))
    c.line(D0 + 5, DT + 6, DM - 6, DT + 14, (190, 200, 206))
    c.line(D0 + 7, DT + 21, DM - 7, DT + 11, (190, 200, 206))
    c.rect(D0 + 2, DT + 30, DM - 3, DT + 32, (190, 192, 196))                         # push bar, hanging loose
    c.line(DM - 3, DT + 32, DM - 6, DT + 37, (190, 192, 196))
    for y in range(DT + 2, FLOOR_Y + 3):                                              # the other leaf, swung out
        t = (y - DT) / (FLOOR_Y - DT)                                                 # toward us, sagging
        x0, x1 = DM + 1 + int(2 * t), DM + 6 + int(5 * t)
        c.rect(x0, y + int(3 * t), x1, y + 1 + int(3 * t), (34, 60, 130))
        c.px(x1, y + int(3 * t), (22, 40, 92))
    c.rect(DM + 2, DT + 30, DM + 8, DT + 32, (170, 172, 176))
    for _ in range(140):                                                              # paint flaking, rust
        x, y = r.randint(D0, DM - 2), r.randint(DT, FLOOR_Y - 1)
        c.px(x, y, r.choice([(130, 120, 110), (120, 80, 56), (24, 40, 92), (150, 140, 120), (96, 62, 40)]))
    for k in range(10):                                                               # rust streaks under the hinges
        c.px(D0 + 1, DT + 4 + k, (120, 80, 56)); c.px(D0 + 1, DT + 40 + k, (120, 80, 56))
    c.line(D0 - 4, DT - 4, D1 + 4, DT + 3, (90, 94, 100))                             # the header bent down
    c.rect(D0 - 3, FLOOR_Y - 2, D0 + 6, FLOOR_Y, (150, 146, 136))                     # some grit at the sill
    for _ in range(30):
        x, y = r.randint(D0 - 6, D1 + 8), r.randint(FLOOR_Y, FLOOR_Y + 8)
        c.rect(x, y, x + r.randint(1, 3), y + 1, r.choice([(150, 146, 136), (120, 116, 108), (206, 202, 192)]))


DOOR_PANES = []


def glass_pile():
    """The teachers' pile from the courtyard (assets/gssm/source/body_pile.png, the same Diffus render the
    courtyard uses, cut off its white backdrop the same way), seen from inside: mirrored, at the same scale
    as in the courtyard but pressed up to the glass, slumped against the doors so it fills the glass up to about the push bars and past.
    Pasted after the quantize so the bodies keep their own colours, only inside the glass, then the glass
    goes back over it: a slight tint and the glare streaks. Above the pile you see out into the courtyard."""
    import build_gssm_courtyard_painted as cy
    from PIL import ImageFilter
    PW = 170                                                        # pressed right up to the glass, a little bigger
    src = cy.cut_out(Image.open(cy.PILE_SRC))                       # than out in the courtyard
    src.putalpha(src.split()[3].filter(ImageFilter.MinFilter(3)))  # shave the outline: no white fringe
    ph = round(src.height * PW / src.width)
    rgb0 = Image.new("RGB", src.size)
    rgb0.paste(src, mask=src.split()[3])
    srgb, sa = rgb0.resize((PW, ph), Image.BOX), src.split()[3].resize((PW, ph), Image.BOX)
    pa = np.array(srgb).astype(np.float32)
    al = np.array(sa).astype(np.float32)
    keep = al >= 128                                                # hard alpha, premultiplied colours un-done
    pa = np.clip(pa * 255 / np.maximum(al, 1)[..., None], 0, 255)
    lum = pa.mean(-1, keepdims=True)
    pa = (pa * 0.9 + lum * 0.1) * 0.86                              # the dusk outside: a little darker, still in colour
    q = Image.fromarray(pa.astype(np.uint8), "RGB").quantize(40, method=Image.Quantize.MEDIANCUT,
                                                              dither=Image.Dither.NONE).convert("RGB")
    q.putalpha(Image.fromarray((keep * 255).astype(np.uint8), "L"))
    pile = q.transpose(Image.FLIP_LEFT_RIGHT)
    bg = Image.open(OUT / "bg_blue_room.png").convert("RGBA")
    G0, G1 = 254, 316
    px_ = (G0 + G1) // 2 - pile.width // 2 + 14                     # the heap's peak a bit right of the centre post
    py_ = FLOOR_Y + 34 - pile.height                                # slumped below the sill: the yard shows over it
    layer = Image.new("RGBA", bg.size)
    layer.paste(pile, (px_, py_), pile)
    a = np.array(layer)
    glass = np.zeros(bg.size[::-1], bool)
    for x0, y0, x1, y1 in DOOR_PANES:
        glass[y0:y1, x0:x1] = True
    use = glass & (a[..., 3] > 0)
    out = np.array(bg)
    # behind the pile: the courtyard itself, where the game starts (bg_courtyard.png, same scale, same
    # floor line): the overcast sky and the ruined wing across the yard, seen through the glass
    yard = np.array(Image.open(OUT / "bg_courtyard.png").convert("RGB")).astype(np.float32)
    YX = 262                                                        # the caved-in middle of the far wing
    view = yard[:, YX:YX + (G1 - G0)] * 0.92 + np.array([4, 6, 10])
    for x0, y0, x1, y1 in DOOR_PANES:
        out[y0:y1, x0:x1, :3] = np.clip(view[y0:y1, x0 - G0:x1 - G0], 0, 255).astype(np.uint8)
    rgb = a[..., :3].astype(np.float32)
    rgb = rgb * 0.94 + np.array([6, 9, 14])                       # through the glass: a touch cooler
    out[use, :3] = np.clip(rgb[use], 0, 255).astype(np.uint8)
    im = Image.fromarray(out, "RGBA").copy()
    d = im.load()
    for x0, y0, x1, y1 in DOOR_PANES:                               # glare streaks back on top
        for k in (0, 30):
            for t in range(5):
                x, y = x0 + 2 + t, y0 + k + 6 - t
                if x0 <= x < x1 and y0 <= y < y1:
                    r_, g_, b_, _ = d[x, y]
                    d[x, y] = (min(255, r_ + 46), min(255, g_ + 50), min(255, b_ + 56), 255)
    im.convert("RGB").save(OUT / "bg_blue_room.png")
    print("pile pasted into", OUT / "bg_blue_room.png")


if __name__ == "__main__":
    cavein()
    dirt_tunnel()
    main_hall()
    blue_room()
