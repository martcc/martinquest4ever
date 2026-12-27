# Martín's sources

Diffus, Seedream 5.0 Pro, Edit Image (portrait 1:1, sheets 16:9). Image 1 was `martin_ref.png` (the full-body
reference Martín sent, Dec 27 2026), image 2 `martin_ref_face.png` (its face enlarged 3x).

Every render is kept here untouched, full-res and unpixelated, before any background removal:

- `portrait_take1.png`, `portrait_take2.png` (take 2 is the one in the game)
- `walk_sheet.png` (used) / `walk_take2.png`: 8-frame walk, side view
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
