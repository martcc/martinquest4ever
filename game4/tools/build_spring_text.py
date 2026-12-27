"""SPRING BREAK's text message (Martin's screenshot): cut into a rounded message bubble with
transparent corners, then scaled down for the battle screen. Also a two-note "message" ding.
Original: assets/fx/source/spring_text/cracked_katelyn_original.png (1022x188)."""
import math, struct, wave
from PIL import Image, ImageDraw
src = Image.open("assets/fx/source/spring_text/cracked_katelyn_original.png").convert("RGBA")
W, H = src.size
mask = Image.new("L", (W, H), 0)
ImageDraw.Draw(mask).rounded_rectangle([0, 0, W - 1, H - 1], radius=46, fill=255)
out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
out.paste(src, (0, 0), mask)
# a thin light rim so the bubble reads on the dark battle floor
ImageDraw.Draw(out).rounded_rectangle([1, 1, W - 2, H - 2], radius=45, outline=(90, 90, 96, 255), width=3)
out = out.resize((W // 2, H // 2), Image.LANCZOS)
a = out.getchannel("A").point(lambda v: 255 if v >= 128 else 0)   # hard edges: no half-see-through fringe
out.putalpha(a)
out.save("assets/fx/fx_spring_text.png")
# ding: two quick bell notes
rate, notes, data = 44100, [(1318.5, 0.11), (1760.0, 0.32)], []
for f, d in notes:
    n = int(rate * d)
    for i in range(n):
        t = i / rate
        env = min(1.0, t / 0.004) * math.exp(-t * 9.0)
        v = (math.sin(2 * math.pi * f * t) + 0.35 * math.sin(4 * math.pi * f * t)) * env * 0.45
        data.append(int(max(-1, min(1, v)) * 32767))
with wave.open("assets/sfx/text_ding.wav", "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(rate)
    w.writeframes(b"".join(struct.pack("<h", s) for s in data))
print("ok", out.size)
