#!/usr/bin/env python3
"""Which build is this? For the game's own updater (game/scripts/updater.gd). Run by .github/workflows/build.yml.

  stamp_build.py stamp NUMBER COMMIT [CERT]
      Before the exports, in the build's own checkout (nothing is committed): writes NUMBER into game/baked/build.json,
      which the game reads, and into every version field of game/export_presets.cfg. Android refuses to install a
      version code lower than the one it has, so NUMBER must only ever go up.
  stamp_build.py list FOLDER NUMBER COMMIT [CERT]
      After the exports: writes FOLDER/version.json with the size and the SHA-256 of every KampungMalaysia-* in it.

CERT is the SHA-256 (hex) of the certificate the APK is signed with. The game compares the two to tell beforehand
when Android would refuse the new version because it was signed with another key.
"""
import hashlib
import json
import pathlib
import re
import sys
import zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
PROGRAM = "Kampung Malaysia.exe"   # Updater.PROGRAM


def summed(stream):
    h, size = hashlib.sha256(), 0
    while piece := stream.read(1 << 20):
        h.update(piece)
        size += len(piece)
    return size, h.hexdigest()


def cert_of(args):
    cert = (args[0] if args else "").lower().replace(":", "")
    if cert and not re.fullmatch(r"[0-9a-f]{64}", cert):
        sys.exit(f"not the SHA-256 of a certificate: {cert}")
    return cert


def stamp(number, commit, cert):
    baked = ROOT / "game/baked"
    baked.mkdir(exist_ok=True)
    (baked / "build.json").write_text(json.dumps({"n": number, "commit": commit, "cert": cert}))
    path = ROOT / "game/export_presets.cfg"
    text = path.read_text(encoding="utf-8")
    name = re.search(r'^config/version="([^"]+)"', (ROOT / "game/project.godot").read_text(encoding="utf-8"), re.M)[1]
    for field, value, times in [
        ("version/code", str(number), 2),                       # Android and Google Play
        ("version/name", f'"{name} ({number})"', 2),
        ("application/version", f'"{number}"', 3),              # iOS, macOS and the Mac app for the shops
        ("application/file_version", f'"{name}.{number}"', 2),  # Windows, and for the shops
        ("application/product_version", f'"{name}.{number}"', 2),
    ]:
        text, n = re.subn(rf"^{field}=.*$", f"{field}={value}", text, flags=re.M)
        if n != times:
            sys.exit(f"{field} stands {n} times in export_presets.cfg, not {times}")
    path.write_text(text, encoding="utf-8")
    print(f"build {number} ({commit}), key {cert[:12] or 'not given'}")


def make_list(folder, number, commit, cert):
    files = {}
    for path in sorted(pathlib.Path(folder).glob("KampungMalaysia-*")):
        with path.open("rb") as f:
            size, digest = summed(f)
        files[path.name] = entry = {"size": size, "sha256": digest}
        if path.name == "KampungMalaysia-Android.apk" and cert:
            entry["cert"] = cert
        if path.name == "KampungMalaysia-Windows.zip":
            # the updater unpacks this one by itself: one program, packed the usual way, nothing else in the zip
            with zipfile.ZipFile(path) as z:
                inside = z.infolist()
                if [i.filename for i in inside] != [PROGRAM] or inside[0].compress_type != zipfile.ZIP_DEFLATED or z.comment:
                    sys.exit(f"{path.name} must hold {PROGRAM} and nothing else")
                with z.open(inside[0]) as f:
                    entry["exe_size"], entry["exe_sha256"] = summed(f)
    for needed in ["KampungMalaysia-Android.apk", "KampungMalaysia-Windows.zip", "KampungMalaysia-Mac.zip"]:
        if needed not in files:
            sys.exit(f"{needed} is missing in {folder}")
    text = json.dumps({"format": 1, "number": number, "commit": commit, "files": files}, indent=1)
    (pathlib.Path(folder) / "version.json").write_text(text + "\n")
    print(text)


if __name__ == "__main__":
    what, *rest = sys.argv[1:] or [""]
    if what == "stamp" and len(rest) >= 2 and int(rest[0]) > 0:
        stamp(int(rest[0]), rest[1], cert_of(rest[2:]))
    elif what == "list" and len(rest) >= 3 and int(rest[1]) > 0:
        make_list(rest[0], int(rest[1]), rest[2], cert_of(rest[3:]))
    else:
        sys.exit(__doc__)
