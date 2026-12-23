# pix_arrow_angles.py cut.png out_strip.png : the arrow pixelated separately at each flight angle,
# so it never gets rotated in game (rotating pixel art breaks its lines). Angles -24..+24 deg in
# 3 deg steps (positive = pointing down-right, like Godot), one 40x24 cell each, arrow centred.
import os, sys, subprocess, numpy as np
from PIL import Image
here = os.path.dirname(os.path.abspath(__file__))
cut = Image.open(sys.argv[1]).convert('RGBA'); cut = cut.crop(cut.getbbox())
pad = Image.new('RGBA', (cut.width, cut.width), (0, 0, 0, 0))
pad.alpha_composite(cut, (0, (cut.width - cut.height) // 2))
CW, CH = 40, 24
angles = list(range(-24, 25, 3))
strip = Image.new('RGBA', (CW * len(angles), CH))
for k, a in enumerate(angles):
    r = pad.rotate(-a, resample=Image.BICUBIC)
    A = np.array(r)[..., 3]; A = np.where(A > 127, 255, 0).astype(np.uint8)
    r.putalpha(Image.fromarray(A))
    tmp = os.path.join(here, '_rot.png'); r.save(tmp)
    # bbox of the rotated arrow, so the pixel length along the arrow stays 34
    bb = r.getbbox(); wfull = bb[2] - bb[0]
    L = max(1, round(34 * wfull / cut.width))
    subprocess.run([sys.executable, os.path.join(here, 'pix_arrow.py'), tmp, os.path.join(here, '_px.png'), str(L), '60'], check=True, env=dict(os.environ, NC='32'), capture_output=True)
    p = Image.open(os.path.join(here, '_px.png'))
    strip.alpha_composite(p, (k * CW + (CW - p.width) // 2, (CH - p.height) // 2))
strip.save(sys.argv[2]); print('angles', angles, strip.size)
