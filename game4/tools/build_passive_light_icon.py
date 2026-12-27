"""PASSIVE LIGHT icon (Dr. Godwin's shop): a warm glowing orb of light with soft rays.

Renders a high-res original (512 px, transparent, kept in assets/icons/source/passive_light/) and
pixelates it to the 16/24/32/64 icon sizes, with a dark outline like the other spell icons.
Run from game4/: python3 tools/build_passive_light_icon.py
"""
import math
import numpy as np
from PIL import Image, ImageFilter

N = 512
SRC = "assets/icons/source/passive_light/passive_light_512.png"


def render() -> Image.Image:
    y, x = np.mgrid[0:N, 0:N].astype(np.float32)
    c = (N - 1) / 2
    dx, dy = (x - c) / c, (y - c) / c
    r = np.sqrt(dx * dx + dy * dy)
    ang = np.arctan2(dy, dx)
    # core orb, a soft halo and 8 rays (alternating long and short)
    core = np.clip(1.0 - (r / 0.58) ** 2.2, 0, 1)
    halo = np.clip(1.0 - r / 0.8, 0, 1) ** 1.2
    rays = np.zeros_like(r)
    for k in range(8):
        a = k * math.pi / 4
        d = np.abs(np.angle(np.exp(1j * (ang - a))))
        length = 0.98 if k % 2 == 0 else 0.78
        w = 0.2 * np.clip(1.0 - r / length, 0, 1)
        rays = np.maximum(rays, np.clip(1.0 - d / np.maximum(w, 1e-3), 0, 1) * (r < length) * (r > 0.4))
    alpha = np.clip(np.maximum(core, np.maximum(halo * 0.85, rays * 0.95)), 0, 1)
    # colour: white-hot centre to gold to amber at the edge
    t = np.clip(r / 0.95, 0, 1)
    white = np.array([255, 252, 230], np.float32)
    gold = np.array([255, 214, 90], np.float32)
    amber = np.array([235, 140, 40], np.float32)
    m1 = np.clip(t / 0.4, 0, 1)[..., None]
    m2 = np.clip((t - 0.4) / 0.6, 0, 1)[..., None]
    rgb = white * (1 - m1) + gold * m1
    rgb = rgb * (1 - m2) + amber * m2
    # a little shine on the orb, upper left
    sh = np.clip(1.0 - np.sqrt((dx + 0.14) ** 2 + (dy + 0.16) ** 2) / 0.12, 0, 1)[..., None]
    rgb = rgb * (1 - sh) + np.array([255, 255, 255], np.float32) * sh
    out = np.dstack([rgb, alpha * 255]).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def pixelate(src: Image.Image, size: int) -> Image.Image:
    inner = size - 2   # leave a pixel for the outline
    im = src.resize((inner, inner), Image.LANCZOS)
    a = np.array(im)
    a[..., 3] = np.where(a[..., 3] > 60, 255, 0)   # hard pixel edges, no half-transparent fringe
    a[a[..., 3] == 0] = 0                          # background fully cleared
    canvas = np.zeros((size, size, 4), np.uint8)
    canvas[1:-1, 1:-1] = a
    solid = canvas[..., 3] > 0
    grown = np.array(Image.fromarray(solid.astype(np.uint8) * 255).filter(ImageFilter.MaxFilter(3))) > 0
    edge = grown & ~solid
    canvas[edge] = [58, 30, 12, 255]
    return Image.fromarray(canvas, "RGBA")


if __name__ == "__main__":
    src = render()
    src.save(SRC)
    for s in (16, 24, 32, 64):
        pixelate(src, s).save("assets/icons/passive_light_%d.png" % s)
    print("ok")
