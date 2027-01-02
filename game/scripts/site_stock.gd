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
## is raised, moved, turned or pulled down; it is swapped for another only when the number of pieces changes. The pieces are Cargo's own goods, so what lies there is what is carried away. Where it lies is in
## SPOT, in tiles from the corner of the building's plan as its model is built.
##
## Woodcutters and hunters come out of the wilds with a load in hand (`goes_home`): while the stores ask for it, it
## goes straight to the stores, as it always did; once there is plenty they bring it home, the logs onto the camp's
## stack, the meat onto the rack before the lodge (fish hangs on such a rack at the jetty), and from there it is
## carried for the same reasons as everything else. Land cleared by hand (Felling) is as it was.
##
## One piece more or less is seen: for a moment it is its own small mesh that drops in and settles, or lifts out, and
## then the pile's mesh is whole again. One such node in the whole kampung at a time, only in the picture and not
## from far off, none on Saver.
##
## Look at it:  --check=stock   --stock=<pieces> (review: every maker's pile set to that many pieces)

const PILE := 6             # batches that fit on a site (D.STOCK_BATCHES on a short run)
const NEAR := 4             # from this many the workers carry without being asked
const LOAD := 2             # batches in one proper load (3 brought rice and fish into the stores 15 % faster than before the piles: 8 seeds)
const LOW_SHARE := 0.3      # the stores are "low" on a good under this share of their room ...
const LOW_COSTS := 1.5      # ... or under this many times the dearest thing that is paid with it
const LOW_MOST := 0.8       # (never more than this share of the room: a good may always wait once the stores are nearly full)
const FOOD_DAYS := 2.0      # food is carried at once while the stores would feed everyone for less than this
const DETOUR := 1.5         # a workshop goes to a pile rather than the store when the pile is no more than this much farther
const SCALE := 2.0          # a piece on the ground beside one in somebody's arms: it must read from the usual height
const STEP := 0.33          # between two pieces of a row
const HUNT_LOAD := 9.0      # a piece of the hunters' pile at a first lodge (a deer comes home in three loads of about this)
const NEAR_VIEW := 30.0     # a piece is seen going down or up only in the picture, and not from farther off than this (the view's size)
const NAME := "SitePile"

## Where the pile lies: [x, z, turn in degrees, height]. Tiles from the corner of the plan, as the model is built (the
## node turns it with the building). At the plot's edge, clear of the door (most doors are in the middle of the front,
## z = depth) and of where the workers stand. One line a building: easy to change when a model changes.
const SPOT := {
	"sawah": [2.28, 2.84, 0.0, 0.03],     # on the front bund, between the sluice gate and the corner stone (the model is left alone)
	"jeti": [0.8, 0.08, 0.0, 0.0],         # the drying rack on the shore, beside the hut
	"balak": [0.58, 1.7, 0.0, 0.0],       # the stack of logs
	"pemburu": [0.8, 1.9, 0.0, 0.0],      # the meat rack before the lodge
	"kandang": [1.58, 1.88, 0.0, 0.0],
	"kebun": [2.4, 1.88, 0.0, 0.0],
	"ladang": [1.58, 1.88, 0.0, 0.0],
	"lombong": [1.58, 1.88, 0.0, 0.0],
	"perigi": [0.5, 0.84, 0.0, 0.0],
	"kedai": [0.42, 2.88, 0.0, 0.0],
	"bangsal": [1.5, 0.62, 0.0, 0.05],    # on the two skids under the roof (ModelsWood.SHED_PILE)
	"busut": [1.84, 1.92, 0.0, 0.0],      # a row of baskets along the right-hand edge, clear of the mouth (ModelsWood.MOUND_PILE)
	"pondok_serat": [1.46, 0.42, 0.0, 0.0],  # hanks hung on the rail of a rack (ModelsCloth.SHELTER_PILE)
	"tenun": [1.72, 1.5, 0.0, 0.12],       # folded cloth on a low bench before the steps (ModelsCloth.HOUSE_PILE)
	"celup": [1.64, 0.62, 0.0, 0.12],       # the same, in colours (ModelsCloth.YARD_PILE)
	"relau": [1.84, 1.3, 0.0, 0.0],       # the bundles of ten, beside the board where they are tied (ModelsMetal.PILE)
	"zirah": [1.82, 0.5, 0.0, 0.0],       # cuirasses set down at the right-hand edge, behind the lacer (ModelsArmour.PILE)
}
## How many pieces stand in the front row (the rest behind): two by two on a narrow plot, clear of the door.
const ROW := {"perigi": 3, "sawah": 3, "kebun": 3, "busut": 1, "relau": 1, "zirah": 1}

