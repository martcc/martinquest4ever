"""Builds the game-over portraits: each party member exaggeratedly beaten up (two black eyes, one
swollen shut, a gushing bloody nose, a split lip, a cut on the forehead bleeding down, bruised
cheeks), then pixelated like the rest of the portraits. Writes
assets/party/portraits/<id>_beat.png (320x320, alpha 0 or 255).
Run from game4/: python3 tools/build_beatup_portraits.py"""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

# landmarks in portrait px: eyes (left, right), nose tip, mouth, forehead, cheeks (left, right), chin
FACES = {
    "joseph": {"eyes": [(96, 106), (132, 103)], "nose": (116, 130), "mouth": (112, 147),
               "brow": (106, 84), "cheeks": [(86, 128), (146, 124)], "chin": (114, 170)},
    "sanjeev": {"eyes": [(86, 116), (134, 113)], "nose": (118, 146), "mouth": (118, 161),
                "brow": (112, 90), "cheeks": [(86, 142), (150, 138)], "chin": (118, 184)},
    "ben": {"eyes": [(100, 114), (137, 110)], "nose": (122, 137), "mouth": (120, 154),
            "brow": (116, 88), "cheeks": [(96, 136), (152, 130)], "chin": (122, 180)},
}
BLOCK = 5
COLORS = 40


def blob(shape, cx, cy, rx, ry, rng, rough=0.35):
    """A lumpy ellipse mask (float 0..1) with a noisy edge, so bruises don't look like stickers."""
    h, w = shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    ang = np.arctan2(yy - cy, xx - cx)
    wob = np.zeros_like(ang)
    for k in range(2, 7):
        wob += rng.uniform(-1, 1) * np.cos(k * ang + rng.uniform(0, 6.3)) / k
    r = np.sqrt(((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2) / (1 + rough * wob)
    return np.clip(1.3 - r, 0, 1).clip(0, 1) ** 0.7


def tint(a, m, color, strength):
    """Multiply-tint the pixels under mask m toward a bruise colour, keeping the face shading."""
    c = np.array(color, np.float32) / 255.0
    lum = a[:, :, :3].mean(axis=2, keepdims=True) / 255.0
    target = np.clip(lum * 1.6, 0.15, 1.0) * c * 255
    k = (m * strength)[:, :, None]
    a[:, :, :3] = a[:, :, :3] * (1 - k) + target * k


def paint(a, m, color, strength=1.0):
    k = (np.clip(m, 0, 1) * strength)[:, :, None]
    a[:, :, :3] = a[:, :, :3] * (1 - k) + np.array(color, np.float32) * k


def beat(id_):
    f = FACES[id_]
    rng = np.random.default_rng(sum(map(ord, id_)))
    src = Image.open(f"assets/party/portraits/{id_}.png").convert("RGBA")
    mask = np.array(src)[:, :, 3] > 127
    a = np.array(src).astype(np.float32)
    sh = a.shape[:2]
    # roughed-up, pale, dirty skin
    g = a[:, :, :3].mean(axis=2, keepdims=True)
    a[:, :, :3] = a[:, :, :3] * 0.75 + g * 0.25
    # huge black eyes: yellow-green rim, purple ring, near-black centre
    (lx, ly), (rx_, ry_) = f["eyes"]
    for (x, y), big in (((lx, ly), 1.0), ((rx_, ry_), 1.25)):
        tint(a, blob(sh, x, y + 2, 30 * big, 24 * big, rng), (170, 175, 60), 0.55)
        tint(a, blob(sh, x, y + 1, 23 * big, 18 * big, rng), (110, 40, 130), 0.95)
        tint(a, blob(sh, x, y, 14 * big, 11 * big, rng), (50, 10, 55), 1.0)
    # right eye swollen shut: a shiny puffed lid and a thin slit
    lid = blob(sh, rx_, ry_ - 1, 17, 14, rng, 0.15)
    paint(a, lid, (135, 70, 130), 0.9)
    paint(a, blob(sh, rx_ - 4, ry_ - 6, 6, 4, rng, 0.1), (200, 150, 190), 0.8)
    paint(a, blob(sh, rx_, ry_ + 2, 13, 1.8, rng, 0.05), (20, 0, 15), 1.0)
    # bruised, swollen cheeks and jaw
    for (x, y) in f["cheeks"]:
        tint(a, blob(sh, x, y, 20, 16, rng), (120, 50, 120), 0.75)
    (cx, cy) = f["chin"]
    tint(a, blob(sh, cx - 18, cy - 6, 16, 12, rng), (100, 60, 120), 0.6)
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    red, dark = (190, 0, 0, 255), (110, 0, 0, 255)
    # big gash across the forehead, one stream running down the side of the face
    (bx, by) = f["brow"]
    d.line([bx - 20, by - 6, bx + 14, by + 6], fill=dark, width=7)
    d.line([bx - 18, by - 6, bx + 12, by + 4], fill=red, width=4)
    x0 = bx - 18
    d.line([x0, by - 4, x0 - 4, by + 30, x0 - 6, by + 62], fill=red, width=5)
    d.ellipse([x0 - 11, by + 58, x0 - 1, by + 68], fill=red)
    # broken, gushing nose: two thick streams over the mouth and down the chin
    (nx, ny), (mx, my) = f["nose"], f["mouth"]
    d.ellipse([nx - 9, ny - 1, nx + 9, ny + 8], fill=dark)
    for dx in (-5, 5):
        d.line([nx + dx, ny + 4, mx + dx, my, cx + dx * 1.3, cy + 4], fill=red, width=7)
    for dx, ln in ((-8, 26), (7, 40)):
        d.line([cx + dx, cy, cx + dx, cy + ln], fill=red, width=5)
        d.ellipse([cx + dx - 5, cy + ln - 3, cx + dx + 5, cy + ln + 6], fill=red)
    # split, fat lip with a missing-tooth gap
    d.ellipse([mx - 16, my - 4, mx + 16, my + 9], fill=(165, 35, 50, 255))
    d.rectangle([mx - 3, my, mx + 3, my + 4], fill=(15, 0, 0, 255))
    # cut on the cheek
    (kx, ky) = f["cheeks"][1]
    d.line([kx - 8, ky - 7, kx + 8, ky + 5], fill=dark, width=5)
    # a few splatters on the clothes
    for _ in range(10):
        px_ = rng.normal(nx, 35)
        py_ = rng.uniform(cy + 20, 300)
        r = rng.uniform(2.5, 5)
        d.ellipse([px_ - r, py_ - r, px_ + r, py_ + r], fill=red)
    a = np.array(im).astype(np.float32)
    # dirt/grime speckle
    noise = rng.normal(0, 6, a.shape[:2])[:, :, None]
    a[:, :, :3] += noise
    out = np.clip(a, 0, 255).astype(np.uint8)
    out[:, :, 3] = np.where(mask, 255, 0)
    im = Image.fromarray(out)
    # pixelate chunkier than the normal portraits, with a reduced palette
    small = im.resize((320 // BLOCK, 320 // BLOCK), Image.BOX)
    al = np.array(small)[:, :, 3] > 127
    rgb = small.convert("RGB").quantize(COLORS, method=Image.MEDIANCUT).convert("RGB")
    o = np.dstack([np.array(rgb), np.where(al, 255, 0).astype(np.uint8)])
    o[~al] = 0
    big = Image.fromarray(o).resize((320, 320), Image.NEAREST)
    big.save(f"assets/party/portraits/{id_}_beat.png")


for k in FACES:
    beat(k)
print("ok")
