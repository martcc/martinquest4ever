"""The wall over Martin's desk (martin_room), from his photos: his posters and drawings recreated in
pixel art, and his "McMaster's Pastors" T-shirt pinned up over the computer (Martin, 2026-12-26).
Drawn at 2 world px per texture px (the room's own art is 4), so the logo and the posters read.
The decal (martin_wall.png) redraws the strip bg x 20-190, y 16-64 of bg_martin_room: the old
placeholder posters and drawings are painted out with this wall's own texture, then:
  HANG IN THERE, BABY! poster - the dark group poster - Five Nights at Freddy's - the GOKU prom sign
  (and two drawings under it) - the T-shirt over the monitor - the big cat drawing with its red fish,
  and two more drawings.
Photos: assets/gssm/source/martin_room_photos/ (desk_wall.png, goku_prom_sign.png) and
assets/gssm/source/tshirt/."""
from PIL import Image, ImageDraw, ImageEnhance, ImageOps
K = 2
X0, Y0, X1, Y1 = 20, 16, 190, 64
bg = Image.open("assets/gssm/bg_martin_room.png").convert("RGBA")
patch = bg.crop((98, 0, 110, bg.height))
wall = bg.copy()
for (a, b, c, d) in [(108, 18, 137, 56), (136, 18, 157, 54), (156, 26, 187, 64)]:   # the old posters and drawings
    for x in range(a, c):
        for y in range(b, d):
            wall.putpixel((x, y), patch.getpixel(((x - 98) % patch.width, y)))
dec = wall.crop((X0, Y0, X1, Y1)).resize(((X1 - X0) * K, (Y1 - Y0) * K), Image.NEAREST)

desk = Image.open("assets/gssm/source/martin_room_photos/desk_wall.png").convert("RGB")
goku = Image.open("assets/gssm/source/martin_room_photos/goku_prom_sign.png").convert("RGB")
TH = desk.width / 676.0          # crops below were picked on a 676 px wide view of the photo


