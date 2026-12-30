"""Mirror Mary's beat 'em up animations (Martín, 2026-12-29) from Diffus sheets in
assets/brawler/mirror_mary/source/ (Seedream 5.0 Pro, Edit Image of Martín's drawing
mirror_mary_drawing_v1.jpg, 2 rows x 4, rough pencil on white, facing right), kept full size.

Same cutting and one-scale-one-canvas as tools/build_bulb_bot.py. Writes
assets/brawler/mirror_mary/<anim>/0.png ... (the mirror's glass stays white: it's inside her outline).

    python3 tools/build_mirror_mary.py [PREVIEW_DIR]      (from game4/)
"""
import shutil
import sys
from pathlib import Path
import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_sketch_frames import figures  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
T = ROOT / "assets" / "brawler" / "mirror_mary"
IDLE_H = 190
# sheet -> (row 0 anims, row 1 anims): (anim, [figure numbers in the row])
SHEETS = {
    # Martín: no idle animation; she walks on, then stands as his own drawing (built below)
    "sheet_walk_idle.png": ([("walk", [0, 1, 2, 3])], []),
    # take 2 of the hurt sheet (facing left, flipped below): hit in the face, staggering; falling
    # back, flat on her back; the mirror cracked with a hand up, out cold with X eyes
    "sheet_hurt_down.png": ([("hurt", [0, 1]), ("down", [2, 3])], [("beaten", [2, 3])]),
}
STANDING = {"sheet_walk_idle.png": (4, 1.0), "sheet_hurt_down.png": (1, 0.93)}   # her head the same size as in the walk
FLIP = {"sheet_hurt_down.png"}   # drawn facing left; every anim here is stored facing right



def open_legs(a):
    """fill_holes also fills the paper between the legs where a sketched ground stroke closes the gap:
    bright enclosed paper in the lower part of the figure goes back to transparent (the bulb's glass,
    up top, stays white)."""
    from scipy import ndimage as nd
    a = a.copy()
    al = a[..., 3] > 0
    ink = nd.binary_dilation(a[..., :3].mean(2) < 170, iterations=1)
    ys, xs = np.where(al)
    y0, y1 = ys.min(), ys.max()
    if (y1 - y0) < (xs.max() - xs.min()):
        return a   # lying down: no gap between legs to open, it's her body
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
    # no ground-line removal on the hurt sheet: her lying body is one long stroke and read as a floor line
    figs = figures(T / "source" / sheet, 2, 4, ground=sheet not in FLIP)
    # open_legs emptied her shoes and legs in the walk (Martín: "her feet aren't colored in"), so only
    # the hurt sheet gets it
    if sheet in FLIP:
        figs = [open_legs(f) for f in figs]
    if sheet in FLIP:
        figs = [np.ascontiguousarray(f[:, ::-1]) for f in figs]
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


# "idle" = Martín's drawing itself, standing still, her height matched to the walk
cut = np.asarray(Image.open(T / "source" / "mirror_mary_cut.png").convert("RGBA")).copy()
cut[..., 3] = np.where(cut[..., 3] >= 128, 255, 0)
_ys = np.where(cut[..., 3] > 0)[0]
_wy = np.where(anims["walk"][0][0][..., 3] > 0)[0]
anims["idle"] = ([cut], "drawing")
sheet_k["drawing"] = sheet_k["sheet_walk_idle.png"] * (_wy.max() - _wy.min() + 1) / (_ys.max() - _ys.min() + 1)

base = sheet_k["sheet_walk_idle.png"]
ks = {n: sheet_k.get(sh, base) for n, (fr, sh) in anims.items()}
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
        s.save(prev / f"mary_{n}_check.png")
        gif[0].save(prev / f"mary_{n}.gif", save_all=True, append_images=gif[1:], duration=150, loop=0)
print(f"canvas {CW} x {CH}: drawn_height {CH}", {n: round(v, 3) for n, v in ks.items()})
