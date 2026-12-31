class_name Ahead
extends RefCounted
## The figure of somebody the kampung has not seen yet takes a while to be made (some 60 ms in a browser), and a party of
## visitors came ashore five at a time: the picture stood still for a third of a second. Chars keeps every figure it has
## made. So in a browser those who will come next are made beforehand, one now and then, while nobody waits for them.
## Nothing of the game is touched here and no dice are thrown: only shapes are made that would have been made anyway.

const EVERY := 6.0      # seconds between two of them (each is one picture that takes 60 ms: seldom, so that nobody sees a rhythm)...
const EVERY_SLOW := 12.0 # ...and where the scripts are too slow already (Turns)
const MOST := 40         # of them in one go of the game: each stays in the memory
const LOOK := 12.0      # seconds until it is asked again who may come

static var force := -1       # checks: 0 never, 1 always
static var made := 0
static var _wait := 12.0     # (the first moments of a game have enough to do)
static var _ask := 0.0
static var _todo: Array = []

static func wanted() -> bool:
	return force == 1 or (force < 0 and OS.has_feature("web") and Turns.allowed)

static func reset() -> void:
	_wait = 12.0
	_ask = 0.0
	_todo = []

## `real`: seconds since the last picture, by the clock on the wall.
static func tick(g: Game, real: float) -> void:
	_wait -= real
	_ask -= real
	if _wait > 0.0 or made >= MOST:
		return
	_wait = EVERY if Turns.now() < 3 else EVERY_SLOW
	if _ask <= 0.0:
		_ask = LOOK
		_todo = coming(g)
	while not _todo.is_empty():
		var e: Array = _todo.pop_front()
		if not Chars.known(e[0], e[1], e[2]):
			Chars._meshes(e[0], e[1], e[2])
			made += 1
			return

## [kind, look, age] of those who may come next: the next visitors first, then new families of the peoples who live here.
static func coming(g: Game) -> Array:
	var out: Array = []
	if g.tours != null:
		out.append_array(g.tours.coming())
	var peoples: Array = g.communities()
	if peoples.is_empty():
		peoples = [g.founder()]
	for age: int in [1, 0, 2]:
		for c: String in peoples:
			for k: String in ["m", "f"]:
				var kind: String = D.COMM_INFO[c][k]
				for v in VillageDress.count(kind, age):
					out.append([kind, v, age])
	return out
