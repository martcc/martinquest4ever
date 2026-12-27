"""fireball_boom.wav: Sanjeev's fireball blowing up in the nurse's office. Built from real CC0 recordings:
rubberduck's "25 CC0 bang / firework SFX" (https://opengameart.org/content/25-cc0-bang-firework-sfx).
Usage: python build_fireball.py <folder with the unzipped pack> <game4 folder>"""
import sys, os, shutil
sys.path.insert(0, os.path.dirname(__file__))
import mix
if not os.path.exists(mix.FF):
    mix.FF = shutil.which("ffmpeg") or "ffmpeg"
from mix import *

PACK, GAME4 = sys.argv[1], sys.argv[2]
s = lambda name, a=0.0, d=None: load(os.path.join(PACK, name), a, d)
ref = load(os.path.join(GAME4, "assets", "sfx", "heavy_impact.wav"))

x = zeros(3.2)
# The crack of the blast: a real cannon shot, a little lower so it's bigger than a gun.
place(x, fade(pitch(s("cannon_01.ogg"), 0.8), 0.001, 0.3), 0.0, 1.0)
# Weight underneath: a firework bang dropped an octave and filtered to a chest thump.
place(x, fade(lp(pitch(s("bang_03.ogg"), 0.5), 220), 0.002, 0.5), 0.0, 1.1)
# A second, darker bang layered in a hair later so the blast has a body, not a single click.
place(x, fade(lp(pitch(s("bang_09.ogg"), 0.65), 1800), 0.002, 0.4), 0.025, 0.6)
# Burning debris: firework crackle, muffled, fading out over a second and a half.
cr = lp(hp(s("fw_loop.ogg", 2.0, 2.0), 300), 3500)
cr = cr * np.linspace(1, 0, len(cr)) ** 2
place(x, fade(cr, 0.15, 0.3), 0.18, 0.35)
x = drive(x, 1.6)
# The room: a small hard-walled office, so a short bright slap rather than a hall.
x = reverb(x, rt=0.9, wet=0.22, pre=0.008, dark=4500, seed=11)[:int(3.2 * R)]
x = fade(match(x, ref, win=0.3, db=0.0), 0.0005, 0.6)
save(os.path.join(GAME4, "assets", "sfx", "fireball_boom.wav"), limit(x))
print("ok")
