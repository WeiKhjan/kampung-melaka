class_name Moving
extends Node3D
## Moving goods: more ways of carrying, the buffalo sledge and the log raft. Everything here is something to watch
## and a help; nothing ever waits for it. Without a sledge, a raft or a second pair of hands the goods go on foot as
## they always did. Not in a short run (Cabaran): there goods move exactly as before.
##
##   on people   the shoulder pole changes shoulders on the way (AnimsCore._carry_pole); Kadazan-Dusun and Iban villagers
##               carry rice, charcoal and the fruit of the gardens in a basket on the back (Cargo, ways "back" and
##               "pack"); heavy goods are carried by TWO with one pole when a second worker is free at the pile (the
##               sling: Pair, below); on a ferry lane somebody with a load is poled across in a LOADED sampan, and a load
##               that crosses a lane is four batches instead of two (SiteStock.load_of asks `batches`)
##   the sledge  each Livestock Pen from level 2 has one, drawn by the pen's own buffalo and driven by one of its
##               workers (Sledge): six batches a trip, for the sites that are "too far" and for heavy goods
##   the raft    at a Log Landing on a river the woodcutters stack their logs; thirty of them are lashed into a raft that
##               one of them poles downstream to the bank nearest the stores (LogRaft)
##
## WHICH GOOD RIDES HOW is one table, RIDES: a new good is given its line there and nowhere else.
##
## Vehicles are not in a save. Goods on board count as lying at the place they came from: `stock_for_save` adds them
## to that building's stock in the save, so after loading they lie on their pile again and the vehicle starts from
## its building. When a vehicle's building is moved or pulled down on the way, the goods go back to their pile at
## once (`Game.stock_put`), or into the stores when that pile is gone too.
##
## Look at it:  --check=moving   --moving=<scene> (ReviewMoving: pictures)   --moving=0 (none of it, for measuring)

## How each good may travel. back: on the back, with those who carry so (Cargo.BACK_WAY). sling: two with one pole, when
## there is more than one can carry and a second pair of hands. sledge: heavy enough to be worth the sledge's while between
## a pile and the stores (it takes over ANY good of a site that is "too far"). raft: floated.
## Across a ferry lane EVERY good rides in the loaded sampan (LANE_BATCHES): that needs no line here.
## The two chains: ore is loose and heavy (a basket on the back, the sledge; nothing to hang from a pole); tin, raw or
## cast and tied, is the heaviest thing there is (two with a pole, the sledge); fibre is light and bulky (the back);
## cloth, plain or dyed, goes on the back or, when a bale of it lies ready, between two.
const RIDES := {
	"padi": {"back": true, "sledge": true},
	"kayu": {"sledge": true, "raft": true},
	"tarah": {"sling": true, "sledge": true},
	"arang": {"back": true, "sledge": true},
	"cili": {"back": true},
	"rempah": {"back": true},
	"bijih": {"back": true, "sledge": true},
	"timah": {"sling": true, "sledge": true},
	"serat": {"back": true},
	"kain": {"back": true, "sling": true},
	"kain_celup": {"back": true, "sling": true},
	"baju_kulit": {},   # one set at a time, held before the chest
}

const SLING_BATCHES := 4    # what two carry with one pole (each as much as alone)
const SLING_GAP := 0.6      # tiles between the two
const SLING_REACH := 2.4    # the second pair of hands is no farther from the pile than this
const SLING_WAIT := 3.0     # seconds the first waits for the second at most
const LANE_BATCHES := 4     # what a loaded sampan takes
const MAX_SLEDGES := 4
const SLEDGE_LEVEL := 2     # the level of a Livestock Pen from which it has a sledge
const SLEDGE_REACH := 40.0  # tiles from its pen a sledge still looks after a far site
const SLEDGE_SITES := 3     # far sites one sledge looks after at most
const SLEDGE_SHARE := 0.2   # the share of the carrying that is left to a far site's own crew when a sledge looks after it
const LANDING := "pangkalan_balak"
const MAX_RAFTS := 2
const LANDING_ROOM := 40.0  # logs that can be stacked at a Log Landing (a raft is thirty of them)
const KEEP_LOGS := 40.0     # with fewer logs than this in the stores the woodcutters carry straight in, as ever
const MOOR_MIN := 4         # tiles downstream a raft goes at the least

static var off := false     # --moving=0: none of it (measuring before and after with one program)
static var spent_us := 0    # microseconds spent in tick so far (the check's TIMING lines)

var g: Game
var pairs: Array[Pair] = []
var slings := 0             # pairs that have set out (checks)
var _lane := {}             # building uid -> does its way to the stores cross a ferry lane?
var _sampans := {}
var sledges: Array = []
var served := {}            # building uid -> the sledge that looks after this far site
var _raw := false           # asking how far a site would be without any of this
var _sync_t := 0.0
var _stale := true
var _shoved := {}           # Agents.Unit -> [where they were put, how far aside]

func _init(game: Game) -> void:
	g = game
	off = "--moving=0" in OS.get_cmdline_user_args()
	name = "Moving"

## In force? Never in a short run.
func on() -> bool:
	return g.run == null and not off

static func rides(r: String, how: String) -> bool:
	return RIDES.get(r, {}).get(how, false)

func clear() -> void:
	for p in pairs:
		_end_pair(p, true)
	pairs.clear()
	_lane.clear()
	slings = 0
	for s in sledges:
		s.cancel()
		s.queue_free()
	sledges.clear()
	for f in rafts:
		f.cancel()
		f.queue_free()
	rafts.clear()
	_plans.clear()
	_camps.clear()
	_landings.clear()
	served.clear()
	_shoved.clear()
	_stale = true

## The ways through the kampung have changed (Game._refresh_routes).
func fresh() -> void:
	_lane.clear()
	_plans.clear()
	_camps.clear()
	_stale = true

