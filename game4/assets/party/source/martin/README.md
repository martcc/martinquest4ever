# Martín's sources

Diffus, Seedream 5.0 Pro, Edit Image (portrait 1:1, sheets 16:9). Image 1 was `martin_ref.png` (the full-body
reference Martín sent, Dec 27 2026), image 2 `martin_ref_face.png` (its face enlarged 3x).

Every render is kept here untouched, full-res and unpixelated, before any background removal:

- `portrait_take1.png`, `portrait_take2.png` (take 2 is the one in the game)
- `walk_sheet.png` (used): 8 frames from a Diffus video (Seedance 2.5, image to video, start frame
  `video_start_frame.png`, camera tracking him walking right), at 0.94 s + 0.22 s steps: one full cycle,
  both legs taking a step. `walk_take1/2/3.png`: Diffus sheets that kept stepping with the same foot (not used)
- `idle_sheet.png` (used) / `idle_take1.png`: 4-frame front idle
- `crouch_sheet.png` (used) / `crouch_take2.png`: 4 frames going down, 4 crouch-walk
- `attack_sheet.png` (used) / `attack_take1.png`: SABER SLASH
- `cast_sheet.png` (used) / `cast_take1.png`: FIREBALL
- `hurt_sheet.png`: hit reaction
- `guard_sheet.png` (used) / `guard_take1.png`: ready, GUARD, cheer, victory pose
- `down_sheet.png` (used) / `down_take1.png`: knocked out (top row), getting back up (bottom row)

`*_cut.png` are the rembg (isnet-general-use) cut-outs at full size. `tools/build_martin.py` turns them into
`assets/party/martin_*.png` and `portraits/martin.png`. The final polish pass (birefnet re-cut on Brev, then
re-pixelate) starts from these files.

## Redone from Diffus videos (Seedance 2.5, image to video, 720p, 5 s)
- `crouch_walk_sheet.png` (used): 8 frames of small alternating shuffle steps, hands out in front, video
  20261227021310 from `crouch_walk2_start_frame.png`, at 1.2 + 0.3 s steps (two steps: the back leg swings
  through at 2.1 and again at 3.3; 3.6 s matches 1.2 s).
- `crouch_walk_take2.png`: high-stepping tiptoe sneak (legs read wrong, not used): 8 frames of a hunched tiptoe sneak with both hands held out in front (to match
  the others' crouch-walks), video 20261227020605 from the same start frame, at 1.35 1.6 2.3 2.5 2.75 3.05 3.35 3.55 s.
- `crouch_walk_take1.png`: the first redo, hands on his knees (not used): 8 frames of a sneaking half-crouch, from a video that starts on
  `crouch_video_start_frame.png` (crouch frame 3 on white), camera tracking him. Frames at 1.15 s + 0.3625 s steps,
  one full cycle (4.05 s matches 1.15 s). The old crouch-walk was the bottom row of `crouch_sheet.png`.
- `attack_sheet.png` (used): 6 frames of a saber draw and slash, from a static-camera video that starts on
  `video_start_frame.png`: 0.80 hand on hilt, 2.10 draws, 3.40 steps in overhead, 3.60 winds back,
  3.84 slash, 4.20 follow-through. Tiles are equal thirds, so the build keeps where he stands in each.
  `attack_take1/2.png`: earlier sheets where the saber barely moved (not used).
- dazed_take1.png (Nano Banana Pro, Edit Image, 16:9, 1K; martin_ref.png + martin_ref_face.png): coming to in the crater, hand on his head, looking round, side on -> cut/dazed_*.png (birefnet) -> tools/build_martin_dazed.py -> martin_dazed.png
