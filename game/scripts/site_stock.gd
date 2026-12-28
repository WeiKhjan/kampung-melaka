class_name SiteStock
extends RefCounted
## Goods wait where they are made. What a work site has made lies in the open on its own plot, one piece for every
## finished batch (up to PILE of them), and the workers go on working: they carry only when something asks.
##
##   store   the stores hold little of that good (below `low`), food is short, an order asks for it, or it is gold
##   short   a workshop near by has run short of it as an ingredient: straight from this pile to that workshop
##   full    the pile is nearly full (NEAR batches), so that work never stops for want of room
##   asked   the player tapped "bring it in" on the building's panel
##
## Then it is a proper load: up to LOAD batches in one walk. While the stores are low (a young kampung, or a good that
## is being spent) every batch is therefore carried at once, exactly as it always was, and nothing the player can pay
## with is held back; goods wait at the sites only once there is plenty of them. The top bar counts the stores, as
## before. On a short run (Cabaran) nothing of this is in force: its tables are timed on the old way, a batch carried
## as soon as it is made and three batches of room; only the pile is seen. (--pull=0 does the same in the kampung:
## that is how before and after are measured with one program.)
##
## The pile is ONE mesh on the building's own node (as HallFlag hangs its staff), so it goes with the building when it
## is raised, moved, turned or pulled down; it is swapped for another only when the number of pieces changes, with a
## small bounce. The pieces are Cargo's own goods, so what lies there is what is carried away. Where it lies is in
## SPOT, in tiles from the corner of the building's plan as its model is built.
##
## Woodcutters and hunters bring their loads from the wilds straight to the stores, as they always did: nothing is
## made at their building, so nothing waits there.
##
## Look at it:  --check=stock   --stock=<pieces> (review: every maker's pile set to that many pieces)

const PILE := 6             # batches that fit on a site (D.STOCK_BATCHES on a short run)
const NEAR := 4             # from this many the workers carry without being asked
const LOAD := 3             # batches in one proper load
const LOW_SHARE := 0.3      # the stores are "low" on a good under this share of their room ...
const LOW_COSTS := 1.5      # ... or under this many times the dearest thing that is paid with it
const LOW_MOST := 0.8       # (never more than this share of the room: a good may always wait once the stores are nearly full)
const FOOD_DAYS := 2.0      # food is carried at once while the stores would feed everyone for less than this
const DETOUR := 1.5         # a workshop goes to a pile rather than the store when the pile is no more than this much farther
const SCALE := 2.0          # a piece on the ground beside one in somebody's arms: it must read from the usual height
const STEP := 0.33          # between two pieces of a row
const NAME := "SitePile"

## Where the pile lies: [x, z, turn in degrees, height]. Tiles from the corner of the plan, as the model is built (the
## node turns it with the building). At the plot's edge, clear of the door (most doors are in the middle of the front,
## z = depth) and of where the workers stand. One line a building: easy to change when a model changes.
const SPOT := {
	"sawah": [2.4, 2.84, 0.0, 0.03],      # on the bund at the front edge (the field's own model is left alone)
	"jeti": [0.42, 0.78, 0.0, 0.0],
	"kandang": [1.58, 1.88, 0.0, 0.0],
	"kebun": [2.4, 1.88, 0.0, 0.0],
	"ladang": [1.58, 1.88, 0.0, 0.0],
	"lombong": [1.58, 1.88, 0.0, 0.0],
	"perigi": [0.5, 0.84, 0.0, 0.0],
	"kedai": [0.42, 2.88, 0.0, 0.0],
}
## How many pieces stand in the front row (the rest behind): two by two on a narrow plot, clear of the door.
const ROW := {"perigi": 3, "sawah": 3, "kebun": 3}

static var off := false     # --pull=0: the old way everywhere (measuring)
static var _meshes := {}    # "look/pieces/row" -> the pile
static var _costs := {}     # good -> the dearest cost paid with it

