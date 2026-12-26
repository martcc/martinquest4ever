"""Martin's "McMaster's Pastors" T-shirt, hung on the wall of his room (martin_room).
Source: assets/gssm/source/tshirt/mcmasters_pastors_tshirt_photo.png (his photo) and the shirt mask cut
from it (GrabCut, ..._mask.png, kept with the original for the final polish pass).
Makes martin_tshirt.png (the wall decal, drawn 1 texture px per world px so the print stays
readable, with two pins at the shoulders) and martin_tshirt_big.png (the close-up when you look at it)."""
from PIL import Image, ImageDraw
src = Image.open("assets/gssm/source/tshirt/mcmasters_pastors_tshirt_photo.png").convert("RGB")
mask = Image.open("assets/gssm/source/tshirt/mcmasters_pastors_tshirt_mask.png").convert("L")
mask = mask.point(lambda v: 255 if v >= 128 else 0)
box = mask.getbbox()
rgb, m = src.crop(box), mask.crop(box)
# lift the shirt to a clean white and the print to a crisp ink, so it reads in the game
PRINT = (520, 555, 895, 950)   # the print on the photo; outside it everything is fabric (no hem shadows)
def clean(im):
    px = im.load()
    sx, sy = rgb.width / im.width, rgb.height / im.height
    for y in range(im.height):
        for x in range(im.width):
            r, g, b = px[x, y]
            v = (r + g + b) / 3
            ox, oy = box[0] + x * sx, box[1] + y * sy
            inside = PRINT[0] <= ox <= PRINT[2] and PRINT[1] <= oy <= PRINT[3]
            if not inside:
                v = max(v, 190)
            if v > 150:           # fabric: white with a faint shade from its folds
                k = min(1.0, (v - 150) / 60)
                c = int(196 + 36 * k)   # off-white, to sit with the room's light
                px[x, y] = (c, c, min(255, c + 2))
            else:                 # print: navy ink
                k = max(0.0, v / 150)
                px[x, y] = (int(26 + 30 * k), int(28 + 30 * k), int(48 + 40 * k))
    return im
def out(w, path, pins):
    h = round(rgb.height * w / rgb.width)
    im = clean(rgb.resize((w, h), Image.LANCZOS)).convert("RGBA")
    a = m.resize((w, h), Image.LANCZOS).point(lambda v: 255 if v >= 128 else 0)
    im.putalpha(a)
    if pins:
        d = ImageDraw.Draw(im)
        for fx in (0.34, 0.80):   # pinned at the shoulders
            x, y = int(w * fx), int(h * 0.105)
            d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=(190, 40, 40, 255), outline=(90, 15, 15, 255))
    im.save(path)
    print(path, im.size)
out(156, "assets/gssm/martin_tshirt.png", True)
out(470, "assets/gssm/martin_tshirt_big.png", False)
