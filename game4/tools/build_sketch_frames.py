"""Frames from a Diffus sprite sheet drawn in Martín's sketch style (the Masked Minion part, kept as
rough pencil, no pixelation).

    python3 tools/build_sketch_frames.py SHEET ROWS COLS OUTDIR HEIGHT [PREVIEW_PREFIX]

SHEET is the full-size render on white paper, ROWS x COLS figures read left to right, top to bottom.
Each row is cut by connected ink (so a fist reaching into the next cell stays whole), the paper and
any ground line drop out, holes inside the outline are filled (white skin stays), alpha is 0 or 255.
All frames get one scale, so the first frame's figure is HEIGHT px tall, and one canvas, with the
feet's middle on the bottom edge, centred. Writes OUTDIR/0.png, 1.png ... and, with PREVIEW_PREFIX,
PREFIX_check.png (every frame on magenta and green) and PREFIX.gif (8 fps).
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd


def figures(sheet, rows, cols, ground=True):
    S = np.asarray(Image.open(sheet).convert("RGB")).astype(np.uint8)
    rh = S.shape[0] // rows
    out = []
    for r in range(rows):
        a = S[r * rh:(r + 1) * rh]
        ink = a.mean(2) < 170
        # a drawn ground line (one long unbroken stroke across a cell) is dropped, the feet on it kept
        def longest(row):
            best = run = 0
            for v in row:
                run = run + 1 if v else 0
                best = max(best, run)
            return best
        runs = [longest(ink[y]) for y in range(rh // 2, rh)]
        gy = rh // 2 + int(np.argmax(runs))
        if ground and max(runs) > a.shape[1] // cols * 0.6:
            above = ink[max(0, gy - 14):max(0, gy - 4)].any(0)
            for y in range(max(0, gy - 4), min(rh, gy + 6)):
                ink[y, ~above] = False
            ink[gy + 6:] = False
        closed = nd.binary_closing(ink, np.ones((3, 3)), iterations=4)
        lab, n = nd.label(closed)
        sz = nd.sum(closed, lab, range(1, n + 1))
        big = 1 + np.argsort(sz)[::-1][:cols]
        figs = []
        for b in big:
            fig = nd.binary_fill_holes(lab == b)
            figs.append((np.where(fig)[1].mean(), fig))
        figs.sort(key=lambda t: t[0])
        for _, fig in figs:
            out.append(np.dstack([a, np.where(fig, 255, 0).astype(np.uint8)]))
    return out


def main():
    sheet, rows, cols, outdir, height = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), Path(sys.argv[4]), int(sys.argv[5])
    prev = sys.argv[6] if len(sys.argv) > 6 else None
    figs = figures(sheet, rows, cols)
    info = []
    for a in figs:
        ys, xs = np.where(a[..., 3] > 0)
        y1 = ys.max()
        feet = xs[ys > y1 - 30]
        info.append((ys.min(), y1, xs.min(), xs.max(), (feet.min() + feet.max()) / 2))
    k = height / (info[0][1] - info[0][0] + 1)
    left = max(fx - x0 for _, _, x0, _, fx in info) * k
    right = max(x1 - fx for _, _, _, x1, fx in info) * k
    tall = max(y1 - y0 for y0, y1, _, _, _ in info) * k
    CW = int(2 * max(left, right)) + 4
    CH = int(tall) + 4
    outdir.mkdir(parents=True, exist_ok=True)
    frames = []
    for i, (a, (y0, y1, x0, x1, fx)) in enumerate(zip(figs, info)):
        im = Image.fromarray(a, "RGBA")
        w, h = round(a.shape[1] * k), round(a.shape[0] * k)
        rgb = im.convert("RGB").resize((w, h), Image.LANCZOS)
        al = np.asarray(im.split()[3].resize((w, h), Image.BOX)) >= 128
        sm = Image.fromarray(np.dstack([np.asarray(rgb), np.where(al, 255, 0).astype(np.uint8)]), "RGBA")
        c = Image.new("RGBA", (CW, CH))
        c.paste(sm, (round(CW / 2 - fx * k), round(CH - (y1 + 1) * k)), sm)
        q = np.asarray(c).copy()
        q[..., 3] = np.where(q[..., 3] >= 128, 255, 0)
        c = Image.fromarray(q, "RGBA")
        c.save(outdir / f"{i}.png")
        frames.append(c)
    print(len(frames), "frames", CW, "x", CH)
    if prev:
        s = Image.new("RGB", ((CW + 6) * len(frames), CH), (255, 255, 255))
        gif = []
        for i, c in enumerate(frames):
            for j, col in enumerate([(255, 0, 255), (0, 200, 0)]):
                pass
            bg = Image.new("RGBA", c.size, (255, 0, 255, 255) if i % 2 == 0 else (0, 200, 0, 255))
            bg.alpha_composite(c)
            s.paste(bg.convert("RGB"), (i * (CW + 6), 0))
            wb = Image.new("RGBA", c.size, (255, 255, 255, 255))
            wb.alpha_composite(c)
            gif.append(wb.convert("RGB"))
        s.save(f"{prev}_check.png")
        gif[0].save(f"{prev}.gif", save_all=True, append_images=gif[1:], duration=125, loop=0)


if __name__ == "__main__":
    main()
