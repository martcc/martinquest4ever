"""Mickey Liu, the temple boss (Martín 2026-12-30: from his photo, with a Chinese rice hat and a kung fu
outfit). Photoreal like Titan, Mirror Mary and Jorja, with the anime eyes.

Sources in assets/brawler/mickey_lu/source/photoreal/ (Diffus, Nano Banana Pro Edit Image, 16:9 1K;
refs: ref_photo.png = Martín's photo of him, then the first sheet for the other two):
  idle_walk_cut_<n>  0-3 kung fu stance breathing, 4-7 walk in guard
  attack_cut_<n>     0-3 palm strike (wind-up, lunge, full extension, back to guard),
                     4-7 ground stomp (gather, knee up, stamp into horse stance, hold)
  kick_hurt_cut_<n>  0-3 flying kick (crouch, leap, kick, land), 4 hit in the face, 5 staggering
                     back (hat flies off), 6 flat on his back, 7 getting up on one knee
  raw/               the uncut cells; cuts by tools/cut_diffus_sheet.py (rembg isnet-general-use;
                     kick_hurt_cut_2 recut with a colour mask so the kicking foot stays)
Every frame goes on one canvas, each sheet's own floor line at the bottom, so jumps stay in the air.

    python3 tools/build_mickey_lu.py [PREVIEW_DIR]      (from game4/)
"""
import shutil
import sys
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
T = ROOT / "assets" / "brawler" / "mickey_lu"
S = T / "source" / "photoreal"
IDLE_H = 240          # his stance, soles to hat top, in canvas px
ANIMS = {
    "idle": [("idle_walk", i) for i in range(4)],
    "walk": [("idle_walk", i) for i in range(4, 8)],
    "punch": [("attack", 0), ("attack", 2), ("attack", 3)],   # hit on frame 1: the full extension
    "slam": [("attack", i) for i in range(4, 8)],             # hit on frame 2: the stamp
    "charge": [("kick_hurt", 0), ("kick_hurt", 1), ("kick_hurt", 2)],   # held on the flying kick
    "hurt": [("kick_hurt", 4)],
    "down": [("kick_hurt", 5), ("kick_hurt", 6)],
    "getup": [("kick_hurt", 7), ("idle_walk", 0)],
}
# the standing frame that sets each sheet's scale, and how much of his stance height it is
SCALE_REF = {"idle_walk": (0, 1.0), "attack": (3, 1.0), "kick_hurt": (4, 1.02)}


def load(sheet, i):
    return np.asarray(Image.open(S / f"{sheet}_cut_{i}.png").convert("RGBA"))


def box(a):
    ys, xs = np.where(a[..., 3] > 0)
    y0, y1 = ys.min(), ys.max()
    if (y1 - y0) < (xs.max() - xs.min()):
        fx = (xs.min() + xs.max()) / 2
    else:
        top = ys < y0 + (y1 - y0) * 0.5
        fx = float(np.median(xs[top]))
    return y0, y1, xs.min(), xs.max(), fx


cuts = {(s, i): load(s, i) for s in SCALE_REF for i in range(8)}
info = {key: box(a) for key, a in cuts.items()}
# each sheet's floor: the lowest sole of its standing frames
floor = {s: max(info[(s, i)][1] for i in range(8)) for s in SCALE_REF}
floor["kick_hurt"] = max(info[("kick_hurt", i)][1] for i in (0, 3, 4, 5))
k = {s: IDLE_H * f / (floor[s] - info[(s, i)][0] + 1) for s, (i, f) in SCALE_REF.items()}
# One size in every animation (Martín, 2026-12-30): his rice hat is rigid, so its width is the ruler.
# Measured against the idle's hat, the kick/hurt sheet drew him about a fifth smaller (the flying kick,
# getting hit, knocked down, getting up). (sheet, frame) -> factor.
FIX = {**{("kick_hurt", i): 1.21 for i in range(8)}}


def kof(key):
    return k[key[0]] * FIX.get(key, 1.0)

used = [key for frames in ANIMS.values() for key in frames]
half = max(max(info[key][4] - info[key][2], info[key][3] - info[key][4]) * kof(key) for key in used)
CW = int(2 * half) + 6
CH = int(max((floor[key[0]] - info[key][0]) * kof(key) for key in used)) + 6
# brawler.json "drawn_height" is the canvas height on screen: keep it 228 * CH / 261 so his idle stays the
# same size on screen (the canvas grew from 261 when the small frames were scaled up)


def place(key):
    a = cuts[key]
    kk = kof(key)
    im = Image.fromarray(a, "RGBA")
    w, h = round(a.shape[1] * kk), round(a.shape[0] * kk)
    rgb = im.convert("RGB").resize((w, h), Image.LANCZOS)
    al = np.asarray(im.split()[3].resize((w, h), Image.BOX)) >= 128
    sm = Image.fromarray(np.dstack([np.asarray(rgb), np.where(al, 255, 0).astype(np.uint8)]), "RGBA")
    c = Image.new("RGBA", (CW, CH))
    # lying down he's laid out from his middle; otherwise his body is over the node
    fx = info[key][4]
    c.paste(sm, (round(CW / 2 - fx * kk), round(CH - 2 - (floor[key[0]] + 1) * kk)), sm)
    q = np.asarray(c).copy()
    q[..., 3] = np.where(q[..., 3] >= 128, 255, 0)
    q[q[..., 3] == 0] = 0
    return q


prev = Path(sys.argv[1]) if len(sys.argv) > 1 else None
for d in [d for d in T.iterdir() if d.is_dir() and d.name != "source"]:
    shutil.rmtree(d)
for name, frames in ANIMS.items():
    (T / name).mkdir(parents=True)
    out = []
    for j, key in enumerate(frames):
        q = place(key)
        Image.fromarray(q, "RGBA").save(T / name / f"{j}.png")
        out.append(q)
    if prev:
        prev.mkdir(parents=True, exist_ok=True)
        s = Image.new("RGB", ((CW + 6) * len(out), CH * 2 + 6), (40, 40, 40))
        for j, q in enumerate(out):
            for r, col in enumerate([(255, 0, 255, 255), (0, 200, 0, 255)]):
                bg = Image.new("RGBA", (CW, CH), col)
                bg.alpha_composite(Image.fromarray(q, "RGBA"))
                s.paste(bg.convert("RGB"), (j * (CW + 6), r * (CH + 6)))
        s.save(prev / f"mickey_{name}_check.png")
print(f"canvas {CW} x {CH}: drawn_height {228 * CH / 261:.0f}, stance {IDLE_H} px, scales {k}")
