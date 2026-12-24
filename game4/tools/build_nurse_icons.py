"""Item icons for the nurse's office finds, from the Diffus cutouts in assets/gssm/source/:
icon_potion_medium.png, icon_adderall.png, icon_nausea_tablets.png -> assets/icons/<name>_{16,24,32,64}.png.
Shrunk premultiplied (no background pulled into the edge), alpha snapped to 0/255, palette cut.

    python3 tools/build_nurse_icons.py      (from game4/)
"""
import importlib.util
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location("bt", ROOT / "tools" / "build_torch.py")
# reuse shrink/tight/check without running the torch build: pull just the functions' source
src = (ROOT / "tools" / "build_torch.py").read_text()
ns: dict = {}
exec(src[src.index("def shrink"):src.index("# on the floor")], {"np": __import__("numpy"), "Image": Image, **ns}, ns)
shrink, tight, check = ns["shrink"], ns["tight"], ns["check"]

for name in ("potion_medium", "adderall", "nausea_tablets"):
    s = Image.open(ROOT / "assets" / "gssm" / "source" / f"icon_{name}.png").convert("RGBA")
    s = tight(s)
    for n in (16, 24, 32, 64):
        fit = round(n * 0.94)
        k = fit / max(s.size)
        ic = tight(shrink(s, max(1, round(s.width * k)), max(1, round(s.height * k)), colors=32 if n >= 32 else 16))
        canvas = Image.new("RGBA", (n, n), (0, 0, 0, 0))
        canvas.alpha_composite(ic, ((n - ic.width) // 2, (n - ic.height) // 2))
        canvas.save(ROOT / "assets" / "icons" / f"{name}_{n}.png")
        check(canvas, f"{name} {n}")