func tick(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_tick(dt)
	spent_us += Time.get_ticks_usec() - t0

func _tick(dt: float) -> void:
	for k in range(pairs.size() - 1, -1, -1):
		if not _pair_tick(pairs[k], dt):
			pairs.remove_at(k)
	_sync_t -= dt
	if _sync_t <= 0.0:
		_sync_t = 1.0
		_sync()
	for s in sledges:
		s.tick(dt)
		# the driver is one of the pen's workers and counts as at work there: the pen makes what it made
		if s.driver != null and s.driver.director == s and s.state != Sledge.PARKED and g.on_shift(s.pen) and g.phase() == "work":
			s.pen.active += 1
			s.pen.eff += g.agents._pace(s.driver) * float(Agents.ROAMING.get(s.pen.id, 1.0))
	for k in range(rafts.size() - 1, -1, -1):
		var f = rafts[k]
		if not f.done:
			f.tick(dt)
		if f.done:
			for key: String in ["floated", "upstream", "brought", "lost"]:
				landed[key] = float(landed[key]) + float(f.get(key))
			landed["rafts"] = int(landed["rafts"]) + 1
			f.queue_free()
			rafts.remove_at(k)

# ---------- the sledges ----------

## Every Livestock Pen of the second level has one (the first MAX_SLEDGES of them), and each far site is looked after
## by the nearest that still has a hand free.
func _sync() -> void:
	var want: Array[Game.Bld] = []
	if on():
		for b in g.blds:
			if b.id == "kandang" and b.lvl >= SLEDGE_LEVEL and b.node != null and want.size() < MAX_SLEDGES:
				want.append(b)
	var changed := false
	for k in range(sledges.size() - 1, -1, -1):
		var s = sledges[k]
		if not want.has(s.pen):
			s.cancel()
			s.queue_free()
			sledges.remove_at(k)
			changed = true
	for b in want:
		var has := false
		for s in sledges:
			has = has or s.pen == b
		if not has:
			var s := Sledge.new(self, b)
			add_child(s)
			sledges.append(s)
			changed = true
	_sync_rafts()
	var up := 0
	for s in sledges:
		up += 1 if s.alive() else 0
	if changed or _stale or up != _up:
		_up = up
		_stale = false
		_share()

var _up := -1
var rafts: Array = []
var rafts_sent := 0         # checks
var landed := {"rafts": 0, "floated": 0.0, "upstream": 0.0, "brought": 0.0, "lost": 0.0}   # checks: what the rafts that are done with have done
var _plans := {}            # landing uid -> where a raft from there goes (plan)
var _camps := {}            # lumber camp uid -> [the landing its logs go to (or null), the share of the walk that is left]
var _landings: Array[Game.Bld] = []
var _trickle := 0.0
var _was: Array[int] = []

func _share() -> void:
	served.clear()
	if sledges.is_empty():
		return
	var pairs_: Array = []   # [tiles apart, site, sledge]: the nearest are looked after first
	for b in g.blds:
		if not SiteStock.has_pile(b.id) or b.id == "kandang" and b.lvl >= SLEDGE_LEVEL or D.B[b.id].has("counter") or not far_raw(b) or by_lane(b):
			continue
		for s in sledges:
			if s.alive():
				var d := Vector2(s.pen.center().x - b.center().x, s.pen.center().z - b.center().z).length()
				if d < SLEDGE_REACH:
					pairs_.append([d, b, s])
	pairs_.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]) or (float(x[0]) == float(y[0]) and (x[1] as Game.Bld).uid < (y[1] as Game.Bld).uid))
	var load := {}
	for e: Array in pairs_:
		var b: Game.Bld = e[1]
		var s: Sledge = e[2]
		if served.has(b.uid) or int(load.get(s, 0)) >= SLEDGE_SITES:
			continue
		served[b.uid] = s
		load[s] = int(load.get(s, 0)) + 1

## Would this site be "too far" if its own people carried everything?
func far_raw(b: Game.Bld) -> bool:
	_raw = true
	var f := g.is_far(b)
	_raw = false
	return f

## A sledge looks after this far site (Game.is_far: then it is not too far).
func serves(b: Game.Bld) -> bool:
	if _raw or not on():
		return false
	if D.B[b.id].get("fell", false) and _camp(b)[0] != null and b.trip * float(_camp(b)[1]) <= D.FAR_TRIP:
		return true   # (the walk is to the Log Landing now)
	if served.is_empty() or not served.has(b.uid):
		return false
	var s: Sledge = served[b.uid]
	return is_instance_valid(s) and s.alive()

## Another sledge is on its way to that site, or loading there.
func claimed(b: Game.Bld, but) -> bool:
	for s in sledges:
		if s != but and s.src == b and s.state != Sledge.PARKED and s.state <= Sledge.LOAD:
			return true
	return false

## Game.load_of: the site's own people leave the pile alone, because a sledge is out for it (coming, loading, or
## taking its last load in) or is free to come. Never when the pile is full (so the work never stops for a sledge),
## the kampung hungry, the stores short of the good, or the sledge busy elsewhere: then they carry as ever.
func holds(b: Game.Bld) -> bool:
	if sledges.is_empty() or g.hungry or not g.piles.on() or g.piles._asked.has(b.uid):
		return false   # (nor when the player has asked for the pile to be brought in: then it is, at once)
	# (every worker at every site asks this in every step: whether a sledge has to do with the site at all comes first,
	# whether the stores want the good, for which the whole town is gone through, last)
	var out := false
	for s in sledges:
		if s.src == b and s.state != Sledge.PARKED and s.state <= Sledge.UNLOAD:
			out = true
	if not out and not served.has(b.uid):
		return false
	var q = g.piles.unit(b)
	var r = g.piles.good(b)
	if q <= 0.0:
		return false
	var have := g.stock_of(b, r)
	if have >= SiteStock.room_max * q - 0.01:
		return false
	if r != "emas" and g.cap - float(g.res[r]) < Sledge.FAR_MIN * q:
		return false   # (the stores have no room for a sledge load: it would not come)
	if not out:
		if have >= (SiteStock.room_max - 1) * q - 0.01:
			return false   # (all but full, and it has not set out yet)
		var s: Sledge = served[b.uid]
		if not (is_instance_valid(s) and s.soon() and s._gate_free()):
			return false
	return not g.piles.wanted(r)

