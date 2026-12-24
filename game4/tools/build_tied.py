"""The leader tied up by the goblins (blue room): each member's sitting-up wake frame (frame 1 of
assets/party/<id>_wake.png) with rope wound round the chest and arms and round the ankles.
Writes assets/party/<id>_tied.png, one frame the size of a wake frame (same feet line)."""
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
ROPE = np.array([176, 138, 84, 255], np.uint8)
ROPE_HI = np.array([214, 180, 120, 255], np.uint8)
ROPE_LO = np.array([104, 74, 40, 255], np.uint8)

for who in ["joseph", "ben", "sanjeev"]:
    sheet = Image.open(ROOT / "assets" / "party" / f"{who}_wake.png").convert("RGBA")
    fw = sheet.width // 4
    f = np.array(sheet.crop((fw, 0, 2 * fw, sheet.height)))
    a = f[..., 3] > 0
    ys, xs = np.nonzero(a)
    top, bot = ys.min(), ys.max()
    h = bot - top
    out = f.copy()

    def run_at(y, x_near):
        """the stretch of figure along row y that holds x_near (or the nearest one)"""
        row = a[y]
        xs_row = np.nonzero(row)[0]
        if xs_row.size == 0:
            return None
        x0 = xs_row[np.argmin(np.abs(xs_row - x_near))]
        l = r = x0
        while l - 1 >= 0 and row[l - 1]:
            l -= 1
        while r + 1 < row.size and row[r + 1]:
            r += 1
        return l, r

    def put(y, x, c):
        if 0 <= y < out.shape[0] and 0 <= x < out.shape[1]:
            out[y, x] = c

    def loop(y, x_near, max_w=99, side="mid"):
        """a loop of rope 2 px thick hugging the figure's outline on that row, a pixel past it"""
        r = run_at(y, x_near)
        if r is None:
            return
        l, rr = r
        if rr - l + 1 > max_w:
            l, rr = (rr - max_w + 1, rr) if side == "right" else (l, l + max_w - 1)
        for x in range(l - 1, rr + 2):
            put(y, x, ROPE_HI)
            put(y + 1, x, ROPE)
            put(y + 2, x, ROPE_LO)
        # the knot and a loose end at the front
        put(y + 1, rr + 2, ROPE)
        put(y + 2, rr + 2, ROPE)
        put(y + 3, rr + 3, ROPE_LO)

    upper = ys < top + 0.6 * h
    cx = int(np.median(xs[upper]))        # the torso
    loop(top + int(0.40 * h), cx)
    loop(top + int(0.52 * h), cx)
    # the ankles: the frontmost stretch of leg just above the shoes
    ya = top + int(0.84 * h)
    loop(ya, xs[ys == ya].max() - 3, max_w=7, side="right")
    Image.fromarray(out, "RGBA").save(ROOT / "assets" / "party" / f"{who}_tied.png")
print("tied frames written")
