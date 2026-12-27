# The mother goblin's treasure pile, 2026-12-25

- `treasure_take1.png`: the Diffus render, untouched (Seedream 5.0 Pro, Text to Image, 16:9, 2048 x 1152,
  grabbed at full size in tiles from the browser). Silver coins, corked red potions, green slime and blood,
  her spiked iron crown on top, on white. The other take of the same run was not used.
- `treasure_cut.png`: the same at full res with the background removed (rembg isnet-general-use).
- `tools/build_treasure_pile.py` pixelates the cut into `assets/fx/treasure_pile.png` (130 art px wide,
  64 colours, alpha 0/255, dark outline). battle.gd `_explode_into_treasure` grows it up from the floor
  where she stood, with little bits of it raining down.

Crown shrunk (Martín: way too big, make it the size it was on her head):
- `tools/shrink_treasure_crown.py` takes the crown off the cut and fills where it stood with coins from further down
  the heap -> `treasure_cut_no_crown.png`; the crown it took off, full res -> `treasure_crown_cut.png`.
- build_treasure_pile.py now pixelates the crownless heap and sets a hand-drawn 14 px crown on top (her head is ~18 px
  wide on her sprite; a 14 px shrink of the render was mush).