## The first sledge trip, the first raft: told once, with a glance at it (Firsts keeps what has been seen).
## `who`: the sledge or the raft that says where it is. The notice may stand, or wait its turn behind a page, longer than
## a raft lives, and what a node says of itself must not be asked, not even whether it is still valid, once the node is
## gone (the engine then looks in memory that is somebody else's by now): so it is asked through here.
func first(what: String, who: Node3D, where: Callable) -> void:
	var id := who.get_instance_id()
	g.firsts.moved(what, func() -> Vector3: return where.call() if is_instance_id_valid(id) else Vector3.INF)

## Nobody is seen walking through the buffalo or the sledge: who crosses them is shown going round (only what is seen:
## where people are counted to be does not change). Sledge._process, after everybody has been placed.
## Each keeps the side they took until animal, traces and sledge are past, and goes back to their place only when
## the way back is clear, so that nobody is seen stepping through the traces.
func give_room(s) -> void:
	if Agents.HEADLESS and not Sledge.ROOM_ALWAYS:
		return
	var hv := Sledge._vec(s.H)
	var sv := Sledge._vec(s.SH)
	var caps: Array = [[s.P - hv * 0.3, s.P + hv * s.ahead, 0.3]]
	if s.drawn_by == 2:
		caps.append([s.S + sv * Sledge.HALF, s.P - hv * 0.3, s.girth - 0.04])
	caps.append([s.S - sv * Sledge.HALF, s.S + sv * Sledge.HALF, s.girth])
	for list: Array in [g.agents.folk, g.agents.kin]:
		for u: Agents.Unit in list:
			if u == s.driver or u.node == null or not u.node.visible:
				continue
			var was: Array = _shoved.get(u, [])
			var base := u.node.position
			if not was.is_empty() and base.is_equal_approx(was[0]):
				base -= Vector3((was[1] as Vector2).x, 0, (was[1] as Vector2).y)   # (nobody has placed them since: not twice)
			var p := Vector2(base.x, base.z)
			var old: Vector2 = was[1] if not was.is_empty() else Vector2.ZERO
			var near := absf(p.x - s.P.x) < 1.8 and absf(p.y - s.P.y) < 1.8
			if not near and old == Vector2.ZERO:
				continue
			var now := Vector2.ZERO
			if near:
				# to the side they have taken; else the side they stand on; right on its line: its left (the driver walks on its right)
				var ref := old
				if old.length_squared() <= 0.0004:
					var left := Vector2(hv.y, -hv.x)
					var lat = (p - s.P).dot(left)
					ref = left * (signf(lat) if absf(lat) > 0.03 else 1.0)
				var more := _clear(p + old, caps, ref)   # (from where they are seen to stand)
				if more != Vector2.ZERO:
					now = old + more * (0.4 if s.ahead < 0.8 else 0.7)   # (quicker before something that trots)
				elif old != Vector2.ZERO and (_clear(p, caps, ref) != Vector2.ZERO or _clear(p + old * 0.5, caps, ref) != Vector2.ZERO):
					now = old   # (their place, or the way back to it, is not free yet)
				else:
					now = old * 0.8
			if now.length_squared() < 0.00002:
				now = Vector2.ZERO
			if now == Vector2.ZERO and old == Vector2.ZERO:
				if not was.is_empty():
					_shoved.erase(u)
				continue
			u.node.position = base + Vector3(now.x, 0, now.y)
			if now == Vector2.ZERO:
				_shoved.erase(u)
			else:
				_shoved[u] = [u.node.position, now]

## How far a point has to go to be clear of all of these (each [from, to, how near]), one after the other, twice over.
static func _clear(p: Vector2, caps: Array, ref: Vector2) -> Vector2:
	var push := Vector2.ZERO
	for pass_ in 2:
		for c: Array in caps:
			push += _aside(p + push, c[0], c[1], c[2], ref)
	return push

## How far a point is from the line between a and c.
static func seg_dist(p: Vector2, a: Vector2, c: Vector2) -> float:
	var ac := c - a
	var f := clampf((p - a).dot(ac) / maxf(ac.length_squared(), 0.000001), 0.0, 1.0)
	return p.distance_to(a + ac * f)

## How far a point has to go aside to be `r` clear of the line from a to c: always sideways (never pushed along in
## front), and to the side `ref` points to, the same for the animal, the traces and the sledge, so that nobody is
## seen hopping from one side to the other as it turns.
static func _aside(p: Vector2, a: Vector2, c: Vector2, r: float, ref: Vector2) -> Vector2:
	var ac := c - a
	var ln := ac.length()
	if ln < 0.001:
		return Vector2.ZERO
	var ax := ac / ln
	var nrm := Vector2(ax.y, -ax.x)
	var along := (p - a).dot(ax)
	var lat := (p - a).dot(nrm)
	var deep := clampf(minf(along + r, ln + r - along) / r, 0.0, 1.0)   # 0 before its nose and behind its tail, 1 well beside it
	if deep <= 0.0 or absf(lat) >= r:
		return Vector2.ZERO
	var sd := 1.0 if nrm.dot(ref) >= 0.0 else -1.0
	return nrm * (sd * r - lat) * deep

# ---------- bigger loads ----------

