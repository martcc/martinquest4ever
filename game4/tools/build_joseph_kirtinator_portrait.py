"""Joseph + Kirtinator as ONE character (Martin, 2026-12-26): their two portraits put together.
  assets/party/portraits/joseph_kirtinator.png (+ _backdrop): square, for menus and the turn order
  assets/party/portraits/joseph_kirtinator_wide.png (+ _wide_backdrop): the battle card's wide band,
    Joseph and his hot-dog staff on the left, Kirtinator on the right, the backdrop split grey / orange
Made from joseph.png and kirtinator.png (their own originals stay where they are).
    python3 tools/build_joseph_kirtinator_portrait.py"""
from pathlib import Path

from PIL import Image, ImageDraw

P = Path(__file__).resolve().parent.parent / "assets" / "party" / "portraits"


def split_backdrop(w: int, h: int, x_top: int, x_bot: int) -> Image.Image:
    side = max(w, h) + 80
    a = Image.open(P / "joseph_backdrop.png").convert("RGBA").resize((side, side), Image.NEAREST)
    b = Image.open(P / "kirtinator_backdrop.png").convert("RGBA").resize((side, side), Image.NEAREST)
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


def build() -> None:
    jo = Image.open(P / "joseph.png").convert("RGBA")
    ki = Image.open(P / "kirtinator.png").convert("RGBA")
    # square: Kirtinator a step behind Joseph's right shoulder
    sq = Image.new("RGBA", (320, 320), (0, 0, 0, 0))
    put(sq, ki, 110, 16, 0.95)
    put(sq, jo, -40, 0, 1.0)
    sq.save(P / "joseph_kirtinator.png")
    sb = Image.open(P / "joseph_backdrop.png").convert("RGBA")
    kb = Image.open(P / "kirtinator_backdrop.png").convert("RGBA").resize(sb.size)
    m = Image.new("L", sb.size, 0)
    w = sb.width
    ImageDraw.Draw(m).polygon([(int(w * 0.6), 0), (w, 0), (w, w), (int(w * 0.4), w)], fill=255)
    Image.composite(kb, sb, m).save(P / "joseph_kirtinator_backdrop.png")
    # wide: the battle card's band (146 x 58 on screen)
    W, H = 404, 160
    wd = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    put(wd, ki, 178, -6, 0.9)
    put(wd, jo, -14, -10, 0.9)
    wd.save(P / "joseph_kirtinator_wide.png")
    split_backdrop(W, H, 250, 200).save(P / "joseph_kirtinator_wide_backdrop.png")


if __name__ == "__main__":
    build()
