class_name Rescue
extends RefCounted
## Who comes when the long rain does its worst (Hazard decides what happens; this file puts the people on the ground).
##
##   At a fire    the neighbours: one flinging pailfuls, a chain of three passing pails, one beating sparks out with a wet
##                sack, one running for more water. They slow the fire a little and no more.
##                the fire watch (a staffed bomba, wherever it stands): its men with the bamboo squirt and the thatch hook. They
##                are what puts it out before the roof is harmed. Their captain, the hero Tok Jaga, comes from wherever
##                he is and makes them faster.
##   In a flood   sampans fetch the people of the houses and workshops under water to the edge of it, and from there
##                they walk to the great hall (the palace yard if there is no hall, or the hall stands in the water),
##                where the neighbours have something warm for them. The fire watch brings a faster boat and banks the
##                door of a workshop with sacks, so that it can work on while the water stands.
##
## All of it is a Festival.Act, so people are borrowed and given back the way a feast does it.

const HAND := 0.03            # how much faster a fire goes out for each neighbour with a pail (six of them at most)
const TEAM := 2.0             # the same once the fire watch is at it (see team)
const MORE := 0.4             # ...and so much more of it for every level above the first: another squirt, another hook
const HERO_ALONE := 1.2       # and for its captain alone, where no watch reaches
const BAIL := 0.3             # tiles of reach the water loses at a workshop whose own people bail
const RUN := 2.4              # tiles a second at which the fire watch comes,
const RUN_MOST := 3.4         # ...and at most, when it has far to go
const THERE_IN := 15.0        # seconds: a way that would take them longer is run faster
const BANK := 32.0            # seconds for the fire watch to bank a workshop's door
const BOAT := [0.75, 1.5]     # tiles a second: the neighbours' sampan, the fire watch's
const FETCH_MAX := 6          # buildings whose people are fetched in one flood
const RELIEF := 6.0           # seconds of cheering and thanks once a fire is out, before everybody goes home
const TURNOUT := 0.5          # share of the kampung that comes running to a fire (beyond the first six: they are
const TURNOUT_MAX := 26       #   there for one another, and add nothing to how fast it is put out)
const LINE_STEP := 0.62       # tiles from hand to hand in the line of pails
const RALLY := ["shout", "wave_help", "point", "watch", "call_in", "watch", "shout", "point"]
const REACH_DRY := 0.5        # helpers at a landing stand where the water does not come
const SITE_ANIMS := ["sit_floor", "talk", "sit_floor", "listen", "eat", "sit_floor", "laugh", "sit_floor"]
const NEAR := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

static var _boat_mesh: ArrayMesh

static func team(lvl: int) -> float:
	return TEAM * (1.0 + MORE * (lvl - 1))

## How fast the men of a watch run for a way of so many seconds at a walk (Game.path_time, which knows the roads).
## Festival.send has whoever has far to go run the first part of the way half as fast again (Festival._part: 1.55).
static func haste(secs: float) -> float:
	return clampf(secs * D.WALK / FAR_RUN / THERE_IN, RUN, RUN_MOST)

const FAR_RUN := 1.4          # what that comes to over the whole of a long way

## How much faster the hero makes rescue work (0 without him).
static func hero(g: Game) -> float:
	return g.hero_bonus("jaga") if D.HEROES.has("jaga") else 0.0

static func hero_unit(g: Game) -> Agents.Unit:
	if g.agents == null or g.hero_lvl("jaga") <= 0:
		return null
	for u in g.agents.heroes:
		if u.hero == "jaga" and not u.gone:
			return u
	return null

static func sampan() -> ArrayMesh:
	if _boat_mesh == null:
		var b := MB.new()
		var st := []
		for k in 9:
			var t := k / 8.0
			var e := absf(t * 2.0 - 1.0)
			st.append([(t - 0.5) * 1.36, 0.165 * pow(maxf(0.0, 1.0 - pow(e, 2.6)), 0.7) + 0.01, -0.035 + 0.075 * e * e, 0.075 + 0.11 * pow(e, 2.6), 0.012 + 0.11 * pow(e, 3.0)])
		Models._hull(b, st, [[0.55, Color(0.5, 0.36, 0.23)], [0.8, Color(0.14, 0.4, 0.42)], [1.0, Color(0.8, 0.24, 0.14)]], Color(0.9, 0.7, 0.2), Color(0.62, 0.48, 0.32), 0.011)
		for z: float in [-0.34, 0.02, 0.36]:
			b.box(0.3, 0.014, 0.06, 0, 0.05, z, Models.WL, MB.WOOD)
		b.tube(PackedVector3Array([Vector3(0.07, 0.03, 0.52), Vector3(0.0, 0.03, 0.47), Vector3(-0.07, 0.03, 0.52), Vector3(0.0, 0.03, 0.57), Vector3(0.07, 0.03, 0.52)]), 0.008, Color(0.86, 0.76, 0.54), MB.COL, 4)
		_boat_mesh = b.build()
	return _boat_mesh