## Does the way from this site to where its goods go cross a ferry lane?
func by_lane(b: Game.Bld) -> bool:
	if not on() or g.terrain.ferry.is_empty() or b == null or b.drop == null:
		return false
	if not _lane.has(b.uid):
		_lane[b.uid] = _crosses(g.door(b), g.door(b.drop))
	return _lane[b.uid]

func _crosses(a: Vector2, c: Vector2) -> bool:
	var ta := Vector2i(clampi(int(floor(a.x)), 0, Terrain.N - 1), clampi(int(floor(a.y)), 0, Terrain.N - 1))
	var tb := Vector2i(clampi(int(floor(c.x)), 0, Terrain.N - 1), clampi(int(floor(c.y)), 0, Terrain.N - 1))
	if ta == tb:
		return false
	var sa := g.grid.is_point_solid(ta)
	var sb := g.grid.is_point_solid(tb)
	if sa:
		g.grid.set_point_solid(ta, false)
	if sb:
		g.grid.set_point_solid(tb, false)
	var pts := g.grid.get_id_path(ta, tb)
	if sa:
		g.grid.set_point_solid(ta, true)
	if sb:
		g.grid.set_point_solid(tb, true)
	for t in pts:
		if g.terrain.ferry.get(t, 0) == 1:
			return true
	return false

## Batches in one proper load from this site (SiteStock.load_of): four where the load crosses the water in a sampan.
func batches(b: Game.Bld, usual: int) -> int:
	return maxi(usual, LANE_BATCHES) if by_lane(b) else usual

## The share of the usual carrying time a batch of this site costs its crew (Game.arrives, haul_eff): less where the
## loads are bigger, so that what the panel says of the site stays true.
func haul_share(b: Game.Bld) -> float:
	if not on():
		return 1.0
	if by_lane(b):
		return float(SiteStock.LOAD) / LANE_BATCHES
	if served.has(b.uid) and serves(b):
		return SLEDGE_SHARE
	if not _raw and D.B[b.id].get("fell", false):
		return float(_camp(b)[1])
	return 1.0

## What a building's stock is in a save: with what is on board a vehicle that took it from there.
func stock_for_save(b: Game.Bld) -> Dictionary:
	var out := b.stock
	var mine := false
	for s in sledges:
		var c = s.cargo()
		if not c.is_empty() and c[0] == b:
			if not mine:
				out = b.stock.duplicate()
				mine = true
			out[c[1]] = float(out.get(c[1], 0.0)) + float(c[2])
	for f in rafts:
		if f.landing == b and f.cargo() > 0.0:
			if not mine:
				out = b.stock.duplicate()
				mine = true
			out["kayu"] = float(out.get("kayu", 0.0)) + f.cargo()
	return out

# ---------- the loaded sampan ----------

## The sampan somebody with a load is poled across in: the plain one (Agents._ferry_item) with the goods in its bows.
func sampan(plain: String, u: Agents.Unit) -> String:
	if not on() or u.pack == "" or u.state != "haul":
		return plain
	var lk := u.pack.get_slice("/", 0)
	var id := "ferry_boat/" + lk
	if not _sampans.has(id):
		_sampans[id] = true
		Anim.register_item(id, ModelsMoving.sampan.bind(lk), "prop")
	return id

# ---------- two with one pole ----------

class Pair extends RefCounted:
	var lead: Agents.Unit
	var rear: Agents.Unit
	var node: MeshInstance3D
	var r := ""
	var n := 0.0
	var from: Game.Bld
	var stage := 0          # 0 the second comes over, 1 they lift, 2 on the way, 3 they set it down
	var t := 0.0
	var up := 0.0           # 0 the load on the ground .. 1 the pole on the shoulders
	var trail := PackedVector2Array()   # where the first has walked, newest last
	var spot := Vector2.ZERO            # where the second stands to lift

## Agents._take_load: a worker has just taken a load of `r` at their own site `b`. Where the good is carried by two and
## there is more than one can carry, a workmate who is free there takes the other end of the pole, and the two take
## as much as two would. Otherwise nothing changes.
func sling(u: Agents.Unit, b: Game.Bld, r: String) -> bool:
	if not on() or not rides(r, "sling") or u.state != "haul" or by_lane(b):
		return false
	var q = g.piles.unit(b)
	if q <= 0.0 or u.loot < SiteStock.LOAD * q - 0.01:
		return false   # one carries a smaller load as ever
	var mate := _mate(u, b)
	if mate == null:
		return false
	var room := 99999.0 if r == "emas" else maxf(g.cap - float(g.res[r]) - u.loot, 0.0)
	var more = minf(floorf(minf(g.stock_of(b, r), room) / q + 0.01), SLING_BATCHES - SiteStock.LOAD) * q
	if more > 0.0:
		if not g.piles.log.is_empty():   # (for the same reason as the first two: SiteStock.took)
			g.piles._why[b.uid] = [g.piles.log[g.piles.log.size() - 1][2], g.piles.clock]
		u.loot += g.pickup(b, r, more)
	var p := Pair.new()
	p.lead = u
	p.rear = mate
	p.r = r
	p.n = u.loot
	p.from = b
	var dir := Vector2(0, 1)
	if u.pi < u.path.size():
		dir = (u.path[u.pi] - u.pos).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2(0, 1)
	p.spot = u.pos - dir * SLING_GAP
	p.trail = PackedVector2Array([p.spot, u.pos])
	u.pack = ""
	u.bear = "carry_pair"
	u.pause = 0.0
	Chars.set_cue(u.node, Vector3(1, 0, 0))
	g.agents._leave_place(mate)
	mate.beat = null
	mate.walking = false
	mate.lift = 0.0
	mate.state = "pair"
	mate.path = PackedVector2Array()
	mate.pi = 0
	mate.speed = D.WALK
	Chars.set_cue(mate.node, Vector3(1, 0, 0))
	if not Agents.HEADLESS:
		p.node = MeshInstance3D.new()
		p.node.mesh = ModelsMoving.sling(Cargo.look(r, b.id), Cargo.size_of(Cargo.look(r, b.id), u.loot * 0.5))
		p.node.visible = false
		add_child(p.node)
	pairs.append(p)
	slings += 1
	return true

