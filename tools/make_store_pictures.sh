#!/bin/bash
# Takes the shops' pictures from the running game: tools/make_store_pictures.sh [phone] [play] [tablet] [wide] [hero] (all without a name)
# Needs godot (or GODOT=...), xvfb-run and Pillow. Slow without a graphics card: a minute or two for each.
#   store/pictures/phone/<language>   1206 x 2622: iPhone
#   store/pictures/tablet             2064 x 2752: iPad 13"
#   build/play/phone-<language>       1080 x 1920 and build/play/tablet 1440 x 2560: Google Play takes 9:16 only (not in the repository)
#   store/pictures/wide               1920 x 1080: Steam, Microsoft Store
#   hero                              3840 x 1240 without the interface, for tools/make_store_art.py: written to /tmp/hero.png
set -e
cd "$(dirname "$0")/.."
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
job() { echo "$*" >> "$T/jobs"; }   # where to, size, what
what=${*:-phone play tablet wide hero}
P=store/pictures
CITY="--demo=city --t=0.12 --speed=3 --wait=40"
LIFE="--demo=city --t=0.4 --speed=2 --wait=30 --ui=life"
KITE="--demo=town --t=0.3 --wait=20 --ui=flying"
BUILD="--demo=town --t=0.25 --speed=2 --wait=30 --ui=build"
DUSK="--demo=city --wait=6 --ui=gaze --after=2 --zoom=4.8"   # (only wide: upright the edge of the land would show)
SEA="--site=2 --demo=town --t=0.4 --wait=10 --ui=sailing"
FEAST="--demo=city --fest=kaamatan --t=0.2 --wait=50 --ui=feast --after=6"
case " $what " in *" phone "*)
  for l in "0 zh-Hans" "1 en" "2 ms"; do
    set -- $l
    k=1; for s in "$CITY" "$FEAST" "$LIFE" "$KITE" "$BUILD"; do job "$P/phone/$2/$k.jpg" 1206x2622 --lang=$1 $s; k=$((k + 1)); done
  done;; esac
case " $what " in *" play "*)
  for l in "0 zh-Hans" "1 en" "2 ms"; do
    set -- $l
    k=1; for s in "$CITY" "$FEAST" "$LIFE" "$KITE" "$BUILD"; do job "build/play/phone-$2/$k.jpg" 1080x1920 --lang=$1 $s; k=$((k + 1)); done
  done
  k=1; for s in "$CITY" "$FEAST" "$SEA" "$BUILD"; do job "build/play/tablet/$k.jpg" 1440x2560 --lang=1 $s; k=$((k + 1)); done;; esac
case " $what " in *" tablet "*)
  k=1; for s in "$CITY" "$FEAST" "$SEA" "$BUILD"; do job "$P/tablet/$k.jpg" 2064x2752 --lang=1 $s; k=$((k + 1)); done;; esac
case " $what " in *" wide "*)
  k=1; for s in "$CITY" "$SEA" "$FEAST" "$DUSK" "$KITE" "--ui=sites --wait=3" "$BUILD"; do job "$P/wide/$k.jpg" 1920x1080 --lang=1 $s; k=$((k + 1)); done;; esac
case " $what " in *" hero "*) job /tmp/hero.png 3840x1240 --lang=1 $CITY --zoom=9 --noui=1;; esac
take() {
  out=$1 size=$2; shift 2
  mkdir -p "$(dirname "$out")"
  d=$(mktemp -d)
  LIBGL_ALWAYS_SOFTWARE=1 XDG_DATA_HOME="$d" xvfb-run -a -s "-screen 0 ${size}x24" "${GODOT:-godot}" --fixed-fps 30 --path game --rendering-driver opengl3 \
    --audio-driver Dummy --resolution "$size" -- --fresh --seed=835 "$@" --shot="$d/shot.png" > "$d/log" 2>&1
  if grep -E "SCRIPT ERROR|SHADER ERROR" "$d/log"; then exit 1; fi
  python3 -c "import sys; from PIL import Image; Image.open(sys.argv[1]).convert('RGB').save(sys.argv[2], **({'quality': 88} if sys.argv[2].endswith('jpg') else {}))" "$d/shot.png" "$out"
  rm -rf "$d"; echo "$out"
}
export -f take
xargs -P 2 -L 1 bash -c 'take "$@"' take < "$T/jobs"
