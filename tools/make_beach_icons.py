#!/usr/bin/env python3
"""Builds the app icons from the beach-at-dusk picture (two villagers watching a sampan).

  python3 tools/make_beach_icons.py            # reads tools/art/beach-dusk.jpg, writes every icon

The picture carries the game's title; the lettering is taken out first. Two cuts are made from it:
  the square icon (browser, Mac, the store, old Android)   the villagers and the sampan under the evening sky
  the one a phone may cut to any shape (browser)           the wider scene below, to the very edge
  the Android adaptive layer (432 x 432)                   the same scene cut wider, with the villagers inside the
                                                           middle two thirds, which is all a launcher's mask shows
Needs Pillow, numpy and opencv-python-headless.
"""
import os, sys
import cv2, numpy as np
import beach_plate

here = os.path.dirname(os.path.abspath(__file__))
root = os.path.join(here, "..")
plate = beach_plate.plate(*sys.argv[1:2])   # 1. the lettering out

def cut(img, x0, y0, s):
    """A square of side s from (x0, y0); what lies below the picture is the grass mirrored."""
    h = img.shape[0]
    if y0 + s > h:
        img = cv2.copyMakeBorder(img, 0, y0 + s - h, 0, 0, cv2.BORDER_REFLECT)
    return img[y0:y0 + s, x0:x0 + s]

def rounded(img, radius, margin=0.0):
    """The picture as a rounded square with clear corners: `radius` and `margin` as parts of its side. Drawn four
    times as large and brought down, so that the edge is smooth."""
    s = img.shape[0]
    k = 4
    m = np.zeros((s * k, s * k), np.uint8)
    a, r = int(round(margin * s * k)), int(round(radius * s * k))
    cv2.rectangle(m, (a + r, a), (s * k - 1 - a - r, s * k - 1 - a), 255, -1)
    cv2.rectangle(m, (a, a + r), (s * k - 1 - a, s * k - 1 - a - r), 255, -1)
    for cx in (a + r, s * k - 1 - a - r):
        for cy in (a + r, s * k - 1 - a - r):
            cv2.circle(m, (cx, cy), r, 255, -1)
    m = cv2.resize(m, (s, s), interpolation=cv2.INTER_AREA)
    return np.dstack([img[..., :3], m])

def save(img, size, *path):
    out = cv2.resize(img, (size, size), interpolation=cv2.INTER_AREA if size < img.shape[0] else cv2.INTER_LANCZOS4)
    p = os.path.join(root, *path)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    cv2.imwrite(p, out, [cv2.IMWRITE_PNG_COMPRESSION, 9])

# 2. the square icon
square = cut(plate, 770, 345, 760)
save(square, 512, "game", "icon.png")
for n in (144, 180, 512, 1024):   # (1024: Apple's shop, the iPhone and the Mac app; no transparent layer in any of them)
    save(square, n, "game", "icons", f"icon-{n}.png")
# Old Android, and launchers that take this picture as it is: a rounded square with clear corners and a little air
# round it, the shape the icons beside it have. (A square picture to the very edge stands out as a square.)
save(rounded(square, 0.2, 0.04), 192, "game", "icons", "android-main-192.png")
save(square, 512, "store", "google-play", "icon-512.png")

# 3. the Android adaptive layer: the sampan would be cut in half by the mask, so here the sea is open
wide = plate.copy()
x0, x1, y0, y1 = 1180, 1500, 622, 708          # the sampan
sea = plate[y0:y1, x0 - (x1 - x0) - 10:x0 - 10].astype(np.float32)   # the same rows of sea, just to the left
# ... brought, row by row, to the light the sea has on either side of the sampan
edge = (plate[y0:y1, x0 - 14:x0].astype(np.float32).mean(axis=1) + plate[y0:y1, x1:x1 + 14].astype(np.float32).mean(axis=1)) * 0.5
sea = np.clip(sea * (edge / np.maximum(sea.mean(axis=1), 1.0))[:, None, :], 0, 255)
soft = np.zeros((y1 - y0, x1 - x0), np.float32)
soft[10:-10, 16:-16] = 1.0
soft = cv2.GaussianBlur(soft, (31, 21), 0)[..., None]
wide[y0:y1, x0:x1] = (sea * soft + wide[y0:y1, x0:x1] * (1 - soft)).astype(np.uint8)
layer = cut(wide, 600, 395, 840)
# The browser's installed game: the phone cuts a circle of four fifths of the side out of it, or anything larger. The same
# scene, with nothing clear in it, cut so that this circle shows what the middle two thirds show on Android.
save(cut(wide, 600 + 70, 395 + 70, 700), 512, "cloud", "public", "icon-maskable-512.png")
save(square, 192, "cloud", "public", "icon-192.png")
# Both layers have rounded corners and a little air round them. A launcher that cuts its own shape out of the middle
# two thirds never comes near them: the clear part lies wholly outside that middle. A launcher that shows the layers
# whole, uncut (some phones do), then shows a rounded square of the size of its neighbours, not a bare square.
ROUND, AIR = 0.2, 0.05
assert AIR + ROUND * (1 - 2 ** -0.5) < 1 / 6 - 0.02, "the clear corners must stay outside the middle two thirds"
save(rounded(layer, ROUND, AIR), 432, "game", "icons", "android-foreground-432.png")
save(rounded(cv2.GaussianBlur(layer, (0, 0), 24), ROUND, AIR), 432, "game", "icons", "android-background-432.png")
print("icons written")