# ---------- at a fire ----------

## A scene whose people drop what they are doing: a fire does not wait for the evening.
class Urgent extends FestActs.Scene:
	func _fill() -> void:
		var later: Array = []
		for k: Dictionary in todo:
			var at := v.at(k["x"], k["z"])
			var best: Agents.Unit = null
			var bd := 16.0 if not k.get("all", false) else 60.0   # (the whole kampung: from however far)
			for u in f.g.agents.folk:
				if u.director != null or u.ill > 0.0 or u.gone or u.state in ["sleep", "ill_at", "ill_walk"]:
					continue
				var d = u.pos.distance_to(at) + (0.0 if u.node.visible else 4.0)
				if d < bd:
					bd = d
					best = u
			var p: Festival.Part = f._claim(best) if best != null else (f.cast("own", comms, at) if not k.get("all", false) else null)
			if p == null:
				if not k.get("all", false):
					later.append(k)   # (the first hands are waited for; the turnout is whoever can come)
				continue
			_seat(p, k)
			p.speed = 1.9
			parts.append(p)
			_got(p, k)
		todo = later
	func _got(_p: Festival.Part, _k: Dictionary) -> void:
		pass

## The neighbours and, when it answers, the fire watch.
class FireAct extends Urgent:
	var hz: Hazard
	var fire: Hazard.Fire
	var runner: Festival.Part
	var ends: Array[Vector2] = []
	var _end := 0
	var _hold := 0.0
	var team: Array[Festival.Part] = []
	var relieved := false
	func start(_snap: bool) -> void:
		mid = v.mid3()
		todo = marks.duplicate()
		_fill()
		_team()
	## How many of the kampung are on the scene (the fire watch not counted).
	func turnout() -> int:
		var n := 0
		for p in parts:
			if not team.has(p):
				n += 1
		return n
	## The fire is out: a cheer goes up, the men of the watch wipe their brows, and the people of the house thank
	## everybody who came.
	func relief() -> void:
		relieved = true
		runner = null
		for k in parts.size():
			var p := parts[k]
			p.next = []
			p.own_time = true
			p.off = k * 0.37
			if p.mode != Festival.AT:   # still on the way: they stop where they are and join in
				p.goal = p.u.pos
			if team.has(p):
				p.anim = "wipe_brow" if k % 2 == 0 else "cheer"
			elif p.u.home == fire.b or p.u.work == fire.b:
				p.anim = "bow_low"
				p.face = wrapf(v.rot, -PI, PI)   # (to the neighbours, with the house behind them)
			else:
				p.anim = ["cheer", "clap", "cheer", "wipe_brow", "clap"][k % 5]
	func _got(p: Festival.Part, k: Dictionary) -> void:
		if k.get("runner", false):
			runner = p
	## The fire watch's own men come from its door (and its captain from wherever he is).
	func _team() -> void:
		var g := f.g
		var z := v.d + 0.5
		if fire.watch != null:
			var from := g.door(fire.watch)
			var crew: Array = [[v.w * 0.5 + 0.55, z + 0.3, "squirt"], [v.w * 0.5 - 0.6, z + 0.12, "hook_pull"]]
			if fire.watch.lvl >= 2:
				crew.append([v.w * 0.5 - 0.05, z + 0.45, "squirt"])
			if fire.watch.lvl >= 3:
				crew.append([v.w + 0.3, z + 0.1, "hook_pull"])
			var walk := g.path_time(from, v.at(v.w * 0.5, z))
			var fast := Rescue.haste(walk) * (1.0 + 0.5 * Rescue.hero(g))
			fire.due = walk * D.WALK / fast + 1.5
			for k in crew.size():
				var e: Array = crew[k]
				var p := f.cast("@bomba", comms, from)
				if p == null:
					continue
				p.u.pos = from + Vector2(randf_range(-0.25, 0.25), randf_range(0.0, 0.3))
				g.agents._place(p.u)
				_seat(p, FestActs.m(e[0], e[1], FestActs.BACK, e[2], {"own": true, "off": k * 0.9, "walk": "run"}))
				p.speed = fast
				parts.append(p)
				team.append(p)
			var cart: FireCart = hz.carts.get(fire.watch)
			if cart != null:   # a long way: by cart, if one can get there
				cart.set_out(fire, self)
		var cap := Rescue.hero_unit(g)
		if cap != null and cap.director == null:
			var p := f._claim(cap)
			_seat(p, FestActs.m(v.w * 0.5 + 0.1, z + 1.0, FestActs.BACK, "command", {"own": true, "walk": "run"}))
			p.speed = Rescue.RUN
			parts.append(p)
			team.append(p)
	func tick(dt: float) -> void:
		super.tick(dt)
		if not relieved and runner != null and parts.has(runner) and runner.mode == Festival.AT and ends.size() == 2:
			_hold -= dt
			if _hold <= 0.0:   # fills at the far end, empties at the near one, and off again
				_hold = 2.6 if _end == 0 else 1.4
				_end = 1 - _end
				runner.anim = "pail_throw" if _end == 0 else "lift_up"
				runner.face = wrapf(FestActs.BACK + v.rot, -PI, PI) if _end == 0 else 99.0
				f.send(runner, ends[_end], v if _end == 0 else null)

