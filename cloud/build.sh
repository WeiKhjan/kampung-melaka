#!/usr/bin/env bash
# Turns the Web build into ./site for Cloudflare.   ./build.sh <KampungMalaysia-Web.zip or the folder with index.html>
set -euo pipefail
cd "$(dirname "$0")"
src="${1:?give the Web zip or folder}"
rm -rf site && mkdir site
if [ -d "$src" ]; then cp -r "$src"/. site/; else unzip -q "$src" -d site; fi
[ -f site/index.html ] || { inner=$(find site -name index.html | head -1); mv "$(dirname "$inner")"/* site/; }
cp -r public/. site/   # what the page needs besides the game: the picture shown when the link is shared (og.jpg)
python3 pages.py site   # pages that search engines can read (/ms/ /zh/ /en/), the sitemap, the full title of the game page
# the engine is bigger than Cloudflare's 25 MiB per-file limit: keep only a gzip copy, which the Worker serves as /index.wasm
gzip -9 -c site/index.wasm > site/index.wasm.gz && rm site/index.wasm
big=$(find site -type f -size +25M | head -1)
[ -z "$big" ] || { echo "still over 25 MiB: $big"; exit 1; }
du -sh site; ls -la site | awk '{print $5, $9}' | sort -n | tail -6
