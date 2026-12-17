#!/usr/bin/env python3
"""Builds game4/assets from the recovered Godot 3 project (game/) and makes placeholder art and sounds.

Run from the repo root:  python3 game4/tools/build_assets.py
Needs: Pillow, numpy.

What it does
  1. Copies the old art (intro, school level, Martin, Jake, HUD) and music, resized for how big
     it is actually drawn on screen, so the game loads less texture memory.
  2. Draws PLACEHOLDER pixel art for Mary (in-game sprite at corruption 0-8 + skinwalker, and
     every portrait the dialogue file asks for). Replace these with real art: same file names.
  3. Synthesises PLACEHOLDER sound effects (dialogue blip, punch, whoosh, gore fall, drone,
     sting). Replace with real recordings: same file names.

Files you have replaced are safe: placeholders are only written when the file is missing or
when you pass --force-placeholders.
"""
import json
import math
import shutil
import sys
import wave
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OLD = ROOT / "game"
NEW = ROOT / "game4"
A = NEW / "assets"
FORCE = "--force-placeholders" in sys.argv


def out(rel):
    p = A / rel
    p.parent.mkdir(parents=True, exist_ok=True)
    return p


def save_png(img, rel):
    img.save(out(rel), optimize=True)


# ---------------------------------------------------------------- 1. old art

def half(path):
    """Halve a 863px-tall sprite sheet (frames were drawn at ~0.25x, so 0.5x keeps 2x detail)."""
    im = Image.open(path).convert("RGBA")
    w, h = im.size
    if h % 2:
        pad = Image.new("RGBA", (w, h + 1))
        pad.paste(im, (0, 0))
        im = pad
    if w % 2:
        pad = Image.new("RGBA", (w + 1, im.size[1]))
        pad.paste(im, (0, 0))
        im = pad
    return im.reduce(2)


def build_old_art():
    # Intro: screensaver logo (7 colours) and the title screen layers.
    for i in range(1, 8):
        im = Image.open(OLD / f"Intro/DvD/dvd{i}.png").convert("RGBA")
        save_png(im.resize((386, 261), Image.LANCZOS), f"intro/logo_{i}.png")
    for src, dst in [("background1", "title_checker"), ("background_martin", "title_martin"),
                     ("background_title", "title_logo"), ("background_button", "title_press"),
                     ("background_over", "title_border")]:
        im = Image.open(OLD / f"Intro/Screen/{src}.png").convert("RGBA")
        save_png(im.resize((1024, 600), Image.LANCZOS), f"intro/{dst}.png")
    # Studio logo: the pixels where background2 differs from background1 in the top-right corner.
    b1 = np.asarray(Image.open(OLD / "Intro/Screen/background1.png").convert("RGBA")).astype(int)
    b2 = np.asarray(Image.open(OLD / "Intro/Screen/background2.png").convert("RGBA")).astype(int)
    diff = np.abs(b1 - b2).sum(axis=2) > 30
    diff[:, :1300] = False
    diff[:, 1530:] = False
    diff[:40, :] = False
    diff[200:, :] = False
    ys, xs = np.nonzero(diff)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    logo = b2[y0:y1, x0:x1].copy()
    logo[..., 3] = np.where(diff[y0:y1, x0:x1], 255, 0)
    im = Image.fromarray(logo.astype(np.uint8), "RGBA")
    k = 1024 / 1571
    save_png(im.resize((max(1, int(im.width * k)), max(1, int(im.height * k))), Image.LANCZOS), "intro/studio_logo.png")
    (A / "intro/studio_logo.txt").write_text(f"{int(x0 * k)} {int(y0 * 600 / 922)}\n")

    # School level (drawn at 1.5x, kept at full size).
    for f in ["trees2", "cameratest1", "trees3", "sun1", "sun2", "revision1"]:
        shutil.copy(OLD / f"Background/{f}.png", out(f"level/{f}.png"))

    # Characters.
    for f in ["FIREBALL_FINAL", "WALK_FINAL", "PUNCH_FINAL", "CROUCH_FINAL", "CROUCH-PUNCH_FINAL", "STUN", "SLIDEPUNCH_FINAL"]:
        save_png(half(OLD / f"Martin_ANIMATIONS/{f}.png"), f"martin/{f.lower().replace('-', '_')}.png")
    for f in ["Jake_Idle.png", "Jake_Stun.png", "Jake_Walking.png", "Jake_Attack.png", "Jake_Falling2.PNG"]:
        save_png(half(OLD / f"Jake_ANIMATIONS/{f}"), f"jake/{Path(f).stem.lower()}.png")

    # HUD.
    for f in ["base_background", "base", "healthy"]:
        shutil.copy(OLD / f"UI_ANIMATIONS/{f}.png", out(f"hud/{f}.png"))
    for n in range(5, 53):
        shutil.copy(OLD / f"UI_ANIMATIONS/health/{n}.png", out(f"hud/health_{n - 5:02d}.png"))
    for n in range(0, 9):
        shutil.copy(OLD / f"UI_ANIMATIONS/stamina/{n}.png", out(f"hud/stamina_{n}.png"))
    shutil.copy(OLD / "UI_ANIMATIONS/lives/heart3.png", out("hud/hearts_3.png"))

    # Music.
    for f in ["stage1.mp3", "selecting.mp3"]:
        shutil.copy(OLD / f"Sounds/{f}", out(f"audio/{f}"))