## A workmate at the same site who has their hands free and stands near.
func _mate(u: Agents.Unit, b: Game.Bld) -> Agents.Unit:
	var best: Agents.Unit = null
	var bd := SLING_REACH
	for m in g.agents.folk:
		if m == u or m.work != b or m.state != "work" or m.director != null or m.led or m.ill > 0.0 or m.age != 1 or not m.node.visible:
			continue
		var d = m.pos.distance_to(u.pos)
		if d < bd:
			bd = d
			best = m
	return best

func pair_of(u: Agents.Unit) -> Pair:
	for p in pairs:
		if p.lead == u or p.rear == u:
			return p
	return null

## Agents._villager, for the one in front (state "haul", bearing "carry_pair"): true while they stand (waiting for
## the other, lifting); false once they walk, or when they are no pair after all.
func lead_step(u: Agents.Unit, dt: float) -> bool:
	var p := pair_of(u)
	if p == null or p.lead != u:
		u.pack = Cargo.pack(Cargo.look(u.cargo), 0, 2)   # (the other was called away: the load in the arms)
		u.bear = Cargo.bear(u.pack)
		return false
	match p.stage:
		0:
			u.anim = "idle"
			return true
		1:
			u.anim = "sling_up"
			return true
	return false

## Agents._villager, for the one behind (state "pair").
func rear_step(u: Agents.Unit, dt: float) -> void:
	var p := pair_of(u)
	if p == null or p.rear != u:
		u.state = "idle"
		u.timer = 0.3
		return
	var a = g.agents
	match p.stage:
		0:   # over to the other end of the pole
			var d := p.spot - u.pos
			var ln := d.length()
			var go := D.WALK * 1.25 * dt
			u.anim = "walk"
			if ln <= go:
				u.pos = p.spot
				u.vel = 0.0
			else:
				u.pos += d / ln * go
				u.vel = D.WALK * 1.25
				a._face(u, d, dt)
		1:
			u.anim = "sling_up"
			u.vel = 0.0
			a._face(u, p.lead.pos - u.pos, dt)
		2:   # behind the first, along the way the first has gone
			var was := u.pos
			u.pos = _behind(p)
			u.vel = p.lead.vel
			u.anim = "carry_pair"
			a._face(u, (p.lead.pos - u.pos) if u.pos.distance_squared_to(was) < 0.000001 else (u.pos - was) * 0.5 + (p.lead.pos - u.pos).normalized() * 0.02, dt)
		_:
			u.anim = "sling_down"
			u.vel = 0.0

## The point SLING_GAP behind the first along their trail.
func _behind(p: Pair) -> Vector2:
	var left := SLING_GAP
	var at := p.lead.pos
	for k in range(p.trail.size() - 1, -1, -1):
		var q := p.trail[k]
		var d := at.distance_to(q)
		if d >= left:
			return at.lerp(q, left / maxf(d, 0.0001))
		left -= d
		at = q
	return at

func _pair_tick(p: Pair, dt: float) -> bool:
	var a = g.agents
	var lead_ok = p.lead != null and a.folk.has(p.lead) and is_instance_valid(p.lead.node) and p.lead.director == null and not p.lead.led
	var rear_ok = p.rear != null and a.folk.has(p.rear) and is_instance_valid(p.rear.node) and p.rear.director == null and not p.rear.led and p.rear.state == "pair"
	p.t += dt
	if p.stage < 3 and (not lead_ok or not rear_ok or p.lead.state != "haul"):
		if lead_ok and p.lead.state == "haul":   # (the second was called away: the first goes on alone)
			_end_pair(p, true)
			return false
		p.stage = 3   # arrived, or dropped: it is set down
		p.t = 0.0
		if lead_ok and p.lead.state == "idle" and p.lead.pause > 0.0:
			p.lead.anim = "sling_down"
	match p.stage:
		0:
			if p.rear.pos.distance_to(p.spot) < 0.02 or p.t > SLING_WAIT:
				p.rear.pos = p.spot
				p.stage = 1
				p.t = 0.0
		1:
			p.up = smoothstep(0.15, 0.95, p.t / 0.6)
			if p.t >= 0.6:
				p.stage = 2
				p.up = 1.0
		2:
			if p.trail[p.trail.size() - 1].distance_to(p.lead.pos) > 0.04:
				p.trail.append(p.lead.pos)
				if p.trail.size() > 64:
					p.trail = p.trail.slice(32)
		_:
			p.up = 1.0 - smoothstep(0.0, 0.8, p.t / 0.45)
			if p.t >= 0.5:
				_end_pair(p, false)
				return false
	_show_pair(p)
	return true

func _end_pair(p: Pair, at_once: bool) -> void:
	if p.node != null and is_instance_valid(p.node):
		p.node.queue_free()
	p.node = null
	if p.rear != null and p.rear.state == "pair":
		p.rear.state = "idle"
		p.rear.timer = 0.0 if at_once else 0.45
		p.rear.anim = "idle"
	if p.lead != null and p.lead.bear == "carry_pair":
		p.lead.bear = "carry"
		if p.lead.state == "haul" and p.lead.loot > 0.0:   # the first goes on alone: the load in the arms
			p.lead.pack = Cargo.pack(Cargo.look(p.r), 0, 2)
			p.lead.bear = Cargo.bear(p.lead.pack)
	p.rear = null

