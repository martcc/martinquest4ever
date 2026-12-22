"""Martin's cat cafe MENU whiteboard, two ways (from the photo in assets/gssm/source/whiteboard_menu.jpg):
  whiteboard_small(): 50 x 68 hand-placed pixel art with rough dark outlines, for the board on the
                      office wall (build_office.py pastes it in)
  assets/gssm/closeup_whiteboard.png: the full-screen close-up you get when you inspect it: the office
                      zoomed in, with the real board pixelated on the wall (320 x 180, blown up 4x)
Run from game4/:  python tools/build_whiteboard.py
"""
from pathlib import Path
import random
import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
PHOTO = ROOT / "assets" / "gssm" / "source" / "whiteboard_menu.jpg"
BOARD_QUAD = (250, 200, 278, 1278, 1060, 1276, 1068, 160)   # inner white of the board in the photo

WHITE = (236, 236, 230)
INK = (44, 40, 48)
ORANGE, ORANGE_D = (232, 140, 48), (170, 84, 30)
RED, BLUE, PURPLE = (214, 44, 44), (40, 100, 210), (120, 50, 130)
MAGENTA, GREEN, TEAL = (186, 70, 150), (80, 170, 70), (70, 170, 170)
BROWN, GREY = (150, 90, 60), (120, 116, 112)


