"""Joins the Vishnu hallway and the main office into one continuous room (Martin: no loading between them).
Writes assets/gssm/bg_west_hall.png, bg_west_hall_lit.png and fg_west_hall.png, 1332 x 150 (shown 4x, 5328 wide):
the hallway (assets/gssm/source/bg_west_hall_704.png and _lit_704, from tools/build_hallway.py) up to the far side
of the brick pillar the two share, then the main office (bg_rotunda.png / fg_rotunda.png, from
tools/build_main_office.py). The office starts at bg x 628 (level x 2512): its things in data/gssm_level.json are
the old main office x + 2512, and its cave-in decals sit at x 628. Past the pillar it's pitch black
(rotunda_dark.png, tools/build_rotunda_dark.py) until Sanjeev's torch lights it.
Run from game4/:  python tools/join_hall_office.py
"""
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
G = ROOT / "assets" / "gssm"
LOBBY_X = 628                 # build_hallway.py: where the office starts in the hallway picture
JOIN = LOBBY_X + 10           # the far side of the shared pillar (build_hallway.py draws it up to LOBBY_X + 10)
OFFICE_W = 704                # the main office room is 2816 wide (its cave-in decal runs past bg_rotunda.png)
W, H = LOBBY_X + OFFICE_W, 150

office = np.array(Image.open(G / "bg_rotunda.png").convert("RGB"))
for src, dst in (("bg_west_hall_704.png", "bg_west_hall.png"), ("bg_west_hall_lit_704.png", "bg_west_hall_lit.png")):
    hall = np.array(Image.open(G / "source" / src).convert("RGB"))
    out = np.zeros((H, W, 3), np.uint8)
    out[:, :JOIN] = hall[:, :JOIN]
    out[:, JOIN:LOBBY_X + office.shape[1]] = office[:, JOIN - LOBBY_X:]
    Image.fromarray(out).save(G / dst)
fg = Image.open(G / "fg_rotunda.png").convert("RGBA")
out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
out.alpha_composite(fg.crop((JOIN - LOBBY_X, 0, fg.width, H)), (JOIN, 0))
out.save(G / "fg_west_hall.png")
print("wrote bg_west_hall.png, bg_west_hall_lit.png, fg_west_hall.png", W, "x", H)
