"""Dr. Lightbulb's other robots for the beat 'em up (Martín 2026-12-30: "add some variety of
enemies ... with the dr. lightbulb theme"), next to the bulb bots (tools/build_bulb_bot.py).

One Diffus sheet each, kept full size in assets/brawler/<foe>/source/sheet.png: Seedream 5.0 Flash,
the bulb bot's idle/walk sheet as the style reference, 3 rows x 4 rough pencil figures on white,
facing right. Row 1 walk, row 2 attack, row 3 idle / hurt / falling / down.

  zap_bot     the bulb with lightning-rod prongs and a Tesla coil gun (shoots bolts along the floor)
  floodlight  the big brute with a stadium floodlight for a head (punch, slam, spotlight beam)
  fuse        the little bomb-bulb that runs at you and dives head first

Cut with build_sketch_frames.figures, one scale and one canvas per foe (scaled so its idle is
IDLE_H sheet px -> canvas), feet centred on the bottom edge. Writes assets/brawler/<foe>/<anim>/N.png
and prints each canvas height (brawler.json "drawn_height" is the on-screen height of that canvas).

    python3 tools/build_lightbulb_army.py [PREVIEW_DIR]      (from game4/)
"""
import shutil
import sys
from pathlib import Path
import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_sketch_frames import figures  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
B = ROOT / "assets" / "brawler"
IDLE_H = 140
SOFT = {"fuse": [7]}   # figures cut on colour, not ink (soft_figure)
# figure index in the 3x4 grid: row * 4 + col
FOES = {
    "zap_bot": {"walk": [0, 1, 2, 3], "punch": [4, 5, 6, 7], "idle": [8], "hurt": [9], "down": [10, 11]},
    "floodlight": {"walk": [0, 1, 2, 3], "punch": [4, 5], "slam": [6, 7], "idle": [8, 3], "hurt": [9],
                   "down": [10, 11]},
    "fuse": {"walk": [0, 1, 2, 3], "punch": [4, 5, 6], "charge": [5, 6], "flex": [7], "idle": [8], "hurt": [9],
             "down": [10, 11]},
}


def soft_figure(sheet, i):
    """A figure drawn in light colours (the Fuse's glowing bulb about to burst): the ink threshold
    misses the glow, so this one is cut on "not paper" (dark or coloured) instead."""
    from scipy import ndimage as nd
    S = np.asarray(Image.open(sheet).convert("RGB")).astype(np.int16)
    rh, cw = S.shape[0] // 3, S.shape[1] // 4
    a = S[(i // 4) * rh:(i // 4 + 1) * rh, (i % 4) * cw:(i % 4 + 1) * cw]
    m = (a.mean(2) < 200) | ((a.max(2) - a.min(2)) > 28)
    m = nd.binary_opening(m, np.ones((2, 2)))
    m = nd.binary_closing(m, np.ones((3, 3)), iterations=4)
    lab, n = nd.label(m)
    big = 1 + int(np.argmax(nd.sum(m, lab, range(1, n + 1))))
    fig = nd.binary_fill_holes(lab == big)
    full = np.zeros((rh, S.shape[1], 4), np.uint8)
    full[..., :3] = S[(i // 4) * rh:(i // 4 + 1) * rh].astype(np.uint8)
    full[:, (i % 4) * cw:(i % 4 + 1) * cw, 3] = np.where(fig, 255, 0)
    return full


def tidy(a):
    """Stray specks (bits of floor shading, sparks) cut loose from the figure go."""
    from scipy import ndimage as nd
    m = a[..., 3] > 0
    lab, n = nd.label(m)
    if n > 1:
        sz = nd.sum(m, lab, range(1, n + 1))
        keep = np.isin(lab, 1 + np.where(sz >= sz.max() * 0.04)[0])
        a = a.copy()
        a[~keep] = 0
    return a


def box(a):
    ys, xs = np.where(a[..., 3] > 0)
    y1 = ys.max()
    feet = xs[ys > y1 - 30]
    return ys.min(), y1, xs.min(), xs.max(), (feet.min() + feet.max()) / 2


def build(foe, anims, prev):
    sheet = B / foe / "source" / "sheet.png"
    figs = figures(sheet, 3, 4)
    for i in SOFT.get(foe, []):
        figs[i] = soft_figure(sheet, i)
    figs = [tidy(f) for f in figs]
    info = [box(f) for f in figs]
    y0, y1 = info[anims["idle"][0]][:2]
    k = IDLE_H / (y1 - y0 + 1)
    used = sorted({i for v in anims.values() for i in v})
    half = max(max(info[i][4] - info[i][2], info[i][3] - info[i][4]) for i in used) * k
    CW = int(2 * half) + 4
    CH = int(max(info[i][1] - info[i][0] for i in used) * k) + 4
    for n, idx in anims.items():
        d = B / foe / n
        if d.exists():
            shutil.rmtree(d)
        d.mkdir(parents=True)
        out = []
        for j, i in enumerate(idx):
            a = figs[i]
            fy0, fy1, fx0, fx1, fx = info[i]
            im = Image.fromarray(a, "RGBA")
            w, h = round(a.shape[1] * k), round(a.shape[0] * k)
            rgb = im.convert("RGB").resize((w, h), Image.LANCZOS)
            al = np.asarray(im.split()[3].resize((w, h), Image.BOX)) >= 128
            sm = Image.fromarray(np.dstack([np.asarray(rgb), np.where(al, 255, 0).astype(np.uint8)]), "RGBA")
            c = Image.new("RGBA", (CW, CH))
            c.paste(sm, (round(CW / 2 - fx * k), round(CH - (fy1 + 1) * k)), sm)
            q = np.asarray(c).copy()
            q[..., 3] = np.where(q[..., 3] >= 128, 255, 0)
            q[q[..., 3] == 0] = 0
            Image.fromarray(q, "RGBA").save(d / f"{j}.png")
            out.append(Image.fromarray(q, "RGBA"))
        if prev:
            prev.mkdir(parents=True, exist_ok=True)
            s = Image.new("RGB", ((CW + 6) * len(out), CH * 2 + 6), (40, 40, 40))
            for j, c in enumerate(out):
                for r, col in enumerate([(255, 0, 255, 255), (0, 200, 0, 255)]):
                    bg = Image.new("RGBA", c.size, col)
                    bg.alpha_composite(c)
                    s.paste(bg.convert("RGB"), (j * (CW + 6), r * (CH + 6)))
            s.save(prev / f"{foe}_{n}_check.png")
    print(foe, f"canvas {CW} x {CH}", f"scale {k:.3f}")


prev = Path(sys.argv[1]) if len(sys.argv) > 1 else None
for foe, anims in FOES.items():
    build(foe, anims, prev)
