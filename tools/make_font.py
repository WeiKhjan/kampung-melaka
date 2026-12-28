#!/usr/bin/env python3
"""Rebuilds game/assets/fonts/ui.ttf so that it holds every character the game's scripts use.

usage: python3 tools/make_font.py <LXGWWenKai-Regular.ttf>     (from https://github.com/lxgw/LxgwWenKai, OFL 1.1)

Keeps everything the present ui.ttf already has, adds what the scripts use and the source has, and keeps the
subset's own name ("Kampung UI"), as the licence asks of a modified version.

The font carries about 2,000 common Chinese characters the game does not use yet, on purpose: new text then mostly
needs no rebuild (tools/test_font.gd fails the build when it does). Trimming them would save 0.65 MB of download, but
every new character would then need this tool, and losing the characters FreeType measures to align Han text
(such as 田) makes small text come out a fraction of a pixel different.
"""
import glob, os, sys
from fontTools import subset
from fontTools.ttLib import TTFont

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
out = os.path.join(root, "game/assets/fonts/ui.ttf")
old = TTFont(out)
keep = set(old.getBestCmap().keys())
names = {(n.nameID, n.platformID, n.platEncID, n.langID): n.toUnicode() for n in old["name"].names}
used = set()
for p in glob.glob(os.path.join(root, "game/scripts/*.gd")):
    used.update(ord(c) for c in open(p, encoding="utf8").read() if ord(c) > 31)
used.update(ord(c) for c in open(os.path.join(root, "game/assets/fonts/OFL.txt"), encoding="utf8").read() if ord(c) > 31)   # (its licence can be read in the game)
src = TTFont(sys.argv[1])
have = set(src.getBestCmap().keys())
lost = sorted(c for c in used if c not in have)
opts = subset.Options()
opts.layout_features = ["*"]
opts.name_IDs = ["*"]
opts.notdef_outline = True
s = subset.Subsetter(opts)
s.populate(unicodes=(keep | used) & have)
s.subset(src)
for n in src["name"].names:
    k = (n.nameID, n.platformID, n.platEncID, n.langID)
    if k in names:
        n.string = names[k]
src["name"].names = [n for n in src["name"].names if (n.nameID, n.platformID, n.platEncID, n.langID) in names]
src.save(out)
print("characters: %d (was %d); used by the game but not in the source font: %s" % (len(TTFont(out).getBestCmap()), len(keep), "".join(chr(c) for c in lost) or "none"))
