"""Stitch 4 Diffus screenshot tiles (1568x726 each, shown 1:1) into the full 2192x1072 render.
Tiles: 0=(0,0) 1=(624,0) 2=(0,346) 3=(624,346). The mouse cursor sat at about (1250-1268, 680-702)
in every tile, on plain white: that box is painted from the next tile or with white.
python stitch.py raw/tiles/<name> raw/<name>.png"""
import sys
from PIL import Image
pre, out = sys.argv[1], sys.argv[2]
W, H = 2192, 1072
offs = [(0, 0), (624, 0), (0, 346), (624, 346)]
canvas = Image.new('RGB', (W, H), 'white')
# paste in reverse so tile 0 wins its own area; then fix cursor boxes by taking pixels from a tile that covers them elsewhere
tiles = [Image.open(f'{pre}_t{i}.jpg').convert('RGB') for i in range(4)]
for i in (3, 2, 1, 0):
    t = tiles[i].copy()
    # blank the cursor box in this tile so another tile (pasted earlier) shows through
    ox, oy = offs[i]
    canvas_crop = canvas.crop((ox + 1240, oy + 672, ox + 1276, oy + 710))
    t.paste(canvas_crop, (1240, 672))
    canvas.paste(t, (ox, oy))
canvas.save(out)
