"""Dr. Monkey's end (DIVERSITY DAY: the ceiling comes down on her) and the rubble it leaves in the jungle.
Source: assets/enemies/source/dr_monkey/rocks_take1.jpg (Diffus), cut with cut.py into cut/rocks_0..3.png
(big boulder, broken chunk, small rubble, a wide heap).
Writes, for the fight (art pixels, shown at the cast's 2.75 scale):
  assets/enemies/dr_monkey_rock_big.png, _rock_mid.png, _rubble.png   the rocks that fall on her
  assets/enemies/dr_monkey_rock_heap.png                               the heap that buries her
  assets/enemies/dr_monkey_crushed.png    the heap with her legs sticking out from under it (no blood: the fight spreads it)
and for the jungle after the fight (background pixels, the map's 4x):
  assets/gssm/jungle_rubble_0..2.png      rubble scattered around
  assets/gssm/jungle_crushed.png          her, under the heap, in a dried pool of blood
    python3 tools/build_dr_monkey_rocks.py"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets/enemies/source/dr_monkey/cut"
ENEMIES = ROOT / "assets/enemies"
GSSM = ROOT / "assets/gssm"
MAP_K = 2.75 / 4.0   # one art pixel on the map's background (the cast is 2.75x on a 4x map)


def shrink(im, w=None, h=None):
    """Premultiplied box downscale, alpha cut at 50% (same as build_dr_monkey.py)."""
    if w is None:
        w = max(1, round(im.width * h / im.height))
    if h is None:
        h = max(1, round(im.height * w / im.width))
    a = np.asarray(im.convert("RGBA")).astype(np.float32)
    al = a[..., 3:4] / 255.0
    pre = np.concatenate([a[..., :3] * al, a[..., 3:4]], -1).astype(np.uint8)
    small = np.asarray(Image.fromarray(pre, "RGBA").resize((w, h), Image.BOX)).astype(np.float32)
    sa = small[..., 3:4] / 255.0
    rgb = np.where(sa > 1e-3, small[..., :3] / np.maximum(sa, 1e-3), 0)
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = np.clip(rgb, 0, 255)
    out[..., 3] = np.where(sa[..., 0] > 0.5, 255, 0)
    return Image.fromarray(out, "RGBA")


def degrey(im):
    """Drops pale grey studio-floor pixels on the outline."""
    a = np.array(im)
    for _ in range(2):
        al = a[..., 3] > 0
        pad = np.pad(al, 1)
        edge = al & ~(pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:])
        rgb = a[..., :3].astype(int)
        pale = (rgb.max(-1) > 165) & (rgb.max(-1) - rgb.min(-1) < 30)
        a[edge & pale] = 0
    return Image.fromarray(a, "RGBA")


def quant(im, colors=32):
    a = np.array(im)
    q = Image.fromarray(np.ascontiguousarray(a[..., :3])).quantize(colors=colors, method=Image.Quantize.MEDIANCUT,
        dither=Image.Dither.NONE).convert("RGB")
    a[..., :3] = np.asarray(q)
    a[a[..., 3] == 0, :3] = 0
    return Image.fromarray(a, "RGBA")


def crop(im):
    return im.crop(im.getbbox())


def pool(w, h, dark=False):
    """A pool of blood, a ragged ellipse."""
    im = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(im)
    rng = np.random.default_rng(7)
    pts = []
    for k in range(24):
        t = 2 * np.pi * k / 24
        r = 1.0 + rng.uniform(-0.12, 0.12)
        pts.append((w / 2 + np.cos(t) * (w / 2 - 1) * r, h / 2 + np.sin(t) * (h / 2 - 1) * r))
    d.polygon(pts, fill=(70, 6, 8, 255) if dark else (110, 8, 12, 255))
    d.ellipse((w * 0.25, h * 0.3, w * 0.45, h * 0.55), fill=(90, 8, 10, 255) if dark else (150, 25, 25, 255))
    return im


def crushed(heap, k, blood=True):
    """The heap with her feet and tail out from under it, on a pool of blood. k: her art scale."""
    her = Image.open(ENEMIES / "dr_monkey_hurt.png").convert("RGBA")
    her = crop(her).transpose(Image.ROTATE_90)   # flat on her back, feet out to the right
    if k != 1.0:
        her = shrink(her, w=round(her.width * k))
    out = round(her.width * 0.42)          # only her legs and feet show, out of the right side
    pad = max(3, round(heap.height * 0.12))  # the pool spreads a little below the ground line
    W = heap.width + out
    H = heap.height + pad
    im = Image.new("RGBA", (W, H))
    ph = max(6, round(heap.height * 0.3))
    if blood:
        p = pool(round(W * 1.0), ph, dark=k != 1.0)
        im.alpha_composite(p, (0, H - pad - ph // 2 - 1))
    im.alpha_composite(her, (heap.width + out - her.width, H - pad - her.height + 1))
    im.alpha_composite(heap, (0, H - pad - heap.height))
    return im


rocks = [degrey(Image.open(SRC / f"rocks_{i}.png")) for i in range(4)]
big = quant(shrink(rocks[0], h=56))
mid = quant(shrink(rocks[1], h=30))
rub = quant(shrink(rocks[2], w=34))
heap = quant(shrink(rocks[3], w=140))
big.save(ENEMIES / "dr_monkey_rock_big.png")
mid.save(ENEMIES / "dr_monkey_rock_mid.png")
rub.save(ENEMIES / "dr_monkey_rubble.png")
heap.save(ENEMIES / "dr_monkey_rock_heap.png")
quant(crushed(heap, 1.0, blood=False), 48).save(ENEMIES / "dr_monkey_crushed.png")   # the fight spreads its own blood

# the jungle, after: the same rocks at the map's scale
m_big = quant(shrink(rocks[0], h=round(56 * MAP_K)))
m_mid = quant(shrink(rocks[1], h=round(30 * MAP_K)))
m_rub = quant(shrink(rocks[2], w=round(34 * MAP_K)))
m_heap = quant(shrink(rocks[3], w=round(140 * MAP_K)))
for i, r in enumerate([m_big, m_mid, m_rub]):
    r.save(GSSM / f"jungle_rubble_{i}.png")
quant(crushed(m_heap, MAP_K), 48).save(GSSM / "jungle_crushed.png")
for n in ("dr_monkey_rock_big", "dr_monkey_rock_mid", "dr_monkey_rubble", "dr_monkey_rock_heap", "dr_monkey_crushed"):
    print(n, Image.open(ENEMIES / f"{n}.png").size)
for n in ("jungle_rubble_0", "jungle_rubble_1", "jungle_rubble_2", "jungle_crushed"):
    print(n, Image.open(GSSM / f"{n}.png").size)
