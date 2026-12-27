"""showcase.py : preview for Martín - old sheet vs new torch sheet (with the game's flame drawn at each anchor), 3x, plus GIFs"""
import json
from PIL import Image, ImageDraw
G = 'C:/Users/marti/Documents/MartinQuest4Ever/assets/party/'
o = Image.open(G + 'sanjeev_anims.png').convert('RGBA')
s = Image.open('out/sanjeev_torch_anims.png').convert('RGBA')
an = json.load(open('out/sanjeev_torch_anchors.json'))
fl = Image.open(G + 'torch_flame.png').convert('RGBA'); fw = fl.width // 6
Z = 3
def frame(src, k, flame, bg):
    b = Image.new('RGBA', (96, 100), bg); b.alpha_composite(src.crop((k * 96, 0, k * 96 + 96, 100)))
    if flame:
        x, y = an[str(k)]; f = fl.crop(((k % 6) * fw, 0, (k % 6) * fw + fw, fl.height))
        b.alpha_composite(f, (int(round(x - fw / 2)), int(round(y - fl.height + 2))))
    return b
groups = [('walk', range(0, 8)), ('idle', range(8, 12)), ('crouch down', range(12, 16)), ('crouch-walk', range(16, 24))]
W = 8 * 96 * Z; out = Image.new('RGBA', (W, len(groups) * 2 * 100 * Z + len(groups) * 24), (20, 20, 26, 255))
d = ImageDraw.Draw(out); y = 0
for name, fr in groups:
    d.text((6, y + 6), name + '  (top: old, bottom: new with torch)', fill=(230, 230, 230, 255)); y += 24
    for row, (src, flame) in enumerate([(o, False), (s, True)]):
        for i, k in enumerate(fr):
            out.paste(frame(src, k, flame, (58, 52, 64, 255)).resize((96 * Z, 100 * Z), Image.NEAREST), (i * 96 * Z, y))
        y += 100 * Z
out.save('out/preview_sheet.png')
for name, fr, ms in [('walk', range(0, 8), 110), ('idle', range(8, 12), 250), ('crouch', range(12, 16), 140), ('crouchwalk', range(16, 24), 130)]:
    ims = [frame(s, k, True, (58, 52, 64, 255)).resize((96 * 4, 100 * 4), Image.NEAREST).convert('RGB') for k in fr]
    ims[0].save(f'out/preview_{name}.gif', save_all=True, append_images=ims[1:], duration=ms, loop=0)
print(out.size)
