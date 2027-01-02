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
#   --shard=K/N       only share K of N of what is named: for N machines side by side, each with its own share (the
#                     build's role play). Shared out by how long each check takes (LENGTHS below), so that the machines
#                     end together. Every check named is in exactly one share, or nothing is played at all.
#                     SHARD=K/N in the environment says the same. With --list: the names of that share
#   --ran=DIR         plays nothing: looks at what was played into DIR and the folders in it. Every check named must have
#                     been played exactly once, with this seed and pace, and must have passed (the build's proof that
#                     its machines together played the whole list)
#
# Needs Godot 4.6.3 as "godot" or in $GODOT, node for the check "saves" and xvfb for "surfaces". Ends with 0 only if every check passed.
# To pass, a check has to say itself that all is well at its end; an error in a script or a line that begins with "bad:"
# fails it whatever it says. Nothing is skipped, and nothing is tried a second time to make it pass.
set -u
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 2
export GODOT=${GODOT:-godot}

# --check=NAME in the game, one after the other as a player would do it. The long ones first, so that none is left alone at the end.
ROLEPLAY="eventcam carry panels customs guide sport stock buildcard goodslist wood life update wayang feel kisah deeds view fell games notes loading
	shore fate finds yards sail flags hallflag outline front waves year calendar feast burial paddy hazard land shops garb talk wounded sultan pen waterplay repave boattrip smalllife homewater cloth metal market barter sitback moving armour sitnight onewell dayrhythm album dress rivers court hands raya taboh begin templeroad turn mountains photo resident thrift close picbook sight fight around feet crowds homescreen wet golden eyes first keeps lumber firewatch firecart ways"
# tools/test_NAME.gd
TESTS="font sound models motion weather rendering saves places boats cabaran surfaces buildings things nature start"
# visitors at each of the twelve places
TOURS="tours-0 tours-1 tours-2 tours-3 tours-4 tours-5 tours-6 tours-7 tours-8 tours-9 tours-10 tours-11"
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

# How long each takes on a machine of the build, in seconds, four of them side by side (the builds of 30 December 2026).
# Only for sharing them out (--shard): nothing passes or fails by it. One that is not here yet counts as 90.
LENGTHS="carry:290 eventcam:283 market:240 pen:227 homewater:200 onewell:200 repave:192 panels:191 fell:183 customs:177 talk:174 boattrip:130
	wood:127 waterplay:127 sport:123 guide:120 buildcard:118 stock:108 life:105 wounded:96 wayang:75 sultan:74 update:70
	deeds:67 shore:63 smalllife:63 view:61 kisah:55 feel:54 garb:54 loading:48 games:47 fate:45 barter:43 calendar:43 burial:39
	notes:38 paddy:36 hallflag:35 hazard:33 sail:32 waves:32 finds:31 shops:31 year:31 feast:135 outline:27 goodslist:26
	saves:93 surfaces:80 cabaran:29 models:25 boats:18 rendering:15 motion:14 buildings:12 nature:12 start:370 font:11 sound:100 places:11 weather:9
	flags:25 front:25 yards:24 land:19 sitback:130 sitnight:200 armour:73 dayrhythm:250 album:300 dress:240 rivers:200 court:220 hands:46 raya:100 taboh:95 begin:66 templeroad:108 turn:60 mountains:195 photo:85 resident:150 thrift:160 close:155 picbook:120 sight:90 fight:72 around:330 feet:40 crowds:74 homescreen:40 wet:80 golden:60 eyes:135 first:600 keeps:240 lumber:110 firewatch:110 firecart:60 ways:66
	tours-0:25 tours-1:25 tours-2:25 tours-3:25 tours-4:26 tours-5:25 tours-6:26 tours-7:23 tours-8:21 tours-9:19 tours-10:20 tours-11:25
	play:111 run-rimba:54 run-pelabuhan:53 run-gunung:47 run-sungai:42 run-pulau:41"

