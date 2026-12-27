# Goblin (nurse's office rest scene thief): sources (2026-12-24)

Game files: game4/assets/gssm/source/goblin/ on branch claude/project-thread-nwnyc9
(rummage_1..3.png, startled.png, run_1..4.png). Full-res RGBA cutouts, NOT pixelated; pixelation and in-game
scale happen later, in the cloud.

Reference: `ref/goblin_reference_from_martin.png` (Martin's picture: green skin, wavy teal-green shoulder-length
hair, red lipstick, purple crew-neck tee, dark jeans).

## Raw renders (untouched apart from stitching; keep for the final birefnet re-cut on Brev)
Diffus > Create Image > **Edit Image**, model **Seedream 5.5**, 16:9, 2K (renders are 2816x1584), 1 image each,
Martin's reference attached as the only input image. Credit bar went 16384 -> 16576 / 50000 (192 credits for
the three renders).
Pulled out by showing each render 1:1 in a full-window overlay and stitching 1568x726 screenshot tiles
(`tools/stitch.py`; overlap differences 0.2-1.8, i.e. JPEG noise only). Tiles are kept in `raw/tiles/`.

- `raw/sheet1_rummage_startled.png` (2816x1584): 3 crouched rummaging poses + 1 startled jump.
- `raw/sheet2_run.png` (2816x1452, bottom 132 px of plain floor not grabbed): 4 run-cycle frames.
- `raw/sheet3_startled_crop.png` (1568x1504, = x 400-1968, y 80-1584 of the 2816x1584 render): the middle of
  4 startled variations (only the picked figure and its neighbours were grabbed).

Prompts (the shared start of each, then the poses):
> Photorealistic character turnaround sheet of the EXACT same woman from the reference image: same face, green
> skin, wavy teal-green shoulder-length hair, red lipstick, plain purple crew-neck short-sleeve t-shirt, dark blue
> skinny jeans, add plain dark sneakers. Pure plain white studio background, soft even studio light, no shadows on
> the floor, no floor line, no text. Four full-body figures side by side in one row, evenly spaced with wide white
> gaps so they do not touch, all the same size and same camera distance, whole body in frame from hair to feet.
> All four seen exactly from the SIDE in profile, facing RIGHT.

1. sheet1: Figure 1 crouched rummaging in an open bag at knee height, both hands inside; Figure 2 same crouch, one
   hand lifting something out; Figure 3 same crouch, digging deeper, head lowered; Figure 4 startled, small jump,
   head turned looking back over the shoulder, eyes wide, mouth open, hands up.
2. sheet2 ("running animation sprite sheet"): running fast to the RIGHT, leaning forward, hair flying back,
   clutching a small stolen bag under one arm; frames = contact, passing, flight, passing; arms opposite to legs.
3. sheet3: four variations of one moment: she was crouched stealing and someone shouted behind her; startled
   small jump, knees bent, body in profile facing RIGHT, head and shoulders twisted to look BACK toward the left,
   eyes wide, mouth open in a gasp, hands raised near the chest.

## Picks
- rummage_1..3 = sheet1 figures 1-3 (a small hands-in-the-bag loop: 1 -> 2 -> 3 -> 2). The bag is part of the
  cut (her hands are inside it).
- startled = sheet3 figure 2 (sheet3 reads better as "looking back" than sheet1 figure 4; sheet1 figure 4 is
  kept as `cut/sheet1_rummage_startled_3.png` if an alternative is wanted).
- run_1..4 = sheet2 figures 1-4 in order. Note: the run sheet's sneakers are black and the bag under her arm is a
  small black one, while the rummage sheet has navy sneakers and a grey-green canvas bag. At sprite size this
  barely shows.

## Cut (`tools/cut.py`, then `tools/finalize.py`)
- rembg isnet-general-use matte of each whole sheet (`cut/_<sheet>_matte.png`); figures found as the biggest
  matte groups left to right.
- Edge band: alpha re-measured from colour against the local background grey (only lowered), colours un-mixed
  from the background and capped at the colour just inside, faint alpha < 0.3 (floor shadow) dropped, specks
  removed. White sneaker soles: the matte bit notches into them, so near solid bright pixels small gaps are
  closed and holes filled.
- Per-figure cuts: `cut/<sheet>_<i>.png` (sheet scale, full res).
- `finalize.py` brings all frames to ONE camera scale (the run sheet's; yardstick = T-shirt area on the upright
  poses: sheet1 x0.730, sheet3 x0.806, run x1.0, premultiplied Lanczos, downscale only) and puts each animation
  on a shared canvas: feet keep the sheet's floor line (the flight frame stays raised), frames lined up on the
  shirt's centre x. Results in `final/` = the files in the repo:
  rummage 494x596, startled 411x993, run 748x1011.
- Checks: `tools/check.py` -> `check/_all.png` (every frame over dark, light, blue) and `check/_zoom_*.png`
  (2x hair zooms; `_zoom_feet.png` for soles). No light rim: rim pixels lighter than 200 are 0-7 per frame and
  sit on the white soles.

## Final polish pass (later)
Re-cut the three raw sheets with birefnet in the one batched Brev session at the end, re-run finalize, then pixelate.
