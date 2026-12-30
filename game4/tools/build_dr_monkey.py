"""Dr. Monkey, the jungle boss, a were-monkey: her human head (glasses, dark hair, leaves) on a chimp's body
(furry arms, ape hands and feet, a long tail), in a torn red polo, a banana bandolier and khaki pants. Battle strips
from the Diffus pose sheets in assets/enemies/source/dr_monkey/ (originals *_take*.jpg and were_design_take1.jpg;
cut.py makes the full-res transparent figures in cut/). v1_human/ and v2_chimp/ hold the earlier versions.

  assets/enemies/dr_monkey_<anim>.png   160 x 170 frames, feet on row 167, facing right (battle.gd mirrors)
    idle        the ape crouch, knuckles down, a peeled banana in hand, breathing (0,1,2,1)
    walk        knuckle walk, 4 frames
    chest_bang  crouch and roar, beat the chest, arms up and roar (4 poses)
    dance       the monkey dance: hand on head, knee up, tongue out, both arms up (4 poses)
    pound       crouch, jump, peak, SLAM (4 poses)
    throw       grab a banana off the bandolier, wind up, throw, follow through (4 poses)
    punch       wind-up, lunge, a huge straight punch, follow-through (4 poses; GORILLA RUSH)
    chest_punch chest_bang + punch in one strip: CHEST BEAT, she beats her chest then punches
    eat         her banana feast: armful, stuffing it in, cheeks full, belly pat (4 poses)
    present     DIVERSITY DAY: leap for the cord, yank it down, point at the screen, lecture (4 poses)
  assets/enemies/dr_monkey_chair.png   the restraint chair DIVERSITY DAY drops on the party
    hurt        clutching her stomach
    down        sat on the floor, dazed, a banana peel on her head (breathing)
    show        chest_bang + dance in one strip, for her looping floor show in the jungle

    python3 tools/build_dr_monkey.py      (from game4/)
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "enemies" / "source" / "dr_monkey" / "cut"
OUT = ROOT / "assets" / "enemies"
FW, FH, FOOT = 160, 170, 167   # she's the big boss: 1.7x the cast's size, same pixel size as the party
BIG = 1.7
K = BIG * 64.0 / 560.0          # standing upright (chest sheet, last pose, head to feet) is ~560 px -> 64 px
DOWN_FIX = 1.38
K_DESIGN = K * 130.0 / 150.0   # the design render is zoomed in: her head is ~150 px wide there, ~130 in the sheets


def shrink(im, k):
    """Premultiplied box downscale (no white pulled into the edges), alpha cut at 50%."""
    w, h = max(1, round(im.width * k)), max(1, round(im.height * k))
    a = np.asarray(im.convert("RGBA")).astype(np.float32)
    al = a[..., 3:4] / 255.0
    pre = np.concatenate([a[..., :3] * al, a[..., 3:4]], -1).astype(np.uint8)
    small = np.asarray(Image.fromarray(pre, "RGBA").resize((w, h), Image.BOX)).astype(np.float32)
    sa = small[..., 3:4] / 255.0
    rgb = np.where(sa > 1e-3, small[..., :3] / np.maximum(sa, 1e-3), 0)
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = np.clip(rgb, 0, 255)
    out[..., 3] = np.where(sa[..., 0] > 0.5, 255, 0)
    return out


def defringe(s, passes=2, keep=True):
    """Drops the pale grey edge pixels the white studio background leaves in the fur (outline pixels only;
    the yellow bananas, green leaves and white teeth are kept)."""
    if keep:   # off: it also deleted real pale/peach parts (skin, teeth, banana) along the outline
        return s
    for _ in range(passes):
        a = s[..., 3] > 0
        pad = np.pad(a, 1)
        edge = a & ~(pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:])
        rgb = s[..., :3].astype(int)
        mx, mn = rgb.max(-1), rgb.min(-1)
        pale = ((mx > 150) & (mx - mn < 45)) | ((mx > 195) & (rgb[..., 2] > 0.45 * rgb[..., 0]))   # grey or peach halo
        s[edge & pale] = 0
    return s


def figures(name):
    boxes = json.load(open(SRC / f"{name}_boxes.json"))
    return [Image.open(SRC / f"{name}_{i}.png").convert("RGBA") for i in range(len(boxes))], boxes


def frame(fig, k, mirror, bottom_lift=0):
    """One figure in a FW x FH frame: feet centred, bottom on the foot row (raised by bottom_lift px)."""
    if mirror:
        fig = fig.transpose(Image.FLIP_LEFT_RIGHT)
    s = defringe(shrink(fig, k))
    h, w = s.shape[:2]
    m = s[..., 3] > 0
    ys, xs = np.nonzero(m)
    feet = xs[ys >= ys.max() - max(2, h // 10)]
    cx = int(round((feet.min() + feet.max()) / 2))
    fr = np.zeros((FH, FW, 4), np.uint8)
    y = FOOT + 1 - (ys.max() + 1) - bottom_lift
    x = FW // 2 - cx
    for yy in range(h):
        ty = y + yy
        if not 0 <= ty < FH:
            continue
        for_x0, for_x1 = max(0, x), min(FW, x + w)
        fr[ty, for_x0:for_x1] = s[yy, for_x0 - x:for_x1 - x]
    return fr


def sheet(name, mirror, lift=1.0, k=K):
    figs, boxes = figures(name)
    ground = max(b[3] for b in boxes)
    return [frame(f, k, mirror, round((ground - b[3]) * k * lift)) for f, b in zip(figs, boxes)]


def breathe(f, waist_frac=0.55, shoulder_frac=0.3):
    """Breathing frames 0, 1, 2 from one: the upper body lifts 1 px, then the shoulders 1 more."""
    m = f[..., 3] > 0
    ys = np.nonzero(m.any(1))[0]
    top, bot = ys.min(), ys.max()
    waist = int(top + (bot - top) * waist_frac)
    sh = int(top + (bot - top) * shoulder_frac)
    f1 = f.copy()
    f1[top - 1:waist] = f[top:waist + 1]
    f2 = f1.copy()
    f2[top - 2:sh] = f1[top - 1:sh + 1]
    return [f, f1, f2]


hurt_figs, hurt_boxes = figures("hurt")   # flinch, dizzy, sitting with a peel on her head, flat out

design = Image.open(SRC / "design_0.png")   # were_design_take1.jpg.convert("RGBA")
anims = {
    "idle": breathe(frame(design, K_DESIGN, True)),
    "walk": sheet("walk", True, k=K * 135.0 / 160.0),   # the walk sheet is zoomed in a little
    "chest_bang": sheet("chest", True),
    "dance": sheet("dance", True),
    "pound": sheet("pound", True, lift=2.0),
    "throw": sheet("throw", True),
    "punch": sheet("punch", True),
    "eat": sheet("eat", True),       # scoop up an armful, stuff it in, cheeks full, belly pat (eat_take1.jpg; her banana feast)   # wind-up, lunge, punch, follow-through (punch_take1.jpg; GORILLA RUSH)
    "hurt": [frame(hurt_figs[0], K, True)],
    **({"present": sheet("present", True, k=K * 560.0 / 490.0)} if (SRC / "present_boxes.json").exists() else {}),   # DIVERSITY DAY: leap, pull, point, lecture (that sheet is zoomed out: standing is ~490 px)
    # the hurt sheet drew her sitting pose about 30% smaller than standing (her head and chest): scaled
    # up to match her idle (Martín, 2026-12-30: one size in every animation)
    "down": breathe(frame(hurt_figs[2], K * DOWN_FIX, True), 0.6, 0.35),
}
# one palette for all of her, so the strips match
names = list(anims)
allf = np.concatenate([f for n in names for f in anims[n]], 1)
rgb = Image.fromarray(np.ascontiguousarray(allf[..., :3]))
rgb = ImageEnhance.Color(rgb).enhance(1.12)
q = rgb.quantize(colors=48, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
allf[..., :3] = np.asarray(q)
allf[allf[..., 3] == 0, :3] = 0
i = 0
for n in names:
    c = len(anims[n])
    Image.fromarray(allf[:, i * FW:(i + c) * FW], "RGBA").save(OUT / f"dr_monkey_{n}.png")
    i += c
    print(n, c, "frames")
# "show": her floor show in the jungle (an npc anim loops one strip): the chest bang, then the dance
show = [Image.open(OUT / f"dr_monkey_{n}.png") for n in ("chest_bang", "dance")]
st = Image.new("RGBA", (sum(x.width for x in show), FH))
st.paste(show[0], (0, 0))
st.paste(show[1], (show[0].width, 0))
st.save(OUT / "dr_monkey_show.png")
# "chest_punch": CHEST BEAT, she beats her chest and then punches (Martin): the chest bang, then the punch
cp = [Image.open(OUT / f"dr_monkey_{n}.png") for n in ("chest_bang", "punch")]
st = Image.new("RGBA", (sum(x.width for x in cp), FH))
st.paste(cp[0], (0, 0))
st.paste(cp[1], (cp[0].width, 0))
st.save(OUT / "dr_monkey_chest_punch.png")

# the restraint chair for DIVERSITY DAY (chair_take1.jpg), 64 px tall like the cast, seat facing right
chair = defringe(shrink(Image.open(SRC / "chair_0.png"), 64.0 / Image.open(SRC / "chair_0.png").height))
c_rgb = Image.fromarray(np.ascontiguousarray(chair[..., :3]))
chair[..., :3] = np.asarray(c_rgb.quantize(colors=24, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB"))
chair[chair[..., 3] == 0, :3] = 0
Image.fromarray(chair, "RGBA").save(OUT / "dr_monkey_chair.png")
print("chair", chair.shape)
