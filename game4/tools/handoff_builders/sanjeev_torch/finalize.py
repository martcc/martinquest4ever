"""finalize.py : out/s3.png (after despeck, outliers, headblue; NO painted D - Martin: keep the rendered D) -> out/sanjeev_torch_anims.png + out/sanjeev_torch_anchors.json
- every frame moved down so the soles are on row 97 like sanjeev_anims.png (anchors move with it)."""
import json
import numpy as np
from PIL import Image
G = ["XXXX.", "XX.XX", "XX.XX", "XX.XX", "XX.XX", "XX.XX", "XX.XX", "XX.XX", "XXXX."]
a = np.array(Image.open('out/s3.png').convert('RGBA')).astype(int)
an = json.load(open('out/anchors.json'))
FW = 96
out = np.zeros_like(a)
for k in range(24):
    fr = a[:, k * FW:(k + 1) * FW]
    bot = np.nonzero((fr[..., 3] > 0).any(1))[0].max()
    d = 97 - bot
    out[d:, k * FW:(k + 1) * FW] = fr[:100 - d] if d >= 0 else 0
    an[str(k)] = [float(an[str(k)][0]), float(an[str(k)][1] + d)]
Image.fromarray(out.astype(np.uint8)).save('out/sanjeev_torch_anims.png')
json.dump(an, open('out/sanjeev_torch_anchors.json', 'w'), indent=0)
print(an)
