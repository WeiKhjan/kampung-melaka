class_name Works
extends RefCounted
## Building work: what the player places or raises does not stand at once. Villagers carry the materials from the nearest
## store to the site, load by load, then one of them builds for three seconds, and only then the building (or its next
## level) is there.
##
## A new building is not in Game.blds until it is finished: it only holds its tiles (Game.occ), so nothing in the rules has
## to know about it. An upgrade leaves the building at its old level, at work, until it is done.
## The villagers are borrowed the way a festival borrows them (Agents.Unit.director); nobody else moves or poses them then.

const LOAD := 60.0          # units of the cost to one trip (gold is wages: it is not carried)
const MOST := 4             # trips at the most
const CREW := 2             # carriers at a time
const BUILD := 3.0          # seconds of building
const PACE := 1.3          # carriers step out a little...
const HURRY := 1.9          # ...and more over a long way
const TARGET := 20.0        # seconds a site should take at the most (the plan; people who come from afar add a little)
const RUN := 2.2            # whoever is called from further away than NEAR seconds comes running
const NEAR := 4.0
const ROUSE := 4.0          # nobody up: after this somebody gets out of bed
const PATIENCE := 20.0      # after this anybody is called, whatever they are doing
const ALONE := 30.0         # and if there is nobody at all, it gets done by itself

class Hand:
	var u: Agents.Unit
	var phase := ""         # fetch, lift, bring, drop, come, build, admire
	var r := ""             # what they carry
	var next := ""          # what they have come for
	var t := 0.0            # seconds in this phase
	var run := false
	var most := 60.0        # a walk that takes longer than this is over (nobody gets lost)

class Job:
	var b: Game.Bld
	var up := false         # raising a building that stands
	var loads: Array = []   # the goods of each trip
	var paid := {}          # what was taken for it, where that is not the listed cost (beams for logs, Ways.bill): what is carried, and what comes back
	var done := 0           # trips delivered
	var crew: Array[Hand] = []
	var wait := 0.0         # seconds without anybody at it since the last delivery
	var age := 0.0
	var pace := PACE
	var built := 0.0        # seconds of building done
	var prop: Node3D        # what is to be seen of it
	var look := ""

var g: Game
var jobs: Array[Job] = []
var _after: Array[Hand] = []   # finished: a last look at the work, then back to their day
var times: Array = []          # for the checks: [what, seconds, trips]

func _init(game: Game) -> void:
	g = game

# ---------- what the rest of the game asks ----------

## Is this a building that has to be built? (Paths, fences, lamps, trees and the other ornaments are simply put down.)
static func takes(id: String) -> bool:
	return not D.paints(id) and not D.is_decor(id) and D.B[id]["cat"] != "decor"

func job_of(b: Game.Bld) -> Job:
	for j in jobs:
		if j.b == b:
			return j
	return null

## A new building that is not finished yet.
func is_site(b: Game.Bld) -> bool:
	var j := job_of(b)
	return j != null and not j.up

func busy(b: Game.Bld) -> bool:
	return job_of(b) != null

## Unfinished new buildings of a kind.
func pending(id: String) -> int:
	var n := 0
	for j in jobs:
		if not j.up and j.b.id == id:
			n += 1
	return n

## Beds that are on the way (for the automatic player: it would go on ordering houses).
func beds() -> int:
	var n := 0
	for j in jobs:
		if D.B[j.b.id].has("pop"):
			var p: Array = D.B[j.b.id]["pop"]
			n += int(p[j.b.lvl + 1]) - int(p[j.b.lvl]) if j.up else int(p[1])
	return n

## "carry", "build" or "wait" (nobody has come yet).
func state(b: Game.Bld) -> String:
	var j := job_of(b)
	if j == null:
		return ""
	if j.done >= j.loads.size():
		return "build"
	return "carry" if not j.crew.is_empty() else "wait"

## Everybody who is at it just now (for the camera of the checks).
func crew() -> Array[Agents.Unit]:
	var out: Array[Agents.Unit] = []
	for j in jobs:
		for h in j.crew:
			out.append(h.u)
	for h in _after:
		out.append(h.u)
	return out

