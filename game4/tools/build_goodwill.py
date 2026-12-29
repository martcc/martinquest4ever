"""The Goodwill (Martin, 2026-12-28): the first location after Chapter 1. Draws, as pixel art in code:

  assets/goodwill/evie_cage.png       76 x 180, the human-sized bird cage on its chain with Evie crouched in it,
                                      at the cast's pixel size (shown 2.75x). Her frame is her crouch from
                                      assets/goodwill/source/evie_all_frames_preview.png (her strips, 3x, on grey)

Not made here (Diffus renders, high-res originals kept in assets/goodwill/source):
  assets/goodwill/exterior.png  256 x 150, the picture shown with the GOODWILL title: Seedream 5.0 Pro text to
                                image, 16:9 (source/exterior_take2.png; take1 is the other one), cropped and
                                BOX-shrunk to 256 x 150, 64 colours
  Dr. Lightbulb's chair frames, his bulb glow and his portrait: tools/build_lightbulb.py
  The walkable maps, bg_goodwill_outside.png and bg_goodwill_inside.png: tools/build_goodwill_maps.py
Evie's talk portrait (assets/party/portraits/evie.png) is made like the cast's, not here: a Diffus render
(Seedream 5.0 Pro, Edit Image, 1:1) from Martin's photo of her (kept on his PC, not in the repo), in her healer
armour on studio grey (assets/goodwill/source/evie_portrait_diffus_take2.png, take1 is the other one), cut out
with rembg birefnet-general (..._take2_cut.png), then handoff_tools/portrait.py cut.png evie.png 0.06.
Everything else here is drawn in code, so there are no high-res originals to keep for these files.
Run from game4/:  python3 tools/build_goodwill.py
"""
from pathlib import Path
import random

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
GW = ROOT / "assets" / "goodwill"
GW.mkdir(parents=True, exist_ok=True)
H = 150
FEET = 134
BLUE = (22, 78, 140)
BLUE_DK = (14, 48, 88)


def canvas(w, h=H, a=False):
    return np.zeros((h, w, 4 if a else 3), np.int16)


def rect(im, x0, y0, x1, y1, c):
    x0, x1 = max(0, int(x0)), min(im.shape[1], int(x1))
    y0, y1 = max(0, int(y0)), min(im.shape[0], int(y1))
    if x1 > x0 and y1 > y0:
        im[y0:y1, x0:x1, :len(c)] = c


def px(im, x, y, c):
    if 0 <= x < im.shape[1] and 0 <= y < im.shape[0]:
        im[int(y), int(x), :len(c)] = c


def noise(im, x0, y0, x1, y1, amt, rnd):
    for y in range(max(0, y0), min(im.shape[0], y1)):
        for x in range(max(0, x0), min(im.shape[1], x1)):
            d = rnd.randint(-amt, amt)
            im[y, x, :3] = np.clip(im[y, x, :3] + d, 0, 255)


def shade(c, k):
    return tuple(int(max(0, min(255, v * k))) for v in c)


def line(im, x0, y0, x1, y1, c):
    n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
    for i in range(n):
        t = i / max(1, n - 1)
        px(im, round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t), c)


def crack(im, x, y, n, rnd, c=(60, 56, 50)):
    for _ in range(n):
        px(im, x, y, c)
        x += rnd.choice([-1, 0, 1])
        y += rnd.choice([0, 1, 1])


# 5x7 letters for the sign (only what GOODWILL needs)
GLYPHS = {
    "G": ["01110", "10001", "10000", "10111", "10001", "10001", "01110"],
    "O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
    "D": ["11110", "10001", "10001", "10001", "10001", "10001", "11110"],
    "W": ["10001", "10001", "10001", "10101", "10101", "11011", "10001"],
    "I": ["111", "010", "010", "010", "010", "010", "111"],
    "L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
}


def word(im, text, x, y, c, skip=(), tilt=None):
    for i, ch in enumerate(text):
        g = GLYPHS[ch]
        if i not in skip:
            dy = 0
            for r, row in enumerate(g):
                for k, b in enumerate(row):
                    if b == "1":
                        ty = y + r + (int(k * 0.6) if tilt == i else 0)
                        px(im, x + k, ty, c)
        x += len(g[0]) + 1
    return x