## The pole from shoulder to shoulder, the load slung under its middle.
func _show_pair(p: Pair) -> void:
	if p.node == null:
		return
	var c := p.lead.node.transform * Vector3(-0.118, 0.338, 0.0)
	var a := p.rear.node.transform * Vector3(-0.118, 0.338, 0.0)
	if p.stage == 0:   # it lies where it will be lifted, the first standing at its head
		var back := p.spot - p.lead.pos
		a = c + Vector3(back.x, 0, back.y)
	var mid := (a + c) * 0.5
	var floor_y := minf(p.rear.node.position.y, p.lead.node.position.y) + ModelsMoving.SLING_DROP
	mid.y = lerpf(floor_y, mid.y, p.up)
	var d := c - a
	d.y *= p.up
	if d.length_squared() < 0.0001:
		d = Vector3(0, 0, 1)
	var z := d.normalized()
	var x := Vector3.UP.cross(z).normalized()
	var sway := 0.05 * sin(g.agents.clock * 5.2) * p.up if p.stage == 2 else 0.0
	p.node.transform = Transform3D(Basis(x, z.cross(x), z) * Basis(Vector3(0, 0, 1), sway), mid)
	p.node.visible = p.lead.node.visible and p.rear.node.visible

# ---------- the Log Landing and its rafts ----------

## Has this place a river a raft can go down? (The main river of the place; the stream of the highlands is too narrow.)
static func river_map() -> bool:
	return not Terrain._riv.is_empty() and Terrain.site_id != 7

## Game.offered: the Log Landing is in the build menu only where there is such a river.
static func offers(id: String) -> bool:
	return id != LANDING or river_map()

## Game.can_place: a Log Landing stands on the bank of the river itself (not at a pond, a brook or the sea).
func landing_ok(i: int, j: int) -> bool:
	if not river_map():
		return false
	var dir := g.terrain.near_water(i, j, 1, 1)
	if dir == Vector2i.ZERO:
		return false
	var x := i + dir.x + 0.5
	var z := j + dir.y + 0.5
	return Terrain.river_dist(x, z) < 0.25 and z < Terrain.SEA_Z - 1.5

## Agents: where a woodcutter of the camp `b` takes logs that would go to the store `drop`: to a Log Landing, when
## one lies clearly nearer, has room, a raft from there would bring them nearer the stores, and the stores are not
## short of logs. Otherwise where they always went.
func landing_for(b: Game.Bld, r: String, drop: Game.Bld) -> Game.Bld:
	if r != "kayu" or b == null or _landings.is_empty() or not on() or not D.B[b.id].get("fell", false):
		return drop
	var l: Game.Bld = _camp(b)[0]
	if l == null or not g.blds.has(l) or float(g.res["kayu"]) < KEEP_LOGS or g.stock_of(l, "kayu") > LANDING_ROOM - 10.0 + 0.01:
		return drop
	return l

func _camp(b: Game.Bld) -> Array:
	if _camps.has(b.uid):
		return _camps[b.uid]
	var out: Array = [null, 1.0]
	if on() and b.drop != null and b.trip > 2.0:
		var best := b.trip * 0.7 - 1.0
		var from := g.door(b)
		if b.tree.x >= 0 and not g.woods.at_hand(b, b.tree):   # the trees are a long way off: the loads come from there
			from = Vector2(b.tree.x + 0.5, b.tree.y + 0.5)
		for l in _landings:
			if not g.blds.has(l) or not plan(l).get("ok", false):
				continue
			var tt := g.path_time(from, g.door(l))
			if tt < best:
				best = tt
				out = [l, clampf(tt / b.trip, 0.15, 1.0)]
	_camps[b.uid] = out
	return out

## Where the player's own sampan is (Boating: at its berth, or out on the water with them), or INF. `out`: only
## while somebody is out in it.
func rowboat(out := false) -> Vector2:
	var tree = g.agents.get_tree() if g.agents.is_inside_tree() else null
	var main: Node = tree.current_scene if tree != null else null
	if main == null or not ("walk" in main):
		return Vector2.INF
	var wk = main.get("walk")
	return wk.boat.pos if wk != null and wk.boat != null and (wk.boat.on or not out) else Vector2.INF

## Logs lying at the Log Landings just now (for the checks).
func logs_waiting() -> float:
	var n := 0.0
	for l in _landings:
		n += g.stock_of(l, "kayu")
	return n

## Where a raft from this landing goes: {ok, route (points on the water, from the landing down), moor (the water
## there), land (the bank beside it), store}. Looked for once, until the kampung's ways change.
func plan(l: Game.Bld) -> Dictionary:
	if not _plans.has(l.uid):
		_plans[l.uid] = _plan(l.i, l.j, g.door(l), l)
	return _plans[l.uid]

