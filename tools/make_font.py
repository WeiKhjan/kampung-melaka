#!/usr/bin/env python3
"""Rebuilds game/assets/fonts/ui.ttf so that it holds the characters the game's scripts use, and no others.

usage: python3 tools/make_font.py <LXGWWenKai-Regular.ttf>     (from https://github.com/lxgw/LxgwWenKai, OFL 1.1)
       python3 tools/make_font.py                              (no source: only trims the present ui.ttf)

Run it with the source font whenever a text gets a character the font does not have yet: the build stops and says
so (tools/test_font.gd). Besides what the scripts use, plain Latin letters, digits and punctuation are always kept
(device names, codes), and so are the characters the engine measures to align Chinese text to the pixel grid
(HINTS): without them the small sizes come out drawn a little differently. The subset keeps its own name
("Kampung UI"), as the licence asks of a modified version.
"""
import glob, os, sys
from fontTools import subset
from fontTools.ttLib import TTFont

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
out = os.path.join(root, "game/assets/fonts/ui.ttf")
old = TTFont(out)
was = len(old.getBestCmap())
# The characters FreeType measures to align Han text to the pixel grid (its afblue.dat and afscript.h), as far as this
# font has had them from the start. Losing one, or adding one of the others, moves small text by part of a pixel.
HINTS = "他们你到和地对就席我时来能舰说这军同已愿既星是景民照现理用置要那配里雷露面顾个为人以大有主些因它想意生看着者自著过还进道田"
ALWAYS = set(map(ord, HINTS)) | set(range(0x20, 0x250)) | set(range(0x2000, 0x2070)) | set(range(0x3000, 0x3040)) | set(range(0xFF00, 0xFFF0))
names = {(n.nameID, n.platformID, n.platEncID, n.langID): n.toUnicode() for n in old["name"].names}
used = set()
for p in glob.glob(os.path.join(root, "game/scripts/*.gd")):
    used.update(ord(c) for c in open(p, encoding="utf8").read() if ord(c) > 31)
src = TTFont(sys.argv[1]) if len(sys.argv) > 1 else old
have = set(src.getBestCmap().keys())
lost = sorted(c for c in used if c not in have)
opts = subset.Options()
opts.layout_features = ["*"]
opts.name_IDs = ["*"]
opts.notdef_outline = True
s = subset.Subsetter(opts)
s.populate(unicodes=(ALWAYS | used) & have)
s.subset(src)
for n in src["name"].names:
    k = (n.nameID, n.platformID, n.platEncID, n.langID)
    if k in names:
        n.string = names[k]
src["name"].names = [n for n in src["name"].names if (n.nameID, n.platformID, n.platEncID, n.langID) in names]
src.save(out)
print("characters: %d (was %d); used by the game but not in the source font: %s" % (len(TTFont(out).getBestCmap()), was, "".join(chr(c) for c in lost) or "none"))
