#!/usr/bin/env python3
"""Builds the app icons from the beach-at-dusk picture (two villagers watching a sampan).

  python3 tools/make_beach_icons.py            # reads tools/art/beach-dusk.jpg, writes every icon

The picture carries the game's title; the lettering is taken out first. Two cuts are made from it:
  the square icon (browser, Mac, the store, old Android)   the villagers and the sampan under the evening sky
  the Android adaptive layer (432 x 432)                   the same scene cut wider, with the villagers inside the
                                                           middle two thirds, which is all a launcher's mask shows
Needs Pillow, numpy and opencv-python-headless.
"""
import os, sys
import cv2, numpy as np

here = os.path.dirname(os.path.abspath(__file__))
root = os.path.join(here, "..")
src = sys.argv[1] if len(sys.argv) > 1 else os.path.join(here, "art", "beach-dusk.jpg")
im = cv2.imread(src)
assert im is not None and im.shape[:2] == (1125, 2000), "expects the 2000 x 1125 picture"

# 1. the lettering out: whatever is lighter than its surroundings inside the three lines of text
g = cv2.cvtColor(im, cv2.COLOR_BGR2GRAY).astype(np.int16)
gb = cv2.cvtColor(cv2.medianBlur(im, 41), cv2.COLOR_BGR2GRAY).astype(np.int16)
mask = np.zeros(g.shape, np.uint8)
for (x0, y0, x1, y1, t) in [(430, 425, 1570, 535, 10), (610, 535, 1400, 615, 8), (840, 648, 1160, 700, 14)]:
    mask[y0:y1, x0:x1] = ((g[y0:y1, x0:x1] - gb[y0:y1, x0:x1]) > t).astype(np.uint8) * 255
mask = cv2.dilate(mask, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (9, 9)))
plate = cv2.inpaint(im, mask, 6, cv2.INPAINT_TELEA)

def cut(img, x0, y0, s):
    """A square of side s from (x0, y0); what lies below the picture is the grass mirrored."""
    h = img.shape[0]
    if y0 + s > h:
        img = cv2.copyMakeBorder(img, 0, y0 + s - h, 0, 0, cv2.BORDER_REFLECT)
    return img[y0:y0 + s, x0:x0 + s]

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
save(square, 192, "game", "icons", "android-main-192.png")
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
save(layer, 432, "game", "icons", "android-foreground-432.png")
save(cv2.GaussianBlur(layer, (0, 0), 24), 432, "game", "icons", "android-background-432.png")
print("icons written")
