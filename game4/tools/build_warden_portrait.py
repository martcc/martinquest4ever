"""The Warden's talk-box portrait (his "???" lines in the gym, then THE WARDEN), in the same style as the
others (tools/build_floor3_portraits.py: an 80 x 80 pixelated bust, x4 -> 320 x 320, alpha 0 or 255), on
his own dark-crimson glass and frame (tools/build_npc_portrait_frames.py tints Sanjeev's).

Source: assets/enemies/source/warden_portrait/portrait_take1.png (Diffus, Nano Banana Pro, Edit Image,
1:1, 1K, his v2 design reference_martin.png as image 1; saved at 620 px), cut with rembg birefnet-general
to cut/portrait_full.png (kept for the final polish pass).
    python3 tools/build_warden_portrait.py      (from game4/)
"""
import sys
from pathlib import Path

from PIL import Image, ImageEnhance

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from build_floor3_portraits import pixelate  # noqa: E402
from build_npc_portrait_frames import tint  # noqa: E402  (also fills any missing NPC glass)

P = ROOT / "assets" / "party" / "portraits"
SRC = ROOT / "assets" / "enemies" / "source" / "warden_portrait" / "cut" / "portrait_full.png"
COLOUR = (0.62, 0.1, 0.13)   # his cape's crimson


def main():
    fig = Image.open(SRC).convert("RGBA")
    # black armour on dark glass: lifted a little so the plates and feathers read at 80 px
    a = fig.getchannel("A")
    fig = ImageEnhance.Contrast(ImageEnhance.Brightness(fig.convert("RGB")).enhance(1.45)).enhance(1.15).convert("RGBA")
    fig.putalpha(a)
    x0, y0, s = 70, 0, 520   # head and shoulders, the helmet big like the others' faces
    bust = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    bust.alpha_composite(fig, (-x0, -y0))
    pixelate(bust, P / "warden.png")
    tint("backdrop", COLOUR).save(P / "warden_backdrop.png")
    tint("frame", COLOUR).save(P / "warden_frame.png")


if __name__ == "__main__":
    main()