def whiteboard_small(W=50, H=68):
    rnd = random.Random(7)
    a = np.zeros((H, W, 3), np.uint8)
    a[:] = WHITE
    fill = np.zeros((H, W), bool)              # what gets a rough outline

    def put(x, y, col, solid=True):
        if 0 <= x < W and 0 <= y < H:
            a[y, x] = col
            if solid:
                fill[y, x] = True

    def box(x0, y0, x1, y1, col, solid=True):
        for y in range(y0, y1):
            for x in range(x0, x1):
                put(x, y, col, solid)

    def blob(cx, cy, rx, ry, col):
        for y in range(int(cy - ry), int(cy + ry) + 1):
            for x in range(int(cx - rx), int(cx + rx) + 1):
                if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1:
                    put(x, y, col)

    def scrawl(x0, x1, y, col):                # a line of handwriting: broken, wobbly ink
        x = x0
        while x < x1:
            n = rnd.randint(2, 4)
            for k in range(n):
                if x + k < x1:
                    put(x + k, y + (rnd.random() < 0.3), col, False)
            x += n + 1

    # MENU in big hollow letters, top left
    letters = {"M": ["1...1", "11.11", "1.1.1", "1...1", "1...1", "1...1"],
               "E": ["11111", "1....", "1111.", "1....", "1....", "11111"],
               "N": ["1...1", "11..1", "1.1.1", "1..11", "1...1", "1...1"],
               "U": ["1...1", "1...1", "1...1", "1...1", "1...1", ".111."]}
    for k, ch in enumerate("MENU"):
        for r, row in enumerate(letters[ch]):
            for c, b in enumerate(row):
                if b == "1":
                    put(3 + k * 7 + c, 3 + r, (96, 90, 96))
    # the teal cat face, top right
    for x, y in ((36, 4), (37, 3), (38, 4), (42, 4), (43, 3), (44, 4)):
        put(x, y, TEAL, False)
    for x in range(35, 46):
        put(x, 5 if 37 < x < 43 else 6, TEAL, False)
        put(x, 10, TEAL, False)
    for y in range(5, 11):
        put(35, y, TEAL, False)
        put(45, y, TEAL, False)
    put(38, 7, TEAL, False); put(42, 7, TEAL, False); put(40, 8, TEAL, False)
    # "entrees:" in blue script, the green cat under it
    scrawl(3, 14, 13, BLUE)
    scrawl(3, 14, 14, BLUE)
    blob(7, 19, 3, 3, GREEN)
    box(6, 22, 9, 26, GREEN)
    put(6, 18, INK, False); put(8, 18, INK, False)
    # the purple furry, middle
    blob(23, 16, 4, 3, MAGENTA)
    put(21, 16, INK, False); put(24, 16, INK, False)
    box(20, 19, 27, 28, MAGENTA)
    box(18, 22, 20, 25, MAGENTA)
    box(27, 23, 30, 25, MAGENTA)
    box(22, 20, 25, 24, (240, 220, 236))
    scrawl(15, 20, 15, PURPLE); scrawl(15, 20, 17, PURPLE); scrawl(15, 20, 19, PURPLE)
    # SAVORY / CHIPS / the snacks, right column
    scrawl(30, 40, 13, PURPLE); scrawl(40, 48, 13, PURPLE)
    box(37, 15, 48, 18, (150, 180, 230))
    scrawl(30, 37, 19, RED); scrawl(30, 37, 21, RED); scrawl(30, 38, 23, RED)
    scrawl(38, 48, 19, GREEN); scrawl(39, 48, 21, GREEN)
    scrawl(31, 48, 25, (220, 150, 120)); scrawl(36, 48, 27, (220, 150, 120))
    # Garfield in his hat, left, standing the whole height of the board
    box(3, 29, 13, 31, GREY); box(4, 27, 12, 29, (150, 146, 142))
    blob(8, 34, 5, 3, ORANGE)
    put(6, 33, INK, False); put(9, 33, INK, False)
    box(4, 37, 13, 48, ORANGE)
    box(5, 48, 8, 55, ORANGE); box(9, 48, 12, 55, ORANGE)
    box(3, 55, 8, 57, ORANGE); box(9, 55, 14, 57, ORANGE)
    for y in range(39, 47, 3):
        put(6, y, ORANGE_D, False); put(10, y + 1, ORANGE_D, False)
    # AREPAS / CON AJI!
    box(16, 33, 29, 36, (220, 120, 60))
    box(16, 37, 29, 40, RED)
    box(16, 37, 22, 40, BLUE)
    # Sweet and the sweets
    scrawl(31, 41, 30, PURPLE); scrawl(42, 48, 30, PURPLE)
    scrawl(30, 36, 33, BROWN); scrawl(37, 41, 33, BLUE); scrawl(42, 49, 33, RED)
    scrawl(30, 36, 35, MAGENTA); scrawl(37, 41, 35, BLUE); scrawl(42, 49, 35, RED)
    box(37, 38, 44, 40, PURPLE); scrawl(45, 49, 38, GREEN); scrawl(45, 49, 40, GREEN)
    # drinks
    scrawl(16, 26, 44, PURPLE); scrawl(16, 26, 45, PURPLE)
    scrawl(29, 40, 43, MAGENTA); scrawl(41, 48, 43, MAGENTA)
    scrawl(29, 38, 46, MAGENTA); scrawl(42, 48, 46, MAGENTA)
    # DESSERT
    box(31, 49, 47, 52, BLUE)
    for x in range(33, 47, 3):
        put(x, 50, (120, 160, 230), False)
    # two among us crewmates and the blue cat ball
    for cx, cy in ((19, 54), (31, 55)):
        box(cx - 3, cy, cx + 3, cy + 6, RED)
        box(cx - 3, cy + 6, cx - 1, cy + 8, RED); box(cx + 1, cy + 6, cx + 3, cy + 8, RED)
        box(cx - 4, cy + 1, cx - 3, cy + 5, RED)
        box(cx - 1, cy + 1, cx + 3, cy + 3, (90, 170, 230))
    scrawl(23, 27, 54, INK); scrawl(23, 28, 57, INK)
    scrawl(35, 41, 55, RED); scrawl(35, 41, 57, RED)
    blob(44, 58, 4, 4, BLUE)
    put(43, 57, (20, 40, 110), False); put(45, 57, (20, 40, 110), False)

    # rough outline: dark ink around every solid shape, broken in places like a marker
    grown = fill.copy()
    grown[1:] |= fill[:-1]; grown[:-1] |= fill[1:]; grown[:, 1:] |= fill[:, :-1]; grown[:, :-1] |= fill[:, 1:]
    edge = grown & ~fill & (a == WHITE).all(2)
    for y, x in zip(*np.nonzero(edge)):
        if rnd.random() < 0.85:
            a[y, x] = INK
    return Image.fromarray(age(a, 11))


