#!/bin/bash
# Renders the pictures on the "Where will you settle?" cards from the real dioramas.
# Run again whenever a place changes its look: tools/make_site_pictures.sh   (needs godot, xvfb-run and Pillow)
set -e
cd "$(dirname "$0")/../game"
T=$(mktemp -d)
export XDG_DATA_HOME="$T/data"   # fresh settings, so the pictures never depend on what this machine last chose
mkdir -p "$XDG_DATA_HOME"
i=0
# Name, camera target on the 64-tile map, zoom, time of day.
for e in "melaka 18,17 47 0.088" "kinabalu 20,12 48 0.105" "langkawi 20,18 44 0.19" \
	"negara 22,13 48 0.135" "rajang 24,17 43 0.09" "niah 28,16 44 0.155" \
	"kinabatangan 32,29 48 0.11" "cameron 21,15 48 0.075" "redang 32,31 53 0.225" \
	"chini 36,27 45 0.13" "bujang 24,20 45 0.095" "bengoh 38,25 46 0.2"; do
	set -- $e
	xvfb-run -a -s "-screen 0 1200x860x24" godot --path . --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 30 --resolution 1200x860 -- \
		--fresh --seed=835 --site=$i --demo=start --wild=1 --noui --t=$4 --at=$2 --zoom=$3 --wait=2 --shot="$T/$1.png" >/dev/null 2>&1
	python3 -c "import sys; from PIL import Image; Image.open(sys.argv[1]).convert('RGB').resize((600, 430), Image.LANCZOS).save(sys.argv[2], quality=88)" "$T/$1.png" "assets/sites/$1.webp"
	i=$((i + 1))
done
rm -r "$T"