## The rows of the building's panel: the work, then the materials as delivered / needed.
func rows(b: Game.Bld) -> Array:
	var j := job_of(b)
	if j == null:
		return []
	var st := state(b)
	var out: Array = [g._row("build", L.t("site_" + st), "good" if st == "build" else "", "tip_site")]
	var seen: Array = []
	for r: String in j.loads:
		if r in seen:
			continue
		seen.append(r)
		var n := j.loads.slice(0, j.done).count(r)
		var all := j.loads.count(r)
		out.append(g._row(r, "%d/%d" % [n, all], "good" if n >= all else "", "tip_site"))
	return out

# ---------- beginning, giving up, saving ----------

func begin(b: Game.Bld, up := false, paid := {}) -> Job:
	var j := Job.new()
	j.b = b
	j.up = up
	if paid != D.cost(b.id, b.lvl if up else 0):
		j.paid = paid
	jobs.append(j)
	_plan(j)
	_show(j)
	return j

## Trips and pace: about one trip per LOAD of materials, fewer when the way is long.
func _plan(j: Job) -> void:
	var cost := _cost(j)
	var goods: Array = []
	var sum := 0.0
	for r: String in cost:
		if r != "emas" and float(cost[r]) > 0.0:
			goods.append(r)
			sum += float(cost[r])
	if goods.is_empty():
		goods = ["emas"]
	goods.sort_custom(func(a: String, c: String) -> bool: return float(cost.get(a, 0.0)) > float(cost.get(c, 0.0)))
	var n := clampi(int(ceil(sum / LOAD)), 1, MOST)
	var way := g.path_time(_store(j.b, goods[0]), g.door(j.b)) / Agents.EASE
	while n > CREW and _secs(way, n, PACE) > TARGET:
		n -= 1
	j.pace = clampf(way * _legs(n) / maxf(TARGET - _secs(0.0, n, 1.0), 1.0), PACE, HURRY)
	# every kind of goods gets a trip if there are enough of them; the rest go to whatever there is most of
	var given := {}
	for k in n:
		var best: String = goods[mini(k, goods.size() - 1)]
		if k >= goods.size():
			for r: String in goods:
				if float(cost[r]) / (float(given[r]) + 1.0) > float(cost[best]) / (float(given[best]) + 1.0):
					best = r
		given[best] = int(given.get(best, 0)) + 1
	for r: String in goods:   # timber first
		for k in int(given.get(r, 0)):
			if r == "kayu" or r == "tarah":
				j.loads.push_front(r)
			else:
				j.loads.append(r)

static func _legs(n: int) -> float:
	return 2.0 * ceilf(float(n) / CREW) - 1.0

static func _secs(way: float, n: int, pace: float) -> float:
	return 4.0 + way * _legs(n) / pace + 1.3 * ceilf(float(n) / CREW) + BUILD

## Where goods for the work are fetched: at the door of the nearest store. For work on the store itself, at another one if it is
## near, or else where such goods are made (the lumber camp, a rice field), or whatever stands a little way off: somebody
## must be seen to bring them.
func _store(b: Game.Bld, r: String) -> Vector2:
	var at := g.door(b)
	if not D.is_store(b.id):
		var o := g.drop_for(at, r if r != "emas" else "padi")
		return g.door(o) if o != null else at
	var best := at
	var bs := 1e9
	for o in g.blds:
		if o == b or not takes(o.id):
			continue
		var d := g.door(o).distance_to(at)
		var s := d + (0.0 if D.is_store(o.id) else (2.0 if g.out_res(o) == r else 14.0)) + (8.0 if d < 3.0 else 0.0)
		if s < bs:
			bs = s
			best = g.door(o)
	return best

## What was taken out of the stores for this work.
static func _cost(j: Job) -> Dictionary:
	return j.paid if not j.paid.is_empty() else D.cost(j.b.id, j.b.lvl if j.up else 0)

## The first load that nobody has brought or is bringing.
func _next(j: Job, but: Hand = null) -> String:
	var with := j.done
	for h in j.crew:
		if h != but and h.phase in ["fetch", "lift", "bring"]:
			with += 1
	return j.loads[mini(with, j.loads.size() - 1)]

