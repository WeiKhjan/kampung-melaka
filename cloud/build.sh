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
# the game's data grows with the game: once it nears that limit it is cut into parts, which the Worker sends
# one after another as /index.pck (their sizes are listed in index.pck.parts)
if [ "$(stat -c %s site/index.pck)" -gt $((24 * 1024 * 1024)) ]; then
  split -b 20M -d -a 1 site/index.pck site/index.pck.
  python3 - <<'PY'
import glob, json, os, re
parts = sorted(p for p in glob.glob("site/index.pck.*") if re.fullmatch(r"site/index\.pck\.\d", p))
sizes = [os.path.getsize(p) for p in parts]
assert parts and sum(sizes) == os.path.getsize("site/index.pck"), "the parts do not add up to the file"
json.dump({"sizes": sizes}, open("site/index.pck.parts", "w"))
print("index.pck in %d parts: %s" % (len(parts), sizes))
PY
  rm site/index.pck
fi
big=$(find site -type f -size +25M | head -1)
[ -z "$big" ] || { echo "still over 25 MiB: $big"; exit 1; }
du -sh site; ls -la site | awk '{print $5, $9}' | sort -n | tail -6
