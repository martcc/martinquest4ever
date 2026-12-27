"""Dr. Monkey's jungle pickups, from Diffus renders (Seedream 5.0 Pro; originals and cut-outs in
assets/gssm/source/jungle_items/), cut and pixelated like the potion icons (tools/build_potion_large.py):
  Hennessy, Fried Chicken -> assets/icons/{hennessy,fried_chicken}_{16,24,32,64}.png and
      assets/items/{hennessy,fried_chicken}.png (16), plus the jungle decals (3 of each, drawn at the
      background's 4x pixel size) assets/gssm/jungle_hennessy.png, jungle_chicken.png
  the broken leftovers after her fight -> assets/gssm/jungle_hennessy_broken.png,
      jungle_bucket_broken.png
    python3 tools/build_jungle_items.py      (from game4/)"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "gssm" / "source" / "jungle_items"
src = (ROOT / "tools" / "build_torch.py").read_text()
ns: dict = {}
exec(src[src.index("def shrink"):src.index("# on the floor")], {"np": np, "Image": Image}, ns)
shrink, tight, check = ns["shrink"], ns["tight"], ns["check"]


def cut(name: str) -> Image.Image:
    """The render with its white background removed (rembg isnet), the biggest pieces kept."""
    cut_p = SRC / f"{name}_cut.png"
    if not cut_p.exists():
        from rembg import new_session, remove
        remove(Image.open(SRC / f"{name}_take1.png").convert("RGB"),
               session=new_session("isnet-general-use")).save(cut_p)
    a = np.array(Image.open(cut_p).convert("RGBA"))
    m = a[..., 3] > 40
    lab, n = ndimage.label(m)
    sizes = ndimage.sum(m, lab, range(1, n + 1))
    a[~np.isin(lab, [i + 1 for i in range(n) if sizes[i] > 0.02 * sizes.max()])] = 0
    return tight(Image.fromarray(a, "RGBA"))


def icons(s: Image.Image, name: str) -> None:
    for n in (16, 24, 32, 64):
        k = round(n * 0.94) / max(s.size)
        ic = tight(shrink(s, max(1, round(s.width * k)), max(1, round(s.height * k)), colors=32 if n >= 32 else 16))
        canvas = Image.new("RGBA", (n, n), (0, 0, 0, 0))
        canvas.alpha_composite(ic, ((n - ic.width) // 2, (n - ic.height) // 2))
        canvas.save(ROOT / "assets" / "icons" / f"{name}_{n}.png")
        if n == 16:
            canvas.save(ROOT / "assets" / "items" / f"{name}.png")
        check(canvas, f"{name} {n}")


def small(s: Image.Image, h: int, colors=12) -> Image.Image:
    k = h / s.height
    return tight(shrink(s, max(1, round(s.width * k)), h, colors=colors))


def lift(im: Image.Image, k: float, sat=1.0) -> Image.Image:
    """Brighter and more saturated, for the dim jungle (dark glass otherwise reads as a black blob,
    the bucket's red and white stripes average out to grey-pink at this size)."""
    from PIL import ImageEnhance
    alpha = im.getchannel("A")
    rgb = ImageEnhance.Color(im.convert("RGB")).enhance(sat)
    a = np.asarray(rgb).astype(np.float32)
    a = np.clip(a * k + 6, 0, 255)
    out = Image.fromarray(a.astype(np.uint8), "RGB").convert("RGBA")
    out.putalpha(alpha)
    return out


def row(piece: Image.Image, n: int, gap: int, flip_every=False) -> list:
    return [piece.transpose(Image.FLIP_LEFT_RIGHT) if flip_every and i % 2 else piece for i in range(n)]


out = ROOT / "assets" / "gssm"
bottle = cut("hennessy")
icons(bottle, "hennessy")
b = small(bottle, 11)
# the black glass and label, tinted cognac brown like the bottles painted into the background
a = np.asarray(b).astype(np.float32)
lum = a[..., :3].mean(-1, keepdims=True)
grey = (a[..., :3].max(-1) - a[..., :3].min(-1) < 40)[..., None]
a[..., :3] = np.where(grey, np.clip(40 + lum * 1.6, 0, 255) * np.array([1.0, 0.5, 0.22]), np.clip(a[..., :3] * 1.4, 0, 255))
b = Image.fromarray(a.astype(np.uint8), "RGBA")
b.save(out / "jungle_hennessy.png")
check(b, "jungle_hennessy")
chicken = cut("chicken")
icons(chicken, "fried_chicken")
c = small(chicken, 5)
c.save(out / "jungle_chicken.png")
check(c, "jungle_chicken")
for name, h in (("hennessy_broken", 8), ("bucket_broken", 10)):
    p = small(cut(name), h, colors=16)
    p = lift(p, 1.35, sat=1.5) if name == "hennessy_broken" else lift(p, 1.0, sat=2.2)
    p.save(out / f"jungle_{name}.png")
    check(p, f"jungle_{name}")