def age(a, seed, px=1.0, corner=True):
    """Years in a ruined school: yellowed surface, faded marker, erased swipes, water stains running
    down from the top, grime, scratches. `px` is how many board pixels make one 'small' pixel."""
    rnd = random.Random(seed)
    rng = np.random.default_rng(seed)
    a = a.astype(np.float32)
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    paper = np.array([222, 216, 194], np.float32)
    whiteish = (a.min(2) > 200)[..., None]
    a = np.where(whiteish, paper + (a - 236) * 0.3, a * 0.78 + paper * 0.22)          # yellowed, faded
    for _ in range(5):                                         # half-erased swipes
        cy, cx = rnd.uniform(0.1, 0.9) * h, rnd.uniform(0.1, 0.9) * w
        rx, ry = rnd.uniform(0.12, 0.3) * w, rnd.uniform(0.015, 0.04) * h
        m = np.clip(1 - np.hypot((xx - cx) / rx, (yy - cy) / ry), 0, 1)[..., None]
        a = a * (1 - 0.45 * m) + paper * 0.45 * m
    for _ in range(2):                                         # water damage: a soft blotch at the top
        cx, rx, ry = rnd.uniform(0.2, 0.8) * w, rnd.uniform(0.15, 0.25) * w, rnd.uniform(0.06, 0.1) * h
        m = np.clip(1 - np.hypot((xx - cx) / rx, yy / ry), 0, 1)[..., None]
        a = a * (1 - 0.22 * m) + np.array([150, 120, 80]) * 0.22 * m
        for _ in range(rnd.randint(2, 4)):                     # and thin drips running down from it
            dx = cx + rnd.uniform(-0.7, 0.7) * rx
            ln = rnd.uniform(0.1, 0.35) * h
            for y in range(int(ln)):
                x = int(dx + np.sin(y / (5 * px)) * px)
                for k in range(max(1, int(px * 0.6))):
                    if 0 <= x + k < w:
                        a[y, x + k] = a[y, x + k] * 0.9 + np.array([140, 110, 70]) * 0.1 * (1 - y / ln) * 3
    grime = (rng.random((h, w)) < 0.004 / max(1, px)) | ((rng.random((h, w)) < 0.006) & (yy > 0.8 * h))                         # grime specks
    a[grime] *= 0.6
    for _ in range(int(6 * max(1, px))):                       # scratches
        x0, y0 = rnd.uniform(0, w), rnd.uniform(0, h)
        ang, ln = rnd.uniform(-0.5, 0.5), rnd.uniform(4, 14) * px
        for t in np.linspace(0, ln, int(ln) + 1):
            x, y = int(x0 + t * np.cos(ang)), int(y0 + t * np.sin(ang))
            if 0 <= x < w and 0 <= y < h:
                a[y, x] = a[y, x] * 0.8 + 30
    if corner:                                                 # the bottom left corner broken off
        a[(xx + (h - 1 - yy)) < 5 * px] = (24, 22, 26)
    a *= (0.86 + 0.14 * np.clip(1 - yy / h, 0, 1))[..., None]  # dirtier towards the bottom
    return decay(a, rnd, rng, px)