def pix(src, box, w, h, colors=14, sat=1.15, con=1.1, scale=TH):
    """A photo crop as pixel art: w x h bg px, a small palette, a dark frame."""
    im = src.crop(tuple(int(v * scale) for v in box)).resize((w * K, h * K), Image.LANCZOS)
    im = ImageOps.autocontrast(im, cutoff=2)          # the photos are dim: bring the paper back to white
    im = ImageEnhance.Contrast(ImageEnhance.Color(im).enhance(sat)).enhance(con)
    im = im.quantize(colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGBA")
    ImageDraw.Draw(im).rectangle([0, 0, im.width - 1, im.height - 1], outline=(60, 56, 54, 255))
    return im


def put(im, x, y, tape=True):
    """On the wall at bg (x, y), taped at the top corners."""
    dec.alpha_composite(im, ((x - X0) * K, (y - Y0) * K))
    if tape:
        d = ImageDraw.Draw(dec)
        for tx in ((x - X0) * K - 1, (x - X0) * K + im.width - 4):
            d.rectangle([tx, (y - Y0) * K - 1, tx + 4, (y - Y0) * K + 1], fill=(226, 222, 200, 255))


F3 = {"A": "010101111101101", "B": "110101110101110", "D": "110101101101110", "E": "111100110100111",
      "F": "111100110100100", "G": "011100101101011", "H": "101101111101101", "I": "111010010010111",
      "N": "110101101101101", "R": "110101110101101", "S": "011100010001110", "T": "111010010010010",
      "V": "101101101101010", "Y": "101101010010010", "'": "010010000000000", "!": "010010010000010",
      ",": "000000000010100", " ": "000000000000000"}
def tiny(im, s, y, col, band=None):
    """3x5 pixel letters, centred, on an optional band."""
    w = len(s) * 4 - 1
    x = (im.width - w) // 2
    dd = ImageDraw.Draw(im)
    if band:
        dd.rectangle([1, y - 1, im.width - 2, y + 5], fill=band)
    for ch in s:
        g = F3[ch]
        for j in range(5):
            for i in range(3):
                if g[j * 3 + i] == "1":
                    im.putpixel((x + i, y + j), col)
        x += 4
    return im
hang = pix(desk, (0, 92, 133, 290), 18, 25, 12)
for i, line in enumerate(["HANG IN", "THERE,", "BABY!"]):
    tiny(hang, line, 31 + i * 6, (240, 240, 236, 255), (26, 24, 30, 255))
put(hang, 23, 20)                                                     # HANG IN THERE, BABY!
put(pix(desk, (213, 138, 314, 327), 14, 21, 8, 1.0, 1.25), 45, 21)     # the dark group poster
fnaf = pix(desk, (317, 0, 444, 190), 24, 22, 18, 1.5, 1.15)
tiny(fnaf, "FIVE NIGHTS", 31, (236, 230, 220, 255), (24, 18, 28, 255))
tiny(fnaf, "FREDDY'S", 37, (236, 230, 220, 255), (24, 18, 28, 255))
put(fnaf, 63, 19)                                                     # Five Nights at Freddy's
put(pix(goku, (64, 388, 582, 726), 24, 17, 14, 1.3, 1.15, goku.width / 676.0), 92, 22)   # GOKU prom sign
put(pix(desk, (330, 220, 383, 262), 9, 8, 8, 1.0, 1.3), 96, 44)        # little drawings under it
put(pix(desk, (485, 355, 548, 395), 9, 7, 8, 1.2, 1.2), 108, 45)
def paper(w, h):
    im = Image.new("RGBA", (w * K, h * K), (236, 232, 224, 255))
    ImageDraw.Draw(im).rectangle([0, 0, im.width - 1, im.height - 1], outline=(150, 146, 138, 255))
    return im
# the big drawing: a white cat figure sketched in pencil, a row of red fish along a tan strip at the bottom
cat = paper(18, 16)
dc = ImageDraw.Draw(cat)
G1, G2 = (120, 118, 116, 255), (170, 168, 164, 255)
dc.ellipse([13, 3, 22, 11], outline=G1)                     # the cat's head and ears
dc.polygon([(14, 5), (14, 1), (17, 4)], outline=G1); dc.polygon([(21, 5), (21, 1), (18, 4)], outline=G1)
dc.line([(17, 11), (15, 21)], fill=G1); dc.line([(18, 11), (21, 21)], fill=G1)   # body
dc.line([(15, 14), (8, 10)], fill=G1); dc.line([(20, 14), (27, 9)], fill=G1)       # arms up
dc.line([(15, 21), (12, 24)], fill=G1); dc.line([(21, 21), (24, 24)], fill=G1)     # legs
for (x, y) in ((4, 6), (28, 16), (6, 18), (30, 4)):         # little doodles round it
    dc.ellipse([x, y, x + 3, y + 3], outline=G2)
dc.rectangle([1, 25, 34, 30], fill=(220, 196, 160, 255))    # the tan strip
for x in range(3, 33, 6):                                   # red fish
    dc.ellipse([x, 26, x + 3, 29], fill=(206, 70, 52, 255)); dc.polygon([(x + 3, 27), (x + 5, 26), (x + 5, 29)], fill=(206, 70, 52, 255))
put(cat, 167, 18)
d1 = paper(9, 8); dd = ImageDraw.Draw(d1)                   # a pencil face
dd.ellipse([4, 3, 13, 12], outline=G1); d1.putpixel((7, 7), G1); d1.putpixel((10, 7), G1); dd.line([(7, 10), (10, 10)], fill=G1)
put(d1, 167, 37)
d2 = paper(9, 7); dd = ImageDraw.Draw(d2)                   # a coloured doodle
dd.ellipse([3, 3, 9, 9], fill=(230, 150, 170, 255)); dd.ellipse([9, 5, 15, 11], fill=(140, 190, 230, 255)); dd.line([(2, 11), (15, 2)], fill=G1)
put(d2, 177, 38)

# the T-shirt over the computer: 88 x 80 texture px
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
dec.alpha_composite(sh, ((121 - X0) * K, (21 - Y0) * K))   # over the monitor (bg 128-158, top at 64)
dec.save("assets/gssm/martin_wall.png")
print("decal at bg", X0, Y0, dec.size)