var g: Game
var _t := 0.0
var _asked := {}            # building uid -> true: the player wants it brought in
var _why := {}              # building uid -> [why its goods may go, when that was said]
var carried := {}           # reason -> loads taken up since the kampung began (checks)
var log: Array = []         # the last loads: [building uid, good, reason, batches, units]
var taken := {}             # good -> units taken up from the piles
var brought := {}           # good -> units that have reached the stores (measuring)
var home := {}              # good -> units that have reached the stores from the piles
var direct := {}            # good -> units put straight from a pile into a workshop
var made := {}              # good -> units made
var clock := 0.0            # seconds played
var at600 := {}             # `brought` after ten minutes

func _init(game: Game) -> void:
	g = game
	off = "--pull=0" in OS.get_cmdline_user_args()
	if _costs.is_empty():
		for id: String in D.B:
			for r: String in D.B[id].get("cost", {}):
				_costs[r] = maxf(float(_costs.get(r, 0.0)), float(D.B[id]["cost"][r]))

func clear() -> void:
	_asked.clear()
	_why.clear()
	carried.clear()
	log.clear()
	taken.clear()
	brought.clear()
	home.clear()
	direct.clear()
	made.clear()
	clock = 0.0
	at600 = {}

## Is the pulling in force? Not on a short run, whose tables are timed on the old way.
func on() -> bool:
	return g.run == null and not off

## True for a building whose goods lie at it.
static func has_pile(id: String) -> bool:
	var def: Dictionary = D.B.get(id, {})
	return def.has("cycle") and def.has("out")

## How many finished batches fit at a site.
func room() -> int:
	return PILE if on() else D.STOCK_BATCHES

# ---------- what asks ----------

## Under how much of a good the stores count as low.
func low(r: String) -> float:
	var n := minf(maxf(LOW_SHARE * g.cap, LOW_COSTS * float(_costs.get(r, 0.0))), LOW_MOST * g.cap)
	for o: Dictionary in g.orders.open:
		if o["r"] == r:
			n += float(o["n"])
	return n

## Do the stores ask for this good now?
func wanted(r: String) -> bool:
	if r == "emas":
		return true   # the treasury always does
	if float(g.res.get(r, 0.0)) < low(r):
		return true
	return (r in D.FOOD or r == "makanan") and (g.hungry or g.food_days() < FOOD_DAYS)

## What goes from this site in one walk now (0: nothing asks, or there is no whole batch).
func load_of(b: Game.Bld) -> float:
	var q := g.batch(b)
	if q <= 0.0:
		return 0.0
	# a warung keeps some meals on the counter for its guests ("counter" in data.gd)
	var have := g.stock_of(b) - float(D.B[b.id].get("counter", 0.0)) * D.level_mult(b.lvl)
	if not on():
		_why[b.uid] = ["push", clock]
		return q if have >= q - 0.01 else 0.0
	var r := g.out_res(b)
	var why := ""
	if _asked.has(b.uid):
		why = "asked"
	elif wanted(r):
		why = "store"
	elif have >= NEAR * q - 0.01:
		why = "full"
	if why == "asked" and have >= 1.0 and have < q - 0.01:
		_why[b.uid] = [why, clock]
		return floorf(have)   # the player wants it: whatever lies there
	if why == "" or have < q - 0.01:
		if why == "asked":
			_asked.erase(b.uid)   # nothing to bring
		return 0.0
	_why[b.uid] = [why, clock]
	var n := minf(floorf(have / q + 0.01), LOAD)
	if r != "emas":   # no more than the stores have room for (but always the one batch, as before)
		n = clampf(floorf((g.cap - float(g.res[r])) / q), 1.0, n)
	return n * q

## The player taps "bring it in".
func ask(b: Game.Bld) -> bool:
	if not can_ask(b):
		return false
	_asked[b.uid] = true
	return true

func can_ask(b: Game.Bld) -> bool:
	return on() and has_pile(b.id) and b.workers > 0 and not _asked.has(b.uid) and g.stock_of(b) - float(D.B[b.id].get("counter", 0.0)) * D.level_mult(b.lvl) >= 1.0

## Goods of `r` lying at the sites, for a workshop that uses them.
func lying(r: String) -> float:
	var n := 0.0
	for m in g.blds:
		if has_pile(m.id) and g.out_res(m) == r:
			n += g.stock_of(m, r)
	return n

