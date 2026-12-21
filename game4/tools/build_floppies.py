"""Draws the three floppy disks for the character select (assets/ui/floppy_<id>.png).

Each disk is 32 x 32 pixels (shown at 4x in the game): a coloured 3.5" disk with the metal
shutter at the top and a white label with a tiny pixel avatar of the character on it.
Run from game4/:  python tools/build_floppies.py
"""
from pathlib import Path
from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "assets" / "ui"

# Avatars are 7 x 12, front facing. "." is empty; an outline is added around them.
AVATARS = {
    "ben": [
        ".O.O.O.",
        "OOOOOOO",
        "OSSSSSO",
        "SKSSSKS",
        "SSSSSSS",
        ".RRRRR.",
        "RRRRRRR",
        "SRRRRRS",
        ".GGGGG.",
        ".S...S.",
        ".S...S.",
        ".B...B.",
    ],
    "joseph": [
        ".HHHHH.",
        "HHHHHHH",
        "HSSSSSS",
        "SKSSSKS",
        "SSSSSSS",
        ".UUUUU.",
        "UUUWUUU",
        "SUUWUUS",
        ".NNNNN.",
        ".N...N.",
        ".N...N.",
        ".W...W.",
    ],
    "sanjeev": [
        ".KKKKK.",
        "KKKKKKK",
        "KTTTTTK",
        "GKGTGKG",
        "TTTTTTT",
        ".EEEEE.",
        "EEEEEEE",
        "TEEEEET",
        ".AAAAA.",
        ".A...A.",
        ".A...A.",
        ".D...D.",
    ],
}

PAL = {
    "O": (240, 160, 50), "S": (244, 200, 160), "K": (26, 22, 26), "R": (196, 48, 48),
    "G": (120, 124, 134), "B": (96, 60, 36), "H": (106, 70, 44), "U": (52, 98, 186),
    "W": (240, 240, 240), "N": (34, 38, 66), "T": (196, 140, 96), "E": (52, 150, 84),
    "A": (178, 160, 112), "D": (40, 40, 44),
}

# Disk body colour per character (matches their shirt).
BODY = {"ben": (150, 36, 40), "joseph": (36, 70, 150), "sanjeev": (30, 110, 62)}

OUTLINE = (20, 18, 24, 255)


def shade(c, f):
    return tuple(max(0, min(255, int(v * f))) for v in c) + (255,)


def disk(who: str) -> Image.Image:
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    px = im.load()
    body = BODY[who]
    for y in range(32):
        for x in range(32):
            # cut top-right corner (the 3.5" disk's angled corner)
            if x + (31 - y) > 31 + 28:
                continue
            edge = x in (0, 31) or y in (0, 31) or x + (31 - y) == 31 + 28
            if edge:
                px[x, y] = OUTLINE
            else:
                f = 1.0
                if x == 1 or y == 1:
                    f = 1.35
                elif x == 30 or y == 30:
                    f = 0.7
                px[x, y] = shade(body, f)
    # metal shutter
    for y in range(1, 12):
        for x in range(8, 24):
            px[x, y] = shade((176, 180, 190), 1.2 if y == 1 else (0.75 if y == 11 or x == 23 else 1.0))
    for y in range(3, 10):
        for x in range(17, 21):
            px[x, y] = shade((50, 52, 60), 1.0)
    # write-protect hole and the little arrow corner
    for y in (27, 28):
        for x in (3, 4):
            px[x, y] = OUTLINE
    # label
    for y in range(14, 31):
        for x in range(4, 28):
            px[x, y] = (236, 232, 218, 255) if y > 14 else (210, 205, 190, 255)
    # a couple of "written" lines on the label, right of the avatar
    for y in (19, 23, 27):
        for x in range(16, 26 if y != 27 else 22):
            px[x, y] = (150, 150, 170, 255)
    # avatar with outline, at label left
    rows = AVATARS[who]
    ox, oy = 5, 16
    filled = {(x, y) for y, r in enumerate(rows) for x, ch in enumerate(r) if ch != "."}
    for (x, y) in filled:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (x + dx, y + dy)
            if n not in filled:
                X, Y = ox + 1 + n[0], oy + n[1]
                if 4 <= X < 28 and 14 < Y < 31:
                    px[X, Y] = OUTLINE
    for (x, y) in filled:
        px[ox + 1 + x, oy + y] = PAL[rows[y][x]] + (255,)
    return im


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for who in AVATARS:
        disk(who).save(OUT / f"floppy_{who}.png")
        print("wrote", OUT / f"floppy_{who}.png")
