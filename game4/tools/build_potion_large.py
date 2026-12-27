"""The Large Health Potion's icons, from a Diffus render (Seedream 5.0 Pro; original and cut-out in
assets/items/source/potion_large/), built like the nurse's office icons (tools/build_nurse_icons.py):
-> assets/icons/potion_large_{16,24,32,64}.png, and assets/items/potion_large.png (16) for the victory
screen's loot list.
    python3 tools/build_potion_large.py      (from game4/)"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "items" / "source" / "potion_large"
src = (ROOT / "tools" / "build_torch.py").read_text()
ns: dict = {}
exec(src[src.index("def shrink"):src.index("# on the floor")], {"np": np, "Image": Image}, ns)
shrink, tight, check = ns["shrink"], ns["tight"], ns["check"]

cut_p = SRC / "potion_large_cut.png"
if not cut_p.exists():
    from rembg import new_session, remove
    remove(Image.open(SRC / "potion_large_take1.png").convert("RGB"), session=new_session("isnet-general-use")).save(cut_p)
a = np.array(Image.open(cut_p).convert("RGBA"))
m = a[..., 3] > 40
lab, n = ndimage.label(m)
sizes = ndimage.sum(m, lab, range(1, n + 1))
a[~np.isin(lab, [i + 1 for i in range(n) if sizes[i] > 0.02 * sizes.max()])] = 0
s = tight(Image.fromarray(a, "RGBA"))
for n in (16, 24, 32, 64):
    fit = round(n * 0.94)
    k = fit / max(s.size)
    ic = tight(shrink(s, max(1, round(s.width * k)), max(1, round(s.height * k)), colors=32 if n >= 32 else 16))
    canvas = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    canvas.alpha_composite(ic, ((n - ic.width) // 2, (n - ic.height) // 2))
    canvas.save(ROOT / "assets" / "icons" / f"potion_large_{n}.png")
    if n == 16:
        canvas.save(ROOT / "assets" / "items" / "potion_large.png")
    check(canvas, f"potion_large {n}")