static var load_max := LOAD
static var near := NEAR
static var room_max := PILE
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
var spilt := {}             # good -> units for which the stores had no room
var past := {}              # good -> units that went from the wilds straight to the stores, past the pile
var made := {}              # good -> units made
var clock := 0.0            # seconds played
var at600 := {}             # `brought` after ten minutes

func _init(game: Game) -> void:
	g = game
	off = "--pull=0" in OS.get_cmdline_user_args()
	for arg: String in OS.get_cmdline_user_args():   # measuring: --pull-load=N batches in one load, --pull-near=N
		if arg.begins_with("--pull-load="):
			load_max = int(arg.get_slice("=", 1))
		elif arg.begins_with("--pull-near="):
			near = int(arg.get_slice("=", 1))
		elif arg.begins_with("--pull-room="):
			room_max = int(arg.get_slice("=", 1))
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
	past.clear()
	spilt.clear()
	made.clear()
	clock = 0.0
	at600 = {}

## Is the pulling in force? Not on a short run, whose tables are timed on the old way.
func on() -> bool:
	return g.run == null and not off

## True for a building whose goods lie at it.
static func has_pile(id: String) -> bool:
	var def: Dictionary = D.B.get(id, {})
	return (def.has("out") and (def.has("cycle") or def.get("fell", false))) or id == "pemburu"

## The good that lies at a site: what it makes; at the hunters' lodge, the meat they bring home.
func good(b: Game.Bld) -> String:
	return "daging" if b.id == "pemburu" else g.out_res(b)

## What one piece of the pile stands for: a finished batch, a woodcutter's load, a good load of meat.
func unit(b: Game.Bld) -> float:
	if b.id == "pemburu":
		return HUNT_LOAD * D.per_worker("pemburu", b.lvl)
	return g.batch(b)

## Woodcutters and hunters come out of the wilds with a load: does it go home to their own building, onto its pile?
## Not while the stores ask for it (then straight to the stores, as it always was), and not when there is no room or when
## it comes from `far` off: the store nearest to the tree is the shorter way then.
func goes_home(b: Game.Bld, r: String, n: float, far := false) -> bool:
	var yes := on() and not far and b != null and has_pile(b.id) and r == good(b) and not wanted(r) and not _asked.has(b.uid) \
		and g.stock_of(b, r) + n <= unit(b) * room() + 0.01
	if not yes:
		past[r] = float(past.get(r, 0.0)) + n
	return yes

## How many finished batches fit at a site.
func room() -> int:
	return room_max if on() else D.STOCK_BATCHES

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
	return (r in D.FOOD or r == "makanan") and (g.hungry or not g.food_lasts(FOOD_DAYS))

## What goes from this site in one walk now (0: nothing asks, or there is no whole batch).
func load_of(b: Game.Bld) -> float:
	if b.unit_at != g.stamp:   # (every worker at every site asks in every step)
		b.unit_n = unit(b)
		b.unit_r = good(b)
		b.unit_at = g.stamp
	var q := b.unit_n
	if q <= 0.0:
		return 0.0
	# a warung keeps some meals on the counter for its guests ("counter" in data.gd)
	var r := b.unit_r
	var have := g.stock_of(b, r) - float(D.B[b.id].get("counter", 0.0)) * D.level_mult(b.lvl)
	if not on():
		_why[b.uid] = ["push", clock]
		return q if have >= q - 0.01 else 0.0
	if have < q - 0.01 and not _asked.has(b.uid):
		return 0.0   # no whole batch yet: nobody need go through the town for whether the stores want it (`wanted`)
	var why := ""
	# plenty of water in the stores (the Well's "enough"): what lies at the Well stays there, for the homes that draw at it
	var plenty: bool = r == "air" and g.homewater.on() and float(g.res[r]) >= float(D.B[b.id].get("enough", 1e9))
	if _asked.has(b.uid):
		why = "asked"
	elif plenty:
		why = ""
	elif wanted(r):
		why = "store"
	elif have >= near * q - 0.01:
		why = "full"
	if why == "asked" and have >= 1.0 and have < q - 0.01:
		_why[b.uid] = [why, clock]
		return floorf(have)   # the player wants it: whatever lies there
	if why == "" or have < q - 0.01:
		if why == "asked":
			_asked.erase(b.uid)   # nothing to bring
		return 0.0
	_why[b.uid] = [why, clock]
	var n := minf(floorf(have / q + 0.01), g.moving.batches(b, load_max))   # (four where the load crosses a ferry lane: Moving)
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
	return on() and has_pile(b.id) and b.workers > 0 and not _asked.has(b.uid) and g.stock_of(b, good(b)) - float(D.B[b.id].get("counter", 0.0)) * D.level_mult(b.lvl) >= 1.0