## How much of an ingredient a workshop can get now: out of the stores (Game.available), and what lies at the makers.
func reach(b: Game.Bld, r: String) -> float:
	var n := g.available(b, r)
	var def: Dictionary = D.B[b.id]
	if not on() or not (def.get("in", {}).has(r) or def.get("any", {}).has(r)):
		return n
	if r in D.FOOD and n <= 0.0:
		return n   # food is short: the kitchens leave it alone, wherever it lies
	return maxf(n, 0.0) + lying(r)

## Where a workshop's carrier goes for `n` of `r`: the maker's own pile when one is near with enough of it (or the
## stores have none), otherwise the store its ingredients always came from.
func source(b: Game.Bld, r: String, n: float) -> Game.Bld:
	var st := b.from
	var def: Dictionary = D.B[b.id]
	if not on() or not (def.get("in", {}).has(r) or def.get("any", {}).has(r)):
		return st
	var here := Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5)
	var best: Game.Bld = null
	var bd := 1e9
	for m in g.blds:
		if m == b or not has_pile(m.id) or g.out_res(m) != r:
			continue
		var have := g.stock_of(m, r) - float(D.B[m.id].get("counter", 0.0)) * D.level_mult(m.lvl)
		if have < minf(n, g.batch(m)) - 0.01:
			continue
		var d := here.distance_to(Vector2(m.i + m.w() * 0.5, m.j + m.d() * 0.5))
		if d < bd:
			bd = d
			best = m
	if best == null:
		return st
	if st != null and float(g.res.get(r, 0.0)) >= n:
		var ds := here.distance_to(Vector2(st.i + st.w() * 0.5, st.j + st.d() * 0.5))
		if bd > DETOUR * ds + 1.0:
			return st
	return best

## Goods have been taken up at a site (Game.pickup): the reason is counted and done with.
func took(b: Game.Bld, r: String, n: float) -> void:
	if n <= 0.0 or r != g.out_res(b) or not has_pile(b.id):
		return
	# why: what load_of said a moment ago (the site's own worker loads at once); or somebody has walked here for it:
	# for a workshop that is short of it, or for the stores because the pile was full (Agents._errand)
	var why := "none"
	var said: Array = _why.get(b.uid, [])
	_why.erase(b.uid)
	if not said.is_empty() and float(said[1]) == clock:
		why = said[0]
	elif g.agents != null:
		for u in g.agents.folk:
			if u.state == "pickup" and u.src == b and u.cargo == r and u.dst != null:
				why = "full" if D.is_store(u.dst.id) else "short"
				if u.pos.distance_to(g.door(b)) < 0.8:
					break
	_asked.erase(b.uid)
	if why == "none" and r == "emas":
		why = "store"   # the Chitty merchant's takings: the treasury always asks
	carried[why] = int(carried.get(why, 0)) + 1
	taken[r] = float(taken.get(r, 0.0)) + n
	log.append([b.uid, r, why, n / maxf(g.batch(b), 0.01), n])
	if log.size() > 400:
		log = log.slice(200)
	show(b)

func note_made(r: String, n: float) -> void:
	made[r] = float(made.get(r, 0.0)) + n

func note_brought(b: Game.Bld, r: String, n: float) -> void:
	brought[r] = float(brought.get(r, 0.0)) + n
	if b != null and has_pile(b.id) and g.out_res(b) == r:
		home[r] = float(home.get(r, 0.0)) + n

func note_direct(b: Game.Bld, r: String, n: float) -> void:
	if b != null and has_pile(b.id) and g.out_res(b) == r:
		direct[r] = float(direct.get(r, 0.0)) + n

## One line for the measuring runs.
func report() -> String:
	var ks := brought.keys()
	ks.sort()
	var a: PackedStringArray = []
	var c: PackedStringArray = []
	for r: String in ks:
		a.append("%s:%d" % [r, int(at600.get(r, 0.0))])
		c.append("%s:%d" % [r, int(brought[r])])
	var w: PackedStringArray = []
	for k: String in carried:
		w.append("%s:%d" % [k, carried[k]])
	var lie: PackedStringArray = []
	for r: String in ks:
		var n := lying(r)
		if n >= 1.0:
			lie.append("%s:%d" % [r, int(n)])
	return "pull=%s t=%d | 10min %s | all %s | loads %s | lying %s" % ["on" if on() else "off", int(clock), " ".join(a), " ".join(c), " ".join(w), " ".join(lie)]