def decay(a, rnd, rng, px):
    """The heavy stuff: blotchy dirt, a big water stain with a rusty tide ring, the white coating
    peeled off in patches down to the brown board, and a crack across it."""
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    grey = a.mean(2, keepdims=True)
    a = a * 0.7 + grey * 0.3                                   # marker faded
    lo = rng.random((max(2, h // 6), max(2, w // 6)))          # blotchy dirt
    dirt = np.asarray(Image.fromarray((lo * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)) / 255
    a *= (0.72 + 0.28 * dirt)[..., None]
    cx, cy = rnd.uniform(0.55, 0.85) * w, rnd.uniform(0.0, 0.15) * h       # big water stain, top right
    rx, ry = 0.3 * w, 0.32 * h
    edge = np.sin(np.arctan2(yy - cy, xx - cx) * 7) * 0.08
    d = np.hypot((xx - cx) / rx, (yy - cy) / ry) + edge
    a = np.where((d < 1)[..., None], a * np.array([0.9, 0.84, 0.72]), a)
    ring = (d > 1 - 0.06) & (d < 1)
    a[ring] = a[ring] * np.array([0.6, 0.48, 0.32])
    backing = np.array([150, 124, 92], np.float32)            # peeled patches
    for _ in range(4):
        px0, py0 = rnd.uniform(0, w), rnd.uniform(0.3, 1) * h
        r = rnd.uniform(0.04, 0.08) * w
        jag = rng.random((h, w)) * 0.35
        m = np.hypot(xx - px0, (yy - py0) * 1.4) / r + jag < 1
        a[m] = backing * rnd.uniform(0.8, 1.0)
        rim = (np.hypot(xx - px0, (yy - py0) * 1.4) / r + jag < 1.25) & ~m
        a[rim] = a[rim] * 0.75
    x, y = rnd.uniform(0.1, 0.3) * w, 0.0                    # a crack, top to bottom-ish
    while y < h * 0.85 and 0 <= x < w:
        for k in range(max(1, int(px * 0.5))):
            if 0 <= int(x) + k < w:
                a[int(y), int(x) + k] = (40, 34, 30)
        x += rnd.uniform(-0.6, 1.0) * max(1, px * 0.5)
        y += max(1, px * 0.5)
    return np.clip(a, 0, 255).astype(np.uint8)


def board_photo():
    """The photo's board, straightened, with the uneven lighting taken out."""
    photo = Image.open(PHOTO).convert("RGB")
    flat = photo.transform((830, 1120), Image.QUAD, data=BOARD_QUAD, resample=Image.BICUBIC)
    white = flat.convert("L").filter(ImageFilter.MaxFilter(15)).filter(ImageFilter.GaussianBlur(24))
    return Image.fromarray(np.clip(np.asarray(flat) * (245.0 / np.maximum(np.asarray(white), 60))[..., None], 0, 255).astype(np.uint8))


def closeup():
    """A zoom into the office itself (bg_parshall_office.png, so run build_office.py first): the room
    around the board at 2x, with the board swapped for the real photo, pixelated and aged.
    320 x 180, blown up 4x like the cast."""
    BX0, BY0, BW, BH = 143, 26, 50, 68             # where build_office.py puts the board
    CX0, CY0, Z = 88, 14, 2                         # the bit of the room the close-up shows
    CW, CH = 320, 180
    room = Image.open(ROOT / "assets" / "gssm" / "bg_parshall_office.png").convert("RGB")
    img = np.asarray(room.crop((CX0, CY0, CX0 + CW // Z, CY0 + CH // Z)).resize((CW, CH), Image.NEAREST)).astype(np.float32)
    bw, bh = BW * Z, BH * Z
    b = board_photo().resize((bw * 2, bh * 2), Image.LANCZOS)
    b = ImageEnhance.Contrast(ImageEnhance.Color(b).enhance(1.6)).enhance(1.1).resize((bw, bh), Image.BOX)
    b = Image.fromarray(age(np.asarray(b), 5, px=Z)).quantize(colors=40, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    x0, y0 = (BX0 - CX0) * Z, (BY0 - CY0) * Z
    img[y0:y0 + bh, x0:x0 + bw] = np.asarray(b) * 0.92            # same dim light as the room
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))


if __name__ == "__main__":
    c = closeup()
    c.resize((c.width * 4, c.height * 4), Image.NEAREST).save(ROOT / "assets" / "gssm" / "closeup_whiteboard.png")
    print("wrote closeup_whiteboard.png")
