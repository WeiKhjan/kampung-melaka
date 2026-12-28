#!/usr/bin/env python3
"""Writes the scripts that tell Steam's upload program (steamcmd) what to send.

  make_build.py APP CONTENT OUT NOTE [BRANCH]
      CONTENT holds the folders windows, mac and linux; OUT gets app_build.vdf and one file per depot.

A depot is one parcel of files on Steam. Steam numbers them itself, and as a rule the first three of a game are the
game's own number plus 1, 2 and 3; store/steam/README.md says how to set them up in that order.
"""
import pathlib
import sys

app, content, out, note = sys.argv[1:5]
branch = sys.argv[5] if len(sys.argv) > 5 else ""
if not app.isdigit():
    sys.exit(f"the game's number on Steam is digits only, not {app!r}")
if branch in ("default", "public"):
    sys.exit("Steam does not let a script set the branch every player gets: do that by hand on the Builds page")
note = "".join(c for c in note if c not in '"\\\n')
content = pathlib.Path(content).resolve()
out = pathlib.Path(out)
out.mkdir(parents=True, exist_ok=True)
(out / "log").mkdir(exist_ok=True)

depots = []
for k, name in enumerate(["windows", "mac", "linux"], 1):
    if not any((content / name).iterdir()):
        sys.exit(f"nothing in {content / name}")
    number = int(app) + k
    depots.append((number, f"depot_{name}.vdf"))
    (out / f"depot_{name}.vdf").write_text(f'''"DepotBuild"
{{
	"DepotID" "{number}"
	"ContentRoot" "{content / name}"
	"FileMapping"
	{{
		"LocalPath" "*"
		"DepotPath" "."
		"Recursive" "1"
	}}
}}
''')
lines = "".join(f'		"{number}" "{file}"\n' for number, file in depots)
live = f'	"SetLive" "{branch}"\n' if branch else ""
(out / "app_build.vdf").write_text(f'''"AppBuild"
{{
	"AppID" "{app}"
	"Desc" "{note}"
	"BuildOutput" "{(out / "log").resolve()}"
{live}	"Depots"
	{{
{lines}	}}
}}
''')
print((out / "app_build.vdf").read_text())
