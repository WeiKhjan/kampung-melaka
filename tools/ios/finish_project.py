#!/usr/bin/env python3
"""The last touches to the Xcode project Godot writes, and a look at what Apple asks for.

  finish_project.py FOLDER [TEAM]      FOLDER holds KampungMalaysia.xcodeproj; TEAM is Apple's id of the team

Godot always writes a reason for using the camera, the microphone and the photos, even an empty one. The game uses none
of them, and Apple sends apps back for an empty reason: they go. Stops with a message when something Apple asks for is
missing.
"""
import pathlib
import plistlib
import re
import struct
import sys

folder = pathlib.Path(sys.argv[1])
team = sys.argv[2] if len(sys.argv) > 2 else ""
app = folder / "KampungMalaysia"

path = app / "KampungMalaysia-Info.plist"
info = plistlib.loads(path.read_bytes())
for key in [k for k, v in info.items() if k.endswith("UsageDescription") and not v]:
    del info[key]
    print("taken out:", key)
path.write_bytes(plistlib.dumps(info))

if team:
    if not re.fullmatch(r"[A-Z0-9]{10}", team):
        sys.exit("APPLE_TEAM_ID must be the ten letters and digits shown under Membership details")
    for path in [folder / "KampungMalaysia.xcodeproj/project.pbxproj", app / "export_options.plist"]:
        path.write_text(path.read_text(encoding="utf-8").replace("ABCDE12345", team), encoding="utf-8")

wrong = []
if info.get("ITSAppUsesNonExemptEncryption") is not False:
    wrong.append("the plist does not say that there is no encryption of its own")
if set(info.get("CFBundleLocalizations", [])) != {"en", "ms", "zh-Hans"}:
    wrong.append("the three languages are not in the plist")
if info.get("UILaunchStoryboardName") != "Launch Screen" or not (app / "Launch Screen.storyboard").is_file():
    wrong.append("no launch screen")
if any(k.endswith("UsageDescription") for k in info):
    wrong.append("the app asks for something the game does not use")

privacy = plistlib.loads((folder / "PrivacyInfo.xcprivacy").read_bytes())
if privacy.get("NSPrivacyTracking") is not False:
    wrong.append("the privacy manifest speaks of tracking")
for api in privacy.get("NSPrivacyAccessedAPITypes", []):
    if not api.get("NSPrivacyAccessedAPITypeReasons"):
        wrong.append(f"no reason for {api.get('NSPrivacyAccessedAPIType')}")
if len(privacy.get("NSPrivacyAccessedAPITypes", [])) < 3:
    wrong.append("the privacy manifest lacks the engine's reasons")
if [d.get("NSPrivacyCollectedDataType") for d in privacy.get("NSPrivacyCollectedDataTypes", [])] != ["NSPrivacyCollectedDataTypeGameplayContent"]:
    wrong.append("the privacy manifest does not name the cloud save and the scoreboard")

icon = (app / "Images.xcassets/AppIcon.appiconset/Icon-1024.png").read_bytes()
width, height, _depth, colour = struct.unpack(">IIBB", icon[16:26])
if (width, height) != (1024, 1024) or colour != 2:   # 2: colours without a transparent layer
    wrong.append(f"the icon is {width}x{height}, kind {colour}")

pck = (folder / "KampungMalaysia.pck").read_bytes()
if b"baked/thumbs.json" not in pck:
    wrong.append("the interface's pictures are not in the app")
for line in wrong:
    print("wrong:", line)
sys.exit(1 if wrong else 0)
