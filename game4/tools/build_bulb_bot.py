"""The lightbulb robots' beat 'em up animations (Dr. Lightbulb's henchmen in the Goodwill tunnel,
Martín 2026-12-29) from two Diffus sheets in assets/brawler/bulb_bot/source/ (Seedream 5.0 Pro, Edit
Image with Titan's sheet as the style reference, 2 rows x 4, rough pencil on white, facing right):
sheet_idle_walk.png and sheet_punch_down.png, kept full size.

Same cutting and one-scale-one-canvas as tools/build_titan_frames.py. Writes
assets/brawler/bulb_bot/<anim>/0.png ... and prints the canvas height (brawler.json "drawn_height").

    python3 tools/build_bulb_bot.py [PREVIEW_DIR]      (from game4/)
"""
import shutil
import sys
from pathlib import Path
import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_sketch_frames import figures  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
T = ROOT / "assets" / "brawler" / "bulb_bot"
IDLE_H = 140
# sheet -> (row 0 anims, row 1 anims): (anim, [figure numbers in the row])
SHEETS = {
    "sheet_idle_walk.png": ([("idle", [0, 1, 2, 3])], [("walk", [0, 1, 2, 3])]),
    "sheet_punch_down.png": ([("punch", [0, 1, 2, 3])], [("hurt", [0, 1]), ("down", [2, 3])]),
}
STANDING = {"sheet_idle_walk.png": (0, 1.0), "sheet_punch_down.png": (3, 1.0)}



def open_legs(a):
    """fill_holes also fills the paper between the legs where a sketched ground stroke closes the gap:
    bright enclosed paper in the lower part of the figure goes back to transparent (the bulb's glass,
    up top, stays white)."""
    from scipy import ndimage as nd
    a = a.copy()
    al = a[..., 3] > 0
    ink = nd.binary_dilation(a[..., :3].mean(2) < 170, iterations=1)
    ys = np.where(al)[0]
    y0, y1 = ys.min(), ys.max()
    holes = al & ~ink
    lab, n = nd.label(holes)
    for i in range(1, n + 1):
        m = lab == i
        cy = np.where(m)[0].mean()
        if (y1 - y0) > 200 and cy > y0 + 0.80 * (y1 - y0) and a[..., :3][m].mean() > 200:
            a[m] = 0
    return a


anims: dict = {}
sheet_k: dict = {}
for sheet, rows in SHEETS.items():
    figs = [open_legs(f) for f in figures(T / "source" / sheet, 2, 4)]
    ref = STANDING[sheet]
    if ref is not None:
        ys = np.where(figs[ref[0]][..., 3] > 0)[0]
        sheet_k[sheet] = IDLE_H * ref[1] / (ys.max() - ys.min() + 1)
    for r, parts in enumerate(rows):
        for anim, idx in parts:
            anims[anim] = ([figs[r * 4 + i] for i in idx], sheet)


def box(a):
    ys, xs = np.where(a[..., 3] > 0)
    y1 = ys.max()
    feet = xs[ys > y1 - 30]
    return ys.min(), y1, xs.min(), xs.max(), (feet.min() + feet.max()) / 2


base = sheet_k["sheet_idle_walk.png"]
ks = {n: sheet_k.get(sh, base) for n, (fr, sh) in anims.items()}
# One size in every animation (Martín, 2026-12-30): knocked down, his bulb came out smaller than
# standing, so the down frames get bigger to match.
ks["down"] *= 1.1
anims = {n: fr for n, (fr, sh) in anims.items()}
info = {n: [box(a) for a in fr] for n, fr in anims.items()}
half = max(max(fx - x0, x1 - fx) * ks[n] for n, v in info.items() for _, _, x0, x1, fx in v)
CW = int(2 * half) + 4
CH = int(max((y1 - y0) * ks[n] for n, v in info.items() for y0, y1, _, _, _ in v)) + 4
prev = Path(sys.argv[1]) if len(sys.argv) > 1 else None
for n, fr in anims.items():
    d = T / n
    if d.exists():
        shutil.rmtree(d)
    d.mkdir(parents=True)
    out = []
    k = ks[n]
    for i, (a, (y0, y1, x0, x1, fx)) in enumerate(zip(fr, info[n])):
        im = Image.fromarray(a, "RGBA")
        w, h = round(a.shape[1] * k), round(a.shape[0] * k)
        rgb = im.convert("RGB").resize((w, h), Image.LANCZOS)
        al = np.asarray(im.split()[3].resize((w, h), Image.BOX)) >= 128
        sm = Image.fromarray(np.dstack([np.asarray(rgb), np.where(al, 255, 0).astype(np.uint8)]), "RGBA")
        c = Image.new("RGBA", (CW, CH))
        c.paste(sm, (round(CW / 2 - fx * k), round(CH - (y1 + 1) * k)), sm)
        q = np.asarray(c).copy()
        q[..., 3] = np.where(q[..., 3] >= 128, 255, 0)
        q[q[..., 3] == 0] = 0
        Image.fromarray(q, "RGBA").save(d / f"{i}.png")
        out.append(Image.fromarray(q, "RGBA"))
    if prev:
        prev.mkdir(parents=True, exist_ok=True)
        s = Image.new("RGB", ((CW + 6) * len(out), CH * 2 + 6), (40, 40, 40))
        gif = []
        for i, c in enumerate(out):
            for j, col in enumerate([(255, 0, 255, 255), (0, 200, 0, 255)]):
                bg = Image.new("RGBA", c.size, col)
                bg.alpha_composite(c)
                s.paste(bg.convert("RGB"), (i * (CW + 6), j * (CH + 6)))
            wb = Image.new("RGBA", c.size, (90, 80, 70, 255))
            wb.alpha_composite(c)
            gif.append(wb.convert("RGB"))
        s.save(prev / f"bulb_{n}_check.png")
        gif[0].save(prev / f"bulb_{n}.gif", save_all=True, append_images=gif[1:], duration=150, loop=0)
print(f"canvas {CW} x {CH}: drawn_height {CH}", {n: round(v, 3) for n, v in ks.items()})
