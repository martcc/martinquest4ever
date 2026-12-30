"""Photoreal Mirror Mary (and Jorja's walk) for the Goodwill lair.

Martín 2026-12-29: real sprites after the pop, anime eyes. Martín 2026-12-30: once they're real they're
normal enemies, so Mary walks in (and Jorja walks over to stab him); the beating is developed and brutal,
her blood is black.

Sources, all in assets/brawler/mirror_mary/source/photoreal/ (Diffus, Nano Banana Pro Edit Image, 16:9 1K):
  cut_<n>.png       first sheet (sheet_v1.png): 0 front, 1 three-quarter right, 2 punched, 3 stumbling,
                    4 falling, 5 down, 6 out cold mirror cracked, 7 curled up being kicked
  walk_cut_<n>.png  walk sheet (sheet_walk_screenshot.jpg), 8 frames side view facing right
  beat_cut_<n>.png  beating poses (sheet_beating_screenshot.jpg): 0 head snapped back, 1 doubled over,
                    2 on her knees, 3 knocked backwards, 4 on her back mirror cracked, 5 curled up arms
                    over her head, 6 face down, 7 out cold mirror shattered
  beat_blood_<n>.png the same with her black blood painted on (tools/paint_mirror_mary_blood.py;
                    Diffus refuses to render blood)
  raw/              the uncut cells. Cuts: rembg isnet-general-use, main pieces kept, holes filled.
Jorja: assets/brawler/jorja/source/photoreal/walk_cut_<n>.png -> assets/brawler/jorja/walk/ (frame 1 skipped,
its stride is off), idle = her standing cutout.

    python3 tools/build_mirror_mary_photoreal.py [PREVIEW_DIR]      (from game4/)
"""
import shutil
import sys
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
T = ROOT / "assets" / "brawler" / "mirror_mary"
S = T / "source" / "photoreal"
IDLE_H = 190
# anim -> [(source file, set)]; every set has its own scale (each sheet framed her differently)
ANIMS = {
    "idle": [("cut_1", "a")],
    "walk": [(f"walk_cut_{i}", "w") for i in range(8)],
    "hurt": [("beat_blood_0", "b"), ("cut_3", "a")],
    "gut": [("beat_blood_1", "b")],
    "knees": [("beat_blood_2", "b")],
    "down": [("beat_blood_3", "b"), ("beat_blood_4", "b")],
    "curl": [("beat_blood_5", "b")],
    "facedown": [("beat_blood_6", "b")],
    "beaten": [("beat_blood_7", "b")],
}
# the standing frame that sets each set's scale (soles to crown = IDLE_H)
SCALE_REF = {"a": "cut_1", "w": "walk_cut_0", "b": "beat_cut_1"}


def load(n):
    return np.asarray(Image.open(S / f"{n}.png").convert("RGBA"))


def box(a):
    ys, xs = np.where(a[..., 3] > 0)
    y1 = ys.max()
    lying = (y1 - ys.min()) < (xs.max() - xs.min())
    if lying:
        fx = (xs.min() + xs.max()) / 2
    else:
        # the torso, not the feet: a walking stride must not slide the body back and forth
        top = ys < ys.min() + (y1 - ys.min()) * 0.55
        fx = float(np.median(xs[top]))
    return ys.min(), y1, xs.min(), xs.max(), fx


def height(n):
    y0, y1, *_ = box(load(n))
    return y1 - y0 + 1


k = {s: IDLE_H / height(n) for s, n in SCALE_REF.items()}
# beat set: same framing as the walk sheet? No - measure her shins: use the knocked-back frame's
# full length is unreliable, so take the first frame (head thrown back, standing) as ~97% of her height
k["b"] = IDLE_H * 0.97 / height("beat_cut_0")

# One size in every animation (Martín, 2026-12-30): laid out flat she came out a little short (her
# body end to end and her head smaller than standing), so the knocked-back and lying frames get bigger.
FIX = {"beat_blood_3": 1.08, "beat_blood_4": 1.08, "beat_blood_6": 1.08, "beat_blood_7": 1.08}