# Share K of N of the names it reads, one to a line; the longest first. The longest of those left goes to the machine that
# has the least so far: the same names always give the same shares, on every machine.
share() {   # K, N
	awk -v K="$1" -v N="$2" -v L="$LENGTHS" '
		BEGIN { n = split(L, a, /[ \t\n]+/); for (i = 1; i <= n; i++) if (split(a[i], p, ":") == 2) len[p[1]] = p[2] }
		NF { name[++c] = $1; w[c] = ($1 in len) ? len[$1] : 90 }
		END {
			for (i = 1; i <= c; i++) {
				best = 0
				for (j = 1; j <= c; j++) if (!(j in gone) && (!best || w[j] > w[best])) best = j
				gone[best] = 1
				m = 1
				for (k = 2; k <= N; k++) if (load[k] + 0 < load[m] + 0) m = k
				load[m] += w[best]
				if (m == K) print name[best]
			}
		}'
}

# --ran: what was played into the folder $RAN and those in it. Ends with 0 only if every check named was played exactly
# once, with this seed and pace, and passed.
ran() {
	local n files count name seed pace result took bad wrong="" total=0 tab; tab=$(printf '\t')
	[ -d "$RAN" ] || { echo "check.sh: --ran=$RAN: there is no such folder" >&2; exit 2; }
	for n in $NAMES; do
		total=$((total + 1))
		files=$(find "$RAN" -type f -name "$n.result" | sort)
		count=$(printf '%s' "$files" | grep -c '')
		bad=""
		if [ "$count" = 0 ]; then bad="it was not played on any machine"
		elif [ "$count" != 1 ]; then bad="it was played $count times: $(echo $files)"
		else
			IFS=$tab read -r name seed pace result took bad < "$files"
			if [ "$name" != "$n" ] || [ "$seed" != "$SEED" ] || [ "$pace" != "$PACE" ]; then bad="it was played as \"$name\" with seed $seed and pace $pace"
			elif [ "$result" != passed ]; then bad="${bad:-it $result}"
			else bad=""; fi
		fi
		[ -z "$bad" ] && continue
		wrong="$wrong  $n: $bad"$'\n'
		[ -n "${GITHUB_ACTIONS:-}" ] && echo "::error title=$n (seed $SEED)::$bad"
	done
	if [ -n "$wrong" ]; then
		echo "$(printf '%s' "$wrong" | grep -c '') of $total were not played once and well (seed $SEED, pace $PACE; looked in $RAN):"
		printf '%s' "$wrong"
		exit 1
	fi
	echo "all $total were played exactly once, with seed $SEED and pace $PACE, and passed (looked in $RAN)"
	exit 0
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
		nature) ENGINE=(--script ../tools/test_nature.gd); WELL='Nature checks finished with 0 failures$' ;;
		start) ENGINE=(--script ../tools/test_start.gd); ARGS=(); WELL='Start checks finished with 0 failures$' ;;   # (starts the game itself, and brings it down)
		buildings) ENGINE=(--script ../tools/test_buildings.gd); WELL='Buildings checks finished with 0 failures$' ;;   # (what they are made of)
		things) ENGINE=(--script ../tools/test_things.gd); WELL='Things checks finished with 0 failures$' ;;   # (goods, tools, decorations: what they are made of)
		tours-*) ENGINE=(--script ../tools/test_tours.gd); ARGS+=(--site="${1#tours-}"); WELL='Tour checks finished with 0 failures$' ;;
		play) ARGS+=(--bot=2400 --speed=20); WELL='done q_ist2' ;;
		run-*) ARGS+=(--run="${1#run-}" --bot=2300 --speed=20); WELL="^RUN ${1#run-} " ;;
		land|lumber|firewatch) ARGS+=(--check="$1"); WELL="^$up all well" ;;   # in a new kampung, not in the big town
		firecart) ARGS+=(--demo=city --check=firewatch --part=ways); WELL="^FIREWATCH all well" ;;   # the cart of the fire watch to every house of the big town and home
		wayang) ARGS+=(--demo=city --placed=wayang --check=wayang); WELL="^WAYANG all well" ;;   # the big town has no shadow-play stage: one is placed
		shore) ARGS+=(--demo=city --placed=wakaf,ikan_bakar --check=shore); WELL="^SHORE all well" ;;   # the two places on the shore as well
		boattrip|dayrhythm|raya|resident|picbook|around|homescreen|keeps) ARGS+=(--demo=town --check="$1"); WELL="^$up all well" ;;   # a kampung of some fifty people, as most are
		mountains) ARGS+=(--site=11 --demo=city --check=mountains); WELL="^MOUNTAINS all well" ;;   # a town in the mountains
		close) ARGS+=(--site=11 --demo=city --placed=wakaf,ikan_bakar --check=close); WELL="^CLOSE all well" ;;   # the town in the mountains, with a landing to sit on
		feet) ARGS+=(--demo=city --placed=wakaf --check=feet); WELL="^FEET all well" ;;   # with a deck to stand on
		turn) SCREEN=1; ARGS+=(--demo=town --check=turn); WELL="^TURN all well" ;;   # what is on the screen after a phone was turned
		photo) SCREEN=1; ARGS+=(--demo=town --check=photo); WELL="^PHOTO all well" ;;   # the soft background of photographs: only a screen shows it
		wet) SCREEN=1; ARGS+=(--demo=town --check=wet); WELL="^WET all well" ;;   # the grass, the water, wet feet, the sea across the edge, the drying: what the shaders draw
		golden) SCREEN=1; ARGS+=(--demo=town --check=golden); WELL="^GOLDEN all well" ;;   # the low sun and the sky in the water: what the shaders draw
		first) SCREEN=1; LIMIT=1800; ARGS+=(--loading=1 --stumble --warm --demo=town --check=first); WELL="^FIRST all well" ;;   # the first start on a phone: what is drawn later is drawn beforehand (five minutes alone, fifteen beside two others that draw)
		market|barter) ARGS+=(--demo=city --placed=tukar@2 --check="$1"); WELL="^MARKET all well" ;;   # nor a Barter Market: who comes and who keeps it; its prices
		*) ARGS+=(--demo=city --check="$1"); WELL="^$up all well" ;;
	esac
	case "${ARGS[*]}" in *--check=*) ARGS+=(--shot="$LOGS/$1.png" --wait=2) ;; esac
}

