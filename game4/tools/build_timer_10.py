"""Builds the "10" frames of the game-over countdown from the high school game's LED digits
(assets/gameover/timer/*.jpg, 6x8 bulbs, 350x408). There was no 10, so this copies lit and unlit
bulbs cell by cell into a "1" (one column) plus a narrow "0" (four columns), and makes the
dimmer "10i" fade frame the same way the other "i" frames look.
Run from game4/: python3 tools/build_timer_10.py"""
import numpy as np
from PIL import Image

D = "assets/gameover/timer/"
CX = [27, 73, 120, 167, 214, 261, 308]
CY = [28, 73, 119, 166, 212, 258, 304, 350, 395]
CENTERS = [((CX[c] + CX[c + 1]) // 2, (CY[r] + CY[r + 1]) // 2) for r in range(8) for c in range(6)]


def load(n):
    return np.array(Image.open(D + n + ".jpg").convert("RGB"))


digits = {n: load(n) for n in "0123456789"}
dims = {n: load(n + "i") for n in "012345678"}
clear = load("clear")


def lit(img, c, r):
    x, y = (CX[c] + CX[c + 1]) // 2, (CY[r] + CY[r + 1]) // 2
    return img[y - 6:y + 6, x - 6:x + 6].mean() > 150


def build(pattern, pool):
    out = clear.copy()
    for r in range(8):
        for c in range(6):
            if pattern[r][c] != "#":
                continue
            for img in pool:
                if lit(img, c, r):
                    break
            else:
                img = pool[0]
            out[CY[r]:CY[r + 1], CX[c]:CX[c + 1]] = img[CY[r]:CY[r + 1], CX[c]:CX[c + 1]]
    return out


TEN = ["#.####",
       "#.#..#",
       "#.#..#",
       "#.#..#",
       "#.#..#",
       "#.#..#",
       "#.#..#",
       "#.####"]
Image.fromarray(build(TEN, list(digits.values()))).save(D + "10.jpg", quality=95)


def lit_dim(img, c, r):
    x, y = (CX[c] + CX[c + 1]) // 2, (CY[r] + CY[r + 1]) // 2
    return img[y - 6:y + 6, x - 6:x + 6].mean() > 110


out = clear.copy()
for r in range(8):
    for c in range(6):
        if TEN[r][c] != "#":
            continue
        src = next((im for im in dims.values() if lit_dim(im, c, r)), None)
        if src is None:
            continue
        out[CY[r]:CY[r + 1], CX[c]:CX[c + 1]] = src[CY[r]:CY[r + 1], CX[c]:CX[c + 1]]
Image.fromarray(out).save(D + "10i.jpg", quality=95)
print("ok")