## Marks for the neighbours in front of a burning building (venue coordinates).
static func fire_marks(v: Festival.Venue, n: int) -> Array:
	var z := v.d + 0.45
	var cx := v.w * 0.5
	var all: Array = [
		FestActs.m(cx - 0.3, z, FestActs.BACK, "pail_throw", {"own": true, "walk": "run"}),
		FestActs.m(cx + 0.28, z + 0.05, FestActs.LEFT, "pail_pass", {"own": true, "off": 1.1, "walk": "run"}),
		FestActs.m(cx + 0.28, z + 0.53, FestActs.LEFT, "pail_pass", {"own": true, "off": 0.55, "walk": "run"}),
		FestActs.m(cx - 0.85, z - 0.02, FestActs.BACK, "beat_fire", {"own": true, "off": 0.4, "walk": "run"}),
		FestActs.m(cx + 0.28, z + 1.01, FestActs.LEFT, "pail_pass", {"own": true, "walk": "run"}),
		FestActs.m(cx + 0.75, z + 0.15, FestActs.BACK, "pail_throw", {"own": true, "off": 1.4, "walk": "pail_run", "runner": true}),
	]
	return all.slice(0, clampi(n, 2, all.size()))

static func fire_scene(hz: Hazard, fire: Hazard.Fire) -> FireAct:
	var g := hz.g
	if g.fest == null:
		return null
	var v = g.fest.of(fire.b)
	var a := FireAct.new()
	a.f = g.fest
	a.v = v
	a.hz = hz
	a.fire = fire
	a.comms = D.COMM
	a.until = 99.0
	a.marks = fire_marks(v, clampi(g.pop / 5, 2, 6))
	# the runner goes between the fire and the nearest water: a well, or else a few steps down the road
	var near = v.at(v.w * 0.5 + 0.75, v.d + 0.6)
	var far = v.at(v.w * 0.5 + 0.9, v.d + 3.2)
	var bd := 9.0
	for w in g.blds:
		if w.id == "perigi":
			var d := g.door(w).distance_to(near)
			if d < bd:
				bd = d
				far = g.door(w)
	a.ends = [near, far]
	a.marks.append_array(turnout_marks(g, v, near, far, clampi(int(g.pop * TURNOUT), 0, TURNOUT_MAX)))
	g.fest.run(a, "fire")
	return a

## A venue's own coordinates for a spot on the land (the reverse of Venue.at).
static func into(v: Festival.Venue, p: Vector2) -> Vector2:
	var q := p - v.o - Vector2(v.w * 0.5, v.d * 0.5)
	return Vector2(q.x * cos(v.rot) - q.y * sin(v.rot) + v.w * 0.5, q.x * sin(v.rot) + q.y * cos(v.rot) + v.d * 0.5)

## Can somebody stand here? (open ground or a path, and not in the water)
static func _free(g: Game, p: Vector2) -> bool:
	var t := Vector2i(floori(p.x), floori(p.y))
	if t.x < 1 or t.y < 1 or t.x >= Terrain.N - 1 or t.y >= Terrain.N - 1:
		return false
	var o: Game.Bld = g.occ.get(t, null)
	return (o == null or o.id == "jalan") and g.terrain.tile(t.x, t.y) != Terrain.WATER and not g.terrain.is_tree(t.x, t.y)

