# Icon sources (not used by the game; Godot skips this folder)

Kept so the icons can be re-cut from the originals in a final polish pass.

- `sheets/`: the six Diffus generations, untouched, as downloaded (1568x772). Every icon was cut from these.
- `cuts/`: each icon cut out of its sheet at full size, background removed, shadows and enclosed holes fixed. This is the last step before pixelation.
- `cuts_before_fixes/`: the same cuts before the shadow, hole, whistle and sword fixes.
- `tools/`: the scripts, in order: `icons.py` / `icons2.py` cut the sheets, `wh_cut.py` re-cuts the whistle, `fix_shadows.py` (uses `peel.py`) fixes shadows and holes, `icons3.py` pixelates the cuts into `assets/icons/*_{16,24,32,64}.png`.
