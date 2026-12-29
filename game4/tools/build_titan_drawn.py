"""Titan from Martín's drawing (assets/brawler/titan/source/titan_drawing_v1.jpg), kept as his rough
sketch (no pixelation): the Masked Minion part is a theme break.

Martín has drawn one pose so far (front on, arms out). Until he draws the rest, every move is made
from that drawing by tilting, bobbing and squashing it, on purpose choppy:

  assets/brawler/titan/<move>/<n>.png   idle 2, walk 4, punch 3 (hit on 1), slam 3 (hit on 1),
                                        hurt 2, down 3, getup 2
Every frame is the same canvas, CW x CH, feet on the bottom edge, the idle figure exactly CH tall
(the beat 'em up scales idle to data/brawler.json "drawn_height" 230, so it shows at 1:1).
A move Martín draws himself replaces these: put his frames in its folder instead.

Also writes source/titan_cut.png (the full-size cut-out). Alpha is 0 or 255 only.
Run from game4/.
"""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parent.parent
T = ROOT / "assets" / "brawler" / "titan"
CW, CH = 340, 230


def cut(path):
    a = np.asarray(Image.open(path).convert("RGB")).astype(np.uint8)
    ink = a.mean(2) < 200
    closed = nd.binary_closing(ink, np.ones((3, 3)), iterations=6)
    lab, n = nd.label(closed)
    sizes = nd.sum(closed, lab, range(1, n + 1))
    keep = np.isin(lab, 1 + np.where(sizes > sizes.max() * 0.02)[0])
    fig = nd.binary_fill_holes(keep)
    ys, xs = np.where(fig)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    return np.dstack([a, np.where(fig, 255, 0).astype(np.uint8)])[y0:y1, x0:x1]


full = cut(T / "source" / "titan_drawing_v1.jpg")
Image.fromarray(full, "RGBA").save(T / "source" / "titan_cut.png")
BASE = Image.fromarray(full, "RGBA")
K = CH / BASE.height            # idle: exactly CH tall


def pose(angle=0.0, dx=0, dy=0, sx=1.0, sy=1.0):
    """The drawing turned by angle (degrees, + leans forward = right), scaled, then put on the canvas
    with its lowest point on the bottom edge (dy lifts it), centred plus dx. Hard alpha."""
    w, h = round(BASE.width * K * sx), round(BASE.height * K * sy)
    rgb = Image.fromarray(full[..., :3]).resize((w, h), Image.LANCZOS)
    al = Image.fromarray(full[..., 3]).resize((w, h), Image.BOX)
    im = rgb.convert("RGBA")
    im.putalpha(al)
    im = im.rotate(-angle, resample=Image.BICUBIC, expand=True)
    a = np.asarray(im).copy()
    a[..., 3] = np.where(a[..., 3] >= 128, 255, 0)
    im = Image.fromarray(a, "RGBA")
    bb = im.getbbox()
    im = im.crop(bb)
    if im.width > CW or im.height > CH:
        f = min(CW / im.width, CH / im.height)
        im = im.resize((int(im.width * f), int(im.height * f)), Image.NEAREST)
    c = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
    c.paste(im, ((CW - im.width) // 2 + dx, CH - im.height - dy), im)
    return c


MOVES = {
    "idle": [pose(), pose(sx=1.02, sy=0.975)],
    "walk": [pose(angle=4, dy=6), pose(), pose(angle=-4, dy=6), pose()],
    "punch": [pose(angle=-7, dx=-14), pose(angle=9, dx=22), pose(angle=2, dx=6)],
    "slam": [pose(dy=14, sx=0.95, sy=1.0), pose(sx=1.1, sy=0.85), pose(sx=1.03, sy=0.96)],
    "hurt": [pose(angle=-10, dx=-16), pose(angle=-5, dx=-8)],
    "down": [pose(angle=-30, dx=-10), pose(angle=-60, dx=-20), pose(angle=-90, dx=-20)],
    "getup": [pose(angle=-45, dx=-12), pose(angle=-12, dx=-4)],
}
for move, frames in MOVES.items():
    d = T / move
    d.mkdir(parents=True, exist_ok=True)
    for i, f in enumerate(frames):
        f.save(d / f"{i}.png")
    print(move, len(frames), "frames", CW, "x", CH)