## An unfinished building is taken away: everything it cost comes back (also over the limit of the stores).
func cancel(b: Game.Bld) -> void:
	var j := job_of(b)
	if j == null:
		return
	var cost := _cost(j)
	for r: String in cost:
		g.res[r] = float(g.res[r]) + float(cost[r])
		g.floater.emit(b.center() + Vector3(randf_range(-0.6, 0.6), 0.9, randf_range(-0.6, 0.6)), "+%d" % int(cost[r]), r)
	_drop(j)
	if not j.up:
		g._unseat(b)
		g._rejoin(b)

func _drop(j: Job) -> void:
	for h in j.crew:
		_release(h)
	j.crew.clear()
	if j.prop != null:
		j.prop.queue_free()
		j.prop = null
	jobs.erase(j)

func clear() -> void:
	for h in _after:
		_release(h)
	_after.clear()
	for j: Job in jobs.duplicate():
		_drop(j)
		if not j.up:
			g._unseat(j.b)

## The building has been moved or turned while it is being raised.
func moved(b: Game.Bld) -> void:
	var j := job_of(b)
	if j == null:
		return
	j.look = ""
	_show(j)
	for h in j.crew:
		if h.phase == "bring":
			_go(h, _spot(j, "stack"), j.pace)
		elif h.phase == "come" or h.phase == "build":
			h.phase = "come"
			_go(h, _spot(j, "build"), j.pace)

func to_save() -> Array:
	var out: Array = []
	for j in jobs:
		var e: Array = [j.up, j.b.id, j.b.i, j.b.j, j.b.variant & 15, j.b.turn, j.loads, j.done]
		if not j.paid.is_empty():
			e.append(j.paid)   # (only where beams were given for logs: every other save is as it always was)
		out.append(e)
	return out

## After the buildings of the save stand (Game.load_game).
func load_from(l, moved_land: bool) -> void:
	if typeof(l) != TYPE_ARRAY:
		return
	for e in l:
		if typeof(e) != TYPE_ARRAY or e.size() < 8 or not D.B.has(e[1]):
			continue
		var b: Game.Bld = null
		var at := Vector2i(int(e[2]), int(e[3]))
		if e[0]:
			for o in g.blds:
				if o.id == e[1] and o.i == at.x and o.j == at.y:
					b = o
		elif not moved_land and g.can_place(e[1], at.x, at.y, null, int(e[5]) % 4) == "":
			b = Game.Bld.new()
			b.uid = g.next_uid
			g.next_uid += 1
			b.id = e[1]
			b.i = at.x
			b.j = at.y
			b.variant = int(e[4])
			b.turn = int(e[5]) % 4
			g._seat(b)
		var paid := {}
		if e.size() > 8 and typeof(e[8]) == TYPE_DICTIONARY:
			for r: String in e[8]:
				if D.RES.has(r) and float(e[8][r]) > 0.0:
					paid[r] = int(e[8][r])
		if b == null or busy(b):   # no place for it any more: the materials go back
			var cost: Dictionary = paid if not paid.is_empty() else D.cost(e[1], 0)
			for r: String in cost if not e[0] else {}:
				g.res[r] = float(g.res[r]) + float(cost[r])
			continue
		var j := begin(b, e[0], paid if not paid.is_empty() else D.cost(b.id, b.lvl if e[0] else 0))
		var goods: Array = []
		for r in e[6]:
			if D.RES.has(r):
				goods.append(r)
		if not goods.is_empty():
			j.loads = goods
		j.done = clampi(int(e[7]), 0, j.loads.size())
		j.look = ""
		_show(j)

# ---------- step by step ----------

## One step of all the work; called by Game right after the villagers' own.
func tick(dt: float) -> void:
	for h: Hand in _after.duplicate():
		if not _ours(h):
			_after.erase(h)
			continue
		h.t += dt
		h.u.anim = "wipe_brow"
		_pose(h, dt)
		if h.t > 2.2:
			_after.erase(h)
			_release(h)
	for j: Job in jobs.duplicate():
		_job(j, dt)

