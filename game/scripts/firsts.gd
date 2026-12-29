class_name Firsts
extends RefCounted
## The first of its kind. The first beam hewn in a kampung and the first charcoal drawn from its mound are worth a
## look: one short note each, and the camera goes to the workshop if the player lets it (Moments, EventCam) and is
## not busy with something. Once for a kampung: what has been seen is kept in the save ("firsts"), and a save from
## before has seen nothing. Not in a short run, where the workshops of the product chains do not exist.
## It changes nothing the kampung makes or eats, and draws no random number.

signal glance(where: Callable)   # the camera may go and see (Moments listens)

const STAT := "hewn"   # stats: beams hewn so far (the task "q_tarah")
const MOVES := ["sledge", "raft"]   # the first trip of a buffalo sledge, the first log raft (Moving): told the same way

var g: Game
var seen := {}   # good -> true

func _init(game: Game) -> void:
	g = game

func clear() -> void:
	seen.clear()

func to_save() -> Array:
	return seen.keys()

func load_from(l: Variant) -> void:
	seen.clear()
	if typeof(l) == TYPE_ARRAY:
		for r: Variant in l:
			if typeof(r) == TYPE_STRING and (D.WORKSHOP_GOODS.has(r) or MOVES.has(r)):
				seen[r] = true

## A batch of the workshop good `r` has just been laid down at `b`.
func made(b: Game.Bld, r: String, n: float) -> void:
	if g.run != null or not D.WORKSHOP_GOODS.has(r):
		return
	if r == "tarah":
		g.stats[STAT] = float(g.stats.get(STAT, 0)) + n
	if seen.has(r):
		return
	seen[r] = true
	var where := func() -> Vector3: return b.center() if g.blds.has(b) else Vector3.INF
	g.spot.emit(L.t("first_" + r), 2, where)
	glance.emit(where)

## The first buffalo sledge has set out, the first log raft is under way (Moving): `where` says where it is just now.
func moved(what: String, where: Callable) -> void:
	if g.run != null or not MOVES.has(what) or seen.has(what):
		return
	seen[what] = true
	g.spot.emit(L.t("first_" + what), 2, where)
	glance.emit(where)