## ... from a landing on the tile (i, j) whose door is at `door` (`l`: the landing itself, if it stands).
func _plan(i: int, j: int, door: Vector2, l: Game.Bld = null) -> Dictionary:
	var out := {"ok": false}
	var dir := g.terrain.near_water(i, j, 1, 1)
	var home := g.find("istana")
	if dir == Vector2i.ZERO or home == null:
		return out
	var n := Terrain.N
	var start := Vector2i(i + dir.x, j + dir.y)
	# water a raft keeps out of: under a landing's pier, at a jetty, round a rock
	var shut := {}
	for b in g.blds:
		if b != l and (b.id in Solid.ON_WATER or b.id in Solid.DECKS or b.id == LANDING):
			for jj in range(int(b.cut.position.y), int(b.cut.end.y)):
				for ii in range(int(b.cut.position.x), int(b.cut.end.x)):
					shut[Vector2i(ii, jj)] = true
	for t: Vector2i in g.terrain.ferry:
		if g.terrain.ferry[t] == 2:
			shut[t] = true
	for sn: Vector3 in g.terrain.snags:
		var rr := sn.z + 0.45
		for jj in range(int(floor(sn.y - rr)), int(floor(sn.y + rr)) + 1):
			for ii in range(int(floor(sn.x - rr)), int(floor(sn.x + rr)) + 1):
				if Vector2(ii + 0.5, jj + 0.5).distance_to(Vector2(sn.x, sn.y)) < rr:
					shut[Vector2i(ii, jj)] = true
	shut.erase(start)
	var open := func(t: Vector2i) -> bool:
		return t.x >= 0 and t.x < n and t.y >= 0 and g.terrain.tile(t.x, t.y) == Terrain.WATER and not shut.has(t)
	var edge := func(t: Vector2i) -> float:   # (rather down the middle of the channel than along its bank)
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0)]:
			if g.terrain.tile(t.x + d.x, t.y + d.y) != Terrain.WATER:
				return 0.8
		return 0.0
	# row by row down the river: a step is never taken upstream (z only grows)
	var cost := {start: 0.0}
	var prev := {}
	var last := mini(n - 1, int(Terrain.SEA_Z) - 1)
	var row: Array[Vector2i] = [start]
	var reached: Array[Vector2i] = []
	for jj in range(start.y, last + 1):
		# sideways within the row
		for pass_ in 2:
			var xs: Array = []
			for t in row:
				xs.append(t.x)
			xs.sort()
			if pass_ == 1:
				xs.reverse()
			var sd := 1 if pass_ == 0 else -1
			var k := 0
			while k < xs.size():
				var t := Vector2i(int(xs[k]), jj)
				var t2 := Vector2i(t.x + sd, jj)
				if open.call(t2):
					var c: float = float(cost[t]) + 1.3 + float(edge.call(t2))
					if not cost.has(t2) or c < float(cost[t2]) - 0.001:
						if not cost.has(t2):
							row.append(t2)
							xs.insert(k + 1, t2.x)
						cost[t2] = c
						prev[t2] = t
				k += 1
		reached.append_array(row)
		if jj == last:
			break
		var nxt: Array[Vector2i] = []
		for t in row:
			for di in [0, -1, 1]:
				var t2 := Vector2i(t.x + di, jj + 1)
				if not open.call(t2):
					continue
				if di != 0 and not (open.call(Vector2i(t.x + di, jj)) and open.call(Vector2i(t.x, jj + 1))):
					continue   # (no cutting a corner of the bank)
				var c: float = float(cost[t]) + (1.0 if di == 0 else 1.45) + float(edge.call(t2))
				if not cost.has(t2) or c < float(cost[t2]) - 0.001:
					if not cost.has(t2):
						nxt.append(t2)
					cost[t2] = c
					prev[t2] = t
		if nxt.is_empty():
			break
		row = nxt
	# the bank nearest the stores: a water tile with free ground beside it
	var stores: Array[Game.Bld] = [home]
	for b in g.blds:
		if b.id == "gudang":
			stores.append(b)
	var cands: Array = []   # [as the crow flies, water tile, land tile, store]
	for t in reached:
		if t.y - start.y < MOOR_MIN:
			continue
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0)]:
			var ld := t + d
			if ld.x < 0 or ld.x >= n or g.terrain.tile(ld.x, ld.y) == Terrain.WATER or g.occ.has(ld) or g.grid.is_point_solid(ld) or g.terrain.ferry.has(ld):
				continue
			var at := Vector2(ld.x + 0.5, ld.y + 0.5)
			for sb in stores:
				cands.append([at.distance_to(g.door(sb)), t, ld, sb])
	if cands.is_empty():
		return out
	cands.sort_custom(func(a: Array, c: Array) -> bool: return float(a[0]) < float(c[0]))
	var best: Array = []
	var bt := 1e9
	for k in mini(cands.size(), 5):
		var e: Array = cands[k]
		var ld: Vector2i = e[2]
		var tt := g.path_time(Vector2(ld.x + 0.5, ld.y + 0.5), g.door(e[3]))
		if tt < bt:
			bt = tt
			best = e
	var near_store := g.drop_for(door, "kayu")
	var from_here := g.path_time(door, g.door(near_store)) if near_store != null else 0.0
	if best.is_empty() or bt + 3.0 > from_here * 0.75:
		return out   # (a raft would not bring the logs much nearer)
	var tiles: Array[Vector2i] = []
	var cur: Vector2i = best[1]
	while true:
		tiles.append(cur)
		if not prev.has(cur):
			break
		cur = prev[cur]
	tiles.reverse()
	var pts := PackedVector2Array()
	for t in tiles:
		pts.append(Vector2(t.x + 0.5, t.y + 0.5))
	var w: Vector2i = best[1]
	var ld2: Vector2i = best[2]
	out["route"] = _downstream(Sledge._round(pts))
	out["moor"] = Vector2(w.x + 0.5, w.y + 0.5)
	out["land"] = Vector2(ld2.x + 0.5, ld2.y + 0.5)
	out["store"] = best[3]
	out["walk"] = bt
	out["ok"] = pts.size() >= 2
	return out

## The same way with no point upstream of the one before it (rounding the corners must not make one).
static func _downstream(pts: PackedVector2Array) -> PackedVector2Array:
	for k in range(1, pts.size()):
		if pts[k].y < pts[k - 1].y:
			pts[k] = Vector2(pts[k].x, pts[k - 1].y)
	return pts

