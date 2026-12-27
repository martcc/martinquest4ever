# Sanjeev holding the torch: sources (2026-12-24)

Hi-res originals for `game4/assets/party/sanjeev_torch_anims.png` (24 frames, 96x100, same layout as
`sanjeev_anims.png`: 0-7 walk, 8-11 front idle, 12-15 crouch down, 16-23 crouch-walk) and
`sanjeev_torch_anchors.json` (per frame, where the game draws the flame: top of the rag head + 2 px).

## How they were made
1. `refs/` - Sanjeev's original Diffus-dressed sheets that his normal animations were cut from
   (from Handoff `2_project_files/party/work/`): san_wA_A, san_wB_A (walk), san_front_A (idle),
   san_cr_B (crouch down), san_cwA_A, san_cwB_A (crouch-walk). `torch_upright_white.jpg` = the nurse-office
   torch (nurse_torch/cut/torch_take2_cut.png) stood upright on white. `walkA_fig1_torchgrip.jpg` = one
   figure from the new walk sheet, used as the "hold it like this" reference for the short torch.
2. Diffus, Edit Image, Seedream 5.0 Pro, Adaptive, 1.5K, 84 credits a run: image 1 = original sheet,
   image 2 = torch (or the grip reference). "Keep image 1 exactly the same ... the only change: his free
   hand holds the unlit rag torch upright ... no flame". Idle, crouch and crouch-walk B were re-run with the
   grip reference because the first takes made the torch a floor-length staff.
3. `raw/NAME.png` - the full 2192x1072 renders, stitched 1:1 from four screenshots each (`raw/tiles/`,
   `stitch.py`, `grab.sh`). Picked takes: walkA, walkB, front_v2, crouch_v2, cwalkA, cwalkB_v2.
   front_v1 / crouch_v1 are the rejected long-torch takes, kept for reference.
4. `cut.py` - rembg isnet-general-use matte, 4 figures per sheet -> `cut/NAME_0..3.png` (soft alpha).
   The final birefnet re-cut on Brev should start from `raw/`.
5. `build.py` (plan in `plan.json`) - each figure is fitted to the matching ORIGINAL frame of
   sanjeev_anims.png (one scale per sheet, x shift per frame, feet on row 97), pixelated with pix.py's
   recipe and one shared 48-colour palette; the torch anchor is found in the hi-res cut.
6. Handoff tools: despeck, outliers, headblue. (A painted back D - dfix_local.py - was tried and dropped on
   Martín's word: the D is the one Diffus rendered.) `finalize.py` puts every sole on row 97.
7. `check_frames.py out/sanjeev_torch_anims.png 96 out/check.png` - every frame alpha 0/255, one piece,
   nothing touching the edge; looked at on magenta and green. `showcase.py` -> out/preview_*.