## The whole kampung at a fire, beyond the first six: somebody beating the alarm on the kentung, a line of hands
## passing pails all the way from the water (`far`) to the fire (`near`), more pails and wet sacks at the walls, and
## everybody else calling, pointing and waving the others on. n = how many in all.
static func turnout_marks(g: Game, v: Festival.Venue, near: Vector2, far: Vector2, n: int) -> Array:
	var out: Array = []
	if n <= 0:
		return out
	var cx := v.w * 0.5
	var z := v.d + 0.45
	var all := {"own": true, "walk": "run", "all": true}
	var add := func(p: Vector2, face: float, anim: String, off: float) -> void:   # p in the venue's own coordinates
		if out.size() < n and Rescue._free(g, v.at(p.x, p.y)):
			var more := all.duplicate()
			more["off"] = off
			out.append(FestActs.m(p.x, p.y, face, anim, more))
	add.call(Vector2(cx - 1.6, z + 1.5), FestActs.BACK, "drum_alarm", 0.0)   # the alarm: it carries across the kampung
	# the line of pails, a step to the side of the runner's way
	var d := far - near
	var ln := d.length()
	if ln > 1.2:
		var dir := d / ln
		var side := Vector2(-dir.y, dir.x) * 0.48
		var face := atan2(side.x, side.y) + PI - v.rot   # every one of them turned the same way, across the line
		var k := 0
		var s := 0.5
		while s < ln - 0.3 and out.size() < int(n * 0.6) + 1:
			var q := Rescue.into(v, near + dir * s + side)
			add.call(q, face, "pail_pass", k * 0.55)
			k += 1
			s += LINE_STEP
	# more hands at the walls
	for e: Array in [[-0.55, v.d * 0.5, FestActs.RIGHT, "pail_throw"], [v.w + 0.55, v.d * 0.45, FestActs.LEFT, "beat_fire"], [cx + 1.3, z + 0.1, FestActs.BACK, "pail_throw"], [cx - 1.5, z + 0.1, FestActs.BACK, "beat_fire"]]:
		add.call(Vector2(e[0], e[1]), e[2], e[3], out.size() * 0.4)
	# and everybody else, in a half ring before the house
	var ring := 0
	while out.size() < n and ring < 40:
		var row := ring / 9
		var a := lerpf(-1.25, 1.25, (ring % 9 + 0.5 * (row % 2)) / 8.5)
		var r := 2.5 + row * 0.75
		add.call(Vector2(cx + sin(a) * r, z + 0.2 + cos(a) * r), FestActs.BACK - a * 0.6, RALLY[ring % RALLY.size()], ring * 0.31)
		ring += 1
	return out

# ---------- in a flood ----------

class Boat:
	var node: MeshInstance3D
	var pos := Vector2.ZERO
	var yaw := 0.0
	var fast := false
	var crew: Array[Festival.Part] = []     # the one with the pole, then (fire watch) the one who helps people in
	var riders: Array[Festival.Part] = []
	var since := {}                          # rider -> seconds aboard
	var state := "seek"
	var path := PackedVector2Array()
	var pi := 0
	var wait := 0.0
	var goal: House

class House:
	var b: Game.Bld
	var door := Vector2.ZERO
	var people: Array[Festival.Part] = []   # waiting for the boat
	var taken := false
	var done := false

