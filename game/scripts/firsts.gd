class_name Firsts
extends RefCounted
## The first of its kind. The first beam hewn in a kampung, the first charcoal drawn from its mound, the first dyed cloth
## on its line and the first block of tin cast in its Smelting House are worth a look: one short note each, and the camera
## goes to the workshop if the player lets it (Moments, EventCam) and is
## not busy with something. Once for a kampung: what has been seen is kept in the save ("firsts"), and a save from
## before has seen nothing. Not in a short run, where the workshops of the product chains do not exist.
## It changes nothing the kampung makes or eats, and draws no random number.

signal glance(where: Callable)   # the camera may go and see (Moments listens)

const STAT := "hewn"   # stats: beams hewn so far (the task "q_tarah")
const SETS := "armour"   # stats: sets of hide armour made so far (the task "q_zirah")
const CAST := "cast"   # stats: blocks of tin cast in a Smelting House so far (the task "q_timah")
## What a workshop of the chains makes that is no workshop good, and is still a first: {building: the key it is kept by}.
const ALSO := {"relau": "relau"}

const QUIET := ["serat", "kain"]   # the steps on the way to dyed cloth: nothing is said of them

const MOVES := ["sledge", "raft", "dress"]   # the first trip of a buffalo sledge, the first log raft (Moving), the first set of clothes from the stall (ClothStall): told the same way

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
			if typeof(r) == TYPE_STRING and (D.WORKSHOP_GOODS.has(r) or ALSO.values().has(r) or MOVES.has(r)):
				seen[r] = true

## A batch of the workshop good `r` has just been laid down at `b`.
func made(b: Game.Bld, r: String, n: float) -> void:
	if g.run != null:
		return
	if ALSO.has(b.id):   # tin is an old good: it is the block from the Smelting House that is new
		r = ALSO[b.id]
		g.stats[CAST] = float(g.stats.get(CAST, 0)) + n
	elif not D.WORKSHOP_GOODS.has(r):
		return
	if r == "bijih":
		return   # (ore is only on its way to being tin: the block is the thing to see)
	if r == "tarah":
		g.stats[STAT] = float(g.stats.get(STAT, 0)) + n
	if r == Later.of("armour").SET:
		g.stats[SETS] = float(g.stats.get(SETS, 0)) + n
	if seen.has(r) or r in QUIET:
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
