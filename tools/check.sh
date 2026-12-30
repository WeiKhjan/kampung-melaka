#!/bin/bash
# The game's checks: which there are, how each is started, and what counts as passed. The build, the nightly run and
# people all start them from here (.github/workflows/build.yml, nightly.yml), so that a check does the same everywhere.
#
#   tools/check.sh [options] [name or group ...]          e.g.  tools/check.sh --seed=1 kisah fell
#
#   (nothing named)   the group "roleplay"
#   groups            roleplay, tests, tours, cabaran-runs, all     (--list: what is in them)
#   --seed=N          the luck: the same number, the same game (Luck, game/scripts/luck.gd). Without it: 1, as in every
#                     build. --seed=random: another one each time (it is printed, so it can be asked for again)
#   --pace=60         the pace: so many pictures to the second of the game's time, however busy the machine is; the usual.
#                     --pace=real: as fast as the machine goes, as for a player
#   --jobs=4          how many side by side
#   --logs=DIR        where the logs go (otherwise a new folder). Those that failed are also put into DIR/failed
#   --twice           plays each one twice and tells whether both did the same. Not part of passing or failing
#   --no-import       the game has been imported already
#   --list [group]    the names, one to a line, and nothing else
#
# Needs Godot 4.6.3 as "godot" or in $GODOT, node for the check "saves" and xvfb for "surfaces". Ends with 0 only if every check passed.
# To pass, a check has to say itself that all is well at its end; an error in a script or a line that begins with "bad:"
# fails it whatever it says. Nothing is skipped, and nothing is tried a second time to make it pass.
set -u
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 2
export GODOT=${GODOT:-godot}

# --check=NAME in the game, one after the other as a player would do it. The long ones first, so that none is left alone at the end.
ROLEPLAY="eventcam carry panels customs guide sport stock buildcard goodslist wood life update wayang feel kisah deeds view fell games notes loading
	shore fate finds yards sail flags hallflag outline front waves year calendar feast burial paddy hazard land shops garb talk wounded sultan pen waterplay repave boattrip smalllife homewater sitback"
# tools/test_NAME.gd
TESTS="font sound models motion weather rendering saves places boats cabaran surfaces buildings"
# visitors at each of the eleven places
TOURS="tours-0 tours-1 tours-2 tours-3 tours-4 tours-5 tours-6 tours-7 tours-8 tours-9 tours-10"
# the auto-player: 40 minutes of a new kampung, and the five short runs
CABARAN="run-pelabuhan run-gunung run-pulau run-rimba run-sungai"
ALL="$ROLEPLAY $TESTS $TOURS play $CABARAN"

names() {
	local n
	for n in "$@"; do
		case $n in
			roleplay) echo $ROLEPLAY ;;
			tests) echo $TESTS ;;
			tours) echo $TOURS ;;
			cabaran-runs) echo $CABARAN ;;
			all) echo $ALL ;;
			*) echo "$n" ;;
		esac
	done | tr ' ' '\n'
}

