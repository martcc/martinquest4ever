"""Talk-box pieces for people outside the party (Mabel, Coach O'Connor, Kevius, Dera, the computer,
Sanjeev's spirits), in the
party's style: <id>_backdrop.png (the dark glass with diagonal stripes) and <id>_frame.png (the
border), recoloured from Sanjeev's in each person's colour, plus a placeholder <id>.png head crop
from their battle idle strip where no real portrait exists yet. Run from game4/."""
from pathlib import Path
import numpy as np
from PIL import Image

D = Path(__file__).resolve().parent.parent / "assets" / "party" / "portraits"
E = Path(__file__).resolve().parent.parent / "assets" / "enemies"
# id: (tag colour, head box in frame 0 of the idle strip for the stand-in portrait)
NPCS = {
    "mabel": ((0.86, 0.42, 0.62), (42, 26, 66, 50)),
    "coach": ((0.78, 0.24, 0.2), None),
    "kevius": ((0.92, 0.56, 0.18), None),
    # everyone else who talks with a portrait gets their glass in their tag colour (level.gd NPC_INFO)
    "dera": ((0.45, 0.66, 0.2), None),           # pickle green
    "ai_computer": ((0.45, 1.0, 0.55), None),    # the COMPUTER's talk face
    "spirit_katherine": ((0.35, 1.0, 0.45), None),
    "spirit_magna_carta": ((1.0, 0.9, 0.6), None),
    "spirit_imaan": ((1.0, 0.35, 0.3), None),
    "firbot": ((0.85, 0.2, 0.18), None),          # the lab's robot people: alarm red
    "irtijbot": ((0.85, 0.2, 0.18), None),
    "kimreybot": ((0.85, 0.2, 0.18), None),
    "mecha_kirti": ((0.85, 0.2, 0.18), None),
    "kirtinator": ((0.95, 0.55, 0.15), None),
    "lightbulb": ((1.0, 0.82, 0.22), None),     # Dr. Lightbulb (portrait: tools/build_goodwill.py)
    "evie": ((0.93, 0.86, 0.72), None),          # Evie (portrait: tools/build_goodwill.py)
    "hot_girl": ((0.95, 0.45, 0.7), None),       # Titan's girlfriend (portrait: tools/build_hot_girl.py)
    "titan": ((0.85, 0.2, 0.18), None),          # Titan (portrait: tools/build_titan_portrait.py)
    "mirror_mary": ((0.72, 0.78, 0.9), None),   # Mirror Mary (portrait: tools/build_tunnel_portraits.py)
    "jorja": ((0.6, 0.32, 0.8), None),          # Jorja (portrait: tools/build_tunnel_portraits.py)
    "mickey_lu": ((0.3, 0.72, 0.42), None),     # Mickey Liu (no portrait until Martín's drawing)
    "martin": ((0.74, 0.16, 0.22), None),        # Martín's crimson (his real portrait: tools/build_martin.py)    # Joseph's: his portrait is cut from Martin's token
}
SRC = (0.0, 0.325, 0.608)   # Sanjeev's Duke blue


def tint(name, colour):
    a = np.asarray(Image.open(D / f"sanjeev_{name}.png").convert("RGBA")).astype(float)
    # how strongly each pixel carries the blue, relative to Sanjeev's colour
    k = a[..., 2:3] / (255 * SRC[2])
    rgb = np.clip(k * np.array(colour) * 255, 0, 255)
    out = np.concatenate([rgb, a[..., 3:4]], axis=-1).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def head_box(strip):
    im = Image.open(strip).convert("RGBA")
    f = im.crop((0, 0, 96, im.height))
    x0, y0, x1, y1 = f.getbbox()
    # the head: the top 24 px of the figure, centred on its top row's opaque pixels
    top = np.asarray(f)[y0:y0 + 8, :, 3].sum(0).nonzero()[0]
    cx = int(top.mean())
    return (cx - 12, y0 - 2, cx + 12, y0 + 22)


for id, (colour, box) in NPCS.items():
    # only fills gaps: the Coach thread's real backdrops/frames/portraits are never overwritten
    if not (D / f"{id}_backdrop.png").exists():
        tint("backdrop", colour).save(D / f"{id}_backdrop.png")
    if not (D / f"{id}_frame.png").exists():
        tint("frame", colour).save(D / f"{id}_frame.png")
    p = D / f"{id}.png"
    if not p.exists() and (E / f"{id}_idle.png").exists():
        strip = E / f"{id}_idle.png"
        box = box or head_box(strip)
        head = Image.open(strip).convert("RGBA").crop(box)
        head.resize((320, 320), Image.NEAREST).save(p)
    print("wrote", id)