# How the checks write down what they found wrong, and what the engine says while it goes: for the message of one that failed.
export FOUND='^([A-Z]+ )? *(BAD|FAIL)\b|^[A-Z]+ [1-9][0-9]* (things )?wrong'
export LEAVING='leaked at exit|resources still in use|Pages in use exist|^ +at: '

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
	# (a fault in every picture writes a line in every picture: no file grows beyond 200 MB, the game is stopped there)
	( ulimit -f 204800; XDG_DATA_HOME="$home" exec timeout "$LIMIT" "${on[@]}" --path game --audio-driver Dummy ${ENGINE[@]+"${ENGINE[@]}"} -- \
		${ARGS[@]+"${ARGS[@]}"} --seed="$SEED" ) > "$2" 2>&1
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
		elif [ $rc = 153 ]; then bad="stopped: it wrote more than 200 MB into its log"
		elif ! grep -qE "$WELL" "$log"; then
			# what the check itself found wrong; not the last line, which is what the engine says of its memory on the way out of any check, good or bad
			bad=$(grep -m1 -E "$FOUND" "$log" | tr '\t' ' ' | sed -E 's/^ +//' | cut -c1-280)
			bad="did not end well (exit $rc): ${bad:-$(grep -vE "$LEAVING" "$log" | grep -v '^ *$' | tail -n 1 | tr '\t' ' ' | cut -c1-200)}"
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

