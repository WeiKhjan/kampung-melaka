#!/bin/bash
# check.sh FOLDER [check ...] : imports the game in FOLDER, then runs checks side by side. Needs GODOT (the 4.6.3 binary).
# Without names: the ones that cover most. A name is a tools/test_NAME.gd or a --check=NAME. Exit 0 only if all pass.
: "${GODOT:?set GODOT to the Godot 4.6.3 binary}"
export GODOT; cd "$1" || exit 2; shift; export LOGS=${LOGS:-$(mktemp -d)}
timeout 900 "$GODOT" --headless --path game --import > "$LOGS/import.log" 2>&1
grep -E 'SCRIPT ERROR|Parse Error' "$LOGS/import.log" && { echo "import: FAILED"; exit 1; }
one(){ local a h rc s=$SECONDS; h=$(mktemp -d)
  if [ -f "tools/test_$1.gd" ]; then a="--script ../tools/test_$1.gd"
  elif ! grep -q "\"$1\"" game/scripts/main.gd; then echo "$1: no such check"; return 1
  elif [ "$1" = land ]; then a="-- --fresh --check=land --shot=$LOGS/land.png --wait=2"      # wants a new kampung
  else a="-- --fresh --demo=city --check=$1 --shot=$LOGS/$1.png --wait=2"; fi
  XDG_DATA_HOME=$h timeout 900 "$GODOT" --headless --path game --audio-driver Dummy $a > "$LOGS/$1.log" 2>&1; rc=$?; rm -rf "$h"
  if [ $rc = 0 ] && ! grep -qE 'SCRIPT ERROR|SHADER ERROR|Parse Error|^bad' "$LOGS/$1.log" && grep -qE 'all well|with 0 failures|failures 0$' "$LOGS/$1.log"
  then echo "$1: ok ($((SECONDS-s)) s)"; else echo "$1: FAILED, see $LOGS/$1.log"; grep -E 'ERROR|^bad' "$LOGS/$1.log" | head -5; return 1; fi; }
export -f one
[ $# = 0 ] && set -- font models motion weather deeds land sail life fate finds yards
printf '%s\n' "$@" | xargs -P "${JOBS:-4}" -I{} bash -c 'one {}'
