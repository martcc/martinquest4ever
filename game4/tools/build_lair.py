"""The Goodwill's underground lair (the beat 'em up past the Titan fight, Martín 2026-12-28): its
background and the freight elevator that takes Martin down, from Diffus renders (Seedream 5.0 Pro,
Edit Image with the Goodwill's inside map as the style reference) kept full size in
assets/brawler/lair/source/:

  lair_bg_take1.png    the bunker under the store (the picture's lower 726 rows)
  lair_extend_take1..3 old: the bunker carried on in outpaint passes (tools/stitch_lair.py), retired
  lair_long_stitched_2026-12-29.png  old: those stitched together (repeated doors and mannequins)
  lair_pano_take1_raw.png  ONE continuous Nano Banana Pro edit of lair_bg_take1 at 8:1 (5856x704,
                       captured in screen tiles), Martín 2026-12-30: no mirroring, no stitching
  lair_long.png        that panorama with its two darker generation bands evened out, squeezed to the
                       old 6.7:1 so the stage keeps its length
                       -> assets/brawler/lair/bg_lair.png: shrunk to 150 rows like the store (shown 4x),
                          one continuous room ~3.1 screens long, ending at the red-lit workbench
  elevator_take1.png   the elevator, doors open, on white
                       -> rembg cut (isnet-general-use; elevator_take1_cut.png next to it), shrunk to
                          ELEV_H rows -> assets/brawler/lair/elevator.png (shown 4x)

Prints the elevator's door opening as fractions of the picture (brawler.json "exit"/"arrive" "doors").
Run from game4/:  python3 tools/build_lair.py
"""
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
D = ROOT / "assets" / "brawler" / "lair"
SRC = D / "source"
H = 150
ELEV_H = 84
COLORS = 64

# one continuous bunker (Martín 2026-12-30: no mirroring, no stitching): a single 8:1 panorama render
bg = Image.open(SRC / "lair_long.png").convert("RGB")
w = round(bg.width * H / bg.height)
long = bg.resize((w, H), Image.BOX).quantize(COLORS, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE).convert("RGB")
long.save(D / "bg_lair.png")
print("bg_lair.png", long.size, "(stage width %d)" % (long.width * 4))

src = SRC / "elevator_take1.png"
cut = SRC / "elevator_take1_cut.png"
if not cut.exists():
    from rembg import new_session, remove
    remove(Image.open(src).convert("RGB"), session=new_session("isnet-general-use")).save(cut)
a = np.asarray(Image.open(cut).convert("RGBA")).copy()
al = a[..., 3] >= 128
ys, xs = np.where(al)
a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
al = a[..., 3] >= 128
# the car's inside is dark and rembg can thin it: everything inside the outline is solid
from scipy import ndimage
al = ndimage.binary_fill_holes(al)
im = Image.fromarray(a[..., :3])
ew = round(a.shape[1] * ELEV_H / a.shape[0])
rgb = im.resize((ew, ELEV_H), Image.BOX)
m = np.asarray(Image.fromarray((al * 255).astype(np.uint8)).resize((ew, ELEV_H), Image.BOX)) >= 128
out = np.dstack([np.asarray(rgb), np.where(m, 255, 0).astype(np.uint8)])
out[~m] = 0
Image.fromarray(out, "RGBA").save(D / "elevator.png")
# the opening between the frame's posts, under the header: the dark-ish middle band
print("elevator.png", (ew, ELEV_H), "cut box", xs.min(), ys.min(), xs.max(), ys.max())
