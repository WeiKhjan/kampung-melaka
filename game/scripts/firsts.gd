class_name Firsts
extends RefCounted
## The first of its kind. The first beam hewn in a kampung, the first charcoal drawn from its mound and the first dyed
## cloth on its line are worth a look: one short note each, and the camera goes to the workshop if the player lets it (Moments, EventCam) and is
## not busy with something. Once for a kampung: what has been seen is kept in the save ("firsts"), and a save from
## before has seen nothing. Not in a short run, where the workshops of the product chains do not exist.
## It changes nothing the kampung makes or eats, and draws no random number.

signal glance(where: Callable)   # the camera may go and see (Moments listens)

const STAT := "hewn"   # stats: beams hewn so far (the task "q_tarah")

const QUIET := ["serat", "kain"]   # the steps on the way to dyed cloth: nothing is said of them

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
			if typeof(r) == TYPE_STRING and D.WORKSHOP_GOODS.has(r):
				seen[r] = true

## A batch of the workshop good `r` has just been laid down at `b`.
func made(b: Game.Bld, r: String, n: float) -> void:
	if g.run != null or not D.WORKSHOP_GOODS.has(r):
		return
	if r == "tarah":
		g.stats[STAT] = float(g.stats.get(STAT, 0)) + n
	if seen.has(r) or r in QUIET:
		return
	seen[r] = true
	var where := func() -> Vector3: return b.center() if g.blds.has(b) else Vector3.INF
	g.spot.emit(L.t("first_" + r), 2, where)
	glance.emit(where)