## The flood's own scene: the people at their doors, the boats, the hall. The marks of the scene are the hosts'.
class Evac extends Urgent:
	var hz: Hazard
	var boats: Array[Boat] = []
	var houses: Array[House] = []
	var banks: Array = []                   # [workshop, seconds left, parts]: doors the fire watch is banking
	var bailers := {}                       # workshop -> one of its own, bailing
	var site: Game.Bld
	var seats := 0
	var walkers: Array[Festival.Part] = []  # on their way to the hall on foot
	var helpers := 0                        # neighbours on the dry ground where the boats come in
	var at_hall := {}                       # who is at the hall or on the way there; the others stay where they are if it is moved
	var _sacks: ArrayMesh
	func start(_snap: bool) -> void:
		mid = v.mid3()
		todo = marks.duplicate()
		_fill()
	func _got(p: Festival.Part, _k: Dictionary) -> void:
		at_hall[p] = true
	func _of_place(p: Festival.Part) -> bool:
		return at_hall.has(p)
	func where() -> Vector3:
		for bt in boats:
			if bt.state != "rest":
				return Vector3(bt.pos.x, 0, bt.pos.y)
		return mid
	func tick(dt: float) -> void:
		super.tick(dt)
		var g := f.g
		var y := hz.water_y()
		for h in houses:
			if not h.done and not g.blds.has(h.b):   # pulled down meanwhile
				_walk_out(h)
		for b: Game.Bld in bailers:
			var p: Festival.Part = bailers[b]
			if parts.has(p) and p.mode == Festival.AT and g.blds.has(b):
				hz.bail[b] = true
		for bt in boats:
			_boat(bt, dt, y)
		for k in range(walkers.size() - 1, -1, -1):
			var p := walkers[k]
			if not parts.has(p) or p.mode != Festival.GO:
				walkers.remove_at(k)
				continue
			var wet := hz.under_at(p.u.pos)
			p.walk = ("wade_load" if p.extra == "kin" else "wade") if wet else "walk"
			p.speed = 0.55 if wet else 1.1
		for k in range(banks.size() - 1, -1, -1):
			var e: Array = banks[k]
			var shop: Game.Bld = e[0]
			var any := false
			for p: Festival.Part in e[2]:
				any = any or (parts.has(p) and p.mode == Festival.AT)
			if any:
				e[1] = float(e[1]) - dt * (1.0 + Rescue.hero(g))
			if float(e[1]) <= 0.0 or not g.blds.has(shop):
				banks.remove_at(k)
				if g.blds.has(shop):
					hz.bank(shop)
					if not Agents.HEADLESS:   # the wall of sacks stays at the door until the water has gone
						if _sacks == null:
							_sacks = AnimsRescue._item("sack_pile")
						var vv := f.of(shop)
						f.prop(self, _sacks, vv.at(vv.w * 0.5, vv.d + 0.12), vv.rot, 0.0, false).set_meta("elsewhere", true)
				for p: Festival.Part in e[2]:   # and its men go home
					if parts.has(p):
						parts.erase(p)
						f.let_go(p)
				if bailers.has(shop):   # and its own people go back to work
					var p: Festival.Part = bailers[shop]
					bailers.erase(shop)
					if parts.has(p):
						parts.erase(p)
						f.let_go(p)
	## Can a boat be on this tile? Flooded ground that nothing stands on, or the river and the sea themselves.
	func _wet_tile(t: Vector2i) -> bool:
		var g := f.g
		if not g.grid.is_in_boundsv(t):
			return false
		if g.terrain.tile(t.x, t.y) == Terrain.WATER:
			return not g.occ.has(t)
		return hz.wet_tile(t) and not g.is_solid(t)
	## Ground to step out onto.
	func _dry_tile(t: Vector2i) -> bool:
		var g := f.g
		return g.grid.is_in_boundsv(t) and not g.grid.is_point_solid(t) and not hz.wet_tile(t) and g.terrain.tile(t.x, t.y) != Terrain.WATER
	## Every flooded tile a boat can get to from `from`, each with the tile before it on the way.
	func _spread(from: Vector2i, steps: Dictionary = {}) -> Dictionary:
		var par := {}
		if not _wet_tile(from):
			return par
		par[from] = from
		steps[from] = 0
		var q: Array[Vector2i] = [from]
		var k := 0
		while k < q.size():
			var t := q[k]
			k += 1
			for d: Vector2i in Rescue.NEAR:
				var n := t + d
				if not par.has(n) and _wet_tile(n):
					par[n] = t
					steps[n] = int(steps[t]) + 1
					q.append(n)
		return par
	## Where the boat puts people ashore: a flooded tile with dry ground beside it, not far by boat and on the way to
	## the hall (they walk the rest). The way there from the door; empty if the door is not in the water.
	func _to_shore(door: Vector2) -> PackedVector2Array:
		var from := Vector2i(floori(door.x), floori(door.y))
		var steps := {}
		var par := _spread(from, steps)
		var out := PackedVector2Array()
		if par.is_empty():
			return out
		var to := v.at(v.w * 0.5, v.d + 0.8)
		var best := from
		var bd := 1e9
		for t: Vector2i in par:
			var dry := false
			if f.g.terrain.tile(t.x, t.y) != Terrain.WATER:
				for d: Vector2i in Rescue.NEAR:
					dry = dry or _dry_tile(t + d)
			var dist := int(steps[t]) + 0.6 * (Vector2(t) + Vector2(0.5, 0.5)).distance_to(to) + (0.0 if dry else 500.0)
			if dist < bd:
				bd = dist
				best = t
		var back: Array[Vector2] = []
		var t := best
		while t != from:
			back.append(Vector2(t) + Vector2(0.5, 0.5))
			t = par[t]
		back.reverse()
		for q in back:
			out.append(q)
		if out.is_empty():
			out.append(door)
		return out
	## The way over the water from a boat to a door; empty if there is none.
	func _to_door(from: Vector2, door: Vector2) -> PackedVector2Array:
		var par := _spread(Vector2i(floori(door.x), floori(door.y)))
		var out := PackedVector2Array()
		var t := Vector2i(floori(from.x), floori(from.y))
		if not par.has(t):
			return out
		var end: Vector2i = Vector2i(floori(door.x), floori(door.y))
		while t != end:
			t = par[t]
			out.append(Vector2(t) + Vector2(0.5, 0.5))
		out.append(door + (Vector2(end) + Vector2(0.5, 0.5) - door) * 0.6)   # alongside, not on the doorstep
		return out
	func _boat(bt: Boat, dt: float, y: float) -> void:
		var g := f.g
		var speed: float = Rescue.BOAT[1 if bt.fast else 0] * (1.0 + (Rescue.hero(g) if bt.fast else 0.0))
		match bt.state:
			"seek":
				var best: House = null
				var bd := 1e9
				for h in houses:
					if not h.done and not h.taken and h.door.distance_to(bt.pos) < bd:
						bd = h.door.distance_to(bt.pos)
						best = h
				if best == null:
					bt.state = "rest"
				else:
					best.taken = true
					var way := _to_door(bt.pos, best.door)
					if way.is_empty():   # no water between them: these people wade out
						_walk_out(best)
					else:
						bt.goal = best
						bt.path = way
						bt.pi = 0
						bt.state = "go"
			"go", "back":
				var moving := false
				while bt.pi < bt.path.size():
					var to := bt.path[bt.pi]
					var d := to - bt.pos
					if d.length() < 0.06:
						bt.pi += 1
						continue
					bt.pos += d.normalized() * minf(d.length(), speed * dt)
					bt.yaw = lerp_angle(bt.yaw, atan2(d.x, d.y), minf(1.0, dt * 3.5))
					moving = true
					break
				if not moving:
					if bt.state == "go":
						bt.state = "load"
						bt.wait = 3.4
					else:
						_land(bt)
			"load":
				bt.wait -= dt
				if bt.wait <= 0.0:
					var h := bt.goal
					for p in h.people:
						if parts.has(p):
							bt.riders.append(p)
							bt.since[p] = 0.0
					h.people.clear()
					h.done = true
					bt.path = _to_shore(bt.pos)
					bt.pi = 0
					bt.state = "back"
		# on the river itself the boat rides lower than on the flooded ground
		y = lerpf(Terrain.WATER_Y + 0.02, y, smoothstep(-0.8, -0.25, Terrain.water_dist(bt.pos.x, bt.pos.y)))
		if bt.node != null:
			var bob := sin(t * 1.9 + bt.pos.x) * 0.006
			bt.node.position = Vector3(bt.pos.x, y + 0.012 + bob, bt.pos.y)
			bt.node.rotation = Vector3(sin(t * 1.3 + bt.pos.y) * 0.02, bt.yaw, sin(t * 1.7) * 0.03 if bt.state in ["go", "back"] else 0.0)
		var basis := Basis(Vector3.UP, bt.yaw)
		var origin := Vector3(bt.pos.x, y + 0.03, bt.pos.y)
		for k in bt.crew.size():
			var p := bt.crew[k]
			if not parts.has(p):
				continue
			_ride(p, origin + basis * Vector3(0, 0, -0.42 if k == 0 else 0.4), bt.yaw, 1.0)
			if k == 0:
				p.u.anim = "pole_boat" if bt.state in ["go", "back"] else ("help_aboard" if bt.state == "load" and bt.crew.size() == 1 else "idle")
			else:
				p.u.anim = "help_aboard" if bt.state == "load" else "look_up" if bt.state == "rest" else "watch"
		for k in bt.riders.size():
			var p := bt.riders[k]
			if not parts.has(p):
				continue
			bt.since[p] = float(bt.since.get(p, 0.0)) + dt
			_ride(p, origin + basis * Vector3(0.05 if k % 2 else -0.05, -0.012, 0.14 - 0.24 * k), bt.yaw + (0.5 if k % 2 else -0.5), clampf(float(bt.since[p]) / 0.5, 0.0, 1.0))
			p.u.anim = "sit_floor"
	func _ride(p: Festival.Part, w: Vector3, yaw: float, weight: float) -> void:
		p.mode = Festival.MARCH
		p.dressed = true
		p.u.pos = p.u.pos.lerp(Vector2(w.x, w.z), weight)
		p.u.lift = (w.y - f.g.terrain.walk_y(w.x, w.z)) * weight
		p.u.sl = p.u.lift
		p.u.node.rotation.y = lerp_angle(p.u.node.rotation.y, yaw, weight)
	## To the hall and a place on its ground.
	func _to_site(p: Festival.Part) -> void:
		at_hall[p] = true
		p.u.lift = 0.0
		p.lift = 0.0
		var k := seats
		seats += 1
		var row := k / 5
		var x := v.w * (0.12 + 0.19 * (k % 5)) + (0.1 if row % 2 else 0.0)
		p.anim = Rescue.SITE_ANIMS[k % Rescue.SITE_ANIMS.size()]
		p.face = wrapf((FestActs.RIGHT if k % 2 else FestActs.LEFT) + v.rot, -PI, PI) if p.anim in ["talk", "listen"] else wrapf(v.rot, -PI, PI)
		p.own_time = true
		p.off = k * 0.7
		f.send(p, v.at(x, v.d + 0.55 + 0.42 * row), v)
		walkers.append(p)
	## At the edge of the water: everybody out, and up to the hall.
	func _land(bt: Boat) -> void:
		for p in bt.riders:
			if parts.has(p):
				_to_site(p)
				hz.fetched += 1
		bt.riders.clear()
		bt.since.clear()
		bt.state = "seek"
	## No boat can come: they take their bundle on the head and wade.
	func _walk_out(h: House) -> void:
		h.done = true
		for p in h.people:
			if parts.has(p):
				_to_site(p)
		h.people.clear()