## The landings there are, the logs stacked at each, and a raft for every thirty of them.
func _sync_rafts() -> void:
	var was := _landings.size()
	var same := true
	var k0 := 0
	_landings.clear()
	if on():
		for b in g.blds:
			if b.id == LANDING and b.node != null and not g.works.is_site(b):
				same = same and k0 < _was.size() and _was[k0] == b.uid
				k0 += 1
				_landings.append(b)
				show_stack(b)
	if not same or was != _landings.size():   # (the woodcutters look again for where their logs go)
		_camps.clear()
		_was.clear()
		for b in _landings:
			_was.append(b.uid)
	if _landings.is_empty():
		return
	_trickle -= 1.0
	for l in _landings:
		var have := g.stock_of(l, "kayu")
		if have <= 0.0:
			continue
		var pl := plan(l)
		if not pl.get("ok", false):
			# no raft can go from here any more (the stores were moved, the river is shut): the logs are carried in on foot, a few at a time
			if _trickle <= 0.0 and g.cap - float(g.res["kayu"]) >= 10.0:
				_trickle = 20.0
				g.deliver(l, "kayu", g.stock_take(l, "kayu", 10.0), l.center() + Vector3(0, 1, 0))
			continue
		if have < LogRaft.LOGS - 0.01 or rafts.size() >= MAX_RAFTS or g.phase() != "work" or g.cap - float(g.res["kayu"]) < LogRaft.LOGS:
			continue
		var busy := false
		for f in rafts:
			busy = busy or (f.landing == l and f.state <= LogRaft.PUSH)
		if busy:
			continue
		var who := _raftsman(l)
		if who == null:
			continue
		var f := LogRaft.new(self, l, who, pl)
		add_child(f)
		rafts.append(f)
		rafts_sent += 1

## A woodcutter with free hands near the landing: whoever has just laid down the last of the thirty, as a rule.
func _raftsman(l: Game.Bld) -> Agents.Unit:
	var best: Agents.Unit = null
	var bd := 14.0
	var at := g.door(l)
	for u in g.agents.folk:
		if u.work == null or u.work.id != "balak" or u.director != null or u.led or u.ill > 0.0 or u.age != 1 or not u.node.visible or u.loot > 0.0:
			continue
		if not (u.state in ["idle", "to_work", "work", "to_tree"]) or g.agents.on_holiday(u):
			continue
		var d = u.pos.distance_to(at)
		if d < bd:
			bd = d
			best = u
	return best

## The logs that lie at a landing, as they are seen.
func show_stack(l: Game.Bld) -> void:
	if Agents.HEADLESS or l.node == null or not is_instance_valid(l.node):
		return
	var mi: MeshInstance3D = l.node.get_node_or_null("LogStack")
	if mi == null:
		mi = MeshInstance3D.new()
		mi.name = "LogStack"
		mi.position = Vector3(0.5, 0.012, 0.36)
		l.node.add_child(mi)
	var k := clampi(int(ceilf(g.stock_of(l, "kayu") / 5.0 - 0.02)), 0, 8)
	if int(mi.get_meta("k", -1)) != k:
		mi.set_meta("k", k)
		mi.visible = k > 0
		if k > 0:
			mi.mesh = ModelsMoving.landing_logs(k)

# ---------- what the cards say ----------

## Game.info_rows: what the sledge of a Livestock Pen is doing, and what lies at a Log Landing.
func rows(b: Game.Bld) -> Array:
	var out: Array = []
	if not on():
		return out
	if b.id == "kandang":
		var mine: Sledge = null
		for s in sledges:
			if s.pen == b:
				mine = s
		if mine == null:
			if b.lvl < SLEDGE_LEVEL:
				out.append(g._row("upgrade", L.t("mv_sledge_at2"), "", "tip_sledge_at2"))
			elif sledges.size() >= MAX_SLEDGES:
				out.append(g._row("cart", L.t("mv_sledge_none"), "", "tip_sledge"))
		elif mine.state in [Sledge.OUT, Sledge.LOAD] and mine.r != "":
			out.append(g._row(mine.r, L.t("mv_sledge_out", [L.t(mine.r)]), "good", "tip_sledge"))
		elif mine.state in [Sledge.HAUL, Sledge.UNLOAD] and mine.r != "":
			out.append(g._row(mine.r, L.t("mv_sledge_in", [L.t(mine.r)]), "good", "tip_sledge"))
		else:
			out.append(g._row("cart", L.t("mv_sledge_rest"), "", "tip_sledge"))
	elif b.id == LANDING:
		out.append(g._row("kayu", "%d/%d" % [int(g.stock_of(b, "kayu")), int(LogRaft.LOGS)], "", "tip_stack"))
		var under_way := false
		for f in rafts:
			under_way = under_way or f.landing == b
		if under_way:
			out.append(g._row("trade", L.t("mv_raft_way"), "good", "tip_raft"))
		elif not plan(b).get("ok", false):
			out.append(g._row("trade", L.t("mv_no_raft"), "", "tip_no_raft"))
	return out

# ---------- the automatic player ----------

## Demo.bot (its own kampung only): a Log Landing where it is worth one, as a careful player would put it: on the
## river bank near a Lumber Camp whose walk to the stores is long, where a raft brings the logs clearly nearer.
func bot_landing() -> bool:
	if not on() or not river_map() or g.count(LANDING) > 0 or g.works.pending(LANDING) > 0 or g.can_build(LANDING) != "":
		return false
	var cands: Array = []
	for b in g.blds:
		if not D.B[b.id].get("fell", false) or b.drop == null or b.trip < 9.0:
			continue
		var at := g.door(b)
		for jj in range(maxi(0, int(at.y) - 9), mini(Terrain.N, int(at.y) + 10)):
			for ii in range(maxi(0, int(at.x) - 9), mini(Terrain.N, int(at.x) + 10)):
				var d := Vector2(ii + 0.5, jj + 0.5).distance_to(at)
				if d < 9.0 and landing_ok(ii, jj) and g.can_place(LANDING, ii, jj) == "":
					cands.append([d, ii, jj, b])
	cands.sort_custom(func(a: Array, c: Array) -> bool: return float(a[0]) < float(c[0]))
	for k in mini(cands.size(), 4):
		var e: Array = cands[k]
		var camp: Game.Bld = e[3]
		var door := Vector2(int(e[1]) + 0.5, int(e[2]) + 0.5)
		if g.path_time(g.door(camp), door) < camp.trip * 0.6 and _plan(int(e[1]), int(e[2]), door).get("ok", false):
			return g.place(LANDING, int(e[1]), int(e[2])) != null
	return false
