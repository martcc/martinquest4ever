# The mother goblin's treasure pile, 2026-12-25

- `treasure_take1.png`: the Diffus render, untouched (Seedream 5.0 Pro, Text to Image, 16:9, 2048 x 1152,
  grabbed at full size in tiles from the browser). Silver coins, corked red potions, green slime and blood,
  her spiked iron crown on top, on white. The other take of the same run was not used.
- `treasure_cut.png`: the same at full res with the background removed (rembg isnet-general-use).
- `tools/build_treasure_pile.py` pixelates the cut into `assets/fx/treasure_pile.png` (130 art px wide,
  64 colours, alpha 0/255, dark outline). battle.gd `_explode_into_treasure` grows it up from the floor
  where she stood, with little bits of it raining down.
