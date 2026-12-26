"""Martin's "McMaster's Pastors" T-shirt, pinned on the wall of his room (martin_room), between the
two posters. Pixel art (Martin: not photo-real, but big, with the logo plain to read): drawn at 2
world px per texture px (the room is 4), so MCMASTER'S PASTORS is spelled out in pixel letters
and the box with the three little guys is drawn in. The decal redraws a strip of
bg_martin_room: clean wall, the left poster moved over to the left, the shirt in the middle,
the starry poster where it was. His photo: assets/gssm/source/tshirt/."""
from PIL import Image, ImageDraw
bg = Image.open("assets/gssm/bg_martin_room.png").convert("RGBA")
X0, Y0, X1, Y1 = 54, 10, 138, 57           # the strip of the room this decal replaces (bg px)
K = 2                                      # texture px per bg px (the decal is drawn at scale 2)
# clean wall: tile a bare patch of this wall across the strip
patch = bg.crop((98, Y0, 110, Y1))
strip = Image.new("RGBA", (X1 - X0, Y1 - Y0))
for x in range(0, strip.width, patch.width):
    strip.paste(patch, (x, 0))
strip.paste(bg.crop((X0, Y0, X1, 12)), (0, 0))              # keep the ceiling line as it was
strip.paste(bg.crop((116, 26, 136, 54)), (56 - X0 - 2, 26 - Y0))   # the left poster, now at x 56
dec = strip.resize((strip.width * K, strip.height * K), Image.NEAREST)

# the shirt, 88 x 80 texture px
O, W, S, C, N = (110, 106, 100, 255), (222, 219, 212, 255), (196, 192, 184, 255), (160, 156, 148, 255), (34, 38, 66, 255)
sh = Image.new("RGBA", (88, 80))
d = ImageDraw.Draw(sh)
body = [(30, 2), (36, 2), (40, 6), (48, 6), (52, 2), (58, 2), (86, 14), (80, 30), (70, 26), (70, 78), (18, 78), (18, 26), (8, 30), (2, 14)]
d.polygon(body, fill=W, outline=O)
d.line([(18, 26), (18, 78)], fill=O); d.line([(70, 26), (70, 78)], fill=O)
d.arc([36, -4, 52, 10], 0, 180, fill=C, width=2)           # the collar
for y in range(70, 77):                                    # a little shade at the hem and sides
    d.line([(19, y), (69, y)], fill=S if y % 3 else W)
d.line([(19, 27), (19, 77)], fill=S); d.line([(69, 27), (69, 77)], fill=S)
# MCMASTER'S / PASTORS in pixel letters
G = {"M": ["10001", "11011", "10101", "10001", "10001"], "C": ["0111", "1000", "1000", "1000", "0111"],
     "A": ["0110", "1001", "1111", "1001", "1001"], "S": ["0111", "1000", "0110", "0001", "1110"],
     "T": ["11111", "00100", "00100", "00100", "00100"], "E": ["1111", "1000", "1110", "1000", "1111"],
     "R": ["1110", "1001", "1110", "1010", "1001"], "'": ["1", "1", "0", "0", "0"],
     "P": ["1110", "1001", "1110", "1000", "1000"], "O": ["0110", "1001", "1001", "1001", "0110"]}
def text(s, y):
    w = sum(len(G[c][0]) for c in s) + len(s) - 1
    x = 44 - w // 2
    for c in s:
        for j, row in enumerate(G[c]):
            for i, b in enumerate(row):
                if b == "1":
                    sh.putpixel((x + i, y + j), N)
        x += len(G[c][0]) + 1
text("MCMASTER'S", 13)
text("PASTORS", 20)
# the box with the three little guys (two in suits, the cat girl in the middle), its border lettering as dashes
d.rectangle([24, 29, 63, 55], outline=N)
d.rectangle([26, 31, 61, 53], outline=N)
for x0, x1, y in [(29, 41, 30), (45, 58, 30), (29, 40, 54), (44, 58, 54)]:
    d.line([(x0, y), (x1, y)], fill=W)
def guy(cx, cat=False):
    d.ellipse([cx - 3, 35, cx + 3, 41], fill=W, outline=N)             # head
    sh.putpixel((cx - 1, 38), N); sh.putpixel((cx + 1, 38), N)          # eyes
    if cat:
        d.polygon([(cx - 3, 36), (cx - 3, 32), (cx - 1, 35)], fill=N)   # ears
        d.polygon([(cx + 3, 36), (cx + 3, 32), (cx + 1, 35)], fill=N)
        d.polygon([(cx - 2, 42), (cx + 2, 42), (cx + 4, 48), (cx - 4, 48)], fill=N)   # dress
        d.rectangle([cx - 1, 45, cx + 1, 47], fill=W)                   # apron
    else:
        d.line([(cx - 3, 35), (cx + 3, 35)], fill=N)                    # hair
        d.rectangle([cx - 2, 42, cx + 2, 48], fill=N)                   # suit
    d.line([(cx - 1, 49), (cx - 1, 51)], fill=N); d.line([(cx + 1, 49), (cx + 1, 51)], fill=N)   # legs
    d.line([(cx - 4, 43), (cx - 4, 46)], fill=N); d.line([(cx + 4, 43), (cx + 4, 46)], fill=N)   # arms
guy(34); guy(44, True); guy(54)
d.line([(28, 60), (59, 60)], fill=N)                       # CRYING IN A DRESS TOUR
d.line([(32, 63), (55, 63)], fill=(90, 94, 118, 255))
for px in (24, 64):                                        # pinned at the shoulders
    d.rectangle([px - 1, 7, px + 1, 9], fill=(180, 46, 42, 255))
dec.alpha_composite(sh, (74 * K - X0 * K, 16 * K - Y0 * K))   # under the ceiling, over the mirror
dec.save("assets/gssm/martin_tshirt.png")
print("decal at bg", X0, Y0, dec.size)
