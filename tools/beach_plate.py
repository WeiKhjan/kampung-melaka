"""The beach-at-dusk picture (two villagers watching a sampan) with its lettering taken out, for make_beach_icons.py and
make_store_art.py. Needs numpy and opencv-python-headless."""
import os
import cv2, numpy as np

SRC = os.path.join(os.path.dirname(os.path.abspath(__file__)), "art", "beach-dusk.jpg")

def plate(src=SRC):
    im = cv2.imread(src)
    assert im is not None and im.shape[:2] == (1125, 2000), "expects the 2000 x 1125 picture"
    # whatever is lighter than its surroundings inside the three lines of text
    g = cv2.cvtColor(im, cv2.COLOR_BGR2GRAY).astype(np.int16)
    gb = cv2.cvtColor(cv2.medianBlur(im, 41), cv2.COLOR_BGR2GRAY).astype(np.int16)
    mask = np.zeros(g.shape, np.uint8)
    for (x0, y0, x1, y1, t) in [(430, 425, 1570, 535, 10), (610, 535, 1400, 615, 8), (840, 648, 1160, 700, 14)]:
        mask[y0:y1, x0:x1] = ((g[y0:y1, x0:x1] - gb[y0:y1, x0:x1]) > t).astype(np.uint8) * 255
    mask = cv2.dilate(mask, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (9, 9)))
    return cv2.inpaint(im, mask, 6, cv2.INPAINT_TELEA)
