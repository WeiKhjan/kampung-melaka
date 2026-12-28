#!/usr/bin/env python3
"""Writes what the Microsoft Store's package needs beside the program: the manifest and the tiles.

  make_msix.py FOLDER VERSION [NAME PUBLISHER PUBLISHER_NAME]
      FOLDER holds KampungMalaysia.exe. The last three are the texts under Partner Center > Product identity
      (Package/Identity/Name, Package/Identity/Publisher, Package/Properties/PublisherDisplayName).
"""
import pathlib
import re
import shutil
import sys
from xml.sax.saxutils import quoteattr, escape

folder = pathlib.Path(sys.argv[1])
version = sys.argv[2]
name, publisher, shown = (sys.argv[3:6] + ["", "", ""])[:3]
name = name or "KampungMalaysia.Test"
publisher = publisher or "CN=Test Only"
shown = shown or "Kampung Malaysia"
if not re.fullmatch(r"\d+(\.\d+){1,2}", version):
    sys.exit(f"not a version: {version}")
numbers = (version.split(".") + ["0", "0"])[:3] + ["0"]   # four numbers, and the Store keeps the last one for itself
if numbers[0] == "0":
    sys.exit("the Microsoft Store does not take a version that begins with 0")
here = pathlib.Path(__file__).resolve().parent
assets = folder / "Assets"
assets.mkdir(exist_ok=True)
for file in (here / "msix").glob("*.png"):
    shutil.copy(file, assets / file.name)

(folder / "AppxManifest.xml").write_text(f'''<?xml version="1.0" encoding="utf-8"?>
<Package xmlns="http://schemas.microsoft.com/appx/manifest/foundation/windows10"
  xmlns:uap="http://schemas.microsoft.com/appx/manifest/uap/windows10"
  xmlns:rescap="http://schemas.microsoft.com/appx/manifest/foundation/windows10/restrictedcapabilities"
  IgnorableNamespaces="uap rescap">
  <Identity Name={quoteattr(name)} Publisher={quoteattr(publisher)} Version="{'.'.join(numbers)}" ProcessorArchitecture="x64" />
  <Properties>
    <DisplayName>Kampung Malaysia</DisplayName>
    <PublisherDisplayName>{escape(shown)}</PublisherDisplayName>
    <Logo>Assets\\StoreLogo.png</Logo>
  </Properties>
  <Dependencies>
    <TargetDeviceFamily Name="Windows.Desktop" MinVersion="10.0.17763.0" MaxVersionTested="10.0.26100.0" />
  </Dependencies>
  <Resources>
    <Resource Language="en" />
    <Resource Language="ms" />
    <Resource Language="zh-Hans" />
  </Resources>
  <Applications>
    <Application Id="Game" Executable="KampungMalaysia.exe" EntryPoint="Windows.FullTrustApplication">
      <uap:VisualElements DisplayName="Kampung Malaysia" Description="Kampung Malaysia" BackgroundColor="#f6d9a8"
        Square150x150Logo="Assets\\Square150x150Logo.png" Square44x44Logo="Assets\\Square44x44Logo.png" />
    </Application>
  </Applications>
  <Capabilities>
    <Capability Name="internetClient" />
    <rescap:Capability Name="runFullTrust" />
  </Capabilities>
</Package>
''', encoding="utf-8")
print("manifest written for", name, ".".join(numbers))
