"""Two characters who are ONE (Martin, 2026-12-26): their portraits put together.
  Joseph + Kirtinator -> joseph_kirtinator
  Sanjeev + the spirit he picked -> sanjeev_boneyard / sanjeev_magna_carta / sanjeev_beamer
For each, in assets/party/portraits/:
  <id>.png (+ _backdrop): square, for menus, dialogue and the turn order
  <id>_wide.png (+ _wide_backdrop): the battle card's wide band (146 x 58 on screen), the hero on the left,
    the partner on the right, the backdrop split between their two colours
Made from the two portraits (their own originals stay where they are). night_ui.gd portrait() swaps them in.
    python3 tools/build_duo_portraits.py"""
from pathlib import Path

from PIL import Image, ImageDraw

P = Path(__file__).resolve().parent.parent / "assets" / "party" / "portraits"

# out id, hero, partner, square: (partner x, y, scale, hero x), wide: (hero x, y, partner x, y, scale)
DUOS = [
    ("joseph_kirtinator", "joseph", "kirtinator", (110, 16, 0.95, -40), (-14, -10, 178, -6, 0.9)),
    ("sanjeev_boneyard", "sanjeev", "spirit_katherine", (120, 16, 0.95, -50), (-20, 4, 170, -6, 0.9)),
    ("sanjeev_magna_carta", "sanjeev", "spirit_magna_carta", (120, 16, 0.95, -50), (-20, 4, 170, -6, 0.9)),
    ("sanjeev_beamer", "sanjeev", "spirit_imaan", (120, 16, 0.95, -50), (-20, 4, 170, -6, 0.9)),
]


def split_backdrop(a_id: str, b_id: str, w: int, h: int, x_top: int, x_bot: int) -> Image.Image:
    side = max(w, h) + 80
    a = Image.open(P / f"{a_id}_backdrop.png").convert("RGBA").resize((side, side), Image.NEAREST)
    b = Image.open(P / f"{b_id}_backdrop.png").convert("RGBA").resize((side, side), Image.NEAREST)
    # from the middle of the square, clear of its rounded corners
    box = ((side - w) // 2, (side - h) // 2, (side - w) // 2 + w, (side - h) // 2 + h)
    a, b = a.crop(box), b.crop(box)
    m = Image.new("L", (w, h), 0)
    ImageDraw.Draw(m).polygon([(x_top, 0), (w, 0), (w, h), (x_bot, h)], fill=255)
    return Image.composite(b, a, m)


def put(c: Image.Image, im: Image.Image, x: int, y: int, s: float) -> None:
    im = im.resize((round(im.width * s), round(im.height * s)), Image.NEAREST)
    layer = Image.new("RGBA", c.size, (0, 0, 0, 0))
    layer.paste(im, (x, y), im)
    c.alpha_composite(layer)


def build(out: str, hero: str, partner: str, sq_at: tuple, wide_at: tuple) -> None:
    he = Image.open(P / f"{hero}.png").convert("RGBA")
    pa = Image.open(P / f"{partner}.png").convert("RGBA").resize(he.size, Image.NEAREST)
    # square: the partner a step behind the hero's left shoulder (screen right)
    px, py, ps, hx = sq_at
    sq = Image.new("RGBA", he.size, (0, 0, 0, 0))
    put(sq, pa, px, py, ps)
    put(sq, he, hx, 0, 1.0)
    sq.save(P / f"{out}.png")
    sb = Image.open(P / f"{hero}_backdrop.png").convert("RGBA")
    pb = Image.open(P / f"{partner}_backdrop.png").convert("RGBA").resize(sb.size)
    m = Image.new("L", sb.size, 0)
    w = sb.width
    ImageDraw.Draw(m).polygon([(int(w * 0.6), 0), (w, 0), (w, w), (int(w * 0.4), w)], fill=255)
    Image.composite(pb, sb, m).save(P / f"{out}_backdrop.png")
    # wide: the battle card's band
    W, H = 404, 160
    hx, hy, px, py, s = wide_at
    wd = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    put(wd, pa, px, py, s)
    put(wd, he, hx, hy, s)
    wd.save(P / f"{out}_wide.png")
    split_backdrop(hero, partner, W, H, 250, 200).save(P / f"{out}_wide_backdrop.png")


if __name__ == "__main__":
    for d in DUOS:
        build(*d)
