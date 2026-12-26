"""The lounge as a lab (Martin, 2026-12-26): Joseph hits the giant red button and the 3rd floor lounge
turns into a robotics lab around the party. Same room, same layout (480 x 150, shown 4x, feet at y 134),
so the live change in lab_transform.gd lines up panel for panel with bg_lounge3.png:
  left       the giant computer wall (screen bg 18-98, y 26-70) and its console, where Joseph fixes the bots
  104-196    three glass vats, empty and lit (the bots' pieces go in later, as decals)
  216-264    the double doors behind a hazard-striped blast shutter
  280-390    racks of servers and cable trunks, cyan status lights
  402-432    the printer, kept (now on a steel stand)
  436-470    the round table and the giant red button, kept
  x 0-10     the way out, behind its own shutter
The floor is steel deck plate with a seam down the middle (bg x 190-290), where it splits open.
Also draws the moving parts lab_transform.gd needs, as separate layers (assets/gssm/lab3/):
  shutter_door.png  the blast shutter over the double doors (drops in), shutter_exit.png the left one
  beacon.png        a red alarm beacon on its arm (drops from the ceiling), beacon_glow.png its light
  floor_half_l/r.png  the lounge carpet over the seam, in two halves (they slide apart)
  pit.png           what's under the floor: a lit shaft, pistons, cables
  screen_*.png      the giant computer's screen: off, idle
Unscaled renders go to assets/gssm/source/lab3_src.png. Run from game4/:  python tools/build_lab3.py
"""
from pathlib import Path
import sys
import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_blue_wing import Canvas, H, CEIL, FLOOR_Y, OUT, _shade  # noqa: E402
import build_teacher_hall as th  # noqa: E402
import build_boys_dorm as bd  # noqa: E402

noise = th.noise
W = 480
LAB = OUT / "lab3"
ROOT_ENEMIES = Path(__file__).resolve().parent.parent / "assets" / "enemies"
STEEL_D = (46, 50, 58)
STEEL = (70, 76, 86)
STEEL_L = (104, 112, 124)
SEAM = (24, 26, 32)
CYAN = (90, 230, 240)
CYAN_D = (30, 110, 130)
HAZ_Y, HAZ_K = (226, 180, 40), (30, 28, 26)
SCREEN = (20, 26, 96, 70)          # the giant screen: x0, y0, x1, y1