SEED=1 PACE=60 JOBS=4 LOGS="" TWICE=0 IMPORT=1 LIST=0 SHARD=${SHARD:-} RAN="" WHICH=()
for a in "$@"; do
	case $a in
		--seed=*) SEED=${a#*=} ;;
		--pace=*) PACE=${a#*=} ;;
		--jobs=*) JOBS=${a#*=} ;;
		--logs=*) LOGS=${a#*=} ;;
		--twice) TWICE=1 ;;
		--no-import) IMPORT=0 ;;
		--list) LIST=1 ;;
		--shard=*) SHARD=${a#*=} ;;
		--ran=*) RAN=${a#*=} ;;
		-*) echo "check.sh: what is $a? (see the top of tools/check.sh)" >&2; exit 2 ;;
		*) WHICH+=("$a") ;;
	esac
done
[ ${#WHICH[@]} = 0 ] && WHICH=(roleplay)
NAMES=$(names "${WHICH[@]}")
for n in $NAMES; do
	case " $(echo $ALL) " in *" $n "*) ;; *) echo "check.sh: there is no check \"$n\" (tools/check.sh --list all)" >&2; exit 2 ;; esac
done
if [ -n "$SHARD" ]; then
	K=${SHARD%%/*} N=${SHARD#*/}
	if ! [[ "$SHARD" =~ ^[1-9][0-9]?/[1-9][0-9]?$ ]] || [ "$K" -gt "$N" ] || [ "$N" -gt 64 ]; then
		echo "check.sh: --shard= wants which share of how many, as in --shard=2/4" >&2; exit 2
	fi
	# all the shares, laid side by side: each name once, none left out, none in two. Otherwise nothing is played.
	whole=$(for k in $(seq 1 "$N"); do echo "$NAMES" | share "$k" "$N"; done | sort)
	if [ "$whole" != "$(echo "$NAMES" | sort)" ] || [ -n "$(echo "$whole" | uniq -d)" ]; then
		echo "check.sh: the $N shares are not the list, each check once: nothing is played." >&2
		echo "  named twice or in two shares: $(echo $(echo "$whole" | uniq -d))" >&2
		echo "  in no share: $(echo $(comm -23 <(echo "$NAMES" | sort -u) <(echo "$whole" | sort -u)))" >&2
		exit 2
	fi
	NAMES=$(echo "$NAMES" | share "$K" "$N")
fi
if [ $LIST = 1 ]; then [ -n "$NAMES" ] && echo "$NAMES"; exit 0; fi
if [ -z "$NAMES" ]; then echo "share $SHARD has none of these checks: nothing to play here"; exit 0; fi
[ "$SEED" = random ] && SEED=$((RANDOM * 32768 + RANDOM + 1))
case $SEED in ''|*[!0-9]*) echo "check.sh: --seed= wants a number, or random" >&2; exit 2 ;; esac
case $PACE in real) ;; ''|0*|*[!0-9]*) echo "check.sh: --pace= wants pictures to the second, or real" >&2; exit 2 ;; esac
[ -n "$RAN" ] && ran
LOGS=${LOGS:-$(mktemp -d)}; mkdir -p "$LOGS"; LOGS=$(cd "$LOGS" && pwd)
export SEED PACE LOGS TWICE
if [ $IMPORT = 1 ]; then
	timeout 900 "$GODOT" --headless --path game --import > "$LOGS/import.log" 2>&1
	if grep -E 'SCRIPT ERROR|Parse Error' "$LOGS/import.log"; then echo "the game could not be read"; exit 1; fi
fi
echo "luck: seed $SEED, pace: $PACE, logs: $LOGS"
[ -n "$SHARD" ] && echo "share $SHARD: $(echo "$NAMES" | wc -l) checks: $(echo $NAMES)"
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
