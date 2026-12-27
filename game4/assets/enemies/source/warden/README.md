# The Warden, 2026-12-27

Martín's reference: `reference.png` (silver feathered plate armour, beaked helmet, purple cape).
Diffus, Nano Banana Pro, Edit Image, 16:9, 1K, the reference as image 1. 1376x768 originals:
- `idle_take2.png`: 4-frame breathing idle (pose 1 used, mirrored; he faced left). `idle_take1_unused.png` spare.
- `walk2_take2.png`: contact / passing / contact / passing stride. `walk2_take1_unused.png` (cartoon) and
  `walk1_take1_unused.png` (8 frames, a shuffle: Martín asked for a real stride) are unused.
- `slash1h_take1.png`: one-handed, effortless slash (Martín's note on the first, two-handed one):
  sword on the shoulder, cut at chest height, follow-through, lowered. `slash1h_take2_unused.png` spare;
  `slash2h_*` are the first two-handed takes, unused (`split34_2h_unused.py` split them).
- `cut.py` cuts a sheet with rembg birefnet-general into `cut/` (full-res, hard alpha, one file per figure).
- `split_slash.py` pulls the joined slash poses apart; `walk_sword.py` puts the sword into the passing poses.
- `tools/build_warden.py` makes `assets/enemies/warden_{idle,walk,slash}.png` (176x130 frames, 84 px tall).
