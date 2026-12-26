"""Icons for the spells Sanjeev's spirits grant (RISE FROM BONES, BEAMER BLOOD PACT, SPRING BREAK), made like
GRAVITY WELL's: a Diffus object on white (Seedream 5.0 Pro, Text to Image, 1:1, 1536 x 1536, kept here at the
768 px it was grabbed at), cut off the white, then the item-icon pixelation (1 px ink outline, 20 colours)
-> assets/icons/<name>_{16,24,32,64}.png. The full-res cuts are kept in cut/ for the final polish pass.

The cut joins two masks: rembg isnet for the solid object (bone and gold are too pale for a white cut alone)
and gravity_well's cut_white for the coloured glow around it. SPRING BREAK also keeps its steam cloud
(grey-white shading in the lower half), which neither mask finds.

    python cut_icons.py      (from this folder)
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from rembg import new_session, remove
from scipy import ndimage

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "gravity_well"))
import make_icons            # pixel()
from cut_icon import cut_white

# name: (glow lift: how much of the white-cut glow joins the object, keep the steam cloud)
SPELLS = {"rise_from_bones": (0.8, False), "blood_pact": (0.8, False), "spring_break": (1.8, True)}


def steam(rgb):
    h, w = rgb.shape[:2]
    lum = rgb.mean(2)
    sat = rgb.max(2).astype(int) - rgb.min(2)
    low = np.arange(h)[:, None] > h * 0.55
    m = (lum < 236) & (sat < 30) & low
    m = ndimage.binary_closing(ndimage.binary_opening(m, iterations=2), iterations=4)
    return ndimage.binary_fill_holes(m)


if __name__ == "__main__":
    (HERE / "cut").mkdir(exist_ok=True)
    session = new_session("isnet-general-use")
    for name, (lift, cloud) in SPELLS.items():
        im = Image.open(HERE / f"diffus_{name}_icon.png").convert("RGB")
        rgb = np.array(im)
        obj = np.array(remove(im, session=session))[..., 3]
        cut = cut_white(rgb)
        a = np.maximum(obj.astype(np.float32), cut[..., 3] * lift)
        solid = obj > 128
        if cloud:
            c = steam(rgb)
            a[c] = 255
            solid |= c
        cut[..., 3] = np.clip(a, 0, 255).astype(np.uint8)
        cut[solid, :3] = rgb[solid]          # the object keeps its true colour
        Image.fromarray(cut).save(HERE / "cut" / f"{name}_cut.png")
        for n in (16, 24, 32, 64):
            Image.fromarray(make_icons.pixel(cut, n)).save(make_icons.DST / f"{name}_{n}.png")
        print(name)
