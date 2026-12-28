#!/usr/bin/env python3
"""check_pages.py FILE.aab|FILE.apk : can the 64-bit parts be loaded by a phone with memory pages of 16 KB?

Google Play asks for it since Android 15 (developer.android.com/guide/practices/page-sizes): every part of a library
that is loaded must be laid out in steps of 16 KB.
"""
import struct
import sys
import zipfile

bad = seen = 0
with zipfile.ZipFile(sys.argv[1]) as z:
    for name in z.namelist():
        if not name.endswith(".so") or not ("arm64-v8a" in name or "x86_64" in name):
            continue
        seen += 1
        with z.open(name) as f:
            head = f.read(65536)
        if head[:5] != b"\x7fELF\x02":
            sys.exit(f"{name} is not a 64-bit library")
        start, = struct.unpack_from("<Q", head, 32)
        size, count = struct.unpack_from("<HH", head, 54)
        steps = [struct.unpack_from("<Q", head, start + k * size + 48)[0] for k in range(count)
                 if struct.unpack_from("<I", head, start + k * size)[0] == 1]
        good = steps and all(s >= 16384 and s % 16384 == 0 for s in steps)
        bad += not good
        print(name, "ok" if good else f"NOT ready: {steps}")
if not seen or bad:
    sys.exit("not ready for pages of 16 KB")