## Start the fetching: who is stranded, where they are taken, and the boats. null when nobody is.
static func evacuate(hz: Hazard) -> Evac:
	var g := hz.g
	var f = g.fest
	if f == null or g.agents == null:
		return null
	var site: Game.Bld = null
	for id: String in ["balai", "istana"]:   # the great hall, if it stands dry; the palace yard if not
		var e := g.find(id)
		if e != null and site == null and not hz.under(e) and not g.works.busy(e):
			site = e
	if site == null:
		return null
	# the stranded: houses and workshops whose very door is in the water, the deepest first
	var wet: Array[Game.Bld] = []
	var shops: Array[Game.Bld] = []
	var depth := {}
	for b in g.blds:
		if b == site or not hz.under(b) or g.works.busy(b):
			continue
		var shop := hz.stops(b) and (b.woe == "flood" or b.woe == "") and not hz.banked.has(b)
		if shop:
			shops.append(b)
		if shop or D.B[b.id].has("pop"):
			var d := g.door(b)
			var low := hz.low_at(Vector2i(floori(d.x), floori(d.y)))
			if low < hz.peak * Hazard.REACH - 0.3:
				depth[b] = low
				wet.append(b)
	if wet.is_empty() and shops.is_empty():
		return null
	wet.sort_custom(func(a: Game.Bld, b: Game.Bld) -> bool: return float(depth[a]) < float(depth[b]))
	var a := Evac.new()
	a.f = f
	a.hz = hz
	a.site = site
	a.v = f.of(site)
	a.comms = D.COMM
	a.until = 99.0
	# the neighbours at the hall: something warm, and somebody to listen
	if not wet.is_empty():
		a.marks = [FestActs.m(a.v.w * 0.5 - 0.5, a.v.d + 0.25, 0.0, "serve", {"who": "any", "own": true, "walk": "run"}),
			FestActs.m(a.v.w * 0.5 + 0.6, a.v.d + 0.3, 0.0, "talk", {"who": "any", "own": true, "walk": "run"})]
	f.run(a, "evac")
	# a flooded workshop's own people: one bails, and where the door is in the water another waits for the boat
	var hands := {}
	for b in shops.slice(0, FETCH_MAX):
		hands[b] = []
	for u in g.agents.folk:
		if hands.has(u.work) and u.director == null and u.ill <= 0.0 and not u.gone and not (u.state in ["sleep", "ill_at", "ill_walk"]) and (hands[u.work] as Array).size() < 2:
			(hands[u.work] as Array).append(u)
	for b: Game.Bld in hands:
		var us: Array = hands[b]
		if us.is_empty():
			continue
		var vv = f.of(b)
		var p = f._claim(us[0])
		p.act = a
		p.anim = "bail"
		p.own_time = true
		p.walk = "wade"
		p.speed = 0.7
		p.face = wrapf(FestActs.BACK + vv.rot, -PI, PI)
		f.send(p, vv.at(vv.w * 0.5 - 0.55, vv.d + 0.3), vv)
		a.parts.append(p)
		a.bailers[b] = p
	for k in mini(wet.size(), FETCH_MAX):
		var b := wet[k]
		var h := House.new()
		h.b = b
		h.door = g.door(b)
		if b.slots > 0:
			var us: Array = hands.get(b, [])
			if us.size() > 1:
				_wait(a, f._claim(us[1]), h, 0)
		else:   # a house: the old and the young
			var c: String = D.COMM[b.uid % D.COMM.size()]
			for u in g.agents.folk:
				if u.home == b:
					c = u.comm
					break
			for q in 2:
				var p = f.cast("kid" if q == 1 else "kin", [c], h.door)
				if p != null:
					p.u.pos = h.door + Vector2(randf_range(-0.15, 0.15), randf_range(0.0, 0.15))
					g.agents._place(p.u)
					_wait(a, p, h, q)
		if not h.people.is_empty():
			a.houses.append(h)
	var watch: Game.Bld = null
	for b in g.blds:   # a fire watch that reaches any of it
		if watch == null and (wet.has(b) or shops.has(b)):
			watch = hz.watch_for(b)
	# the boats: the neighbours' own, one for every three doors, and the fire watch's faster one
	var own := clampi(ceili(a.houses.size() / 3.0), 1, 2) if not a.houses.is_empty() else 0
	for k in (own + (1 if watch != null else 0)) if own > 0 else 0:
		var shore := PackedVector2Array()
		var from := Vector2.ZERO
		for q in a.houses.size():   # a house it can get to, and a landing of its own if there is one
			from = a.houses[(k * 2 + q) % a.houses.size()].door
			var way := a._to_shore(from)
			if way.is_empty():
				continue
			var taken := false
			for e in a.boats:
				taken = taken or e.pos.distance_to(way[way.size() - 1]) < 1.5
			if shore.is_empty() or not taken:
				shore = way
			if not taken:
				break
		if shore.is_empty():
			continue
		var bt := Boat.new()
		bt.fast = k >= own
		bt.pos = shore[shore.size() - 1]
		bt.yaw = atan2(from.x - bt.pos.x, from.y - bt.pos.y)
		var pole: Festival.Part = null
		if bt.fast:
			pole = f.cast("@bomba", a.comms, bt.pos, 0)
			var help = f.cast("@bomba", a.comms, bt.pos, 0)
			if help != null:
				help.act = a
				a.parts.append(help)
				bt.crew.append(help)
		else:
			var best: Agents.Unit = null
			var bd := 30.0
			for u in g.agents.folk:
				if u.director == null and u.ill <= 0.0 and not u.gone and not (u.state in ["sleep", "ill_at", "ill_walk"]) and u.pos.distance_to(bt.pos) < bd:
					bd = u.pos.distance_to(bt.pos)
					best = u
			pole = f._claim(best) if best != null else f.cast("kin", a.comms, bt.pos, 0)
		if pole == null:
			for p in bt.crew:
				a.parts.erase(p)
				f.let_go(p)
			continue
		pole.act = a
		a.parts.append(pole)
		bt.crew.insert(0, pole)
		if not Agents.HEADLESS:
			bt.node = f.prop(a, sampan(), bt.pos, 0.0, 0.0, false)
		a.boats.append(bt)
		# the kampung at the water's edge where this boat lands: calling it in, wading out to lift the children and
		# the old ashore, waving the others on to the hall
		var inland := (bt.pos - from).normalized()
		var along := Vector2(-inland.y, inland.x)
		var want := clampi(g.pop / 6, 2, 5)
		for q in want:
			var at := bt.pos + inland * (0.7 + 0.45 * (q % 2)) + along * (q - (want - 1) * 0.5) * 0.7
			if not _free(g, at) or hz.low_at(Vector2i(floori(at.x), floori(at.y))) < REACH_DRY:
				continue
			var who: Agents.Unit = null
			var wd := 40.0
			for u in g.agents.folk:
				if u.director == null and u.ill <= 0.0 and not u.gone and not (u.state in ["sleep", "ill_at", "ill_walk"]) and u.pos.distance_to(at) < wd:
					wd = u.pos.distance_to(at)
					who = u
			if who == null:
				break
			var p = f._claim(who)
			p.act = a
			p.anim = ["wave_help", "call_in", "shout", "watch", "wave_help"][q]
			p.face = atan2(-inland.x, -inland.y)   # (towards the water)
			p.own_time = true
			p.off = q * 0.6
			p.walk = "run"
			p.speed = 1.9
			f.send(p, at, null)
			a.parts.append(p)
			a.helpers += 1
	if f._look:   # review: --look=1 says who is fetched and by what
		for h in a.houses:
			print("EVAC %s at %s: %d waiting, shore %d tiles off" % [h.b.id, h.door, h.people.size(), a._to_shore(h.door).size()])
		print("EVAC to the %s, %d boats %s, %d workshops bail" % [site.id, a.boats.size(), a.boats.map(func(e: Boat) -> Vector2: return e.pos), a.bailers.size()])
	# the fire watch banks the doors of the workshops it can reach
	var n := 0
	for b in shops:
		var w := hz.watch_for(b)
		if w == null or n > w.lvl:
			continue
		var vv = f.of(b)
		var crew: Array = []
		for q in 2:
			var p = f.cast("@bomba", a.comms, g.door(w), 0)
			if p == null:
				continue
			p.u.pos = g.door(w) + Vector2(randf_range(-0.2, 0.2), randf_range(0.0, 0.3))
			g.agents._place(p.u)
			p.act = a
			p.anim = "sandbag" if q == 0 else "bail"
			p.face = wrapf(FestActs.BACK + vv.rot, -PI, PI)
			p.own_time = true
			p.walk = "run"
			p.speed = RUN * (1.0 + 0.5 * hero(g))
			f.send(p, vv.at(vv.w * 0.5 + (0.1 if q == 0 else 0.7), vv.d + (0.42 if q == 0 else 0.3)), vv)
			a.parts.append(p)
			crew.append(p)
		if not crew.is_empty():
			a.banks.append([b, BANK, crew])
			n += 1
	return a

static func _wait(a: Evac, p: Festival.Part, h: House, n: int) -> void:
	var vv := a.f.of(h.b)
	p.act = a
	p.anim = "wave_help"
	p.own_time = true
	p.off = n * 0.6
	p.walk = "wade"
	p.speed = 0.6
	p.face = wrapf(vv.rot, -PI, PI)
	a.f.send(p, h.door + Vector2(0.3 * n - 0.15, 0.04), null)
	a.parts.append(p)
	h.people.append(p)