func _ours(h: Hand) -> bool:
	return not h.u.gone and is_instance_valid(h.u.node) and h.u.director == self

func _job(j: Job, dt: float) -> void:
	j.age += dt
	for h: Hand in j.crew.duplicate():
		if not _ours(h) or h.u.ill > 0.0:
			if _ours(h):
				_release(h)
			j.crew.erase(h)
			continue
		_hand(j, h, dt)
		if not jobs.has(j):
			return   # that was the last stroke
	if j.crew.is_empty():
		j.wait += dt
	# whoever is still needed: carriers for the loads that nobody has yet, then a builder
	var open := j.loads.size() - j.done - j.crew.size()
	if open > 0 and j.crew.size() < CREW and (j.crew.is_empty() or j.crew[0].t > 0.7 or j.crew[0].phase != "fetch"):
		var u := _pick(j, _store(j.b, _next(j)))
		if u != null:
			_fetch(j, _call(j, u))
	elif j.done >= j.loads.size() and j.crew.is_empty():
		var u := _pick(j, g.door(j.b))
		if u != null:
			_come(j, _call(j, u))
	if j.crew.is_empty() and j.wait > ALONE:
		j.done = j.loads.size()
		_work(j, dt)

## The villager to send: somebody free before somebody at work, whoever is near before whoever is far. At night they are asleep:
## then one gets up. Never children, guards, the sick, or anybody a feast or the player has.
func _pick(j: Job, at: Vector2) -> Agents.Unit:
	var a := g.agents
	var away := 0          # workers who have left their posts for this: never too many at once
	for q in jobs:
		for h in q.crew:
			if h.u.work != null and not a.off_hours:
				away += 1
	var any := j.wait > PATIENCE
	var spare := away < maxi(2, int(g.pop * 0.25)) or any
	var best: Agents.Unit = null
	var bs := 1e9
	for u in a.folk:
		if u.director != null or u.ride != null or u.ill > 0.0 or u.led or u.gone or (a.starred == u and u.state == "led"):   # (ride: in the landing boat, or waiting for it)
			continue
		var s := u.pos.distance_to(at)
		if u.state in ["haul", "pickup"] or u.loot > 0.0:
			if not any:
				continue
			s += 40.0
		elif u.state in ["sleep", "home", "dusk", "enter"]:
			if j.age < ROUSE and not any:
				continue
			s += 20.0
		elif a._at_leisure(u):
			s += 6.0 if u.visit != null else 0.0
		elif spare:
			s += 12.0
			if u.work != null and u.work.id == "balak":
				s += 14.0   # (whoever fells the wood is the last to be asked: everything waits for wood)
		else:
			continue
		if s < bs:
			bs = s
			best = u
	return best

func _call(j: Job, u: Agents.Unit) -> Hand:
	var h := Hand.new()
	h.u = u
	u.director = self
	g.agents._held(u)   # (their load goes to the stores, their seat is free, whoever is asleep steps out of the door)
	u.lift = 0.0   # stand: down from the floor they were called away from
	u.state = "led"
	u.seat = ""
	u.hold = ""
	u.cargo = ""
	j.crew.append(h)
	return h

func _release(h: Hand) -> void:
	var u := h.u
	if u.director != self:
		return
	u.cargo = ""
	u.loot = 0.0
	u.state = "idle"
	u.director = null   # (Agents._held puts them back into their day)

func _go(h: Hand, to: Vector2, pace: float) -> void:
	var u := h.u
	u.speed = D.WALK * pace
	var a := g.agents._tile(to)
	if g.grid.is_point_solid(a):
		g.agents.go(u, g.door(g.occ[a]) if g.occ.has(a) else to)
		u.path.append(to)
	else:
		g.agents.go(u, to)
	h.t = 0.0
	var way := g.path_time(u.pos, to)
	h.run = h.r == "" and way > NEAR   # (never with a load, or having brought one)
	if h.run:
		u.speed = D.WALK * RUN
	h.most = 12.0 + 3.0 * way / pace