## Goods of `r` lying at the sites, for a workshop that uses them.
func lying(r: String) -> float:
	var n := 0.0
	for m in g.blds:
		if has_pile(m.id) and good(m) == r:
			n += g.stock_of(m, r)
	return n

## How much of an ingredient a workshop can get now: out of the stores (Game.available), and what lies at the makers.
func reach(b: Game.Bld, r: String) -> float:
	var n := g.available(b, r)
	var def: Dictionary = D.B[b.id]
	if not on() or not (def.get("in", {}).has(r) or def.get("any", {}).has(r) or g.ways.alts(b).has(r)):
		return n
	if r in D.FOOD and n <= 0.0:
		return n   # food is short: the kitchens leave it alone, wherever it lies
	return maxf(n, 0.0) + lying(r)

## Where a workshop's carrier goes for `n` of `r`: the maker's own pile when one is near with enough of it (or the
## stores have none), otherwise the store its ingredients always came from.
func source(b: Game.Bld, r: String, n: float) -> Game.Bld:
	var st := b.from
	var def: Dictionary = D.B[b.id]
	if not on() or not (def.get("in", {}).has(r) or def.get("any", {}).has(r) or g.ways.alts(b).has(r)):
		return st
	var here := Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5)
	var best: Game.Bld = null
	var bd := 1e9
	for m in g.blds:
		if m == b or not has_pile(m.id) or good(m) != r:
			continue
		var have := g.stock_of(m, r) - float(D.B[m.id].get("counter", 0.0)) * D.level_mult(m.lvl)
		if have < minf(n, unit(m)) - 0.01:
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
func took(b: Game.Bld, r: String, n: float, told := "") -> void:
	if n <= 0.0 or r != good(b) or not has_pile(b.id):
		return
	# why: what load_of said a moment ago (the site's own worker loads at once); or somebody has walked here for it:
	# for a workshop that is short of it, or for the stores because the pile was full (Agents._errand)
	var why := "none"
	if told != "":
		why = told   # (a household at the Well for its jar: "short", as a workshop is; what the keeper was told stands)
	else:
		var said: Array = _why.get(b.uid, [])
		_why.erase(b.uid)
		if not said.is_empty() and float(said[1]) == clock:
			why = said[0]
		elif g.agents != null:
			for u in g.agents.folk:
				if u.state == "pickup" and u.src == b and u.cargo == r and u.dst != null:
					why = "short" if not D.is_store(u.dst.id) else (str(said[0]) if not said.is_empty() else "full")
					if u.pos.distance_to(g.door(b)) < 0.8:
						break
		_asked.erase(b.uid)
	if why == "none" and r == "emas":
		why = "store"   # the Chitty merchant's takings: the treasury always asks
	carried[why] = int(carried.get(why, 0)) + 1
	taken[r] = float(taken.get(r, 0.0)) + n
	log.append([b.uid, r, why, n / maxf(unit(b), 0.01), n])
	if log.size() > 400:
		log = log.slice(200)
	show(b)

func note_made(r: String, n: float) -> void:
	made[r] = float(made.get(r, 0.0)) + n

