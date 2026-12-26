#!/bin/bash
# Renders the pictures on the "Where will you settle?" cards from the real dioramas.
# Run again whenever a place changes its look: tools/make_site_pictures.sh   (needs godot, xvfb-run and Pillow)
set -e
cd "$(dirname "$0")/../game"
T=$(mktemp -d)
i=0
# name, camera target, zoom: every picture shows the landmark and some of the village ground
for e in "melaka 13,13 29" "kinabalu 8,8 27" "langkawi 10,11 27" "negara 10.5,9.5 26" "rajang 11,10 27"; do
	set -- $e
	xvfb-run -a -s "-screen 0 1200x860x24" godot --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 1200x860 -- \
		--fresh --site=$i --demo=start --noui --t=0.075 --at=$2 --zoom=$3 --wait=2 --shot="$T/$1.png" >/dev/null 2>&1
	python3 -c "import sys; from PIL import Image; Image.open(sys.argv[1]).convert('RGB').resize((600, 430), Image.LANCZOS).save(sys.argv[2], quality=88)" "$T/$1.png" "assets/sites/$1.webp"
	i=$((i + 1))
done
rm -r "$T"
