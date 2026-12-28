#!/bin/bash
# Fetches rcodesign, a free tool that signs Mac programs on Linux too, checks its sum, and installs it.
# https://github.com/indygreg/apple-platform-rs
set -euo pipefail
v=0.29.0 sum=dbe85cedd8ee4217b64e9a0e4c2aef92ab8bcaaa41f20bde99781ff02e600002
d=$(mktemp -d); trap 'rm -rf "$d"' EXIT
n="apple-codesign-$v-x86_64-unknown-linux-musl"
curl -fsSL --retry 3 -o "$d/r.tgz" "https://github.com/indygreg/apple-platform-rs/releases/download/apple-codesign%2F$v/$n.tar.gz"
echo "$sum  $d/r.tgz" | sha256sum -c -
tar xzf "$d/r.tgz" -C "$d"
sudo install -m755 "$d/$n/rcodesign" /usr/local/bin/rcodesign
rcodesign --version
