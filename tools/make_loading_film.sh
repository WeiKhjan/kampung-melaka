#!/bin/bash
# The scenes behind the loading screen, filmed in the game itself (ReviewBackdrop, game/scripts/review_backdrop.gd):
#   game/assets/loading/NAME_wide.webp, NAME_tall.webp    a photograph of each, for the apps (Loading.SCENES)
#   game/web/film/film-wide.mp4, film-tall.mp4 and .webp  all of them as one film that goes round, and its first picture, for the browser's page
# Run it again when the kampung has changed its looks:   tools/make_loading_film.sh [folder for what is filmed]
# It needs godot (or $GODOT), xvfb-run, ffmpeg, python3 and some 4 GB. Without a graphics card it takes an hour or two; what has
# been filmed into the folder is not filmed again (take a scene's two files away to have it done anew). FILM_ONLY=1: films, and nothing else.
set -euo pipefail
cd "$(dirname "$0")/.."
T=${1:-$(mktemp -d)}
GODOT=${GODOT:-godot}
STAGE=${STAGE:-game}     # (the game that is filmed: another copy of it, when this one is being worked on)
mkdir -p "$T" game/assets/loading game/web/film
SECS=4.6        # of each scene...
MELT=0.9        # ...of which so much melts into the next
FPS=24
ROUNDS=10       # so many times round before the page has to begin it again (film_rounds.py)
ORDER="fields kite sampan feast pair jetty"   # as Loading.SCENES

args() {
	case $1 in
		fields|jetty) echo --demo=city ;;
		feast) echo --demo=city --fest=kaamatan ;;
		kite) echo --demo=town ;;
		sampan|pair) echo --site=2 --demo=town ;;
	esac
}

for s in $ORDER; do
	for shape in wide tall; do
		[ -s "$T/$s-$shape.mkv" ] && continue
		[ $shape = wide ] && size=1600x900 || size=900x1600
		rm -rf "$T/raw" "$T/data"; mkdir -p "$T/raw" "$T/data"
		XDG_DATA_HOME="$T/data" xvfb-run -a -s "-screen 0 ${size}x24" "$GODOT" --path "$STAGE" --rendering-driver opengl3 --audio-driver Dummy \
			--fixed-fps $FPS --resolution $size --write-movie "$T/raw/p.png" -- --fresh --seed=835 --backdrop=$s --secs=$SECS $(args $s) > "$T/$s-$shape.log" 2>&1
		n=$(ls "$T/raw" | grep -c png)
		want=$(python3 -c "print(round($SECS * $FPS))")
		[ "$n" -ge "$want" ] || { echo "$s-$shape: only $n pictures"; tail -5 "$T/$s-$shape.log"; exit 1; }
		# the last ones: before them the first shadows and lights were still settling
		first=$(ls "$T/raw"/*.png | tail -n "$want" | head -1 | sed -E 's/.*p0*([0-9]+)\.png/\1/')
		ffmpeg -v error -y -framerate $FPS -start_number "$first" -i "$T/raw/p%08d.png" -frames:v "$want" -c:v libx264rgb -preset fast -crf 6 "$T/part.mkv"
		cp "$(ls "$T/raw"/*.png | tail -n $((want / 2)) | head -1)" "$T/$s-$shape.png"
		mv "$T/part.mkv" "$T/$s-$shape.mkv"
		rm -rf "$T/raw"
		echo "$s-$shape: $want pictures"
	done
done
[ "${FILM_ONLY:-}" = "" ] || exit 0

for s in $ORDER; do
	for shape in wide tall; do
		ffmpeg -v error -y -i "$T/$s-$shape.png" -c:v libwebp -quality ${STILL_Q:-72} -compression_level 6 "game/assets/loading/${s}_$shape.webp"
		printf '[remap]\n\nimporter="keep"\n' > "game/assets/loading/${s}_$shape.webp.import"
	done
done

for shape in wide tall; do
	[ $shape = wide ] && size=1280:720 || size=720:1280
	# One after the other, each melting into the next, the last one into the first; the film then begins where the first one stands alone.
	in=() graph="" k=0
	for s in $ORDER fields; do
		in+=(-i "$T/$s-$shape.mkv")
		graph+="[$k:v]scale=$size:flags=lanczos:out_color_matrix=bt709:out_range=tv,format=yuv420p,setpts=PTS-STARTPTS[v$k];"
		k=$((k + 1))
	done
	last=v0
	for j in $(seq 1 $((k - 1))); do
		at=$(python3 -c "print($j * ($SECS - $MELT))")
		graph+="[$last][v$j]xfade=transition=fade:duration=$MELT:offset=$at[x$j];"
		last=x$j
	done
	round=$(python3 -c "print(round(($k - 1) * ($SECS - $MELT) * $FPS))")
	skip=$(python3 -c "print(round($MELT * $FPS))")
	graph+="[$last]trim=start_frame=$skip:end_frame=$((skip + round)),setpts=PTS-STARTPTS[out]"
	# (a whole picture every two seconds and one reference back are kind to an old phone; at most so much a second, so that no scene weighs too much)
	ffmpeg -v error -y "${in[@]}" -filter_complex "$graph" -map "[out]" -an -r $FPS -c:v libx264 -profile:v high -level:v 3.1 -preset veryslow -tune animation \
		-crf ${FILM_Q:-27} -maxrate 1800k -bufsize 3600k -g $((FPS * 2)) -bf 3 -refs 3 -pix_fmt yuv420p -color_primaries bt709 -color_trc bt709 -colorspace bt709 -movflags +faststart -map_metadata -1 "$T/once-$shape.mp4"
	python3 tools/film_rounds.py "$T/once-$shape.mp4" "game/web/film/film-$shape.mp4" $ROUNDS
	# the first picture, small: what is there before the film is
	ffmpeg -v error -y -i "$T/once-$shape.mp4" -frames:v 1 -vf "scale=iw*3/4:-2:flags=lanczos" -c:v libwebp -quality 58 -compression_level 6 "game/web/film/film-$shape.webp"
done
ls -l game/assets/loading/*.webp game/web/film/* | awk '{s += $5; print $5, $9} END {print s, "in all"}'
