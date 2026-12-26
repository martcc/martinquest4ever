"""Portraits (talk box and turn order) for the boys' dorm cast: Dera, Mecha Kirti, Robo Kirti, the five
robot people, Sanjeev's three spirits, the AI master computer. Pixelated like the party portraits (80 x 80
blocks of 4 -> assets/party/portraits/<id>.png, 320 x 320, alpha 0 or 255).

Each comes from a full-res cut (rembg isnet) of a Diffus render, cropped to a square bust; the bust crops are
kept in assets/enemies/source/<id>/portrait/ for the final polish pass.
    python3 tools/build_floor3_portraits.py      (from game4/)"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
E = ROOT / "assets" / "enemies" / "source"
P = ROOT / "assets" / "party" / "portraits"

PS = E / "portraits" / "cut"   # the Diffus portrait sheets (two busts each, from the tokens), cut by cut.py
# id: (cut image, square box in it (x0, y0, size)); None: the cut figure is already the bust, squared up here
BUSTS = {
    "dera": (E / "dera/take1_cut_768.png", (176, 45, 410)),
    "mecha_kirti": (PS / "kirtis_0.png", None),
    "robo_kirti": (PS / "kirtis_1.png", None),
    "firbot": (PS / "firbot_irtijbot_0.png", None),
    "irtijbot": (PS / "firbot_irtijbot_1.png", None),
    "jakebot": (PS / "jakebot_jamesbot_0.png", None),
    "jamesbot": (PS / "jakebot_jamesbot_1.png", None),
    "kimreybot": (PS / "kimreybot_imaan_0.png", None),
    "spirit_imaan": (PS / "kimreybot_imaan_full.png", (700, 10, 676)),   # her sword is faint in the cut: soft alpha kept
    "spirit_katherine": (PS / "katherine_magna_carta_0.png", None),
    "spirit_magna_carta": (PS / "katherine_magna_carta_1.png", None),
    "ai_computer": (ROOT / "assets/gssm/source/master_computer/take1_cut_1536.png", (250, 300, 940)),
}


def pixelate(bust, out, cut=127):
    N = 80
    small = bust.resize((N, N), Image.BOX)
    al = np.array(small)[:, :, 3] > cut
    lab, n = ndimage.label(al)                     # drop loose specks (embers, leaves) off the figure
    if n > 1:
        sizes = ndimage.sum(al, lab, range(1, n + 1))
        al = np.isin(lab, 1 + np.nonzero(sizes >= 12)[0])
    rgb = small.convert("RGB").quantize(64, method=Image.Quantize.MEDIANCUT).convert("RGB")
    o = np.dstack([np.array(rgb), np.where(al, 255, 0).astype(np.uint8)])
    o[~al] = 0
    Image.fromarray(o).resize((320, 320), Image.NEAREST).save(out)


def build(id, src, box):
    fig = Image.open(src).convert("RGBA")
    if box is None:     # square on the figure's width, from just above its top, centred
        w, h = fig.size
        s = max(w, int(h * 0.9))
        box = ((w - s) // 2, -int(s * 0.03), s)
    x0, y0, s = box
    bust = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    bust.alpha_composite(fig, (-x0, -y0))
    d = E / id / "portrait"
    d.mkdir(parents=True, exist_ok=True)
    bust.save(d / "bust_full.png")
    pixelate(bust, P / f"{id}.png", 50 if id == "spirit_imaan" else 127)
    print(id)


if __name__ == "__main__":
    import sys
    for id, (src, box) in BUSTS.items():
        if len(sys.argv) < 2 or id in sys.argv[1:]:
            build(id, src, box)
