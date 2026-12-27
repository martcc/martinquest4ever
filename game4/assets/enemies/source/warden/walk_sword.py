"""walk2_take2: the sword shows in his right hand in poses 1 and 3 but Diffus left it out of the passing
poses 2 and 4, so it would blink on and off. Pose 1's sword (the gold guard and the blade, measured in
the sheet) is copied onto poses 2 and 4 at their hand, which sits at the same height.
Rewrites cut/walk_1.png and cut/walk_3.png (grown to fit) and their boxes."""
import json
import numpy as np
from PIL import Image

full = np.array(Image.open("cut/walk_full.png"))
H, W = full.shape[:2]
Y, X = np.mgrid[0:H, 0:W]
rgb = full[..., :3].astype(int)
gold = (rgb[..., 0] - rgb[..., 2] > 45) & (rgb[..., 0] > 110)
guard = gold & (X >= 168) & (X <= 245) & (Y >= 405) & (Y <= 485) & (full[..., 3] > 0)
(x0, y0), (x1, y1) = (222, 462), (414, 650)   # blade from under the guard to the tip
t = np.clip(((X - x0) * (x1 - x0) + (Y - y0) * (y1 - y0)) / ((x1 - x0) ** 2 + (y1 - y0) ** 2), 0, 1)
dist = np.hypot(X - (x0 + t * (x1 - x0)), Y - (y0 + t * (y1 - y0)))
blade = (dist <= 6) & (full[..., 3] > 0) & (X >= 215)
sword = guard | blade
ys, xs = np.nonzero(sword)
patch = full[ys.min():ys.max() + 1, xs.min():xs.max() + 1].copy()
patch[~sword[ys.min():ys.max() + 1, xs.min():xs.max() + 1]] = 0
px, py = xs.min(), ys.min()
boxes = json.load(open("cut/walk_boxes.json"))
for k, (dx, dy) in ((1, (340, 3)), (3, (1010, 2))):
    fig = Image.open(f"cut/walk_{k}.png")
    b = boxes[k]
    sx, sy = px + dx, py + dy                     # patch in sheet coords
    nx0, ny0 = min(b[0], sx), min(b[1], sy)
    nx1, ny1 = max(b[2], sx + patch.shape[1]), max(b[3], sy + patch.shape[0])
    canvas = Image.new("RGBA", (nx1 - nx0, ny1 - ny0))
    canvas.alpha_composite(fig, (b[0] - nx0, b[1] - ny0))
    canvas.alpha_composite(Image.fromarray(patch), (sx - nx0, sy - ny0))
    canvas.save(f"cut/walk_{k}.png")
    boxes[k] = [int(v) for v in (nx0, ny0, nx1, ny1)]
json.dump(boxes, open("cut/walk_boxes.json", "w"))
print(boxes)