func note_brought(b: Game.Bld, r: String, n: float, of := -1.0) -> void:
	brought[r] = float(brought.get(r, 0.0)) + n
	if b != null and has_pile(b.id) and good(b) == r:
		home[r] = float(home.get(r, 0.0)) + n
		if of > n:
			spilt[r] = float(spilt.get(r, 0.0)) + of - n   # (the stores were full: turned away at the door, as it always was)

## Goods put into a building's own stock by a carrier (Game.dropoff): at their own maker they have come home from the
## wilds and a piece is laid on the pile; at a workshop they came straight from a pile.
func laid(from: Game.Bld, to: Game.Bld, r: String, n: float, over := 0.0) -> void:
	if from == null or not has_pile(from.id) or good(from) != r:
		return
	if from == to:
		note_made(r, n)
		past[r] = float(past.get(r, 0.0)) + over   # (what found no room after all goes on to the stores)
		show(to)
	else:
		direct[r] = float(direct.get(r, 0.0)) + n

## The stock row of a woodcutters' camp or a hunters' lodge, for its panel (nothing while the pulling is off).
func rows(b: Game.Bld) -> Array:
	if not on() or not has_pile(b.id):
		return []
	return [{"icon": good(b), "text": "%d/%d" % [int(g.stock_of(b, good(b))), int(round(unit(b) * PILE))], "tone": "", "tip": "tip_stock"}]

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
	var dr: PackedStringArray = []
	for r: String in direct:
		dr.append("%s:%d" % [r, int(direct[r])])
	return "pull=%s t=%d | 10min %s | all %s | loads %s | lying %s | direct %s" % ["on" if on() else "off", int(clock), " ".join(a), " ".join(c), " ".join(w), " ".join(lie), " ".join(dr)]

# ---------- what is seen ----------

## Pieces lying at a site now.
func pieces(b: Game.Bld) -> int:
	var q := unit(b)
	if q <= 0.0:
		return 0
	return clampi(int(ceilf(g.stock_of(b, good(b)) / q - 0.02)), 0, PILE)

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

