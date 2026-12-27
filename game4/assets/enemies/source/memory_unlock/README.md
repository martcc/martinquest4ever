# Memory Unlock and the Warden's cuts (the gym, Chapter 1 ending)

Diffus, Nano Banana Pro, Edit Image, 16:9, 1K. Reference for each: `<who>_ref.jpg` (portrait + upscaled stand sprite).
`cut.py` (birefnet-general) makes the full-res transparent figures in `cut/` (kept for the final polish pass).

- `mabel_take1.png`, `kevius_take1.png` (`_nolabels`: the text under the poses whited out): on the knees
  arched back, clutching the head, lying on the floor, getting up on one knee
  -> `tools/build_memory_unlock.py` -> `<who>_kneel/_collapse/_getup.png`
- `mabel_cut_take1.png`, `kevius_cut_take1.png`: a "stage death" (the safety filter blocks anything with a
  cut or blood): hand flies to the neck, both hands on it, staggering, slumped on the knees, lying on the side
  -> `tools/build_bleed.py` (paints the blood at pixel size) -> `<who>_bleed.png`, `<who>_dead.png`, `blood_pool.png`