func _fetch(j: Job, h: Hand) -> void:
	h.next = _next(j, h)
	h.phase = "fetch"
	_go(h, _store(j.b, h.next) + Vector2(randf_range(-0.22, 0.22), randf_range(0.0, 0.2)), j.pace)

func _come(j: Job, h: Hand) -> void:
	h.phase = "come"
	_go(h, _spot(j, "build"), j.pace)

func _hand(j: Job, h: Hand, dt: float) -> void:
	var u := h.u
	h.t += dt
	match h.phase:
		"fetch":
			u.state = "led"
			u.anim = "run" if h.run else "walk"
			if g.agents.step(u, dt) or h.t > h.most:
				h.phase = "lift"
				h.t = 0.0
				h.r = h.next
		"lift":
			_loaded(h)
			u.anim = "lift_up"
			if h.t > 0.45:
				h.phase = "bring"
				_go(h, _spot(j, "stack"), j.pace)
		"bring":
			_loaded(h)
			u.anim = u.bear
			if g.agents.step(u, dt) or h.t > h.most:
				h.phase = "drop"
				h.t = 0.0
				u.vel = 0.0
				j.wait = 0.0
				j.done = mini(j.done + 1, j.loads.size())
				_show(j)
				g.sound.emit("sack_drop" if h.r != "kayu" and h.r != "tarah" else "pound", Vector3(u.pos.x, 0.2, u.pos.y))
		"drop":
			u.state = "led"
			u.cargo = ""
			u.anim = "set_down"
			g.agents._face(u, _stack_at(j) - u.pos, dt)
			if h.t > 0.55:
				if j.done >= j.loads.size():
					_come(j, h)
				elif j.loads.size() - j.done > j.crew.size() - 1:
					_fetch(j, h)
				else:   # the others bring the rest
					j.crew.erase(h)
					_release(h)
		"come":
			u.state = "led"
			u.anim = "run" if h.run else "walk"
			if g.agents.step(u, dt) or h.t > h.most:
				h.phase = "build"
				h.t = 0.0
				u.at = 0.0
				u.vel = 0.0
		"build":
			u.state = "led"
			u.anim = "build_post"
			g.agents._face(u, Vector2(0.6, 1.0), dt)
			_pose(h, dt)
			_work(j, dt)
			return
	_pose(h, dt)

func _pose(h: Hand, dt: float) -> void:
	g.agents._animate(h.u, dt)

## Goods in the arms, on the head, on a pole or on the shoulder, as each is used to.
func _loaded(h: Hand) -> void:
	var u := h.u
	u.state = "haul"
	u.cargo = h.r
	if u.pack == "":
		u.pack = Cargo.pack(Cargo.look(h.r), Cargo.way(Cargo.look(h.r), u.fem, u.serial), 1)
		u.pack_own = false
	u.bear = Cargo.bear(u.pack)

func _work(j: Job, dt: float) -> void:
	j.built += dt
	if j.built < BUILD:
		_show(j)
		return
	for h in j.crew:
		h.t = 0.0
		h.phase = "admire"
		_after.append(h)
	j.crew.clear()
	var b := j.b
	times.append([("%s to %d" % [b.id, b.lvl + 1]) if j.up else b.id, snappedf(j.age, 0.1), j.loads.size()])
	_drop(j)
	if j.up:
		g._raise(b)
	else:
		g._stand(b, false)
	g.finished.emit(b)

# ---------- places and looks ----------

## The spot before the door, the way out of it, and the way along the wall (to the left as the camera sees a front door).
func _front(j: Job) -> Array:
	var b := j.b
	var dr := g.door(b)
	var near := Vector2(clampf(dr.x, b.i, b.i + b.w()), clampf(dr.y, b.j, b.j + b.d()))
	var n := dr - near
	n = Vector2(signf(n.x), 0.0) if absf(n.x) > absf(n.y) else Vector2(0.0, signf(n.y))
	if n == Vector2.ZERO:
		n = Vector2(0, 1)
	return [near, n, Vector2(-1, 0) if n.x == 0.0 else Vector2(0, -1)]

func _ok(p: Vector2) -> bool:
	var t := Vector2i(int(floor(p.x)), int(floor(p.y)))
	return g.terrain.walkable(t.x, t.y) and not g.is_solid(t)