# ---------------------------------------------------------------- 2. Mary placeholders

def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(len(a)))


def palette(c):
    t = min(1.0, c / 8.0)
    return {
        "out": (40, 20, 30, 255),
        "hair": lerp((255, 126, 182, 255), (110, 85, 95, 255), t),
        "hair2": lerp((214, 80, 140, 255), (70, 50, 60, 255), t),
        "skin": lerp((255, 224, 204, 255), (178, 176, 170, 255), t ** 0.8),
        "skin2": lerp((240, 190, 170, 255), (130, 125, 122, 255), t ** 0.8),
        "blush": lerp((255, 150, 165, 255), (150, 120, 120, 255), t),
        "iris": lerp((60, 110, 255, 255), (20, 20, 40, 255), min(1, c / 2)),
        "white": (250, 250, 255, 255),
        "uni": lerp((245, 245, 250, 255), (185, 185, 180, 255), t),
        "navy": lerp((45, 55, 125, 255), (35, 35, 50, 255), t),
        "red": (220, 40, 60, 255),
        "shoe": (90, 50, 30, 255),
        "blood": (120, 0, 10, 255),
        "void": (8, 4, 6, 255),
    }


def draw_mary_sprite(c, frame):
    """In-game Mary, 40x64 pixel grid, facing right. frame: 0 idle, 1/2 walk."""
    p = palette(c)
    stretch = 1.0 + max(0, c - 4) * 0.07          # she gets taller from c5
    lift = [0, 1, -1][frame]
    leg = int(round(8 * stretch))
    body_top = 30 + int(round((stretch - 1) * 12))   # the neck stretches a little too
    torso_h = int(14 * stretch)
    H = body_top + torso_h + 8 + leg + 6
    im = Image.new("RGBA", (40, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # twin tails + bows
    tail_len = 30 + max(0, c - 5) * 4
    d.rectangle([4, 14, 9, 14 + tail_len], fill=p["hair2"])
    d.rectangle([31, 14, 36, 14 + tail_len], fill=p["hair2"])
    if c < 7:
        d.rectangle([3, 11, 10, 14], fill=p["red"])
        d.rectangle([30, 11, 37, 14], fill=p["red"])
    # head (stays the same size; the body stretches)
    d.ellipse([9, 4, 31, 28], fill=p["skin"], outline=p["out"])
    d.ellipse([8, 2, 32, 17], fill=p["hair"])
    d.polygon([(9, 12), (12, 18), (15, 13), (18, 18), (21, 13), (24, 18), (27, 13), (30, 17), (31, 10), (9, 10)], fill=p["hair"])
    # eyes (shifted 1px toward facing)
    for ex in (15, 23):
        if c >= 3:
            d.rectangle([ex, 17, ex + 3, 22], fill=p["void"])
            if c >= 4:
                d.point((ex + 1, 19), fill=(200, 0, 0, 255))
        else:
            d.rectangle([ex, 17, ex + 3, 22], fill=p["out"])
            d.rectangle([ex, 19, ex + 3, 22], fill=p["iris"])
            if c == 0:
                d.point((ex, 17), fill=p["white"])
                d.point((ex + 1, 17), fill=p["white"])
        if c >= 5:
            d.line([ex + 1, 23, ex + 1, 26 + (c - 5)], fill=p["blood"])
    if c <= 2:
        d.rectangle([12, 23, 14, 24], fill=p["blush"])
        d.rectangle([26, 23, 28, 24], fill=p["blush"])
    # mouth
    if c >= 6:
        d.rectangle([13, 25, 29, 27], fill=p["void"])
        for x in range(13, 30, 2):
            d.point((x, 25), fill=p["white"])
    elif c >= 2:
        d.line([17, 25, 25, 25], fill=p["out"])
        d.point((16, 24), fill=p["out"]); d.point((26, 24), fill=p["out"])
    else:
        d.line([19, 25, 21, 25], fill=p["out"])
    # neck + body (stretched)
    nb = 28
    d.rectangle([18, nb, 22, body_top], fill=p["skin2"])
    d.rectangle([12, body_top, 28, body_top + torso_h], fill=p["uni"], outline=p["out"])
    d.polygon([(12, body_top), (28, body_top), (20, body_top + 5)], fill=p["navy"])
    if c < 7:
        d.rectangle([18, body_top + 3, 22, body_top + 6], fill=p["red"])
    arm_len = int(12 * stretch) + max(0, c - 5) * 3
    swing = [0, 1, -1][frame]
    d.rectangle([9, body_top + 1 + swing, 12, body_top + arm_len + swing], fill=p["uni"], outline=p["out"])
    d.rectangle([28, body_top + 1 - swing, 31, body_top + arm_len - swing], fill=p["uni"], outline=p["out"])
    d.rectangle([9, body_top + arm_len + 1 + swing, 12, body_top + arm_len + 3 + swing], fill=p["skin"])
    d.rectangle([28, body_top + arm_len + 1 - swing, 31, body_top + arm_len + 3 - swing], fill=p["skin"])
    sk = body_top + torso_h
    d.polygon([(11, sk), (29, sk), (31, sk + 8), (9, sk + 8)], fill=p["navy"], outline=p["out"])
    for x in (14, 18, 22, 26):
        d.line([x, sk + 1, x, sk + 7], fill=p["out"])
    lg = sk + 8
    for i, lx in enumerate((14, 23)):
        dy = lift if i == 0 else -lift
        d.rectangle([lx, lg, lx + 3, lg + 2], fill=p["skin"])
        d.rectangle([lx, lg + 2, lx + 3, lg + leg + dy], fill=p["white"] if c < 6 else p["skin2"])
        d.rectangle([lx - 1, lg + leg + 1 + dy, lx + 3, min(H - 1, lg + leg + 3 + dy)], fill=p["shoe"])
    return im.resize((im.width * 3, im.height * 3), Image.NEAREST)


def draw_skinwalker(frame):
    """What Mary really is. 40x100 grid."""
    H = 100
    im = Image.new("RGBA", (48, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    skin, dark, void = (196, 190, 182, 255), (120, 112, 108, 255), (5, 2, 4, 255)
    hair = (90, 60, 72, 255)
    d.line([12, 8, 6, 60], fill=hair, width=2)
    d.line([36, 8, 42, 64], fill=hair, width=2)
    d.ellipse([14, 2, 34, 30], fill=skin, outline=dark)
    d.ellipse([16, 10, 22, 18], fill=void)
    d.ellipse([26, 10, 32, 18], fill=void)
    d.rectangle([14, 20, 34, 28], fill=void)
    for x in range(15, 34, 2):
        d.line([x, 20, x, 22], fill=(235, 230, 220, 255))
        d.line([x + 1, 26, x + 1, 28], fill=(235, 230, 220, 255))
    d.line([24, 30, 24, 36], fill=dark, width=3)
    d.polygon([(16, 36), (32, 36), (30, 66), (18, 66)], fill=skin, outline=dark)
    for y in range(40, 60, 4):
        d.line([18, y, 30, y], fill=dark)
    s = [0, 2, -2][frame]
    d.line([16, 38, 6, 70 + s], fill=skin, width=3)
    d.line([32, 38, 42, 70 - s], fill=skin, width=3)
    for fx, fy in ((6, 70 + s), (42, 70 - s)):
        for k in (-2, 0, 2):
            d.line([fx, fy, fx + k, fy + 6], fill=dark)
    d.line([20, 66, 16 - s, 98], fill=skin, width=3)
    d.line([28, 66, 32 + s, 98], fill=skin, width=3)
    return im.resize((im.width * 3, im.height * 3), Image.NEAREST)


def draw_portrait(face, c):
    """Bust portrait, 80x80 grid scaled to 320x320."""
    p = palette(c)
    im = Image.new("RGBA", (80, 80), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    o = p["out"]
    # hair behind + tails
    d.rectangle([6, 30, 20, 80], fill=p["hair2"])
    d.rectangle([60, 30, 74, 80], fill=p["hair2"])
    d.ellipse([12, 4, 68, 62], fill=p["hair"])
    # uniform
    d.rectangle([14, 70, 66, 80], fill=p["uni"], outline=o)
    d.polygon([(14, 70), (66, 70), (40, 80)], fill=p["navy"])
    if c < 7:
        d.polygon([(34, 72), (46, 72), (40, 78)], fill=p["red"])
    d.rectangle([34, 60, 46, 72], fill=p["skin2"])
    # face (longer jaw from c6)
    jaw = 66 + max(0, c - 5) * 3
    d.ellipse([18, 14, 62, jaw], fill=p["skin"], outline=o)
    # bangs
    pts = [(16, 30), (16, 12), (64, 12), (64, 30)]
    zig = [(64, 30), (58, 22), (53, 31), (47, 21), (41, 30), (35, 21), (29, 31), (23, 22), (16, 30)]
    d.polygon(pts[:3] + zig, fill=p["hair"])
    if c < 7:
        for bx in (14, 66):
            d.polygon([(bx - 6, 22), (bx, 26), (bx - 6, 30)], fill=p["red"])
            d.polygon([(bx + 6, 22), (bx, 26), (bx + 6, 30)], fill=p["red"])

    L, R, EY = 31, 49, 42

    def eye_open(cx, h=10, hl=True, small_pupil=False, heart=False):
        top = EY - h // 2
        d.rectangle([cx - 4, top, cx + 4, EY + 5], fill=p["white"])
        d.rectangle([cx - 3, top + 2, cx + 3, EY + 5], fill=p["iris"])
        if heart:
            hc = (230, 40, 90, 255)
            d.polygon([(cx - 3, EY), (cx, EY + 4), (cx + 3, EY), (cx + 2, EY - 2), (cx, EY - 1), (cx - 2, EY - 2)], fill=hc)
        elif small_pupil:
            d.rectangle([cx - 1, EY, cx, EY + 1], fill=o)
        else:
            d.rectangle([cx - 2, EY, cx + 1, EY + 3], fill=o)
        if hl and c == 0:
            d.rectangle([cx - 3, top + 2, cx - 2, top + 3], fill=p["white"])
            d.point((cx + 2, EY + 3), fill=p["white"])
        d.line([cx - 5, top, cx + 5, top], fill=o, width=2)

    def eye_half(cx):
        d.rectangle([cx - 4, EY, cx + 4, EY + 4], fill=p["white"])
        d.rectangle([cx - 3, EY + 1, cx + 3, EY + 4], fill=p["iris"])
        d.rectangle([cx - 1, EY + 2, cx, EY + 4], fill=o)
        d.line([cx - 5, EY, cx + 5, EY], fill=o, width=2)

    def eye_arc(cx):  # ^ happy closed
        d.line([cx - 4, EY + 2, cx, EY - 2], fill=o, width=2)
        d.line([cx, EY - 2, cx + 4, EY + 2], fill=o, width=2)

    def eye_squeeze(cx, left):  # > <
        if left:
            d.line([cx - 4, EY - 3, cx + 3, EY], fill=o, width=2)
            d.line([cx + 3, EY, cx - 4, EY + 3], fill=o, width=2)
        else:
            d.line([cx + 4, EY - 3, cx - 3, EY], fill=o, width=2)
            d.line([cx - 3, EY, cx + 4, EY + 3], fill=o, width=2)

    def brows(kind):
        if kind == "worried":
            d.line([L - 5, 33, L + 4, 31], fill=o, width=2)
            d.line([R - 4, 31, R + 5, 33], fill=o, width=2)
        elif kind == "angry":
            d.line([L - 5, 31, L + 4, 34], fill=o, width=2)
            d.line([R - 4, 34, R + 5, 31], fill=o, width=2)
        elif kind == "uneven":
            d.line([L - 5, 33, L + 4, 33], fill=o, width=2)
            d.line([R - 4, 30, R + 5, 31], fill=o, width=2)
        elif kind == "flat":
            d.line([L - 5, 34, L + 4, 34], fill=o, width=2)
            d.line([R - 4, 34, R + 5, 34], fill=o, width=2)

    def blush(big=False):
        if c <= 2:
            h = 3 if big else 2
            d.rectangle([21, 50, 27, 50 + h], fill=p["blush"])
            d.rectangle([53, 50, 59, 50 + h], fill=p["blush"])

    def sweat():
        d.polygon([(60, 30), (58, 36), (62, 36)], fill=(150, 200, 255, 255))

    def tears(stream=False):
        tc = (140, 200, 255, 255)
        for cx in (L, R):
            d.rectangle([cx - 3, EY + 4, cx + 3, EY + 5], fill=tc)
            if stream:
                d.line([cx + 2, EY + 6, cx + 2, EY + 14], fill=tc, width=2)

    my = 56 + max(0, c - 5) * 2
    face_kind = face
    # corruption overrides the eyes from c3
    if c >= 3:
        for cx in (L, R):
            d.ellipse([cx - 5, EY - 5, cx + 5, EY + 6], fill=p["void"])
            if c >= 7:
                d.rectangle([cx - 1, EY, cx, EY + 1], fill=(220, 0, 0, 255))
            else:
                d.point((cx, EY), fill=(240, 240, 240, 255))
            if c >= 4:
                d.rectangle([cx - 5, EY + 6, cx + 5, EY + 7], fill=p["skin2"])
            if c >= 5:
                d.line([cx, EY + 6, cx, EY + 6 + (c - 4) * 3], fill=p["blood"], width=2)
    else:
        if face_kind in ("normal", "blank"):
            eye_open(L, hl=face_kind != "blank"); eye_open(R, hl=face_kind != "blank")
        elif face_kind == "scared":
            eye_open(L, h=12, small_pupil=True); eye_open(R, h=12, small_pupil=True); brows("worried"); sweat()
        elif face_kind == "teary":
            eye_open(L); eye_open(R); brows("worried"); tears(stream=True)
        elif face_kind == "tsundere":
            eye_squeeze(L, True); eye_squeeze(R, False); brows("angry")
            d.polygon([(62, 18), (66, 14), (64, 20), (70, 18), (65, 22)], fill=(230, 30, 50, 255))
        elif face_kind == "confused":
            eye_open(L); eye_half(R); brows("uneven"); sweat()
            d.text((64, 4), "?", fill=o)
        elif face_kind == "annoyed_smile":
            eye_half(L); eye_half(R); brows("angry")
            d.line([58, 24, 62, 20], fill=(230, 30, 50, 255), width=2)
            d.line([58, 20, 62, 24], fill=(230, 30, 50, 255), width=2)
        elif face_kind in ("annoyed", "cold"):
            eye_half(L); eye_half(R); brows("flat")
        elif face_kind == "happy":
            eye_arc(L); eye_arc(R)
        elif face_kind == "swoon":
            eye_open(L, heart=True); eye_open(R, heart=True)
        elif face_kind == "sad":
            eye_half(L); eye_half(R); brows("worried"); tears(stream=True)
        else:
            eye_open(L); eye_open(R)
    if face_kind in ("tsundere", "swoon", "happy"):
        blush(big=True)
    elif face_kind in ("normal", "scared", "teary", "confused"):
        blush()

    # mouth
    if c >= 6:
        w = 10 + (c - 5) * 4
        d.rectangle([40 - w, my - 2, 40 + w, my + 3 + (c - 6)], fill=p["void"])
        for x in range(40 - w + 1, 40 + w, 2):
            d.line([x, my - 2, x, my], fill=(235, 230, 220, 255))
            d.line([x, my + 2 + (c - 6), x, my + 1 + (c - 6)], fill=(235, 230, 220, 255))
    elif c >= 2 and face_kind not in ("sad",):
        d.line([31, my, 49, my], fill=o, width=1)  # smile a little too wide
        d.point((30, my - 1), fill=o); d.point((50, my - 1), fill=o)
    elif face_kind in ("normal", "annoyed_smile"):
        d.line([36, my, 40, my + 2], fill=o); d.line([40, my + 2, 44, my], fill=o)
    elif face_kind == "scared":
        d.ellipse([38, my - 1, 42, my + 3], fill=o)
    elif face_kind == "teary":
        d.line([35, my + 1, 37, my], fill=o); d.line([37, my, 40, my + 1], fill=o); d.line([40, my + 1, 43, my], fill=o); d.line([43, my, 45, my + 1], fill=o)
    elif face_kind in ("tsundere", "happy", "swoon"):
        d.chord([34, my - 3, 46, my + 5], 0, 180, fill=(120, 20, 40, 255), outline=o)
        if face_kind == "tsundere":
            d.rectangle([33, my - 4, 47, my - 3], fill=p["skin"])
    elif face_kind == "confused":
        d.line([36, my, 38, my - 1], fill=o); d.line([38, my - 1, 41, my + 1], fill=o); d.line([41, my + 1, 44, my], fill=o)
    elif face_kind == "sad":
        d.arc([35, my, 45, my + 6], 200, 340, fill=o)
    else:  # annoyed, blank, cold
        d.line([36, my, 44, my], fill=o)
    if c >= 7:  # cracks
        d.line([24, 20, 28, 30], fill=p["void"]); d.line([28, 30, 25, 38], fill=p["void"])
        d.line([58, 50, 54, 58], fill=p["void"])
    return im.resize((320, 320), Image.NEAREST)


def build_mary():
    for c in range(0, 9):
        for fr, name in enumerate(["idle", "walk1", "walk2"]):
            rel = f"mary/sprite/c{c}_{name}.png"
            if FORCE or not (A / rel).exists():
                save_png(draw_mary_sprite(c, fr), rel)
    for fr, name in enumerate(["idle", "walk1", "walk2"]):
        rel = f"mary/sprite/skinwalker_{name}.png"
        if FORCE or not (A / rel).exists():
            save_png(draw_skinwalker(fr), rel)
    data = json.loads((NEW / "data/prologue_dialogue.json").read_text())
    needed = set()
    for k, v in data.items():
        if isinstance(v, list):
            for line in v:
                needed.add((line["face"], int(line.get("c", 0))))
    for face, c in sorted(needed):
        rel = f"mary/portraits/{face}_c{c}.png"
        if FORCE or not (A / rel).exists():
            save_png(draw_portrait(face, c), rel)
    return sorted(needed)


# ---------------------------------------------------------------- 3. sound placeholders

SR = 44100


def write_wav(rel, x, force=False):
    p = out(rel)
    if p.exists() and not (FORCE or force):
        return
    x = np.clip(x, -1, 1)
    data = (x * 32000).astype(np.int16)
    with wave.open(str(p), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def t_(sec):
    return np.arange(int(SR * sec)) / SR


def lowpass(x, a):
    y = np.zeros_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += a * (v - acc)
        y[i] = acc
    return y


def env(n, attack, decay):
    t = np.arange(n) / SR
    return np.minimum(1, t / max(attack, 1e-4)) * np.exp(-t / decay)


def build_sounds():
    rng = np.random.default_rng(7)
    # dialogue blip
    t = t_(0.045)
    write_wav("sfx/blip.wav", 0.25 * np.sign(np.sin(2 * np.pi * 880 * t)) * env(len(t), 0.002, 0.02))
    # punch whoosh
    t = t_(0.18)
    n = rng.standard_normal(len(t))
    write_wav("sfx/whoosh.wav", 0.5 * lowpass(n, 0.15) * np.sin(np.pi * t / t[-1]) ** 2)
    # punch hit
    t = t_(0.22)
    thump = np.sin(2 * np.pi * (140 * np.exp(-t * 18) + 50) * t) * env(len(t), 0.001, 0.06)
    crack = lowpass(rng.standard_normal(len(t)), 0.5) * env(len(t), 0.0005, 0.015)
    write_wav("sfx/hit.wav", 0.9 * thump + 0.6 * crack)
    # gore fall: body thump, bone crack, wet splatter, dripping tail
    t = t_(2.6)
    x = np.zeros(len(t))
    body = np.sin(2 * np.pi * (90 * np.exp(-t * 9) + 38) * t) * env(len(t), 0.002, 0.18)
    x += 1.0 * body
    c0 = int(0.03 * SR)
    cr = rng.standard_normal(int(0.05 * SR)) * env(int(0.05 * SR), 0.0003, 0.008)
    x[c0:c0 + len(cr)] += 0.9 * cr
    wet = lowpass(rng.standard_normal(len(t)), 0.35)
    splat_env = env(len(t), 0.004, 0.25) * (0.6 + 0.4 * np.sin(2 * np.pi * 23 * t) ** 2)
    x += 0.7 * wet * splat_env
    for k in range(18):  # droplets
        s = int(SR * (0.25 + rng.random() * 2.0))
        dur = int(SR * (0.015 + rng.random() * 0.03))
        if s + dur >= len(x):
            continue
        tt = np.arange(dur) / SR
        f = 500 + rng.random() * 900
        x[s:s + dur] += (0.15 + 0.2 * rng.random()) * np.sin(2 * np.pi * f * tt * (1 + 3 * tt)) * np.exp(-tt * 120)
    # crude room
    rev = np.zeros_like(x)
    for dly, g in ((0.031, 0.35), (0.053, 0.25), (0.087, 0.18), (0.131, 0.12)):
        k = int(dly * SR)
        rev[k:] += g * x[:-k]
    write_wav("sfx/gore_fall.wav", 0.85 * (x + rev))
    # drone loop (scary aura), 8 s, loops cleanly (whole cycles of every partial)
    t = t_(8.0)
    dr = np.zeros(len(t))
    for f, a in ((41.25, 0.5), (41.875, 0.4), (55.0, 0.25), (82.5, 0.12), (116.625, 0.06)):
        dr += a * np.sin(2 * np.pi * f * t + rng.random() * 6)
    dr *= 0.75 + 0.25 * np.sin(2 * np.pi * t / 8.0)
    hiss = lowpass(rng.standard_normal(len(t)), 0.03)
    hiss = hiss * 0.5 * (1 - np.cos(2 * np.pi * t / 8.0))
    write_wav("sfx/drone.wav", 0.55 * dr / np.abs(dr).max() + 0.4 * hiss)
    # sting: skinwalker reveal (harsh dissonant screech, then cut)
    t = t_(0.9)
    st = np.zeros(len(t))
    for f in (311, 330, 466, 622, 659, 933):
        st += np.sign(np.sin(2 * np.pi * f * t * (1 + 0.05 * t))) * 0.15
    st += 0.6 * rng.standard_normal(len(t))
    st *= np.minimum(1, t / 0.01)
    write_wav("sfx/sting.wav", 0.8 * np.tanh(2.5 * st))
    # menu move/confirm
    t = t_(0.08)
    write_wav("sfx/cursor.wav", 0.3 * np.sign(np.sin(2 * np.pi * 660 * t)) * env(len(t), 0.002, 0.03))



# ---------------------------------------------------------------- 4. SpriteFrames resources

def runs(seq):
    """[0,1,1,2,2,2] -> [(0,1),(1,2),(2,3)] so repeated frames become longer durations."""
    outl = []
    for f in seq:
        if outl and outl[-1][0] == f:
            outl[-1][1] += 1
        else:
            outl.append([f, 1])
    return outl


def write_frames(rel, anims, frame_size=None):
    """anims: list of (name, texture_rel, frame_indices or None for whole image, speed, loop)."""
    exts, subs, anim_txt = {}, [], []
    for name, tex, frames, speed, loop in anims:
        if tex not in exts:
            exts[tex] = str(len(exts) + 1)
        items = []
        if frames is None:
            items.append(f'{{"duration": 1.0, "texture": ExtResource("{exts[tex]}")}}')
        else:
            for idx, dur in runs(frames):
                sid = f"{name}_{idx}_{len(subs)}"
                w, h = frame_size
                subs.append(f'[sub_resource type="AtlasTexture" id="{sid}"]\natlas = ExtResource("{exts[tex]}")\nregion = Rect2({idx * w}, 0, {w}, {h})\n')
                items.append(f'{{"duration": {float(dur)}, "texture": SubResource("{sid}")}}')
        anim_txt.append('{\n"frames": [' + ", ".join(items) + f'],\n"loop": {"true" if loop else "false"},\n"name": &"{name}",\n"speed": {float(speed)}\n}}')
    head = f'[gd_resource type="SpriteFrames" load_steps={len(exts) + len(subs) + 1} format=3]\n\n'
    ext_txt = "".join(f'[ext_resource type="Texture2D" path="res://assets/{t}" id="{i}"]\n' for t, i in exts.items())
    body = head + ext_txt + "\n" + "\n".join(subs) + "\n[resource]\nanimations = [" + ", ".join(anim_txt) + "]\n"
    out(rel).write_text(body)


def build_frames():
    F = (302, 432)
    write_frames("martin/martin_frames.tres", [
        ("idle", "martin/fireball_final.png", [0], 5, True),
        ("walk", "martin/walk_final.png", [0, 1, 2], 6, True),
        ("punch", "martin/punch_final.png", [0, 1, 1, 2, 2, 2] + [3] * 10 + [4, 4, 5, 5], 40, False),
        ("crouch", "martin/crouch_final.png", [0, 1, 2], 15, False),
        ("crouch_idle", "martin/crouch_final.png", [2], 5, True),
        ("crouch_punch", "martin/crouch_punch_final.png", [0, 0, 1, 1, 1, 1, 1, 1, 0, 0], 40, False),
        ("stun", "martin/stun.png", None, 5, True),
        ("dash", "martin/slidepunch_final.png", [1], 5, True),
    ], F)
    write_frames("jake/jake_frames.tres", [
        ("idle", "jake/jake_idle.png", None, 5, True),
        ("walk", "jake/jake_walking.png", [2, 1], 3, True),
        ("kick", "jake/jake_attack.png", [0, 0, 1, 1, 2, 2, 2, 3, 3, 3, 3], 8, False),
        ("stun", "jake/jake_stun.png", None, 5, True),
        ("lying", "jake/jake_falling2.png", None, 5, True),
    ], F)
    anims = []
    for c in range(9):
        anims.append((f"c{c}_idle", f"mary/sprite/c{c}_idle.png", None, 5, True))
    write_frames("mary/mary_frames.tres", anims)
    # walk anims need two textures each, so write them by hand
    txt = (A / "mary/mary_frames.tres").read_text()
    exts = []
    walk = []
    n = 100
    for c in list(range(9)) + ["skinwalker"]:
        key = f"c{c}" if c != "skinwalker" else "skinwalker"
        ids = []
        for fr in ("walk1", "walk2"):
            n += 1
            exts.append(f'[ext_resource type="Texture2D" path="res://assets/mary/sprite/{key}_{fr}.png" id="{n}"]\n')
            ids.append(n)
        walk.append('{\n"frames": [' + ", ".join(f'{{"duration": 1.0, "texture": ExtResource("{i}")}}' for i in ids) + f'],\n"loop": true,\n"name": &"{key}_walk",\n"speed": 6.0\n}}')
    n += 1
    exts.append(f'[ext_resource type="Texture2D" path="res://assets/mary/sprite/skinwalker_idle.png" id="{n}"]\n')
    walk.append('{\n"frames": [' + f'{{"duration": 1.0, "texture": ExtResource("{n}")}}' + '],\n"loop": true,\n"name": &"skinwalker_idle",\n"speed": 5.0\n}')
    head, rest = txt.split("\n\n", 1)
    rest = rest.replace("animations = [", "animations = [" + ", ".join(walk) + ", ", 1)
    import re as _re
    head = _re.sub(r"load_steps=\d+", f"load_steps={len(exts) + 10 + 1}", head)
    (A / "mary/mary_frames.tres").write_text(head + "\n\n" + "".join(exts) + rest)


def main():
    build_old_art()
    faces = build_mary()
    build_sounds()
    build_frames()
    font_src = Path("/tmp/font/PressStart2P-Regular.ttf")
    if font_src.exists():
        shutil.copy(font_src, out("fonts/PressStart2P-Regular.ttf"))
        shutil.copy(font_src.with_name("OFL.txt"), out("fonts/OFL.txt"))
    print("portraits:", ", ".join(f"{f}_c{c}" for f, c in faces))


if __name__ == "__main__":
    main()
