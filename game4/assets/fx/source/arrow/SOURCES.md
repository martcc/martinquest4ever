# Ben's flying arrow (battle LONGBOW shot)

Game file: `assets/fx/fx_arrow.png` (34 x 5, one frame, faces right, drawn x2.75 like Ben).

- `diffus_arrow_broadhead.jpg`: the Diffus render it comes from (Seedream 5.0 Pro, Edit Image, 16:9,
  `assets/icons/source/cuts/arrow_cut.png` as image 1 so it matches the arrow item icon). Grabbed
  from the 2048x1152 result at 1568 px wide.
- `diffus_arrow_bullet_alt.jpg`: the other result of the same run (bullet tip), not used.
- `cut_broadhead.png`: full-size cut-out, alpha 0/255. Made with `cut_arrow.py` (difference from a
  fitted grey background; no rembg model needed on a flat studio grey).
- Pixelated with `NC=32 python pix_arrow.py cut_broadhead.png fx_arrow.png 34 60`
  (length 34 game px, alpha threshold 60, 32-colour palette, same colour boosts as tools/pix.py).

Prompt: The exact same arrow from image 1 (same light natural wooden shaft, same polished steel
broadhead tip, same three feather fletchings striped dark brown, tan and black, same nock), now shown
flying through the air in perfect side profile: perfectly horizontal, pointing right, the whole arrow
long and straight across the middle of the picture from left edge area to right edge area, fletching
at the left, steel tip at the right, sharp focus, no motion blur. Photorealistic studio product photo,
soft even light, plain flat light grey studio background, no shadow, no text.

## Update: angle strip and the nocked arrow

- The game uses `assets/fx/fx_arrow_angles.png` instead of one sprite: the cut-out pixelated
  separately at every flight angle, -24 to +24 degrees in 3 degree steps (17 cells of 40x24), with
  `python pix_arrow_angles.py cut_broadhead.png fx_arrow_angles.png` (calls pix_arrow.py, 34 px
  long, threshold 60, 32 colours). Rotating pixel art in game broke its lines, so it is never rotated.
- Ben's full-draw frame (frame 4 of `assets/party/ben_bow.png`) had a hand-drawn 1 px line arrow.
  It now holds the same arrow: `NC=32 python pix_arrow.py cut_broadhead.png nocked_30.png 30 60`,
  then `python nock_ben.py ben_bow_before_arrow.png nocked_30.png ben_bow.png` (removes the old line,
  puts the arrow on the shaft row 44 with the tip at x 77, bow grip drawn back in front).
  `ben_bow_before_arrow.png` is the strip before this change.
