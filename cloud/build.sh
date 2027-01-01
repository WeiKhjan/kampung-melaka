#!/usr/bin/env bash
# Turns the Web build into ./site for Cloudflare.   ./build.sh <KampungMalaysia-Web.zip or the folder with index.html>
set -euo pipefail
cd "$(dirname "$0")"
src="${1:?give the Web zip or folder}"
rm -rf site && mkdir site
if [ -d "$src" ]; then cp -r "$src"/. site/; else unzip -q "$src" -d site; fi
[ -f site/index.html ] || { inner=$(find site -name index.html | head -1); mv "$(dirname "$inner")"/* site/; }
cp -r public/. site/   # what the page needs besides the game: the picture shown when the link is shared (og.jpg)
python3 pages.py site   # the sitemap, the full title of the game page, and where the old pages /ms/ /zh/ /en/ lead
python3 webapp.py site   # the game as an app on the home screen: its manifest, and what keeps it for a start without the internet
# the engine is bigger than Cloudflare's 25 MiB per-file limit: keep only a gzip copy, which the Worker serves as /index.wasm
# and a Brotli copy, a fifth smaller again, for the browsers that take it (all that can run the game do)
node -e 'const z = require("zlib"), fs = require("fs"), b = fs.readFileSync("site/index.wasm");
  const c = z.brotliCompressSync(b, { params: { [z.constants.BROTLI_PARAM_QUALITY]: 11, [z.constants.BROTLI_PARAM_LGWIN]: 24, [z.constants.BROTLI_PARAM_SIZE_HINT]: b.length } });
  if (!z.brotliDecompressSync(c).equals(b)) throw new Error("the Brotli copy of the engine does not unpack to the engine");
  fs.writeFileSync("site/index.wasm.br", c);'
gzip -9 -c site/index.wasm > site/index.wasm.gz && rm site/index.wasm
# the game's data grows with the game: once it nears the limit it is cut into pieces, which the Worker sends as /index.pck
PIECE=$((20 * 1024 * 1024))
size=$(stat -c %s site/index.pck)
if [ "$size" -gt $((24 * 1024 * 1024)) ]; then
  split -b "$PIECE" -d -a 3 site/index.pck site/index.pck.cut
  n=0
  for f in site/index.pck.cut*; do mv "$f" "site/index.pck.part$n"; n=$((n + 1)); done
  cat $(for k in $(seq 0 $((n - 1))); do echo "site/index.pck.part$k"; done) | cmp -s - site/index.pck || { echo "the pieces do not add up to index.pck" >&2; exit 1; }
  echo "{\"size\": $size, \"parts\": $n, \"sum\": \"$(sha256sum site/index.pck | cut -c1-64)\"}" > site/index.pck.json
  rm site/index.pck
  echo "index.pck ($size bytes) is stored in $n pieces"
fi
big=$(find site -type f -size +25M | head -1)
[ -z "$big" ] || { echo "still over 25 MiB: $big"; exit 1; }
du -sh site; ls -la site | awk '{print $5, $9}' | sort -n | tail -6
