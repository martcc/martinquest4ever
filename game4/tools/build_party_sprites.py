"""Pixel stand-ins for the chapter 1 party: Joseph, Sanjeev and Ben.

Placeholder art only, so the character select and courtyard can be tested before the real
sprites exist. Each character is a 32x48 sprite sheet strip (transparent background) with
2 idle frames then 4 walk frames, facing right. Godot shows them scaled 4x with nearest filtering.

    python3 tools/build_party_sprites.py      (writes assets/party/<name>.png)
"""
from pathlib import Path

from PIL import Image

W, H = 32, 48
OUT = Path(__file__).resolve().parent.parent / "assets" / "party"
OUTLINE = (24, 18, 22, 255)

CHARACTERS = {
    "joseph": dict(
        skin=(236, 196, 160), hair=(70, 44, 28), shirt=(52, 96, 178), shirt_dark=(36, 68, 130),
        pants=(44, 48, 70), shoes=(230, 230, 230), hair_style="short", hood=True,
    ),
    "sanjeev": dict(
        skin=(184, 132, 94), hair=(22, 20, 22), shirt=(58, 150, 84), shirt_dark=(40, 108, 60),
        pants=(176, 150, 104), shoes=(40, 36, 36), hair_style="tall", glasses=True,
    ),
    "ben": dict(
        skin=(244, 204, 172), hair=(222, 150, 54), shirt=(196, 52, 48), shirt_dark=(146, 36, 34),
        pants=(120, 124, 134), shoes=(90, 60, 40), hair_style="messy", shorts=True,
    ),
}


def rect(px, x0, y0, x1, y1, c):
    """Fill x0..x1, y0..y1 inclusive."""
    for y in range(max(0, y0), min(H, y1 + 1)):
        for x in range(max(0, x0), min(W, x1 + 1)):
            px[x, y] = c + (255,) if len(c) == 3 else c


def draw(ch: dict, bob: int, leg_a: int, leg_b: int, arm: int) -> Image.Image:
    """bob: body drops this many px (idle breathing). leg_a/leg_b: x shift of the back/front leg.
    arm: vertical swing of the arms (+1/-1)."""
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = img.load()
    skin, hair = ch["skin"], ch["hair"]
    b = bob

    # legs (drawn first, the shirt overlaps their top)
    for lx, shift, shade in ((12, leg_a, 0.8), (17, leg_b, 1.0)):
        pants = tuple(int(v * shade) for v in ch["pants"])
        x = lx + shift
        if ch.get("shorts"):
            rect(px, x, 33, x + 3, 37, pants)
            rect(px, x, 38, x + 3, 44, tuple(int(v * shade) for v in skin))
        else:
            rect(px, x, 33, x + 3, 44, pants)
        rect(px, x, 45, x + 4, 46, ch["shoes"])

    # arms behind/in front of the torso
    rect(px, 8, 21 + b + arm, 9, 30 + b + arm, ch["shirt_dark"])
    rect(px, 8, 31 + b + arm, 9, 32 + b + arm, skin)

    # torso
    rect(px, 10, 19 + b, 22, 33, ch["shirt"])
    rect(px, 10, 31, 22, 33, ch["shirt_dark"])
    if ch.get("hood"):
        rect(px, 11, 19 + b, 13, 21 + b, ch["shirt_dark"])  # hood bunched at the neck
        rect(px, 17, 22 + b, 17, 26 + b, (220, 220, 230))     # drawstring
    rect(px, 14, 17 + b, 17, 18 + b, skin)                   # neck

    # front arm
    rect(px, 21, 21 + b - arm, 22, 30 + b - arm, ch["shirt_dark"])
    rect(px, 21, 31 + b - arm, 22, 32 + b - arm, skin)

    # head (faces right)
    rect(px, 11, 6 + b, 21, 16 + b, skin)
    rect(px, 22, 11 + b, 22, 12 + b, skin)                   # nose
    rect(px, 18, 10 + b, 18, 11 + b, OUTLINE[:3])            # eye
    rect(px, 21, 10 + b, 21, 11 + b, OUTLINE[:3])            # far eye
    rect(px, 18, 14 + b, 20, 14 + b, tuple(int(v * 0.7) for v in skin))  # mouth
    rect(px, 11, 10 + b, 12, 12 + b, tuple(int(v * 0.85) for v in skin))  # ear
    if ch.get("glasses"):
        rect(px, 17, 9 + b, 22, 9 + b, (40, 40, 48))
        rect(px, 17, 12 + b, 22, 12 + b, (40, 40, 48))
        rect(px, 13, 10 + b, 16, 10 + b, (40, 40, 48))

    # hair
    style = ch["hair_style"]
    if style == "short":
        rect(px, 10, 4 + b, 21, 7 + b, hair)
        rect(px, 10, 8 + b, 13, 10 + b, hair)
    elif style == "tall":
        rect(px, 10, 2 + b, 21, 7 + b, hair)
        rect(px, 12, 1 + b, 20, 1 + b, hair)
        rect(px, 10, 8 + b, 12, 12 + b, hair)
    else:  # messy
        rect(px, 9, 4 + b, 22, 7 + b, hair)
        for x, y in ((10, 3), (13, 2), (16, 3), (19, 2), (22, 5), (23, 7), (9, 9), (10, 10)):
            rect(px, x, y + b, x, y + b, hair)
        rect(px, 9, 8 + b, 12, 9 + b, hair)
        rect(px, 21, 8 + b, 22, 8 + b, hair)

    # 1 px dark outline around the silhouette
    src = img.copy().load()
    for y in range(H):
        for x in range(W):
            if src[x, y][3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < W and 0 <= ny < H and src[nx, ny][3] and src[nx, ny] != OUTLINE:
                    px[x, y] = OUTLINE
                    break
    return img


FRAMES = [
    # idle
    dict(bob=0, leg_a=0, leg_b=0, arm=0),
    dict(bob=1, leg_a=0, leg_b=0, arm=0),
    # walk
    dict(bob=0, leg_a=-2, leg_b=2, arm=1),
    dict(bob=1, leg_a=0, leg_b=0, arm=0),
    dict(bob=0, leg_a=4, leg_b=-4, arm=-1),
    dict(bob=1, leg_a=0, leg_b=0, arm=0),
]


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for name, ch in CHARACTERS.items():
        strip = Image.new("RGBA", (W * len(FRAMES), H), (0, 0, 0, 0))
        for i, f in enumerate(FRAMES):
            strip.paste(draw(ch, **f), (i * W, 0))
        strip.save(OUT / f"{name}.png")
        print("wrote", OUT / f"{name}.png")


if __name__ == "__main__":
    main()
