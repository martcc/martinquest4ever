"""Titan's girlfriend (the "hot girl" browsing the racks in the Goodwill), from Martín's own drawing,
kept in his rough sketch style on purpose (no pixelation): the Masked Minion part is a theme break.

  assets/goodwill/source/hot_girl/hot_girl_drawing_v2.jpg   Martín's drawing (v1 was his first go)
  assets/goodwill/source/hot_girl/hot_girl_cut.png          cut out at full size

Builds:
  assets/goodwill/hot_girl.png               her standing picture, 200 screen px tall (drawn at scale 1
                                             by the "hot_girl" decal in data/gssm_level.json)
  assets/party/portraits/hot_girl.png        her talk-box face, 320 x 320 (head and shoulders)

Cut-out: the paper is white and so is her skin, so the ink is sealed (closing) and the inside of the
outline filled; only paper reachable from the edge goes transparent. Alpha is 0 or 255 only.
Run from game4/.
"""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "goodwill" / "source" / "hot_girl"
H = 200


def cut(path):
    a = np.asarray(Image.open(path).convert("RGB")).astype(np.uint8)
    ink = a.mean(2) < 200
    closed = nd.binary_closing(ink, np.ones((3, 3)), iterations=6)
    lab, n = nd.label(closed)
    sizes = nd.sum(closed, lab, range(1, n + 1))
    keep = np.isin(lab, 1 + np.where(sizes > sizes.max() * 0.02)[0])   # the stray dot goes
    fig = nd.binary_fill_holes(keep)
    ys, xs = np.where(fig)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    return np.dstack([a, np.where(fig, 255, 0).astype(np.uint8)])[y0:y1, x0:x1]


def shrink(rgba, h):
    w = round(rgba.shape[1] * h / rgba.shape[0])
    im = Image.fromarray(rgba, "RGBA")
    rgb = Image.fromarray(rgba[..., :3]).resize((w, h), Image.LANCZOS)
    al = np.asarray(Image.fromarray(rgba[..., 3]).resize((w, h), Image.BOX)) >= 128
    out = np.dstack([np.asarray(rgb), np.where(al, 255, 0).astype(np.uint8)])
    return Image.fromarray(out, "RGBA")


full = cut(SRC / "hot_girl_drawing_v2.jpg")
Image.fromarray(full, "RGBA").save(SRC / "hot_girl_cut.png")
shrink(full, H).save(ROOT / "assets" / "goodwill" / "hot_girl.png")

# talk face: head to just under the shoulders, centred, square
fh, fw = full.shape[:2]
side = int(fh * 0.36)
cx = fw // 2
y0 = 0
crop = np.zeros((side, side, 4), np.uint8)
x0 = cx - side // 2
src = full[y0:y0 + side, max(0, x0):x0 + side]
crop[:src.shape[0], max(0, -x0):max(0, -x0) + src.shape[1]] = src
p = shrink(crop, 320)
canvas = Image.new("RGBA", (320, 320), (0, 0, 0, 0))
canvas.paste(p, ((320 - p.width) // 2, 320 - p.height + 30) if False else ((320 - p.width) // 2, 0))
canvas.save(ROOT / "assets" / "party" / "portraits" / "hot_girl.png")
print("hot_girl.png", shrink(full, H).size)
