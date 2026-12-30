#!/bin/bash
# A minute of the game's own sound at six views of the big demo town, for when nobody can listen:
#   tools/sound_views.sh OUTDIR [view ...]      (views: beach_day river_night market_noon forest_afternoon rain_evening far_dawn)
# For each: OUTDIR/<view>.wav (the minute as the engine mixed it, 48 kHz stereo), OUTDIR/<view>.view.png (loudness over
# time, spectrogram, average spectrum, how like itself it is later) and OUTDIR/<view>.log (what the mixer was given).
# Needs Godot 4.6.3 as "godot" or in $GODOT, xvfb-run, ffmpeg, and python3 with numpy and Pillow. The game must be imported.
# One engine at a time; a view whose engine the machine stops for want of memory is tried again, three times in all.
set -u
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 2
GODOT=${GODOT:-godot}
OUT=${1:?where to put them}; shift
mkdir -p "$OUT"; OUT=$(cd "$OUT" && pwd)
VIEWS=${*:-beach_day river_night market_noon forest_afternoon rain_evening far_dawn}
bad=0
for v in $VIEWS; do
	rm -f "$OUT/$v.wav" "$OUT/$v.view.png"
	for try in 1 2 3; do
		home=$(mktemp -d)
		XDG_DATA_HOME="$home" LIBGL_ALWAYS_SOFTWARE=1 timeout 3000 xvfb-run -a -s "-screen 0 160x120x24" "$GODOT" --path game --rendering-driver opengl3 \
			--audio-driver Dummy --resolution 160x120 --fixed-fps 20 --write-movie "$home/$v.avi" --script ../tools/sound_views.gd -- \
			--fresh --demo=city --steady=20 --seed="${SEED:-1}" --view="$v" > "$OUT/$v.log" 2>&1
		ok=0
		if grep -qE 'SCRIPT ERROR|Parse Error|^bad:' "$OUT/$v.log"; then
			echo "FAILED $v: $(grep -m1 -E 'SCRIPT ERROR|Parse Error|^bad:' "$OUT/$v.log")"; try=3
		elif grep -q "^VIEW $v done" "$OUT/$v.log"; then
			ffmpeg -v error -y -sseof -60 -i "$home/$v.avi" -vn -c:a pcm_s16le "$OUT/$v.wav" && ok=1
		else
			echo "stopped $v (try $try): $(tail -n 1 "$OUT/$v.log")"
		fi
		rm -rf "$home"
		[ $ok = 1 ] && { grep "^VIEW" "$OUT/$v.log"; break; }
		[ $try = 3 ] && bad=1
	done
done
python3 tools/audio/check.py view "$OUT" $(for v in $VIEWS; do [ -s "$OUT/$v.wav" ] && echo "$OUT/$v.wav"; done)
exit $bad
