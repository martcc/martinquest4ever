"""Sanjeev carrying the lit torch from the nurse's office (after he lights it, he holds it whoever leads).

  assets/party/sanjeev_torch_anims.png   sanjeev_anims.png (walk, idle, crouch, crouch-walk, same 24 frames)
                                          with the Diffus torch (assets/gssm/source/torch.png) in his free hand
  assets/party/sanjeev_torch_anchors.json per frame, where the flame sits (frame px, from the frame's top left)
  assets/party/torch_flame.png            the flame, 6 frames 12 x 18 px, drawn by party_member.gd on the
                                          torch head so it flickers on its own clock

The torch is held upright, leaning a little forward, gripped a third of the way up the stick; a small fist
is painted over the grip where his hand is swung behind his body. Shrunk with premultiplied alpha and a
hard alpha snap like tools/build_torch.py, so there is no see-through edge.
Run from game4/:  python tools/build_sanjeev_torch.py
"""
from pathlib import Path
import json
import random
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
PARTY = ROOT / "assets" / "party"
SHEET = Image.open(PARTY / "sanjeev_anims.png").convert("RGBA")
SRC = Image.open(ROOT / "assets" / "gssm" / "source" / "torch.png").convert("RGBA")
FW, FH = 96, 100
LENGTH = 30           # torch length in sheet px (Sanjeev is 77 px to the hat brim)
GRIP = 0.33           # where the hand holds it, from the butt end
SKIN = (176, 118, 84)
SKIN_D = (128, 82, 58)

# The free hand in each frame (frame px). Found from the skin pixels where the hand is in view; where the
# arm swings behind his body, a point at his side instead (a fist is painted there).
HANDS = {
    0: (65, 56), 1: (64, 59), 2: (60, 62), 3: (58, 63), 4: (64, 56), 5: (60, 62), 6: (58, 63), 7: (66, 59),
    8: (59, 61), 9: (60, 61), 10: (60, 61), 11: (60, 60),
    12: (59, 58), 13: (63, 58), 14: (66, 64), 15: (71, 68),
    16: (62, 74), 17: (62, 73), 18: (63, 71), 19: (62, 76), 20: (62, 76), 21: (63, 77), 22: (62, 77), 23: (65, 72),
}
FIST = {2, 3, 5, 6, 9, 10, 20}   # frames where his hand doesn't show at the grip
LEAN = {i: (14 if i < 8 or i >= 12 else 6) for i in range(24)}   # degrees forward; the front idle stands it up


def shrink(im, w, h):
    a = np.asarray(im).astype(np.float32) / 255.0
    pre = a.copy()
    pre[..., :3] *= pre[..., 3:4]
    small = np.stack([np.asarray(Image.fromarray((pre[..., c] * 255).astype(np.uint8)).resize((w, h), Image.LANCZOS),
                                 np.float32) / 255.0 for c in range(4)], -1)
    al = small[..., 3]
    rgb = np.where(al[..., None] > 1e-3, small[..., :3] / np.maximum(al[..., None], 1e-3), 0)
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = np.clip(rgb * 255, 0, 255).astype(np.uint8)
    out[..., 3] = np.where(al > 0.5, 255, 0)
    return Image.fromarray(out, "RGBA")


def torch_at(lean):
    """The torch upright (head up), leaning `lean` degrees toward the way he faces. Returns the small image,
    the grip point and the top of the head, in its own px."""
    sw = SRC.size[0]
    # the source lies head-left: turn it head-up, then lean it forward (clockwise)
    big = SRC.rotate(-(90 + lean), resample=Image.BICUBIC, expand=True)
    k = LENGTH / sw
    small = shrink(big, max(1, round(big.size[0] * k)), max(1, round(big.size[1] * k)))
    al = np.asarray(small)[..., 3] > 0
    ys, xs = np.nonzero(al)
    top, bot = ys.min(), ys.max()
    tx, ty = xs[ys == top].mean(), float(top)           # the end of the rag head
    bx, by = xs[ys == bot].mean(), float(bot)           # the butt
    gx, gy = bx + (tx - bx) * GRIP, by + (ty - by) * GRIP
    return small, (gx, gy), (tx, ty + 2)                # the flame sits a little into the rag


def main():
    out = SHEET.copy()
    anchors = {}
    for f in range(24):
        small, (gx, gy), (tx, ty) = torch_at(LEAN[f])
        hx, hy = HANDS[f]
        ox, oy = round(hx - gx), round(hy - gy)
        frame = out.crop((f * FW, 0, (f + 1) * FW, FH))
        frame.alpha_composite(small, (ox, oy))
        if f in FIST:                                  # a fist round the stick
            px = frame.load()
            for dx, dy, col in [(-1, -1, SKIN), (0, -1, SKIN), (1, -1, SKIN), (-1, 0, SKIN_D), (0, 0, SKIN), (1, 0, SKIN_D),
                                (-1, 1, SKIN_D), (0, 1, SKIN_D), (1, 1, SKIN_D)]:
                px[hx + dx, hy + dy] = col + (255,)
        out.paste(frame, (f * FW, 0))
        anchors[str(f)] = [round(ox + tx, 1), round(oy + ty, 1)]
    out.save(PARTY / "sanjeev_torch_anims.png")
    (PARTY / "sanjeev_torch_anchors.json").write_text(json.dumps(anchors, indent=0))
    flame()
    print("wrote sanjeev_torch_anims.png, sanjeev_torch_anchors.json, torch_flame.png")


def flame():
    """6 frames of a small pixel flame, base at the bottom centre of each 12 x 18 cell."""
    W, H, N = 12, 18, 6
    rnd = random.Random(7)
    strip = Image.new("RGBA", (W * N, H))
    cols = [(255, 250, 210), (255, 214, 90), (250, 150, 40), (214, 74, 26), (140, 36, 20)]
    for i in range(N):
        px = strip.load()
        sway = [rnd.uniform(-1.2, 1.2) for _ in range(3)]
        tall = rnd.uniform(13, 17)
        for y in range(H):
            t = (H - 1 - y) / tall                     # 0 at the base, 1 at the tip
            if t > 1:
                continue
            cx = W / 2 - 0.5 + sway[0] * t + sway[1] * t * t + sway[2] * t ** 3
            half = 4.6 * (1 - t) ** 0.8 * (0.6 + 0.4 * min(1, t * 4))
            for x in range(W):
                d = abs(x - cx) / max(half, 0.01)
                if d > 1:
                    continue
                heat = (1 - d) * 0.75 + (1 - t) * 0.6 + rnd.uniform(-0.08, 0.08)
                lvl = 0 if heat > 1.05 else 1 if heat > 0.8 else 2 if heat > 0.55 else 3 if heat > 0.32 else 4
                px[i * W + x, y] = cols[lvl] + (255,)
    strip.save(PARTY / "torch_flame.png")


if __name__ == "__main__":
    main()
