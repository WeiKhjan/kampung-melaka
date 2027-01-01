"""The leaves of the trees (game/assets/leaves.png), drawn by rule: eight small bunches on one sheet, which the crowns of the
woods are made of (game/scripts/crowns.gd, game/shaders/crown_inc.gdshaderinc). Needs numpy and Pillow.

    python3 tools/make_leaves.py

Each bunch is 128 x 128. Red: how far inside a leaf a point lies (half is its edge, so that the edge stays clean at any size).
Green: how light the leaf is there. Blue: as red, but for the bunch as a whole: what is left of it from far away.
"""
import os
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "leaves.png")
CELL, OVER = 128, 4
S = CELL * OVER
SOFT = 0.11          # so far from the edge of a leaf its red goes from a half to nothing or to the full
Y, X = np.mgrid[0:S, 0:S]
X = (X + 0.5) / S * 2 - 1
Y = 1 - (Y + 0.5) / S * 2   # up is up


class Bunch:
    def __init__(self, seed):
        self.rng = np.random.default_rng(seed)
        self.d = np.full((S, S), -9.0)
        self.tone = np.full((S, S), 0.4)

    def leaf(self, x, y, a, ln, wide, light, full=0.75, curl=0.0):
        """One leaf from (x, y) on, pointing to `a`. `full` below 1 is widest near its foot; `curl` bends it."""
        c, s = np.cos(a), np.sin(a)
        t = ((X - x) * c + (Y - y) * s) / ln
        u = -(X - x) * s + (Y - y) * c - curl * ln * t * t
        tt = np.clip(t, 0, 1)
        w = wide * np.sin(np.pi * tt ** full) ** 0.8 * (1 - 0.25 * tt)
        d = np.where((t > 0) & (t < 1), w - np.abs(u), -np.hypot(np.maximum(np.maximum(-t, t - 1), 0) * ln, np.abs(u)))
        # the shade it throws on what lies below it
        under = np.clip(1 - np.maximum(-d, 0) / 0.07, 0, 1) * (d < 0)
        self.tone *= 1 - 0.34 * under
        k = np.clip(0.5 + u / max(wide, 1e-3) * 1.6, 0, 1)
        vein = np.exp(-(u / 0.011) ** 2) * (tt < 0.9)
        tone = light * (0.74 + 0.34 * tt) * (0.9 + 0.18 * k) + 0.1 * vein
        self.tone = np.where(d > 0, tone, self.tone)
        self.d = np.maximum(self.d, d)

    def line(self, pts, wide, light):
        """A twig or a thread through these points."""
        best = np.full((S, S), 9.0)
        for (x0, y0), (x1, y1) in zip(pts[:-1], pts[1:]):
            dx, dy = x1 - x0, y1 - y0
            k = np.clip(((X - x0) * dx + (Y - y0) * dy) / (dx * dx + dy * dy), 0, 1)
            best = np.minimum(best, np.hypot(X - x0 - k * dx, Y - y0 - k * dy))
        d = wide - best
        self.tone = np.where((d > 0), light, self.tone)
        self.d = np.maximum(self.d, d)


def rosette(seed, n, ln, wide, full=0.75, droop=0.0, heart=0.42, curl=0.0, up=0.0):
    """Leaves round a middle, the outer ones first and the inner ones over them. They reach into the corners of their cell: what
    is empty there has to be painted all the same, again and again, one bunch behind the other."""
    b = Bunch(seed)
    r = b.rng
    turn = r.uniform(0, 7)
    for k in range(n):
        s = 1 - (k + 0.5) / n                       # 1 at the rim, 0 in the middle
        a = turn + k * 2.39996 + r.uniform(-0.25, 0.25)
        root = heart * s ** 0.7
        way = np.arctan2(np.sin(a) - droop, np.cos(a)) + r.uniform(-0.45, 0.45)
        l = ln * r.uniform(0.82, 1.12)
        square = (abs(np.cos(a)) ** 5 + abs(np.sin(a)) ** 5) ** -0.2
        x, y = np.cos(a) * root * square, np.sin(a) * root * square + up
        out = max(abs(x + np.cos(way) * l), abs(y + np.sin(way) * l))
        if out > 0.95:
            l *= 0.95 / out
        b.leaf(x, y, way, l, wide * r.uniform(0.85, 1.12), r.uniform(0.5, 0.86) * (1.06 - 0.16 * s), full, r.uniform(-curl, curl))
    return b


