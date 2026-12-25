# GRAVITY WELL (Sanjeev's spell), 2026-12-25

- `diffus_gravity_well_take1.png`: the Diffus render, untouched (Seedream 5.0 Pro, Text to Image, 16:9,
  2048 x 1152; grabbed at full size in tiles from the browser). Four frames in a row on black:
  ring appears, rune ring with streaks, impact (vortex, columns slamming down, cracks), fading ring.
  The other take of the same run was not used.
- `cut/frame0-3.png`: each frame at full res (512 x 700) with the black background removed (alpha from
  brightness, colour un-premultiplied). Ring centre on row 467. These are the originals to re-cut from in
  the final polish pass.
- `cut_and_pix.py`: makes `cut/` and the game strip `assets/fx/fx_gravity_well.png` (4 frames of 96 x 132,
  alpha 0/255 only, 32 colours, ring centre on row 88).
- `make_icons.py`: the move icon `assets/icons/gravity_well_*.png`, the PINNED status icon
  `assets/icons/pin_*.png` and `assets/fx/icon_pin.png`, from the cut frames.

Prompt: A 4-frame animation sheet of one magic spell effect, the four frames side by side in one row, evenly
spaced, same size, same camera, nothing overlapping: a GRAVITY WELL spell, a glowing purple and violet magic
ring lying flat on the ground seen from a low three-quarter side view (a wide flat ellipse), with crushing
violet gravity streaks and bands pressing straight down into it from above. Frame 1: a thin faint violet ring
just appearing, a few streaks starting. Frame 2: the ring grows wider and brighter, glowing runes around its
rim, purple streaks falling down into it. Frame 3: full impact, the ring at its widest and brightest with a
deep dark purple vortex in its centre, heavy violet energy columns slamming down into it, small rocks and
dust pressed flat, cracks of light. Frame 4: the ring fading and thinning out, last wisps sinking into the
ground. Vivid magenta, purple and violet glow with white hot highlights, clean shapes, game VFX concept art,
pure solid black background, no ground texture, no characters, no text, no labels.

## Move icon (2026-12-25, second pass)

- `diffus_gravity_well_icon.png`: Diffus render (Seedream 5.0 Pro, Text to Image, 1:1, 1024 x 1024) of a
  gravity orb on white, the same kind of source as the Firebolt and Crackle icons (`assets/icons/source/sheets/`).
- `cut_icon.py`: white cut to `cut/icon_cut.png`, then the item-icon pixelation to
  `assets/icons/gravity_well_{16,24,32,64}.png` (replaces the ones `make_icons.py` made from the impact frame).

Prompt: A single magic gravity orb, centred, filling about half the picture: a small pitch black sphere like a
tiny black hole, wrapped in a bright glowing magenta and violet ring tilted like a planet ring, with a few violet
energy streaks curving inward into it. Vivid purple glow with white hot highlights, crisp clean shapes, readable
silhouette, like a fantasy game spell icon rendered as a photorealistic studio product photo. Plain pure white
background, soft even light, no shadow, no text, nothing else in the picture.
