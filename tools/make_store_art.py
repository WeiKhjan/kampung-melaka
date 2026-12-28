#!/usr/bin/env python3
"""Makes Steam's covers and icons, and the installer's pictures for Windows, from the game's own art.

  python3 tools/make_store_art.py CormorantGaramond.ttf [HERO.png]

CormorantGaramond.ttf: the lettering of the share picture (free, OFL: github.com/google/fonts, ofl/cormorantgaramond);
only the finished pictures are kept here, not the font. The Chinese name is set in the game's own font.
HERO.png: a picture of the running game, 3840 x 1240 without the interface (tools/make_store_pictures.sh hero).
Needs Pillow, numpy and opencv-python-headless.
"""
import pathlib
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

import beach_plate

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "store/steam/art"
OUT.mkdir(parents=True, exist_ok=True)
CREAM = (255, 243, 214)
plate = Image.fromarray(beach_plate.plate()[:, :, ::-1])


def face(size, chinese=False):
    if chinese:
        return ImageFont.truetype(str(ROOT / "game/assets/fonts/ui.ttf"), size)
    f = ImageFont.truetype(sys.argv[1], size)
    f.set_variation_by_axes([700])
    return f


def line(layer, text, font, centre, y, gap):
    """One line of spaced letters about `centre`; gives back where it ends below."""
    d = ImageDraw.Draw(layer)
    widths = [d.textlength(c, font=font) for c in text]
    x = centre - (sum(widths) + gap * (len(text) - 1)) / 2
    for c, w in zip(text, widths):
        d.text((x, y), c, font=font, fill=CREAM + (255,), anchor="ls")
        x += w + gap


def lettering(size, centre, top, height, chinese=True):
    """KAMPUNG over MALAYSIA over the Chinese name, `height` high in all, with a soft shade behind it."""
    layer = Image.new("RGBA", size, (0, 0, 0, 0))
    em = min(height / (1.98 if chinese else 1.42), size[0] * 0.92 / 5.6)   # (MALAYSIA is 5.6 times as wide as it is high)
    big = face(round(em))
    line(layer, "KAMPUNG", big, centre, top + em * 0.64, em * 0.07)
    line(layer, "MALAYSIA", big, centre, top + em * 1.4, em * 0.07)
    if chinese:
        line(layer, "甘榜马来西亚", face(round(em * 0.36), True), centre, top + em * 1.92, em * 0.14)
    dark = Image.new("RGBA", size, (52, 30, 52, 0))
    dark.putalpha(layer.getchannel("A").filter(ImageFilter.GaussianBlur(max(2, em * 0.09))).point(lambda a: min(255, int(a * 1.5))))
    return Image.alpha_composite(dark, layer)


def cover(name, size, box, centre, top, height, chinese=True):
    """The part `box` = (left, top, width) of the beach picture in this size, with the name on it."""
    left, up, width = box
    im = plate.crop((left, up, left + width, up + round(width * size[1] / size[0]))).resize(size, Image.LANCZOS).convert("RGBA")
    im = Image.alpha_composite(im, lettering(size, centre * size[0], top * size[1], height * size[1], chinese)).convert("RGB")
    im.save(OUT / name, optimize=True)


cover("header_capsule.png", (920, 430), (200, 160, 1700), 0.5, 0.07, 0.52)
cover("library_header.png", (920, 430), (200, 160, 1700), 0.5, 0.07, 0.52)
cover("small_capsule.png", (462, 174), (420, 330, 1200), 0.5, 0.1, 0.8, False)
cover("main_capsule.png", (1232, 706), (40, 20, 1900), 0.5, 0.1, 0.42)
cover("vertical_capsule.png", (748, 896), (630, 0, 939), 0.5, 0.12, 0.36)
cover("library_capsule.png", (600, 900), (720, 0, 750), 0.5, 0.14, 0.31)
logo = lettering((1280, 720), 640, 60, 600)
logo.save(OUT / "library_logo.png", optimize=True)
if len(sys.argv) > 2:
    hero = Image.open(sys.argv[2]).convert("RGB")
    assert hero.size == (3840, 1240), hero.size
    hero.save(OUT / "library_hero.jpg", quality=90)

icon = Image.open(ROOT / "game/icons/icon-1024.png").convert("RGB")
icon.resize((184, 184), Image.LANCZOS).save(OUT / "app_icon.jpg", quality=95)
icon.resize((256, 256), Image.LANCZOS).save(OUT / "shortcut_icon.png")
win = ROOT / "tools/windows"
icon.save(win / "kampung.ico", sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128, 256)], bitmap_format="bmp")
icon.crop((85, 0, 620, 1024)).resize((164, 314), Image.LANCZOS).save(win / "side.bmp")
(win / "msix").mkdir(exist_ok=True)
for name, s in [("StoreLogo", 50), ("Square44x44Logo", 44), ("Square150x150Logo", 150)]:
    icon.resize((s, s), Image.LANCZOS).save(win / "msix" / f"{name}.png", optimize=True)
print("store art written")