def spray(seed):
    """A twig with its leaves in two rows, thin enough to look through."""
    b = Bunch(seed)
    r = b.rng
    for a in (0.15, 0.85, 1.65, 2.4, 3.25, 4.0, 4.75, 5.5):
        pts = [(0, 0)]
        for k in range(1, 7):
            a += r.uniform(-0.12, 0.12)
            pts.append((pts[-1][0] + np.cos(a) * 0.115, pts[-1][1] + np.sin(a) * 0.115))
        b.line(pts, 0.017, 0.3)
        for k in range(1, 7):
            for sg in (-1, 1):
                b.leaf(*pts[k], a + sg * r.uniform(0.7, 1.05), r.uniform(0.25, 0.33) * (1 - 0.03 * k), 0.066, r.uniform(0.52, 0.86), 0.8)
        b.leaf(*pts[-1], a, 0.27, 0.06, 0.8)
    return b


def beard(seed):
    """Moss and lichen hanging from a branch: threads of all lengths, thicker above."""
    b = Bunch(seed)
    r = b.rng
    for k in range(46):
        x = r.uniform(-0.8, 0.8)
        ln = r.uniform(0.5, 1.75) * (1 - 0.45 * abs(x))
        pts = [(x * 0.9, 0.9 - 0.2 * abs(x))]
        for q in range(5):
            pts.append((pts[-1][0] + r.uniform(-0.05, 0.05), pts[-1][1] - ln / 5))
        b.line(pts, r.uniform(0.018, 0.034), r.uniform(0.42, 0.85))
        for q in range(1, 5):   # wisps to both sides
            b.leaf(*pts[q], -np.pi / 2 + r.uniform(-0.6, 0.6), r.uniform(0.12, 0.24), 0.026, r.uniform(0.45, 0.85))
    return b


def heart(seed):
    """What is behind the leaves: full, with a leafy rim."""
    b = rosette(seed, 46, 0.34, 0.1, heart=0.66)
    b.d = np.maximum(b.d, 0.76 - (np.abs(X) ** 3 + np.abs(Y) ** 3) ** (1 / 3))
    return b


def blurred(a, r):
    k = np.exp(-np.linspace(-2, 2, 2 * r + 1) ** 2)
    k /= k.sum()
    for ax in (0, 1):
        a = np.apply_along_axis(lambda v: np.convolve(np.pad(v, r, mode="edge"), k, "valid"), ax, a)
    return a


def cell(b, soft=9):
    small = lambda a: a.reshape(CELL, OVER, CELL, OVER).mean((1, 3))
    red = np.clip(0.5 + small(np.clip(b.d, -SOFT, SOFT)) / SOFT * 0.5, 0, 1)
    tone = small(np.clip(b.tone, 0, 1))
    cover = small((b.d > 0).astype(float))
    far = blurred(cover, soft)
    far = np.clip(0.5 + (far - 0.36) * 1.5, 0, 1)
    # outside the leaves the tone is that of the nearest ones, so that no dark seam comes in when it is drawn small
    t, w = blurred(tone * cover, 5), blurred(cover, 5)
    tone = np.where(cover > 0.5, tone, t / np.maximum(w, 1e-3))
    edge = np.minimum(np.minimum(np.arange(CELL), np.arange(CELL)[::-1]), 6) / 6.0   # nothing at the rim of the cell
    edge = np.minimum.outer(edge, edge)
    return np.dstack([np.minimum(red, edge), np.clip(tone, 0, 1), np.minimum(far, edge)])


SHEET = [
    [rosette(3, 44, 0.42, 0.135, heart=0.64), rosette(8, 36, 0.48, 0.165, full=0.62, heart=0.58), rosette(5, 100, 0.27, 0.094, heart=0.76), rosette(6, 44, 0.74, 0.092, droop=0.8, heart=0.6, curl=0.16, up=0.2)],
    [heart(11), beard(4), spray(9), rosette(12, 190, 0.24, 0.052, heart=0.78)],
]

if __name__ == "__main__":
    hanging = SHEET[1][1]   # (from afar as well it stays in tassels)
    im = np.vstack([np.hstack([cell(b, 4 if b is hanging else 9) for b in row]) for row in SHEET])
    Image.fromarray((im * 255 + 0.5).astype(np.uint8), "RGB").save(OUT, optimize=True)
    print(OUT, im.shape, os.path.getsize(OUT), "bytes")