# How one is started and how it ends: sets ENGINE (before --path), SCREEN (1: not without a screen), ARGS (after --), WELL (the line it must end with) and
# WRONG (what must not be in its log).
how() {
	SCREEN=0 ENGINE=() ARGS=(--fresh) WELL="" LIMIT=900 WRONG='SCRIPT ERROR|SHADER ERROR|Parse Error|^bad:' STEP=$PACE
	local up; up=$(echo "$1" | tr '[:lower:]' '[:upper:]')
	case $1 in
		font) ENGINE=(--script ../tools/test_font.gd); WELL='Font checks finished with 0 failures$' ;;
		sound) ENGINE=(--script ../tools/test_sound.gd); WELL='Sound checks finished with 0 failures$' ;;
		models) ENGINE=(--script ../tools/test_models.gd); WELL='failures 0$' ;;
		motion) ENGINE=(--script ../tools/test_motion.gd); WELL='Motion and asset checks finished with 0 failures$' ;;
		weather) ENGINE=(--script ../tools/test_weather.gd); WELL='Weather checks finished with 0 failures$' ;;
		rendering) ENGINE=(--script ../tools/test_rendering.gd); WELL='Rendering checks finished with 0 failures$' ;;
		saves) ENGINE=(--script ../tools/test_saves.gd); ARGS=(); WELL='Save checks finished with 0 failures$'
			WRONG='SHADER ERROR|Parse Error|^bad:' ;;   # (it hands the game damaged saves: reading those does end in script errors, and what the game makes of that is what it looks at)
		places) ENGINE=(--script ../tools/test_places.gd); ARGS=(); WELL='Place checks finished with 0 failures$' ;;
		boats) ENGINE=(--script ../tools/test_boats.gd); ARGS+=(--site=6); WELL='boats: 0 failed' ;;
		cabaran) ENGINE=(--script ../tools/test_cabaran.gd); ARGS=(); WELL='Cabaran checks finished with 0 failures$' ;;
		surfaces) SCREEN=1; ENGINE=(--script ../tools/test_surfaces.gd); WELL='Surfaces checks finished with 0 failures$' ;;   # (what the shader draws can only be seen on a screen: a virtual one)
		buildings) ENGINE=(--script ../tools/test_buildings.gd); WELL='Buildings checks finished with 0 failures$' ;;   # (what they are made of)
		tours-*) ENGINE=(--script ../tools/test_tours.gd); ARGS+=(--site="${1#tours-}"); WELL='Tour checks finished with 0 failures$' ;;
		play) ARGS+=(--bot=2400 --speed=20); WELL='done q_ist2' ;;
		run-*) ARGS+=(--run="${1#run-}" --bot=2300 --speed=20); WELL="^RUN ${1#run-} " ;;
		land) ARGS+=(--check=land); WELL="^LAND all well" ;;   # in a new kampung, not in the big town
		wayang) ARGS+=(--demo=city --placed=wayang --check=wayang); WELL="^WAYANG all well" ;;   # the big town has no shadow-play stage: one is placed
		shore) ARGS+=(--demo=city --placed=wakaf,ikan_bakar --check=shore); WELL="^SHORE all well" ;;   # the two places on the shore as well
		boattrip) ARGS+=(--demo=town --check=boattrip); WELL="^BOATTRIP all well" ;;   # a kampung of some fifty people, as most are
		sitback) ARGS+=(--demo=city --check=sitback); WELL="^SITBACK all well"   # ten minutes of watching and more: at 20 pictures to the second, a third of the work
			[ "$PACE" = real ] || [ "$PACE" -le 20 ] || STEP=20 ;;
		*) ARGS+=(--demo=city --check="$1"); WELL="^$up all well" ;;
	esac
	case "${ARGS[*]}" in *--check=*) ARGS+=(--shot="$LOGS/$1.png" --wait=2) ;; esac
}

# Plays one, once, into a log.
play() {   # name, log
	local home rc server=""
	home=$(mktemp -d)
	how "$1"
	if [ "$1" = saves ]; then   # against the real server code, run here
		export SAVES_PORT=${SAVES_PORT:-8799}
		node cloud/test/server.mjs "$SAVES_PORT" > "$home/server.log" 2>&1 & server=$!
		curl -fs --retry 10 --retry-connrefused --retry-delay 1 "http://127.0.0.1:$SAVES_PORT/test/log" > /dev/null
	fi
	if [ "$PACE" != real ]; then
		ENGINE=(--fixed-fps "$STEP" ${ENGINE[@]+"${ENGINE[@]}"}); ARGS+=(--steady="$STEP")
	fi
	local on=("$GODOT" --headless)
	if [ "$SCREEN" = 1 ]; then
		on=(xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --rendering-driver opengl3 --resolution 640x360)
		export LIBGL_ALWAYS_SOFTWARE=1
	fi
	XDG_DATA_HOME="$home" timeout "$LIMIT" "${on[@]}" --path game --audio-driver Dummy ${ENGINE[@]+"${ENGINE[@]}"} -- \
		${ARGS[@]+"${ARGS[@]}"} --seed="$SEED" > "$2" 2>&1
	rc=$?
	[ -n "$server" ] && kill "$server"
	rm -rf "$home"
	return $rc
}

# What two runs may differ in: times that were measured, numbers of objects, folders, what the engine says on its way out.
plain() {
	sed -E -e '/^DIAG /d' -e '/^TIMING/d' -e '/ObjectDB instances leaked/,+1d' -e 's/[0-9.]+ ?(ms|msec|us)\b/T ms/g' -e 's/#-?[0-9]{6,}/#ID/g' -e 's#/tmp/[^ ]*#TMP#g' "$1"
}

