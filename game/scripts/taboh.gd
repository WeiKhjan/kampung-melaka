class_name Taboh
extends RefCounted
## THE TABOH, the gong music of the Iban longhouse, note by note: who strikes what, and when.
##
## Four play it: the bebendai (a middle gong) sets the beat, the dumbak (a drum) answers, the tawak (a great deep gong)
## lays the ground, and last comes the engkerumong, eight small gongs in a row, and leads. The lines below are the
## score of the feast's music AND of the players' hands: tools/audio/music.py (fest_gawai) reads them from this file,
## and AnimsTaboh moves the sticks by them. So what is seen is what is heard; nobody drums to a tune that is not there.
## After a change here: python3 tools/make_audio.py fest_gawai
##
## One sign is half a beat, eight are a bar, a line is four bars (16 beats, 12.8 s: once round the ranyai). The six lines
## are the whole piece, which then begins again. "." rests. A capital or 5..8: struck harder, or a higher gong.
## (The order in which they come in is as it was written down in one study; houses differ. The patterns are our own.)

const BPM := 75.0
const BEAT := 0.8              # seconds
const UNIT := 0.4
const UNITS := 192
const LOOP := 76.8             # seconds of the whole piece

const BEBENDAI: Array[String] = [
	"X . x . X . x . | X . x . X . x . | X . x . X . x . | X . x . X . x x",
	"X . x . X . x . | X . x . X . x x | X . x . X . x . | X . x . X . x x",
	"X . x . X . x . | X . x . X . x x | X . x . X . x . | X . x . X . x x",
	"X . x x X . x . | X . x x X . x . | X . x x X . x . | X . x . X . x x",
	"X . x . X . x . | X . x . X . x x | X . x . X . x . | X . x . X . x x",
	"X . x . X . x . | X . x . X . x . | X . x . X . x . | X . x . X . x .",
]
const DUMBAK: Array[String] = [
	". . . . . . . . | D . . t . . t . | D . . t . d t . | D . t t . d t .",
	"D . t t . d t . | D . t t . d t t | D . t t . d t . | D t t d . t t t",
	"D . t t . d t . | D . t t . d t t | D . t t . d t . | D t t d . t t t",
	"D t . t d . t . | D t . t d . t t | D t . t d . t . | D t t d . t t t",
	"D . t t . d t . | D . t t . d t t | D . t t . d t . | D t t d . t t t",
	"D . t t . d t . | D . . t . d t . | D . . t . . t . | D . . . . . . .",
]
const TAWAK: Array[String] = [
	". . . . . . . . | . . . . . . . . | X . . . . . . . | X . . . . x . .",
	"X . . . . . x . | X . . x . . . . | X . . . . . x . | X . . x . . x .",
	"X . . . . . x . | X . . x . . . . | X . . . . . x . | X . . x . . x .",
	"X . . . x . . . | X . . . x . . . | X . . . x . . . | X . . x . . x .",
	"X . . . . . x . | X . . x . . . . | X . . . . . x . | X . . x . . x .",
	"X . . . . . x . | X . . . . . . . | X . . . . . . . | X . . . . . . .",
]
const ENGKERUMONG: Array[String] = [   # 1 the deepest of the row, on the player's left ... 8 the highest
	". . . . . . . . | . . . . . . . . | . . . . . . . . | . . . . . . 4 5",
	"6 . 4 6 7 . 6 4 | 3 . 4 6 4 . 3 2 | 6 . 4 6 7 . 8 7 | 6 . 4 3 4 . 3 4",
	"6 . 4 6 7 . 6 4 | 3 . 4 6 4 . 3 2 | 3 . 4 6 7 . 6 4 | 3 . 4 3 2 . . .",
	"8 . 7 8 6 . 7 6 | 4 . 6 7 6 . 4 . | 8 . 7 8 6 . 7 6 | 4 6 4 3 4 . 3 4",
	"6 . 4 6 7 . 6 4 | 3 . 4 6 4 . 3 2 | 3 . 4 6 7 . 6 4 | 3 . 4 3 2 . 1 .",
	"4 . 3 . 2 . 3 . | 2 . 1 . 2 . . . | 2 . . . . . . . | . . . . . . . .",
]

