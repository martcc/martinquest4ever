"""The goblin who robs the party in the nurse's office: Diffus cutouts in assets/gssm/source/goblin/
(full res, same camera scale) -> assets/gssm/nurse_office/goblin.png, one strip of FW x FH frames,
facing right, feet 2 px above the bottom:
    0-2 rummaging (loop 0 1 2 1), 3 startled, 4-7 running.
Small on purpose ("little goblin"): about 2/3 of the party's height on screen at the same 2.75 scale.

    python3 tools/build_goblin.py      (from game4/)
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "gssm" / "source" / "goblin"
K = 50.0 / 1011.0          # source px -> sprite px: the run canvas (1011 tall) becomes 50 px
NAMES = ["rummage_1", "rummage_2", "rummage_3", "startled", "run_1", "run_2", "run_3", "run_4"]


def shrink(im, w, h):
    a = np.asarray(im).astype(np.float32) / 255.0
    pre = a.copy()
    pre[..., :3] *= pre[..., 3:4]   # premultiplied, so no background is pulled into the edge
    small = np.stack([np.asarray(Image.fromarray((pre[..., c] * 255).astype(np.uint8)).resize((w, h), Image.LANCZOS),
                                 np.float32) / 255.0 for c in range(4)], -1)
    al = small[..., 3]
    rgb = np.where(al[..., None] > 1e-3, small[..., :3] / np.maximum(al[..., None], 1e-3), 0)
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = np.clip(rgb * 255, 0, 255).astype(np.uint8)
    out[..., 3] = np.where(al > 0.5, 255, 0)
    out[out[..., 3] == 0, :3] = 0
    return out


frames = []
for n in NAMES:
    im = Image.open(SRC / f"{n}.png").convert("RGBA")
    w, h = max(1, round(im.width * K)), max(1, round(im.height * K))
    frames.append(shrink(im, w, h))
FW = max(f.shape[1] for f in frames) + 2
FH = max(f.shape[0] for f in frames) + 2
strip = np.zeros((FH, FW * len(frames), 4), np.uint8)
for i, f in enumerate(frames):
    h, w = f.shape[:2]
    x = i * FW + (FW - w) // 2
    y = FH - 2 - h
    strip[y:y + h, x:x + w] = f
# one palette for every frame so they don't flicker
rgb = Image.fromarray(strip[..., :3]).quantize(colors=96, method=Image.Quantize.MAXCOVERAGE, dither=Image.Dither.NONE).convert("RGB")
strip[..., :3] = np.asarray(rgb)
strip[strip[..., 3] == 0, :3] = 0
Image.fromarray(strip, "RGBA").save(ROOT / "assets" / "gssm" / "nurse_office" / "goblin.png")
semi = ((strip[..., 3] > 0) & (strip[..., 3] < 255)).sum()
print(f"goblin strip {strip.shape[1]}x{FH}, frame {FW}x{FH}, half-see-through px {semi}")
for i, f in enumerate(frames):
    print(NAMES[i], f.shape[1], "x", f.shape[0])