## Where people stand: "stack" to set down a load, "build" to work.
func _spot(j: Job, what: String) -> Vector2:
	var f := _front(j)
	var at: Vector2 = f[0] + f[1] * 0.42
	var side: Vector2 = f[2]
	var p := at + side * (0.36 if j.up else 0.3) if what == "stack" else at - side * 0.42
	if what == "stack":
		p += Vector2(randf_range(-0.1, 0.1), randf_range(-0.05, 0.1))
	return p if _ok(p) else at

## Where the materials pile up: on the site itself, or beside the door of a building that is being raised.
func _stack_at(j: Job) -> Vector2:
	var f := _front(j)
	var half := (j.b.w() if f[1].x == 0.0 else j.b.d()) * 0.5
	if not j.up:
		return f[0] - f[1] * 0.3 + f[2] * clampf(half - 0.45, 0.12, 0.6)
	var p: Vector2 = f[0] + f[1] * 0.16 + f[2] * 0.62
	return p if _ok(p) else f[0] + f[1] * 0.16

## Rebuild what is to be seen of the work when it has got further.
func _show(j: Job) -> void:
	if Agents.HEADLESS:
		return
	var b := j.b
	var stage := int(j.built / BUILD * 3.0) + 1 if j.built > 0.0 else 0
	var key := "%d %d" % [j.done, stage]
	if key == j.look:
		return
	j.look = key
	if j.prop == null:
		j.prop = Node3D.new()
		g.add_child(j.prop)
	for c in j.prop.get_children():
		j.prop.remove_child(c)
		c.queue_free()
	var share := float(j.done) / maxf(1.0, j.loads.size())
	var f := _front(j)
	var n: Vector2 = f[1]
	if j.up:
		var top := 1.0
		if b.mesh != null and b.mesh.mesh != null:
			top = clampf(b.mesh.mesh.get_aabb().end.y * 0.72, 0.5, 1.9)
		var wall: Vector2 = f[0] - f[2] * 0.55
		if ModelsSite.scaffolds(b.id):
			_put(j, ModelsSite.scaffold(top, share, stage), Vector3(wall.x + n.x * 0.1, 0, wall.y + n.y * 0.1), atan2(n.x, n.y))
		# the site is fenced all the way round, with a way in where the door is and the scaffold stands
		var near: Vector2 = f[0]
		var along: float = near.x - b.i if n.x == 0.0 else near.y - b.j
		var lo: float = along - 0.28
		var hi: float = along + (1.0 if ModelsSite.scaffolds(b.id) else 0.28)
		var ln := float(b.w() if n.x == 0.0 else b.d())
		if hi > ln - 0.3 and lo > 0.75:   # the scaffold stands past the corner: the way in is at the door alone
			hi = along + 0.28
		var side := (0 if n.y < 0.0 else 2) if n.x == 0.0 else (1 if n.x > 0.0 else 3)
		if side >= 2:   # these two sides run the other way
			var t: float = lo
			lo = ln - hi
			hi = ln - t
		_put(j, ModelsSite.fence(b.w(), b.d(), side, clampf(lo, 0.0, ln), clampf(hi, 0.0, ln)), Vector3(b.i, 0, b.j), 0.0)
	else:
		var plan := b.plan()
		var o := b.center() - Basis(Vector3.UP, b.rot) * Vector3(plan.x * 0.5, 0, plan.y * 0.5)
		_put(j, ModelsSite.ground(plan), o, b.rot, false)
		_put(j, ModelsSite.frame(plan, b.id, share, stage), o, b.rot)
	var left := j.loads.slice(0, j.done)
	if stage > 0:   # it goes into the walls
		left = left.slice(0, int(ceil(left.size() * (1.0 - stage / 3.5))))
	if not left.is_empty():
		var p := _stack_at(j)
		_put(j, ModelsSite.stack(left), Vector3(p.x, 0.01, p.y), atan2(n.x, n.y))

func _put(j: Job, m: ArrayMesh, at: Vector3, rot: float, shadow := true) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = at
	mi.rotation.y = rot
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	j.prop.add_child(mi)