# ---------- what is seen ----------

## Pieces lying at a site now.
func pieces(b: Game.Bld) -> int:
	var q := g.batch(b)
	if q <= 0.0:
		return 0
	return clampi(int(ceilf(g.stock_of(b) / q - 0.02)), 0, PILE)

func tick(dt: float) -> void:
	clock += dt
	if at600.is_empty() and clock >= 600.0:
		at600 = brought.duplicate()
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.25
	for b in g.blds:
		if has_pile(b.id):
			show(b)

## The pile on the building, or null.
static func of(b: Game.Bld) -> MeshInstance3D:
	return b.node.get_node_or_null(NAME) as MeshInstance3D if b != null and b.node != null and is_instance_valid(b.node) else null

## Bring the pile into line with the stock; only when the number of pieces has changed is anything touched.
func show(b: Game.Bld) -> void:
	if b.node == null or not is_instance_valid(b.node):
		return
	var n := pieces(b)
	var mi := of(b)
	if mi == null:
		if n == 0:
			return
		mi = MeshInstance3D.new()
		mi.name = NAME
		var p: Array = spot(b.id)
		mi.position = Vector3(p[0], p[3], p[1])
		mi.rotation.y = deg_to_rad(p[2])
		mi.set_meta("n", -1)
		b.node.add_child(mi)
	var was: int = mi.get_meta("n")
	if was == n:
		return
	mi.set_meta("n", n)
	var drawn := n if not Prefs.low else (n + 1) / 2   # Saver: half the pieces, the same steps up and down
	mi.mesh = mesh(Cargo.look(g.out_res(b), b.id), drawn, row(b.id)) if n > 0 else null
	if was >= 0 and n > 0 and mi.is_inside_tree():   # a piece put down or taken up: one small movement
		var up := n > was
		mi.scale = Vector3(1.06, 0.84, 1.06) if up else Vector3(0.95, 1.1, 0.95)
		var tw := mi.create_tween()
		tw.tween_property(mi, "scale", Vector3.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

static func spot(id: String) -> Array:
	if SPOT.has(id):
		return SPOT[id]
	return [0.42, float(D.B[id]["d"]) - 0.12, 0.0, 0.0]   # the front left-hand corner

static func row(id: String) -> int:
	return int(ROW.get(id, 2))

## Where piece k stands in the pile's own frame: the front row from the middle outward, then the row behind.
static func piece_at(k: int, row: int) -> Vector3:
	var c := k % row
	var x := 0.0 if row == 1 else (c - (row - 1) * 0.5) * STEP
	return Vector3(x + (0.04 if (k / row) % 2 == 1 else 0.0), 0.0, -float(k / row) * STEP * 0.92)

## `n` pieces of a good, as one mesh (made once for each number, shared by every building that makes that good).
static func mesh(lk: String, n: int, row := 3) -> ArrayMesh:
	var key := "%s/%d/%d" % [lk, n, row]
	if _meshes.has(key):
		return _meshes[key]
	var b := MB.new()
	var lean := Props.lean
	Props.lean = 2
	for k in n:
		var o := Transform3D(Basis(Vector3.UP, 0.7 * k + 0.3).scaled(Vector3.ONE * SCALE), piece_at(k, row))
		Cargo._core(b, o, lk, 1 if k % 3 != 2 else 2)
	b.reset()
	Props.lean = lean
	# one surface, one draw call: the few leaves among the goods go in with the rest
	var off0 := b.solid.v.size()
	b.solid.v.append_array(b.leaf.v)
	b.solid.n.append_array(b.leaf.n)
	b.solid.c.append_array(b.leaf.c)
	b.solid.uv.append_array(b.leaf.uv)
	b.solid.uv2.append_array(b.leaf.uv2)
	for i: int in b.leaf.idx:
		b.solid.idx.append(i + off0)
	b.leaf = MB.Buf.new()
	var m := b.build()
	_meshes[key] = m
	return m
