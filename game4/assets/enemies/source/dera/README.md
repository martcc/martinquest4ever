# Dera (pickle room enemy), 2026-12-25

Joseph's pissed-off roommate, soaked in pickle brine, with a giant gold L chain (Martin). Their token stays
private (not in the repo): these renders were made from it on Diffus (Nano Banana Pro, Edit Image, 1K).

- `take1_original_768.png`, `take2_original_768.png`: the design renders (9:16, their token's face as the
  reference). Take 1 is the design; `take*_cut_768.png` are rembg isnet-general-use cuts.
- Fight sheets (16:9, the design render and a face crop of it as references; 1376x768 originals):
  `punch_take1.png` (stance, wind-up, punch, follow-through), `throw_take1.png` (jar, pickle up, throw; its 4th
  pose faced away), `walk_take1.png`, `hurt_down_take2.png` (flinch, stagger, sitting, slumped). `*_unused` and
  `hurt_down_take1.png` are the spare takes.
- `cut.py` (from dr_monkey): rembg cut and per-figure split into `cut/`.
- `tools/build_dera.py` makes `assets/enemies/dera_*.png` (128x100 frames, 72 px tall, 40 colours, alpha 0/255).
- `arms_take2.png`: standing with their arms crossed (Martin's Dera scene), pose 1 used; `arms_take1_unused.png` the spare.
