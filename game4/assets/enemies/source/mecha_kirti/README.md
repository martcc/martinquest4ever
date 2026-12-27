# Mecha Kirti (floor 3 boss), 2026-12-25

From Martin's token (kept private, not in the repo). Diffus, Nano Banana Pro, Edit Image, 16:9, 1K, the token
as image 1. 1376x768 originals:
- `cannon_take1.png`: idle, aim (barrel glowing), fire, smoke. `cannon_take2_unused.png` is the spare.
- `move_hurt_take2.png`: rolling x2, hit (sparks), down (cracked, smoking). `move_hurt_take1_unused.png` spare.
- `cut.py` cuts them (rembg isnet-general-use) into `cut/`; `tools/build_mecha_kirti.py` makes the strips.
  rembg drops the muzzle fire, so the build draws a pixel fireball on the FIRE frame.