def to_img(a, mode):
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), mode)


def main():
    build_cage()
    print("wrote Evie's cage")


# ------------------------------------------------------------------ Evie in the bird cage

def evie_crouch():
    """Evie's crouch frame (her native 96 x 100 frame, from the 3x preview sheet of her strips, on flat grey):
    the grey is flood-filled away from the edges so none of her white armour goes with it."""
    from scipy import ndimage
    sheet = np.asarray(Image.open(GW / "source" / "evie_all_frames_preview.png").convert("RGB"))
    f = sheet[300:600, 864:1152][::3, ::3].astype(np.int16)   # row 2, 4th frame: the full crouch
    bg = np.abs(f - np.array([235, 235, 235])).sum(-1) <= 6
    lab, _ = ndimage.label(bg)
    edge = set(lab[0]) | set(lab[-1]) | set(lab[:, 0]) | set(lab[:, -1])
    clear = np.isin(lab, [e for e in edge if e != 0])
    out = np.zeros((100, 96, 4), np.int16)
    out[..., :3] = f
    out[..., 3] = np.where(clear, 0, 255)
    return out[:, ::-1]   # facing left, towards the party at the door


def cage():
    """A human-sized bird cage hanging on a chain from the ceiling, Evie crouched inside (her wings are why).
    Drawn at the cast's pixel size (shown at 2.75). The chain runs up off the top of the picture."""
    W2, CHAIN, CAGE_H = 76, 80, 100
    im = np.zeros((CHAIN + CAGE_H, W2, 4), np.int16)
    gold, gold_dk, gold_hi = (176, 136, 56), (112, 84, 34), (224, 190, 104)
    cx = W2 // 2
    for y in range(0, CHAIN + 8, 4):   # chain links
        rect(im, cx - 1, y, cx + 2, y + 3, (120, 120, 126, 255))
        px(im, cx, y + 1, (40, 40, 44, 255))
    top = CHAIN
    ev = evie_crouch()
    # Evie, crouched on the cage floor
    ys, xs = np.nonzero(ev[..., 3])
    fy0, fy1, fx0, fx1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    fig = ev[fy0:fy1, fx0:fx1]
    floor = top + CAGE_H - 6
    oy, ox = floor - fig.shape[0], cx - fig.shape[1] // 2
    region = im[oy:oy + fig.shape[0], ox:ox + fig.shape[1]]
    m = fig[..., 3] > 0
    region[m] = fig[m]
    # the dome: an arc from rim to rim, every bar running up into it
    R = cx - 6

    def arc(x):
        return top + 24 - int(round(19 * np.sqrt(max(0.0, 1 - ((x - cx) / R) ** 2))))

    prev = None
    for x in range(cx - R, cx + R + 1):
        y = arc(x)
        if prev is not None:
            line(im, x - 1, prev, x, y, gold + (255,))
        px(im, x, y + 1, gold_dk + (255,))
        prev = y
    rect(im, cx - 3, top, cx + 4, top + 5, gold_dk + (255,))   # the hook ring
    # the bars, the rings round it, the floor tray
    for k in range(-5, 6):
        x = cx + k * 6
        rect(im, x, arc(x), x + 1, top + CAGE_H - 4, gold + (255,))
        px(im, x, arc(x) + 3, gold_hi + (255,))
    for y in (top + 24, top + 60):
        rect(im, 6, y, W2 - 6, y + 2, gold_dk + (255,))
        rect(im, 6, y, W2 - 6, y + 1, gold_hi + (255,))
    rect(im, 4, top + CAGE_H - 6, W2 - 4, top + CAGE_H, gold_dk + (255,))
    rect(im, 4, top + CAGE_H - 6, W2 - 4, top + CAGE_H - 5, gold_hi + (255,))
    return im


def build_cage():
    to_img(cage(), "RGBA").save(GW / "evie_cage.png")


if __name__ == "__main__":
    build_cage()