one() {
	local log="$LOGS/$1.log" rc from=$SECONDS bad="" took same="-"
	play "$1" "$log"; rc=$?
	took=$((SECONDS - from))
	how "$1"
	bad=$(grep -m1 -E "$WRONG" "$log" | tr '\t' ' ' | cut -c1-300)
	if [ -z "$bad" ]; then
		if [ $rc = 124 ]; then bad="stopped: not at its end after $LIMIT seconds"
		elif ! grep -qE "$WELL" "$log"; then bad="did not end well (exit $rc): $(tail -n 1 "$log" | tr '\t' ' ' | cut -c1-200)"
		elif [ $rc != 0 ]; then bad="said that all is well, but ended with exit $rc"; fi
	fi
	local again="tools/check.sh --seed=$SEED --pace=$PACE $1"
	if [ "$TWICE" = 1 ]; then
		play "$1" "$LOGS/$1.second"
		if diff <(plain "$log") <(plain "$LOGS/$1.second") > "$LOGS/$1.diff"; then same="the same twice"; else same="NOT the same twice ($(grep -c '^[<>]' "$LOGS/$1.diff") lines)"; fi
	fi
	{ echo; echo "To play this again on your own machine: $again"; } >> "$log"
	if [ -n "$bad" ]; then
		mkdir -p "$LOGS/failed"; cp "$log" "$LOGS/failed/$1-seed$SEED.log"
	fi
	printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$1" "$SEED" "$PACE" "$([ -z "$bad" ] && echo passed || echo failed)" "$took" "$bad" > "$LOGS/$1.result"
	case $1 in run-*) if [ -z "$bad" ] && ! grep -q "^RUN ${1#run-} won" "$log"; then   # (to look at: nobody promised that the auto-player wins)
		echo "${GITHUB_ACTIONS:+::warning::}Cabaran: the auto-player lost: $(grep -m1 '^RUN ' "$log")"; fi ;; esac
	[ -z "$bad" ] && echo "passed  $1  ($took s)$([ "$same" = - ] || echo "  $same")" || echo "FAILED  $1  ($took s)  $bad"
}

SEED=1 PACE=60 JOBS=4 LOGS="" TWICE=0 IMPORT=1 LIST=0 WHICH=()
for a in "$@"; do
	case $a in
		--seed=*) SEED=${a#*=} ;;
		--pace=*) PACE=${a#*=} ;;
		--jobs=*) JOBS=${a#*=} ;;
		--logs=*) LOGS=${a#*=} ;;
		--twice) TWICE=1 ;;
		--no-import) IMPORT=0 ;;
		--list) LIST=1 ;;
		-*) echo "check.sh: what is $a? (see the top of tools/check.sh)" >&2; exit 2 ;;
		*) WHICH+=("$a") ;;
	esac
done
[ ${#WHICH[@]} = 0 ] && WHICH=(roleplay)
NAMES=$(names "${WHICH[@]}")
for n in $NAMES; do
	case " $(echo $ALL) " in *" $n "*) ;; *) echo "check.sh: there is no check \"$n\" (tools/check.sh --list all)" >&2; exit 2 ;; esac
done
if [ $LIST = 1 ]; then echo "$NAMES"; exit 0; fi
[ "$SEED" = random ] && SEED=$((RANDOM * 32768 + RANDOM + 1))
case $SEED in ''|*[!0-9]*) echo "check.sh: --seed= wants a number, or random" >&2; exit 2 ;; esac
case $PACE in real) ;; ''|0*|*[!0-9]*) echo "check.sh: --pace= wants pictures to the second, or real" >&2; exit 2 ;; esac
LOGS=${LOGS:-$(mktemp -d)}; mkdir -p "$LOGS"; LOGS=$(cd "$LOGS" && pwd)
export SEED PACE LOGS TWICE
if [ $IMPORT = 1 ]; then
	timeout 900 "$GODOT" --headless --path game --import > "$LOGS/import.log" 2>&1
	if grep -E 'SCRIPT ERROR|Parse Error' "$LOGS/import.log"; then echo "the game could not be read"; exit 1; fi
fi
echo "luck: seed $SEED, pace: $PACE, logs: $LOGS"
for n in $NAMES; do rm -rf "$LOGS/$n".{log,result,second,diff} "$LOGS/failed/$n-seed$SEED.log"; done
export -f one play how plain
echo "$NAMES" | xargs -n 1 -P "$JOBS" bash -c 'one "$0"'

failed=0
for n in $NAMES; do
	[ -n "${GITHUB_ACTIONS:-}" ] && { echo "::group::$n"; tail -n 40 "$LOGS/$n.log"; echo "::endgroup::"; }
	grep -q "$(printf '\tpassed\t')" "$LOGS/$n.result" 2> /dev/null || failed=$((failed + 1))
done
if [ $failed != 0 ]; then
	echo; echo "$failed of $(echo "$NAMES" | wc -l) failed (seed $SEED, pace $PACE):"
	for n in $NAMES; do
		grep -q "$(printf '\tpassed\t')" "$LOGS/$n.result" 2> /dev/null && continue
		bad=$(cut -f6 "$LOGS/$n.result" 2> /dev/null)
		echo "  $n: ${bad:-it never ran}"
		echo "      again: tools/check.sh --seed=$SEED --pace=$PACE $n      its whole log: $LOGS/failed/$n-seed$SEED.log"
		[ -n "${GITHUB_ACTIONS:-}" ] && echo "::error title=$n (seed $SEED)::${bad:-it never ran}"
	done
	exit 1
fi
echo "all $(echo "$NAMES" | wc -l) passed (seed $SEED, pace $PACE)"