srcs = {n: load(n) for frames in ANIMS.values() for n, _ in frames}
info = {n: box(a) for n, a in srcs.items()}
sets = {n: s for frames in ANIMS.values() for n, s in frames}
half = max(max(fx - x0, x1 - fx) * k[sets[n]] * FIX.get(n, 1.0) for n, (_, _, x0, x1, fx) in info.items())
CW = int(2 * half) + 4
CH = int(max((b[1] - b[0]) * k[sets[n]] * FIX.get(n, 1.0) for n, b in info.items())) + 4


def place(a, kk, by1, fx, cw, ch):
    im = Image.fromarray(a, "RGBA")
    w, h = round(a.shape[1] * kk), round(a.shape[0] * kk)
    rgb = im.convert("RGB").resize((w, h), Image.LANCZOS)
    al = np.asarray(im.split()[3].resize((w, h), Image.BOX)) >= 128
    sm = Image.fromarray(np.dstack([np.asarray(rgb), np.where(al, 255, 0).astype(np.uint8)]), "RGBA")
    c = Image.new("RGBA", (cw, ch))
    c.paste(sm, (round(cw / 2 - fx * kk), round(ch - (by1 + 1) * kk)), sm)
    q = np.asarray(c).copy()
    q[..., 3] = np.where(q[..., 3] >= 128, 255, 0)
    q[q[..., 3] == 0] = 0
    return q


prev = Path(sys.argv[1]) if len(sys.argv) > 1 else None


def preview(name, out, cw, ch):
    if not prev:
        return
    prev.mkdir(parents=True, exist_ok=True)
    s = Image.new("RGB", ((cw + 6) * len(out), ch * 2 + 6), (40, 40, 40))
    for j, q in enumerate(out):
        for r, col in enumerate([(255, 0, 255, 255), (0, 200, 0, 255)]):
            bg = Image.new("RGBA", (cw, ch), col)
            bg.alpha_composite(Image.fromarray(q, "RGBA"))
            s.paste(bg.convert("RGB"), (j * (cw + 6), r * (ch + 6)))
    s.save(prev / f"{name}_check.png")


for n in [d.name for d in T.iterdir() if d.is_dir() and d.name != "source"]:
    shutil.rmtree(T / n)
for name, frames in ANIMS.items():
    d = T / name
    d.mkdir(parents=True)
    out = []
    for j, (n, s) in enumerate(frames):
        _, by1, _, _, fx = info[n]
        q = place(srcs[n], k[s] * FIX.get(n, 1.0), by1, fx, CW, CH)
        Image.fromarray(q, "RGBA").save(d / f"{j}.png")
        out.append(q)
    preview("mary_" + name, out, CW, CH)
print(f"mary canvas {CW} x {CH}, scales {k}")

# Jorja: walk frames at her cutout's height, on one canvas
J = ROOT / "assets" / "brawler" / "jorja"
JS = J / "source" / "photoreal"
cut = np.asarray(Image.open(J / "cutout.png").convert("RGBA"))
jh = box(cut)[1] - box(cut)[0] + 1
jw = [np.asarray(Image.open(JS / f"walk_cut_{i}.png").convert("RGBA")) for i in (0, 2, 3, 4, 5, 6, 7)]
jinfo = [box(a) for a in jw]
kj = jh / float(np.median([b[1] - b[0] + 1 for b in jinfo]))
jhalf = max(max(fx - x0, x1 - fx) * kj for _, _, x0, x1, fx in jinfo)
JW, JH = int(2 * jhalf) + 4, int(max(b[1] - b[0] for b in jinfo) * kj) + 4
for n in ("walk", "idle"):
    if (J / n).exists():
        shutil.rmtree(J / n)
    (J / n).mkdir()
out = []
for j, (a, b) in enumerate(zip(jw, jinfo)):
    q = place(a, kj, b[1], b[4], JW, JH)
    Image.fromarray(q, "RGBA").save(J / "walk" / f"{j}.png")
    out.append(q)
preview("jorja_walk", out, JW, JH)
# idle: the cutout on the same canvas, feet on the same line
b = box(cut)
q = place(cut, 1.0, b[1], b[4], JW, JH)
Image.fromarray(q, "RGBA").save(J / "idle" / "0.png")
print(f"jorja canvas {JW} x {JH}, k {kj:.3f}")