# whose hand: the two sticks of the engkerumong, the mallets of the hung gongs, the two palms on the drum
enum {ROW_L, ROW_R, MIDDLE, GREAT, PALM_L, PALM_R}
const HANDS := 6

static var _last: Array[PackedInt32Array] = []    # per hand and half beat: when it last struck (below 0: before the piece began again)
static var _next: Array[PackedInt32Array] = []    # ...and when it strikes next
static var _what := PackedInt32Array()            # HANDS x UNITS: 0 nothing, else the gong (1..8), or 1 soft, 2 hard (3 deep on the drum)

static func signs(lines: Array[String]) -> String:
	return "".join(lines).replace(" ", "").replace("|", "")

static func _read() -> void:
	_what.resize(HANDS * UNITS)
	var row := signs(ENGKERUMONG)
	var gone := [1, 8, 0]        # where each stick is, and which struck last
	var drum := signs(DUMBAK)
	var mid := signs(BEBENDAI)
	var deep := signs(TAWAK)
	var hand := 0
	for u in UNITS:
		var n := row[u].to_int()
		if n > 0:   # hand after hand, but never one arm over the other
			var h := 1 - int(gone[2])
			if h == 1 and n < int(gone[0]):
				h = 0
			elif h == 0 and n > int(gone[1]):
				h = 1
			gone[h] = n
			gone[2] = h
			_what[(ROW_L + h) * UNITS + u] = n
		for e: Array in [[MIDDLE, mid], [GREAT, deep]]:
			if e[1][u] != ".":
				_what[int(e[0]) * UNITS + u] = 2 if e[1][u] == "X" else 1
		if drum[u] != ".":   # the deep stroke is the right hand's
			hand = 1 if drum[u].to_lower() == "d" else 1 - hand
			_what[(PALM_L + hand) * UNITS + u] = 3 if drum[u].to_lower() == "d" else 1
	for h in HANDS:
		var a := PackedInt32Array()
		var b := PackedInt32Array()
		a.resize(UNITS)
		b.resize(UNITS)
		var at := -UNITS
		for u in range(-UNITS, UNITS):
			if _what[h * UNITS + posmod(u, UNITS)] > 0:
				at = u
			if u >= 0:
				a[u] = at
		at = UNITS * 2
		for u in range(UNITS * 2 - 1, -1, -1):
			if u < UNITS:
				b[u] = at
			if _what[h * UNITS + posmod(u, UNITS)] > 0:
				at = u
		_last.append(a)
		_next.append(b)

## Which gong (or how hard) that hand strikes at that half beat; 0: nothing.
static func note(hand: int, unit: int) -> int:
	if _last.is_empty():
		_read()
	return _what[hand * UNITS + posmod(unit, UNITS)]

## The hand at moment `u` (in half beats, 0..UNITS): x: how many half beats since its last stroke, y: until the next.
static func between(hand: int, u: float) -> Vector2:
	if _last.is_empty():
		_read()
	var k := posmod(int(u), UNITS)
	u = k + u - floorf(u)
	return Vector2(u - _last[hand][k], _next[hand][k] - u)

## How high it is lifted: 0 on the metal .. 1. It springs back, hangs, and falls faster than it rose.
static func lift(at: Vector2) -> float:
	return smoothstep(0.0, 0.7, at.x) * smoothstep(0.0, 0.42, at.y)

## 1 while it has nothing to do for a while (before the player's turn to come in, after the end): then the hands rest.
static func idle(at: Vector2) -> float:
	return smoothstep(1.6, 3.4, at.x) * smoothstep(1.2, 3.2, at.y)

## Which gong of the row that stick is over, on its way from one to the next.
static func over(hand: int, u: float, at: Vector2) -> float:
	var a := note(hand, roundi(u - at.x))
	var b := note(hand, roundi(u + at.y))
	return lerpf(a, b, smoothstep(0.12, 0.8, at.x / maxf(at.x + at.y, 0.01)))

## Where in the piece the feast is, in half beats: as far as the music that is heard has got; when none is heard (the
## music is off, another one plays, a check goes at its own pace) as far as the story's own clock says.
static func moment(sfx: Sfx, clock: float) -> float:
	var s := clock
	if sfx != null and Luck.steady <= 0.0:
		var q := sfx.at_second("fest_gawai")
		if q >= 0.0:
			s = q
	return fposmod(s, LOOP) / UNIT