## Bring the pile into line with the stock; only when the number of pieces has changed is anything touched. One
## piece more or less is seen going down or coming up (`now`: at once, without).
func show(b: Game.Bld, now := false) -> void:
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
		mi.set_meta("id", b.id)
		mi.set_meta("lk", Cargo.look(good(b), b.id))
		b.node.add_child(mi)
	elif str(mi.get_meta("lk")) != Cargo.look(good(b), b.id):   # a mine that now sends ore, or casts tin again: another pile
		mi.set_meta("lk", Cargo.look(good(b), b.id))
		mi.set_meta("n", -1)
	var was: int = mi.get_meta("n")
	if was == n:
		return
	mi.set_meta("n", n)
	if now or was < 0 or Prefs.low or is_instance_valid(_piece) or not _near(mi):
		_settle(mi)
		return
	# the one piece, for a moment its own small mesh: it drops in and settles, or lifts out; then the pile is whole again
	var up := n > was
	var k := (n if up else was) - 1
	_piece = MeshInstance3D.new()
	_piece.name = "SitePiece"
	_piece.mesh = mesh(b.id, str(mi.get_meta("lk")), 1, k)
	_piece.transform = mi.transform
	_piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.node.add_child(_piece)
	var pc := _piece
	var rest := mi.position
	var tw := pc.create_tween()
	if up:
		_draw(mi, n - 1)   # (the rest of a bigger step is there at once)
		pc.position = rest + Vector3(0, RISE, 0)
		tw.tween_property(pc, "position", rest, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(pc, "scale", Vector3(1.08, 0.86, 1.08), 0.07)
		tw.tween_property(pc, "scale", Vector3.ONE, 0.12)
	else:
		_draw(mi, n)
		tw.tween_property(pc, "position", rest + Vector3(0, RISE, 0), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(pc, "scale", Vector3.ONE * 0.7, 0.3)
	tw.tween_callback(func() -> void:
		if is_instance_valid(mi):
			_settle(mi)
		if is_instance_valid(pc):
			pc.queue_free())

const RISE := 0.42          # how far a piece comes down or goes up

var _piece: MeshInstance3D  # the one piece on its way (one in the whole kampung at a time)

## The pile as its number says.
static func _settle(mi: MeshInstance3D) -> void:
	_draw(mi, int(mi.get_meta("n")))

static func _draw(mi: MeshInstance3D, n: int) -> void:
	var drawn := n if not Prefs.low else (n + 1) / 2   # Saver: half the pieces, the same steps up and down
	mi.mesh = mesh(str(mi.get_meta("id")), str(mi.get_meta("lk")), drawn) if n > 0 else null

func _near(mi: MeshInstance3D) -> bool:
	if not mi.is_inside_tree():
		return false
	var cam := mi.get_viewport().get_camera_3d()
	if cam == null:
		return false
	var at := mi.global_position
	return cam.is_position_in_frustum(at) and (cam.size if cam.projection == Camera3D.PROJECTION_ORTHOGONAL else cam.global_position.distance_to(at)) < NEAR_VIEW

static func spot(id: String) -> Array:
	if SPOT.has(id):
		return SPOT[id]
	return [0.42, float(D.B[id]["d"]) - 0.12, 0.0, 0.0]   # the front left-hand corner

static func row(id: String) -> int:
	return int(ROW.get(id, 2))

## How the goods are laid: on the ground in rows, logs stacked, or hung on a pole frame.
static func style(id: String) -> String:
	return STYLE.get(id, "rows")

const STYLE := {"balak": "stack", "pemburu": "rack", "jeti": "rack", "bangsal": "beams", "pondok_serat": "fibre", "tenun": "folds", "celup": "folds"}
const RACK_H := 0.66        # the rail of a rack above the ground
const RACK_STEP := 0.2      # between two things hung on it
const FIBRE_H := 0.46       # the rail the fibre dries on
const FIBRE_HALF := 0.42
const FIBRE_STEP := 0.135

## Where piece k stands in the pile's own frame: the front row from the middle outward, then the row behind.
static func piece_at(k: int, row: int) -> Vector3:
	var c := k % row
	var x := 0.0 if row == 1 else (c - (row - 1) * 0.5) * STEP
	return Vector3(x + (0.04 if (k / row) % 2 == 1 else 0.0), 0.0, -float(k / row) * STEP * 0.92)

## Piece k of a pile.
static func _one(b: MB, id: String, lk: String, k: int) -> void:
	match style(id):
		"stack":   # logs in their bark, three, two and one
			var lvl := 0 if k < 3 else (1 if k < 5 else 2)
			var c := float(k) - 1.0 if lvl == 0 else (float(k) - 3.5 if lvl == 1 else 0.0)
			var rr := 0.085 - 0.006 * (k % 2)
			var y := rr + lvl * 0.148
			var z := c * 0.178
			var ln := 0.4 - 0.03 * ((k * 2) % 3)
			b.base = Transform3D.IDENTITY
			b.tube(PackedVector3Array([Vector3(-ln, y, z), Vector3(ln, y, z)]), rr, Cargo.BARK.lightened(0.04 * (k % 3)), MB.WOOD, 7)
			for sx: float in [-1.0, 1.0]:
				Later.of("props").end_grain(b, Vector3(sx * (ln + 0.002), y, z), Vector3(sx, 0, 0), rr, Color(0.88, 0.7, 0.46), 0.6, 7)
		"beams":   # hewn timbers, two to a layer, each layer across the one below
			var layer := k / 2
			var side := (k % 2) * 2.0 - 1.0
			var across := layer % 2 == 1
			b.base = Transform3D(Basis(Vector3.UP, PI * 0.5 if across else 0.0), Vector3(0, layer * 0.078, -0.12))
			var ln := 0.56 - 0.03 * ((k * 2) % 3)
			var tone := ModelsWood.PALE.darkened(0.05 * (k % 3))
			b.box(ln, 0.074, 0.12, 0.012 * side, 0, side * 0.115, tone, MB.WOOD, Vector3.ZERO, 0.25)
			for sx: float in [-1.0, 1.0]:   # the clean end grain
				b.box(0.006, 0.058, 0.1, 0.012 * side + sx * ln * 0.5, 0.008, side * 0.115, ModelsWood.PALE2.darkened(0.1), MB.WOOD)
		"rack":   # hung from the rail, side by side
			var what := lk
			if lk == "daging" or lk == "venison" or lk == "fowl":
				what = "venison" if k % 2 == 0 else "fowl"
			var x := (float(k) - 2.5) * RACK_STEP
			Cargo._hang(b, Transform3D(Basis(Vector3.UP, 0.5 * k).scaled(Vector3.ONE * (SCALE * 0.9)), Vector3(x, RACK_H - 0.02, 0.0)), what, 1)
		"fibre":   # pale strands thrown over a low rail to dry, side by side
			b.base = Transform3D.IDENTITY
			ModelsCloth.strands(b, Vector3((k - 2.5) * FIBRE_STEP, FIBRE_H, 0), 0.34 - 0.02 * (k % 3), k, 0.12)
		"folds":   # folded cloth, two stacks side by side on a bench
			ModelsCloth.folded(b, Transform3D(Basis(Vector3.UP, 0.05 * (k % 3 - 1)), Vector3((k % 2) * 0.2 - 0.1, (k / 2) * 0.07, 0.0)), 2, lk == "kain_celup", [1, 3, 4, 0, 2, 1][k])
		_:
			var o := Transform3D(Basis(Vector3.UP, 0.7 * k + 0.3).scaled(Vector3.ONE * SCALE), piece_at(k, row(id)))
			Cargo._core(b, o, lk, 1 if k % 3 != 2 else 2)
	b.base = Transform3D.IDENTITY

## `n` pieces of a good at a building of the sort `id`, as one mesh (made once for each number, shared by every
## building of that sort); with `only` >= 0 that one piece by itself, for the moment it is put down or taken up.
static func mesh(id: String, lk: String, n: int, only := -1) -> ArrayMesh:
	var key := "%s/%s/%d/%d" % [style(id) if style(id) != "rows" else str(row(id)), lk, n, only]
	if _meshes.has(key):
		return _meshes[key]
	var b := MB.new()
	var lean: int = Later.of("props").lean
	Later.of("props").lean = 2
	if only >= 0:
		_one(b, id, lk, only)
	else:
		if style(id) == "rack":   # a simple frame of poles: two forked posts and a rail
			b.base = Transform3D.IDENTITY
			var half := 3.0 * RACK_STEP + 0.02
			for sx: float in [-1.0, 1.0]:
				b.cyl(0.02, 0.026, RACK_H + 0.07, sx * half, (RACK_H + 0.07) * 0.5, 0, Cargo.WOOD, MB.WOOD, 6)
				b.tube(PackedVector3Array([Vector3(sx * half, 0.0, 0.2), Vector3(sx * half, RACK_H * 0.8, 0.0), Vector3(sx * half, 0.0, -0.2)]), 0.014, Cargo.WOOD.darkened(0.1), MB.WOOD, 4)
			b.tube(PackedVector3Array([Vector3(-half - 0.06, RACK_H, 0), Vector3(half + 0.06, RACK_H, 0)]), 0.018, Cargo.CANE.darkened(0.15), MB.BAMBOO, 6)
		elif style(id) == "fibre":   # the same, small: it stands under the shelter's trees
			b.base = Transform3D.IDENTITY
			for sx: float in [-1.0, 1.0]:
				b.tube(PackedVector3Array([Vector3(sx * FIBRE_HALF, 0.0, 0.1), Vector3(sx * FIBRE_HALF, FIBRE_H + 0.06, -0.015)]), 0.015, Cargo.WOOD, MB.WOOD, 5)
				b.tube(PackedVector3Array([Vector3(sx * FIBRE_HALF, 0.0, -0.1), Vector3(sx * FIBRE_HALF, FIBRE_H + 0.06, 0.015)]), 0.015, Cargo.WOOD.darkened(0.1), MB.WOOD, 5)
			b.tube(PackedVector3Array([Vector3(-FIBRE_HALF - 0.05, FIBRE_H, 0), Vector3(FIBRE_HALF + 0.05, FIBRE_H, 0)]), 0.012, Cargo.CANE.darkened(0.15), MB.BAMBOO, 6)
		for k in n:
			_one(b, id, lk, k)
	b.reset()
	Later.of("props").lean = lean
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
	b._smokes.clear()   # (what lies in store does not steam: a pile is drawn in one go)
	var m := b.build()
	_meshes[key] = m
	return m
