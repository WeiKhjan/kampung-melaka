#!/usr/bin/env python3
"""Builds the app icons from the game's own models.

  godot --path game -- --icon=/tmp/app.png      # draws the little island with a transparent background
  python3 tools/make_icons.py /tmp/app.png      # adds the sunset backdrop and writes every size

Needs Pillow.
"""
import math, os, sys
from PIL import Image, ImageDraw, ImageFilter

root = os.path.join(os.path.dirname(__file__), "..", "game")
art = Image.open(sys.argv[1]).convert("RGBA").resize((1024, 1024), Image.LANCZOS)

bg = Image.new("RGB", (1024, 1024))
px = bg.load()
top, mid, low = (255, 214, 120), (246, 150, 78), (140, 43, 34)
for y in range(1024):
    for x in range(1024):
        d = min(1.0, math.hypot(x - 512, y - 400) / 760)
        a, b, t = (top, mid, d / 0.55) if d < 0.55 else (mid, low, (d - 0.55) / 0.45)
        px[x, y] = tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))
sun = Image.new("L", (1024, 1024), 0)
ImageDraw.Draw(sun).ellipse((300, 150, 724, 574), fill=150)
bg = Image.composite(Image.new("RGB", (1024, 1024), (255, 240, 190)), bg, sun.filter(ImageFilter.GaussianBlur(60)))
shadow = Image.new("L", (1024, 1024), 0)
ImageDraw.Draw(shadow).ellipse((170, 800, 854, 960), fill=120)
bg = Image.composite(Image.new("RGB", (1024, 1024), (90, 30, 25)), bg, shadow.filter(ImageFilter.GaussianBlur(40)))
bg = bg.convert("RGBA")
bg.alpha_composite(art)

os.makedirs(os.path.join(root, "icons"), exist_ok=True)
bg.resize((512, 512), Image.LANCZOS).save(os.path.join(root, "icon.png"))
for size in (144, 180, 512):
    bg.resize((size, size), Image.LANCZOS).save(os.path.join(root, "icons", f"icon-{size}.png"))
print("icons written")
