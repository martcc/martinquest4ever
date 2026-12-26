"""Martin's "McMaster's Pastors" T-shirt, pinned between the two posters in his room (martin_room).
Pixel art at the room's own resolution (Martin: not photo-real, seamless with the room). The decal
redraws a strip of bg_martin_room: the left poster moves 20 px left and the shirt hangs in the gap
it leaves, next to the starry poster. His photo of the shirt: assets/gssm/source/tshirt/."""
from PIL import Image, ImageDraw
bg = Image.open("assets/gssm/bg_martin_room.png").convert("RGBA")
X0, Y0, X1, Y1 = 96, 24, 138, 56          # the strip of the room this decal replaces
dec = bg.crop((X0, Y0, X1, Y1))
dec.paste(bg.crop((118, Y0, 136, Y1)), (0, 0))       # the left poster, 22 px further left
dec.paste(bg.crop((96, Y0, 116, Y1)), (18, 0))       # bare wall where it was
def _body(inner):   # a body row: 10 px inside the outline
    return "...o" + inner + "o..."
SHIRT = [   # 18 x 18: o outline, w fabric, s fabric shade, n navy print, c collar
    "....oooo..oooo....",
    "..ooowwwccwwwooo..",
    ".owwwwwwwwwwwwwwo.",
    "owwwwwwwwwwwwwwwwo",
    "o" + "www" + "nnwnnnnwnn" + "www" + "o",   # MCMASTER'S
    "o" + "ssww" + "nnnnnnnn" + "wwss" + "o",   # PASTORS
    ".ooo" + "swwwwwwwws" + "ooo.",
    _body("nnnnnnnnnn"),                        # the box
    _body("nwwwwwwwwn"),
    _body("nwnwnnwnwn"),                        # the three little guys (the cat in the middle)
    _body("nwnwnnwnwn"),
    _body("nwwwwwwwwn"),
    _body("nnnnnnnnnn"),
    _body("wwnnnnnnww"),                        # CRYING IN A DRESS TOUR
    _body("swwwwwwwws"),
    _body("sswwwwwwss"),
    _body("wwwwwwwwww"),
    "...oooooooooooo...",
]
COL = {"o": (118, 114, 108, 255), "w": (214, 210, 202, 255), "s": (188, 184, 176, 255),
       "n": (40, 44, 70, 255), "c": (170, 166, 158, 255)}
sx, sy = 19, 3                               # inside the decal: the gap, level with the posters
for y, row in enumerate(SHIRT):
    for x, ch in enumerate(row):
        if ch in COL:
            dec.putpixel((sx + x, sy + y), COL[ch])
for px in (sx + 5, sx + 12):                 # two pins
    dec.putpixel((px, sy + 1), (178, 48, 44, 255))
dec.save("assets/gssm/martin_tshirt.png")
print("decal at bg", X0, Y0, dec.size)

