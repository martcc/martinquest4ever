"""Ben and Joseph asleep in Bunn's inn beds, seen from the foot of the bed (Martin: their lying-down
animations are sideways). From the Diffus takes in this folder: crop the
pillow and the sleeper down to the top of the quilt, scale so the pillow fills the bed between its posts
(19 bg px = 76 screen px = 28 px at the party's 2.75 scale, so the faces get the party's finer pixels),
warm it to the room's lamplight, quantize, alpha 0/255. The crop lies inside the bed (pillow, sheets,
headboard), so the only backdrop in it is the render's headboard round the top of the pillow: those
pixels are cleared, and the rest is drawn opaque over the room's bed. Breathing: frames 0,1,2,1 -- the chest
and hands rise 1 px, then the shoulders too. The quilt in the room background covers the rest.
Writes assets/gssm/bunn_sleep_<who>.png (4-frame strips) and prints where each goes (bg px)."""
import sys
from pathlib import Path
import numpy as np
from scipy import ndimage
from PIL import Image, ImageEnhance, ImageFilter

HERE = Path(__file__).parent
ROOT = HERE.parents[4]
BG = np.asarray(Image.open(ROOT / "assets/gssm/bg_bunn_room.png").convert("RGB")).astype(float)
# who: take, crop box (screenshot px), bed x0 in the room, bottom row (bg px), rows of chest, shoulders
SLEEPERS = {
    "ben": ("ben_sleep_take1.jpg", (552, 206, 1024, 446), 147),
    "joseph": ("joseph_sleep_take2.jpg", (540, 112, 1030, 440), 174),
}
W = 28            # the pillow, between the bed posts: 19 bg px drawn at the party scale 2.75
SCALE = 2.75
BOTTOM = 110      # just over the top edge of the quilt (it starts at 108)

for who, (take, box, x0) in SLEEPERS.items():
    src = Image.open(HERE / take).convert("RGB")
    crop = src.crop(box)                                     # inside the bed: pillow, sheets, headboard
    h = round(crop.height * W / crop.width)
    crop = ImageEnhance.Color(crop.filter(ImageFilter.UnsharpMask(4, 120, 2))).enhance(1.25)
    small = np.asarray(crop.resize((W, h), Image.BOX)).astype(float)
    alpha = np.full((h, W), 255, np.uint8)
    # the render's headboard showing round the top of the pillow: clear it, so the room's headboard shows
    board = np.median(np.concatenate([small[:3, :3], small[:3, -3:]]).reshape(-1, 3), axis=0)
    near = np.linalg.norm(small - board, axis=2) < 34
    near[int(h * 0.45):] = False
    lab, _ = ndimage.label(near)                      # only the patches joined to the top corners, not the face
    corner = {lab[0, i] for i in list(range(4)) + list(range(W - 4, W))} - {0}
    alpha[np.isin(lab, list(corner))] = 0
    # warm it to the room: the render's pillow white -> the room's pillow colour
    room_pillow = BG[104, x0 + 10]
    tint = room_pillow / np.percentile(small.reshape(-1, 3), 95, axis=0)
    small = np.clip(small * tint, 0, 255)
    img = Image.fromarray(small.astype(np.uint8), "RGB")
    rgb = img.convert("RGB").quantize(40, method=Image.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    base = np.dstack([np.asarray(rgb), alpha])
    # breathing
    frames = []
    chest = int(h * 0.62); shoulders = int(h * 0.48)
    for k in (0, 1, 2, 1):
        f = base.copy()
        if k >= 1:   # chest and hands up 1 px
            f[chest - 1:h - 1] = base[chest:h]; f[h - 1] = 0
        if k >= 2:   # and the shoulders
            f[shoulders - 1:chest - 1] = base[shoulders:chest]
        frames.append(f)
    strip = np.concatenate(frames, axis=1)
    Image.fromarray(strip, "RGBA").save(ROOT / f"assets/gssm/bunn_sleep_{who}.png")
    print(who, "frame", W, "x", h, "-> screen", (x0 + 2) * 4, BOTTOM * 4 - round(h * SCALE))
