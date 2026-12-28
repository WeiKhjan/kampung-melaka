#!/usr/bin/env python3
"""Are the texts and pictures in store/ within what each shop allows? Run after changing any of them.

The numbers are the shops' own (December 2026); store/README.md says where they stand.
"""
import pathlib
import sys

store = pathlib.Path(__file__).resolve().parent.parent / "store"
LIMITS = {
    "google-play/*/title.txt": 30, "google-play/*/short-description.txt": 80, "google-play/*/full-description.txt": 4000,
    "apple/*/name.txt": 30, "apple/*/subtitle.txt": 30, "apple/*/keywords.txt": 100, "apple/*/promotional-text.txt": 170,
    "apple/*/description.txt": 4000, "steam/*/short-description.txt": 300, "steam/*/about.txt": 8000,
}
SIZES = {   # folder: the sizes its pictures may have
    "pictures/phone/*/*": {(1206, 2622)},                 # iPhone (required), and good for Google Play (at most 2.3 : 1)
    "pictures/tablet/*": {(2064, 2752)},                  # iPad 13", and Google Play's tablets
    "pictures/wide/*": {(1920, 1080)},                    # Steam and the Microsoft Store
    "steam/art/header_capsule.png": {(920, 430)}, "steam/art/small_capsule.png": {(462, 174)},
    "steam/art/main_capsule.png": {(1232, 706)}, "steam/art/vertical_capsule.png": {(748, 896)},
    "steam/art/library_capsule.png": {(600, 900)}, "steam/art/library_header.png": {(920, 430)},
    "steam/art/library_hero.jpg": {(3840, 1240)}, "steam/art/library_logo.png": {(1280, 720)},
    "steam/art/app_icon.jpg": {(184, 184)}, "steam/art/shortcut_icon.png": {(256, 256)},
    "google-play/icon-512.png": {(512, 512)}, "google-play/feature-graphic-1024x500.png": {(1024, 500)},
}
bad = 0
for pattern, most in LIMITS.items():
    found = sorted(store.glob(pattern))
    if len(found) != 3:
        print(f"bad: {pattern} is there in {len(found)} languages, not 3"); bad += 1
    for p in found:
        n = len(p.read_text(encoding="utf-8").strip())
        if not 0 < n <= most:
            print(f"bad: {p.relative_to(store)} has {n} characters, {most} are allowed"); bad += 1
for p in store.glob("apple/*/*.txt"):   # Apple's rule 2.3.10
    for word in ["android", "google", "windows", "steam", "安卓"]:
        if word in p.read_text(encoding="utf-8").lower():
            print(f"bad: {p.relative_to(store)} names {word}"); bad += 1
try:
    from PIL import Image
except ImportError:
    Image = None
    print("(no Pillow: the pictures were not looked at)")
for pattern, sizes in SIZES.items() if Image else []:
    found = sorted(store.glob(pattern))
    if not found:
        print(f"bad: no {pattern}"); bad += 1
    for p in found:
        with Image.open(p) as im:
            if im.size not in sizes:
                print(f"bad: {p.relative_to(store)} is {im.size}"); bad += 1
            if im.mode != "RGB" and p.name != "library_logo.png" and p.name != "shortcut_icon.png" and p.name != "icon-512.png":
                print(f"bad: {p.relative_to(store)} is {im.mode}: no transparent layer is allowed"); bad += 1
print("STORE all well" if not bad else f"STORE {bad} wrong")
sys.exit(1 if bad else 0)
