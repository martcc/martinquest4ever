"""preview.py sheet.png anchors.json out.png : original (top) vs new (middle, anchor dot) vs new on dark, 3x"""
import sys, json
from PIL import Image, ImageDraw
s = Image.open(sys.argv[1]).convert('RGBA'); an = json.load(open(sys.argv[2]))
o = Image.open('C:/Users/marti/Documents/MartinQuest4Ever/assets/party/sanjeev_anims.png').convert('RGBA')
Z = 3; W = 96 * 12 * Z
out = Image.new('RGBA', (W, 100 * Z * 6), (0, 0, 0, 255))
for row in range(2):
    for j, (src, bg) in enumerate([(o, (255, 0, 255)), (s, (255, 0, 255)), (s, (30, 30, 40))]):
        crop = src.crop((row * 1152, 0, row * 1152 + 1152, 100))
        b = Image.new('RGBA', crop.size, bg + (255,)); b.alpha_composite(crop)
        b = b.resize((1152 * Z, 100 * Z), Image.NEAREST)
        if j == 1:
            d = ImageDraw.Draw(b)
            for k in range(12):
                x, y = an[str(row * 12 + k)]
                d.ellipse(((k * 96 + x) * Z - 4, y * Z - 4, (k * 96 + x) * Z + 4, y * Z + 4), fill=(255, 200, 0, 255))
        out.paste(b, (0, (row * 3 + j) * 100 * Z))
out.save(sys.argv[3])