def panel_wall(c, light):
    """Dark steel wall panels, 24 px wide, riveted, with glowing cyan seams between some."""
    for x in range(W):
        for y in range(CEIL + 2, FLOOR_Y - 6):
            k = 0.92 + 0.1 * noise(x, y, 31)
            col = STEEL if (x // 24) % 2 == 0 else _shade(STEEL, 0.9)
            c.px(x, y, _shade(col, k))
    for x0 in range(0, W, 24):
        c.rect(x0, CEIL + 2, x0 + 1, FLOOR_Y - 6, SEAM)
        c.rect(x0 + 1, CEIL + 2, x0 + 2, FLOOR_Y - 6, STEEL_L)
        for y in (CEIL + 6, FLOOR_Y - 10):
            c.px(x0 + 4, y, STEEL_L)
            c.px(x0 + 20, y, STEEL_L)
            c.px(x0 + 4, y + 1, SEAM)
            c.px(x0 + 20, y + 1, SEAM)
    # a horizontal band at hand height, a lit strip in it
    c.rect(0, 80, W, 84, STEEL_D)
    c.rect(0, 81, W, 82, CYAN_D)
    for x in range(0, W, 3):
        if noise(x, 5, 41) > 0.35:
            c.px(x, 81, CYAN)
    # the kick band, hazard stripes
    for x in range(W):
        for y in range(FLOOR_Y - 6, FLOOR_Y):
            c.px(x, y, HAZ_Y if ((x + y) // 4) % 2 == 0 else HAZ_K)
    c.rect(0, FLOOR_Y - 6, W, FLOOR_Y - 5, (20, 20, 22))


def lab_ceiling(c, light):
    c.rect(0, 0, W, CEIL + 2, (36, 38, 44))
    for x in range(0, W, 6):
        c.rect(x, 0, x + 1, CEIL, (52, 56, 64))
    for y in range(2, CEIL, 4):
        c.rect(0, y, W, y + 1, (52, 56, 64))
    c.rect(0, CEIL, W, CEIL + 2, (20, 22, 26))
    for fx0, fx1 in ((60, 110), (150, 190), (290, 340), (390, 430)):   # strip lights, cold white
        c.rect(fx0, CEIL - 3, fx1, CEIL, (230, 246, 250))
        c.rect(fx0, CEIL - 1, fx1, CEIL, (170, 200, 210))


def deck(c, light):
    """Steel deck plate: diamond tread, plate seams, and the seam down the middle."""
    for x in range(W):
        for y in range(FLOOR_Y, H):
            base = (62, 66, 74) if ((x // 32) + (y // 12)) % 2 == 0 else (58, 62, 70)
            col = _shade(base, 0.92 + 0.12 * noise(x, y, 51))
            if (x + 2 * y) % 7 == 0 and (x - 2 * y) % 7 == 3:
                col = _shade(col, 1.35)
            c.px(x, y, col)
    for x in range(0, W, 32):
        c.rect(x, FLOOR_Y, x + 1, H, (34, 36, 42))
    c.rect(0, FLOOR_Y, W, FLOOR_Y + 1, (30, 32, 38))
    # the split: a lit seam and hazard edges
    for sx in (190, 290):
        for y in range(FLOOR_Y + 2, H):
            c.px(sx, y, HAZ_Y if (y // 3) % 2 == 0 else HAZ_K)
            c.px(sx + 1, y, HAZ_Y if (y // 3) % 2 == 1 else HAZ_K)
    for y in range(FLOOR_Y + 2, H):
        c.px(240, y, (14, 14, 18))
        c.px(241, y, CYAN_D)


def computer(c, light):
    x0, y0, x1, y1 = SCREEN
    c.rect(x0 - 6, y0 - 6, x1 + 6, FLOOR_Y - 6, STEEL_D)              # the frame, floor to near ceiling
    c.rect(x0 - 6, y0 - 6, x1 + 6, y0 - 5, STEEL_L)
    c.rect(x0 - 2, y0 - 2, x1 + 2, y1 + 2, (12, 12, 16))               # bezel
    c.rect(x0, y0, x1, y1, (8, 18, 24))                                # the screen, off (screen_*.png go on top)
    # the console desk under it: keys, a slanted top
    c.rect(x0 - 8, 88, x1 + 8, 92, STEEL_L)
    c.rect(x0 - 8, 92, x1 + 8, FLOOR_Y - 6, STEEL_D)
    for kx in range(x0, x1, 4):
        for ky in (89, 90):
            if noise(kx, ky, 61) > 0.3:
                c.px(kx + (ky % 2), ky, (40, 44, 52) if noise(kx, ky, 62) > 0.2 else CYAN)
    for i, ly in enumerate(range(95, FLOOR_Y - 8, 4)):                 # status lights down the front
        for lx in range(x0, x1, 6):
            c.px(lx, ly, CYAN if noise(lx, ly, 63) > 0.5 else (230, 60, 50) if noise(lx, ly, 64) > 0.85 else (40, 60, 64))
    # cables off the top into the ceiling
    for cx in (x0 + 8, x0 + 30, x1 - 12):
        c.rect(cx, CEIL + 2, cx + 2, y0 - 6, (22, 22, 26))


def vat(c, light, x0, x1):
    """A tall glass vat: a steel base and cap, green-cyan liquid, bubbles, lit from below."""
    top, bot = 30, FLOOR_Y - 6
    c.rect(x0 - 2, top - 6, x1 + 2, top, STEEL_L)                      # cap
    c.rect(x0 - 2, top - 2, x1 + 2, top, STEEL_D)
    c.rect(x0 + (x1 - x0) // 2 - 2, CEIL + 2, x0 + (x1 - x0) // 2 + 2, top - 6, (22, 22, 26))   # its pipe
    c.rect(x0 - 3, bot - 10, x1 + 3, bot + 6, STEEL_D)                 # base
    c.rect(x0 - 3, bot - 10, x1 + 3, bot - 9, STEEL_L)
    for x in range(x0, x1):
        for y in range(top, bot - 10):
            u = (x - x0) / max(1, x1 - x0 - 1)
            edge = 1.0 - 0.45 * abs(u - 0.5) * 2
            liquid = y > top + 6
            base = (70, 200, 190) if liquid else (150, 200, 210)
            col = _shade(base, (0.55 + 0.35 * edge) * (0.9 + 0.1 * noise(x, y, 71)))
            if liquid and noise(x, y, 72) > 0.975:
                col = (200, 255, 250)                                  # bubbles
            c.px(x, y, col)
        c.px(x, top + 6, (170, 250, 240))                              # the liquid's surface
    c.rect(x0 + 2, top + 2, x0 + 3, bot - 12, (220, 250, 250))         # glass glint
    for lx in range(x0, x1 + 1, 4):
        c.px(lx, bot - 4, CYAN)
    light[top:bot, x0 - 8:x1 + 8] += 0.12


def racks(c, light, x0, x1):
    for rx in range(x0, x1, 22):
        c.rect(rx, 34, rx + 20, FLOOR_Y - 6, (28, 30, 36))
        c.rect(rx, 34, rx + 20, 35, STEEL_L)
        c.rect(rx + 19, 34, rx + 20, FLOOR_Y - 6, (18, 18, 22))
        for uy in range(38, FLOOR_Y - 10, 4):
            c.rect(rx + 2, uy, rx + 18, uy + 3, (44, 48, 56))
            c.rect(rx + 2, uy, rx + 18, uy + 1, (60, 64, 72))
            for lx in range(rx + 3, rx + 10, 2):
                n = noise(lx, uy, 81)
                c.px(lx, uy + 2, CYAN if n > 0.55 else (90, 230, 90) if n > 0.4 else (230, 160, 50) if n > 0.33 else (30, 34, 40))
    # cable trunks looping across the top
    for k in range(3):
        y = 24 + k * 3
        for x in range(x0, x1):
            c.px(x, y + int(2 * np.sin((x + k * 9) / 11.0)), (20, 20, 24))


def blast_door(c, cx, half=27):
    x0, x1 = cx - half, cx + half
    c.rect(x0 - 4, 38, x1 + 4, FLOOR_Y - 6, (30, 32, 38))              # the frame (the shutter fills it)
    c.rect(x0 - 4, 38, x1 + 4, 40, STEEL_L)
    for x in range(x0 - 4, x1 + 4):
        for y in range(32, 38):
            c.px(x, y, HAZ_Y if ((x + y) // 4) % 2 == 0 else HAZ_K)


def shutter(w, h, seed):
    """A heavy steel roll shutter: horizontal slats, a hazard-striped bottom bar, scuffs."""
    c = Canvas(w, seed, alpha=True)
    for y in range(0, h):
        for x in range(w):
            slat = (y // 5) % 2
            col = _shade((96, 100, 110) if slat else (84, 88, 98), 0.9 + 0.15 * noise(x, y, seed))
            if y % 5 == 0:
                col = (40, 42, 48)
            c.px(x, y, col)
    for x in range(w):
        for y in range(h - 6, h):
            c.px(x, y, HAZ_Y if ((x + y) // 3) % 2 == 0 else HAZ_K)
    c.rect(0, 0, 1, h, (30, 30, 34))
    c.rect(w - 1, 0, w, h, (30, 30, 34))
    return c


def save_layer(c, name, h):
    arr = np.clip(c.img[:h], 0, 255).astype(np.uint8)
    a = c.a[:h]
    im = Image.fromarray(np.dstack([arr, a]), "RGBA")
    im.save(LAB / name)
    return im


def main():
    LAB.mkdir(exist_ok=True)
    c = Canvas(W, 9001)
    light = np.full((H, W), 0.9, np.float32)
    lab_ceiling(c, light)
    panel_wall(c, light)
    deck(c, light)
    computer(c, light)
    for vx in (110, 139, 168):
        vat(c, light, vx, vx + 24)
    blast_door(c, 240)
    racks(c, light, 280, 390)
    # the double doors, behind where the shutter comes down (seen again once it lifts)
    bd.trim(bd.MAROON)
    bd.double_door(c, 240)
    # the printer (its paper gone by now) and the round table: kept from the lounge
    bd.printer(c, bd.PRINTER3, paper=False)
    c.rect(436, 78, 470, 81, bd.TABLE)
    c.rect(436, 78, 470, 79, bd.TABLE_L)
    c.rect(452, 81, 455, FLOOR_Y + 6, (40, 40, 44))
    c.rect(444, FLOOR_Y + 6, 463, FLOOR_Y + 8, (40, 40, 44))
    # the way out, cut off left, behind its shutter frame
    c.rect(0, 30, 12, FLOOR_Y - 6, (16, 16, 20))
    c.rect(12, 30, 14, FLOOR_Y - 6, STEEL_L)
    yy, xx = np.mgrid[0:H, 0:W]
    for fc in (85, 170, 315, 410):
        light += 0.10 * np.exp(-((xx - fc) / 60.0) ** 2)
    (OUT / "source").mkdir(exist_ok=True)
    src = np.clip(c.img.astype(np.float32) * light[..., None], 0, 255).astype(np.uint8)
    Image.fromarray(src, "RGB").save(OUT / "source" / "lab3_src.png")
    c.save("bg_lab3.png", light, colors=200)
    bd.table_button("bg_lab3.png")
    bd.trim(bd.BLUES)

    # the moving parts
    s = shutter(62, FLOOR_Y - 6 - 38, 9101)
    save_layer(s, "shutter_door.png", FLOOR_Y - 6 - 38)
    s = shutter(14, FLOOR_Y - 6 - 30, 9102)
    save_layer(s, "shutter_exit.png", FLOOR_Y - 6 - 30)
    # the alarm beacon on its arm: an arm 40 tall, a red dome on a black base
    b = Canvas(12, 9103, alpha=True)
    b.rect(5, 0, 7, 40, (30, 30, 34))
    b.rect(1, 40, 11, 43, (24, 24, 28))
    b.rect(2, 43, 10, 49, (200, 30, 30))
    b.rect(3, 43, 9, 45, (255, 120, 110))
    b.rect(2, 48, 10, 49, (120, 14, 16))
    save_layer(b, "beacon.png", 50)
    # the floor over the seam, as the lounge has it, in two halves (they slide apart)
    lounge = Image.open(OUT / "bg_lounge3.png").convert("RGB")
    for nm, (fx0, fx1) in (("floor_half_l.png", (190, 241)), ("floor_half_r.png", (241, 291))):
        part = np.array(lounge.crop((fx0, FLOOR_Y, fx1, H)).convert("RGBA"))
        Image.fromarray(part).save(LAB / nm)
    # what's under the floor: a dark shaft, lit cyan from deep down, pistons and cables
    p = Canvas(100, 9104, alpha=True)
    for x in range(100):
        for y in range(H - FLOOR_Y):
            depth = y / (H - FLOOR_Y)
            p.px(x, y, _shade((20, 60, 70), 0.3 + 0.9 * depth))
    for px0 in (14, 46, 78):
        p.rect(px0, 4, px0 + 6, H - FLOOR_Y, (90, 96, 108))
        p.rect(px0 + 1, 4, px0 + 2, H - FLOOR_Y, (150, 160, 170))
    for k in range(4):
        for x in range(100):
            p.px(x, 10 + k * 6 + int(2 * np.sin(x / 7.0 + k)), (12, 12, 14))
    save_layer(p, "pit.png", H - FLOOR_Y)
    # the giant computer's screen, off and idle (the other states come with the lab-fix scene)
    sx0, sy0, sx1, sy1 = SCREEN
    off = Image.new("RGBA", (sx1 - sx0, sy1 - sy0), (8, 18, 24, 255))
    off.save(LAB / "screen_off.png")
    idle = Image.new("RGBA", (sx1 - sx0, sy1 - sy0), (10, 26, 36, 255))
    ip = idle.load()
    for y in range(sy1 - sy0):
        for x in range(sx1 - sx0):
            if y % 2 == 0:
                ip[x, y] = (12, 32, 44, 255)
    for y in range(6, sy1 - sy0 - 4, 4):
        n = int(10 + 50 * noise(3, y, 91))
        for x in range(4, min(sx1 - sx0 - 4, 4 + n)):
            ip[x, y] = (60, 200, 220, 255) if x < 8 else (40, 140, 160, 255)
    idle.save(LAB / "screen_idle.png")
    bench_and_towers()
    lab_fix_layers()
    print("wrote bg_lab3.png and", sorted(p.name for p in LAB.iterdir()))


def bench_and_towers():
    """Mecha Kirti's bench (Martin: a normal park bench, him wired to it) and the two data towers that
    come up out of the floor with it (scripts/battle/kirti_bench.gd)."""
    # a park bench, side on: green wooden slats, black cast-iron ends, 44 x 26
    b = Canvas(44, 9201, alpha=True)
    GRN, GRN_L, GRN_D = (52, 104, 62), (80, 140, 88), (30, 66, 38)
    IRON, IRON_L = (26, 26, 30), (64, 66, 72)
    for y0 in (2, 6):                               # the back slats
        b.rect(3, y0, 41, y0 + 3, GRN)
        b.rect(3, y0, 41, y0 + 1, GRN_L)
        b.rect(3, y0 + 2, 41, y0 + 3, GRN_D)
    for y0 in (13, 16):                             # the seat slats
        b.rect(1, y0, 43, y0 + 3, GRN)
        b.rect(1, y0, 43, y0 + 1, GRN_L)
        b.rect(1, y0 + 2, 43, y0 + 3, GRN_D)
    for x0 in (4, 38):                              # the iron ends: a back post and a scrolled leg
        b.rect(x0, 0, x0 + 3, 13, IRON)
        b.rect(x0, 0, x0 + 1, 13, IRON_L)
        b.rect(x0 - 1, 19, x0 + 4, 21, IRON)
        b.rect(x0 - 2, 21, x0, 26, IRON)
        b.rect(x0 + 3, 21, x0 + 5, 26, IRON)
        b.rect(x0 - 3, 25, x0 + 1, 26, IRON)
        b.rect(x0 + 2, 25, x0 + 6, 26, IRON)
    b.rect(5, 10, 39, 11, IRON)                     # the rail under the back
    for x in range(1, 43, 6):                       # nail heads
        b.px(x + 2, 14, IRON_L)
        b.px(x + 2, 17, IRON_L)
    save_layer(b, "bench.png", 26)
    # a data tower: a tall black cabinet, a green data screen, cyan rails, status lights, 18 x 64
    t = Canvas(18, 9202, alpha=True)
    t.rect(0, 0, 18, 64, (20, 22, 26))
    t.rect(0, 0, 18, 2, STEEL_L)
    t.rect(0, 0, 1, 64, (44, 48, 56))
    t.rect(17, 0, 18, 64, (10, 10, 12))
    t.rect(3, 5, 15, 30, (6, 20, 12))               # the screen (data scrolls over it in the game)
    t.rect(3, 5, 15, 6, (40, 120, 70))
    for y in range(34, 60, 3):
        t.rect(3, y, 15, y + 2, (34, 38, 46))
        for x in range(4, 14, 2):
            n = noise(x, y, 211)
            t.px(x, y, CYAN if n > 0.6 else (90, 230, 90) if n > 0.4 else (230, 60, 50) if n > 0.33 else (30, 34, 40))
    t.rect(1, 2, 2, 62, CYAN_D)
    t.rect(16, 2, 17, 62, CYAN_D)
    save_layer(t, "tower.png", 64)



def lab_fix_layers():
    """The lab-fix scene (Martin, 2026-12-26; sac_story _lab_fix): the bots' pieces floating in the three vats,
    the giant screen's states (the Claude mark, working, a giant green check), and the vat that slides out
    with Kirtinator in it."""
    sx0, sy0, sx1, sy1 = SCREEN
    sw, sh = sx1 - sx0, sy1 - sy0
    ORANGE = np.array((217, 119, 87), np.float32)
    def spark(img, cx, cy, r, rot=0.0, col=ORANGE):
        # the mark: a starburst of rounded, tapered rays round a hub (drawn 8x, then cut down to pixels)
        from PIL import ImageDraw
        S = 8
        big = Image.new("L", (img.width * S, img.height * S), 0)
        d = ImageDraw.Draw(big)
        n = 12
        for i in range(n):
            a = rot + i * 2 * np.pi / n
            ln = r * (1.0 if i % 2 == 0 else 0.86) * S
            w = r * 0.11 * S
            ux, uy = np.cos(a), np.sin(a)
            px, py = -uy, ux
            c0 = (cx * S, cy * S)
            d.polygon([(c0[0] + px * w, c0[1] + py * w), (c0[0] + ux * ln + px * w * 0.35, c0[1] + uy * ln + py * w * 0.35),
                       (c0[0] + ux * ln - px * w * 0.35, c0[1] + uy * ln - py * w * 0.35), (c0[0] - px * w, c0[1] - py * w)], fill=255)
        d.ellipse((cx * S - r * 0.17 * S, cy * S - r * 0.17 * S, cx * S + r * 0.17 * S, cy * S + r * 0.17 * S), fill=255)
        m = np.array(big.resize(img.size, Image.BOX)) > 90
        a = np.array(img).copy()
        a[m, :3] = col
        a[m, 3] = 255
        return Image.fromarray(a, "RGBA").copy()
    def dark(col=(26, 22, 20)):
        im = Image.new("RGBA", (sw, sh), col + (255,))
        p = im.load()
        for y in range(0, sh, 2):
            for x in range(sw):
                r, g, b, _ = p[x, y]
                p[x, y] = (r + 4, g + 4, b + 4, 255)
        return im
    spark(dark(), sw / 2, sh / 2 - 1, 15).save(LAB / "screen_claude.png")
    # working: a small spinning mark top-left, lines of code filling in, a progress bar
    for f in range(4):
        im = spark(dark(), 7, 7, 5, rot=f * 0.6)
        p = im.load()
        for i, y in enumerate(range(5, sh - 10, 3)):
            if i > 2 + f * 3:
                break
            n = int(8 + 44 * noise(f * 0 + 5, y, 93))
            x0 = 15 + (4 if noise(7, y, 94) > 0.5 else 0)
            for x in range(x0, min(sw - 3, x0 + n)):
                if noise(x, y, 95) > 0.18:
                    p[x, y] = (230, 200, 170, 255) if x < x0 + 6 else (150, 150, 140, 255)
        for x in range(4, sw - 4):
            p[x, sh - 6] = (60, 50, 46, 255)
            p[x, sh - 5] = (60, 50, 46, 255)
            if x < 4 + (sw - 8) * (f + 1) // 4:
                p[x, sh - 6] = (217, 119, 87, 255)
                p[x, sh - 5] = (180, 90, 64, 255)
        im.save(LAB / f"screen_work_{f}.png")
    # done: a giant green check
    im = Image.new("RGBA", (sw, sh), (10, 40, 20, 255))
    p = im.load()
    for y in range(0, sh, 2):
        for x in range(sw):
            p[x, y] = (14, 48, 26, 255)
    pts = [(sw * 0.28, sh * 0.52), (sw * 0.44, sh * 0.78), (sw * 0.74, sh * 0.2)]
    yy, xx = np.mgrid[0:sh, 0:sw]
    a = np.array(im)
    def seg(p0, p1, w):
        (x0, y0), (x1, y1) = p0, p1
        vx, vy = x1 - x0, y1 - y0
        t = np.clip(((xx - x0) * vx + (yy - y0) * vy) / (vx * vx + vy * vy), 0, 1)
        return np.hypot(xx - (x0 + t * vx), yy - (y0 + t * vy)) < w
    m = seg(pts[0], pts[1], 4.2) | seg(pts[1], pts[2], 4.2)
    m2 = seg(pts[0], pts[1], 2.4) | seg(pts[1], pts[2], 2.4)
    a[m, :3] = (40, 170, 70)
    a[m2, :3] = (90, 240, 120)
    Image.fromarray(a, "RGBA").save(LAB / "screen_check.png")

    # the bots' pieces, floating in the vats (each layer is a vat's inside: 24 wide, y 37-96)
    rng = np.random.default_rng(9301)
    for bot in ("firbot", "irtijbot", "kimreybot"):
        sheet = Image.open(ROOT_ENEMIES / f"{bot}_down.png").convert("RGBA")
        fr = sheet.crop((0, 0, 128, sheet.height))
        bb = fr.getbbox()
        fr = fr.crop(bb)
        k = 34.0 / max(fr.width, fr.height)
        fr = fr.resize((max(1, int(fr.width * k)), max(1, int(fr.height * k))), Image.NEAREST)
        a = np.array(fr)
        h, w = a.shape[:2]
        seeds = rng.uniform((0, 0), (w, h), (4, 2))
        yy, xx = np.mgrid[0:h, 0:w]
        own = np.argmin([(xx - sx) ** 2 + (yy - sy) ** 2 for sx, sy in seeds], axis=0)
        out = np.zeros((60, 24, 4), np.uint8)
        for i in range(4):
            m = (own == i) & (a[..., 3] > 100)
            if m.sum() < 6:
                continue
            ys, xs = np.nonzero(m)
            piece = np.zeros((ys.max() - ys.min() + 1, xs.max() - xs.min() + 1, 4), np.uint8)
            piece[ys - ys.min(), xs - xs.min()] = a[ys, xs]
            piece = np.array(Image.fromarray(piece).rotate(rng.uniform(-40, 40), expand=True, resample=Image.NEAREST))
            ph, pw = piece.shape[:2]
            ph, pw = min(ph, 60), min(pw, 24)
            piece = piece[:ph, :pw]
            ox = int(rng.integers(0, max(1, 24 - pw + 1)))
            oy = int(4 + i * 13 + rng.integers(-2, 3))
            oy = min(max(0, oy), 60 - ph)
            sel = piece[..., 3] > 100
            region = out[oy:oy + ph, ox:ox + pw]
            col = piece[..., :3].astype(np.float32) * np.array((0.7, 0.95, 0.92)) + np.array((10, 30, 28))
            region[sel, :3] = np.clip(col[sel], 0, 255).astype(np.uint8)
            region[sel, 3] = 235
        Image.fromarray(out, "RGBA").save(LAB / f"vat_{bot}.png")
    # the fourth vat: the one that slides out with Kirtinator in it (lab_fix.gd draws him inside)
    v = Canvas(30, 9302, alpha=True)
    top, bot = 0, 82
    v.rect(0, 0, 30, 6, STEEL_L)
    v.rect(0, 4, 30, 6, STEEL_D)
    v.rect(0, bot - 10, 30, bot, STEEL_D)
    v.rect(0, bot - 10, 30, bot - 9, STEEL_L)
    for x in range(30, 0, -1):
        pass
    for lx in range(2, 29, 4):
        v.px(lx, bot - 5, CYAN)
    save_layer(v, "vat_frame.png", bot)
    g = Image.new("RGBA", (26, bot - 16), (0, 0, 0, 0))
    gp = g.load()
    for x in range(26):
        u = x / 25.0
        edge = 1.0 - 0.45 * abs(u - 0.5) * 2
        for y in range(bot - 16):
            liquid = y > 5
            base = (70, 200, 190) if liquid else (150, 200, 210)
            c = _shade(base, (0.55 + 0.35 * edge))
            gp[x, y] = tuple(int(v) for v in c) + ((120 if liquid else 70),)
            if liquid and noise(x, y, 9303) > 0.975:
                gp[x, y] = (200, 255, 250, 200)
        gp[x, 5] = (170, 250, 240, 200)
    for y in range(2, bot - 18):
        gp[2, y] = (220, 250, 250, 200)
    g.save(LAB / "vat_glass.png")


if __name__ == "__main__":
    main()
