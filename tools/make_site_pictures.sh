#!/bin/bash
# Renders the pictures on the "Where will you settle?" cards from the real dioramas.
# Run again whenever a place changes its look: tools/make_site_pictures.sh   (needs godot, xvfb-run and Pillow)
set -e
cd "$(dirname "$0")/../game"
T=$(mktemp -d)
export XDG_DATA_HOME="$T/data"   # fresh settings, so the pictures never depend on what this machine last chose
mkdir -p "$XDG_DATA_HOME"
i=0
# Name, camera target, zoom, time of day. Leave room above the peaks and giant trees.
for e in "melaka 14,13 35 0.088" "kinabalu 15,9 36 0.105" "langkawi 15,14 33 0.19" \
	"negara 17,10 36 0.135" "rajang 18,13 32 0.09" "niah 21,12 33 0.155" \
	"kinabatangan 24,22 36 0.11" "cameron 16,11 36 0.075" "redang 24,23 40 0.225" \
	"chini 27,20 34 0.13" "bujang 18,15 34 0.095"; do
	set -- $e
	xvfb-run -a -s "-screen 0 1200x860x24" godot --path . --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 30 --resolution 1200x860 -- \
		--fresh --seed=835 --site=$i --demo=start --noui --t=$4 --at=$2 --zoom=$3 --wait=2 --shot="$T/$1.png" >/dev/null 2>&1
	python3 -c "import sys; from PIL import Image; Image.open(sys.argv[1]).convert('RGB').resize((600, 430), Image.LANCZOS).save(sys.argv[2], quality=88)" "$T/$1.png" "assets/sites/$1.webp"
	i=$((i + 1))
done
rm -r "$T"
