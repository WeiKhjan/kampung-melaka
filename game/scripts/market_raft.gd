class_name MarketRaft
extends Node3D
## The bamboo raft of the market evenings. On a river map, every other evening while there is a market to go to, three
## people from up the river come down on a raft of bamboo with jars, rice or charcoal: along the far bank at first, then
## over to the side of the market. There one of them steps ashore, two or three pieces go from hand to hand onto the bank,
## they part with a wave, and the raft drifts on down to the sea. It never goes a hand's breadth up the river.
##
## All of it is only to be seen: nothing is traded or counted by it, it throws dice of its own, it is not saved, and it is
## not there in a run of Cabaran. The people of the raft are not of the kampung.

const FROM := 0.47             # the hours in which a raft may come into sight (DaySky.t): it is at the bank as the light goes
const BEFORE := 0.36           # ...and from then on it may lie at the far bank, where it cannot come from beyond the map
const UNTIL := 0.535
const CLEARED := 0.66          # by then what stood on the bank has been fetched
const SPEED := 0.8
const WIDE := 0.55             # water it keeps on either side (Terrain.water_dist)
const LAND := 3.4              # so far off its way at the most lies the bank it puts in at
const NEAR := 15.0             # ...and so far from the market, as the crow flies
const EDGE := 2.0              # a way that begins nearer than this to the edge of the map comes from beyond it
const HAZE := 2.6              # seconds in which it comes into sight, and goes out of it
const PASS := 2.3              # from hand to hand (as Lighters)
const LOADS := [["jar", "jar:1", "padi"], ["padi", "padi", "jar"], ["arang", "jar:1", "arang"], ["jar", "arang", "padi"]]
const SLOTS := [Vector3(-0.2, 0, -0.5), Vector3(0.05, 0, -0.52), Vector3(-0.2, 0, -0.24), Vector3(0.06, 0, -0.26), Vector3(-0.08, 0, 0.02), Vector3(0.18, 0, 0.02)]
const CREW := {"rajang": ["iban", 3, "iban", 4], "niah": ["iban", 4, "nelayan", 0], "kinabatangan": ["kadazan", 4, "kadazan", 0], "kinabalu": ["kadazan", 0, "kadazan", 1]}

static var off := false        # (checks)

class Sail:                    # one raft on its way
	var way := PackedVector2Array()
	var long := 0.0
	var stop := 0.0            # how far along it puts in
	var berth := Vector2.ZERO
	var bank := Vector2.ZERO
	var state := "down"        # wait, down, in, land, off, on
	var t := 0.0
	var s := 0.0
	var vel := 0.0
	var pos := Vector2.ZERO
	var yaw := 0.0
	var side := 1.0            # the bank is on its left (+x) or its right
	var node: Node3D
	var pole: Node3D
	var front: Lighters.Hand
	var goer: Lighters.Hand    # whoever steps ashore
	var load: Array = []
	var jobs := 0
	var passing := {}
	var trail: Array = []
	var wake: MeshInstance3D
	var held := false

var g: Game
var sail: Sail
var stack: Array = []          # what stands on the bank
var clock := 0.0
var rng := RandomNumberGenerator.new()
var eye := VisibleOnScreenNotifier3D.new()
var force := false             # pictures and checks: now, whatever the hour
var _day := -1
var _seen_at := Vector2.INF
var _looking := false
var _plan := {}                # the way as it was found, and for what: it is looked for once a day
var _plan_for := []
var _tight := {}
var _shut := {}                # half tiles a raft keeps out of (_keep_off)
var _slow := 0.0
var note: Array[String] = []   # why not here (checks)
var _none := ""                # why there is no way (checks)
# for the check
var sailed := 0
var upstream := 0.0
var landed := 0
var hands_off := 0.0
var shoal := -9.0

static func open(game: Game) -> MarketRaft:
	var r := MarketRaft.new()
	r.name = "MarketRaft"
	r.g = game
	r.rng.seed = 7741
	game.add_child(r)
	return r

func _ready() -> void:
	eye.aabb = AABB(Vector3(-1.5, -0.3, -1.5), Vector3(3, 1.4, 3))
	add_child(eye)

## The market they come to: the night bazaar, or the Barter Market.
func market() -> Game.Bld:
	for id: String in ["pasar", "tukar"]:
		for b in g.blds:
			if b.id == id and b.node != null and not g.works.is_site(b):
				return b
	return null

## The maps with a river to come down: those of the log rafts, and the Kinabatangan with its many arms.
static func river() -> bool:
	return Moving.river_map() or _arms()

static func _arms() -> bool:
	return str(Terrain.site()["id"]) == "kinabatangan"

func shut() -> bool:
	return off or g.run != null or not river() or g.sky.raining or g.sky.heavy or g.agents.has_foe() or (g.haz != null and (g.haz.storm > 0.0 or g.haz.level > 0.0))

func _process(dt: float) -> void:
	var main := g.get_parent()
	if g.loading or main == null or not main.get("playing"):
		return
	tick(minf(dt, 0.25))

func tick(dt: float) -> void:
	clock += dt
	_slow -= dt
	if sail != null:
		_go(dt)
	elif _slow <= 0.0 and not _looking and clock > 2.0:   # (not before all the boats lie where they belong)
		_slow = 1.0 if g.sky.t >= FROM else 4.0   # (a look at the river takes some milliseconds)
		if not stack.is_empty() and g.sky.t > CLEARED:
			_clear_stack()
		if (force or (g.sky.t >= BEFORE and g.sky.t < UNTIL and g.day != _day and g.day % 2 == 0)) and not shut():
			_day = g.day
			start()   # (it looks at the river over some pictures)

## A raft comes into sight now, if there is a market and a way to it.
func start(now := false) -> bool:
	force = false
	var m := market()
	if m == null:
		_none = "no market"
		return false
	var key := [g.day, m.uid, m.i, m.j, g.blds.size(), Terrain.site_id, visitors_boat(), g.moving.rowboat()]
	if _plan_for != key:
		_looking = true
		_plan = await plan(m)
		_plan_for = key
		_looking = false
	var p := _plan
	if p.is_empty() or sail != null or not g.blds.has(m):
		return false
	# Where the river comes in from beyond the map a raft comes with it. Where a fall or stones bar it, the raft lies at the
	# far bank below them from the afternoon on: it is there when one looks that way again, never before one's eyes.
	var edge := (p["way"][0] as Vector2).y <= EDGE
	if not now and edge != (g.sky.t >= FROM):
		_day = -1
		return false
	if not edge and not now and not Agents.HEADLESS:
		eye.position = Vector3(p["way"][0].x, 0, p["way"][0].y)
		if _seen_at != p["way"][0] or eye.is_on_screen():
			_seen_at = p["way"][0]
			_day = -1
			return false
	_clear_stack()
	var l := Sail.new()
	l.way = p["way"]
	l.long = BoatTrips._length(l.way)
	l.stop = p["stop"]
	l.berth = p["berth"]
	l.bank = p["bank"]
	l.pos = l.way[0]
	var d: Vector2 = BoatTrips._along(l.way, 0.0)[1]
	l.yaw = atan2(d.x, d.y)
	var e := BoatTrips._along(l.way, l.stop)
	var left := Vector2((e[1] as Vector2).y, -(e[1] as Vector2).x)
	l.side = 1.0 if left.dot(l.bank - (e[0] as Vector2)) > 0.0 else -1.0
	l.node = Node3D.new()
	add_child(l.node)
	var hull := MeshInstance3D.new()
	hull.mesh = ModelsBoats.bamboo_raft()
	l.node.add_child(hull)
	var who: Array = CREW.get(str(Terrain.site()["id"]), ["petani", 0, "nelayan", 0])
	l.pole = _figure("nelayan", 1, l.node)
	l.pole.position = Vector3(0, ModelsBoats.RAFT_TOP, -0.86)
	Chars.set_item(l.pole, "r", "raft_pole")
	l.front = Lighters.Hand.new()
	l.front.node = _figure(who[0], who[1], l.node)
	l.front.base = Vector3(-0.06 * l.side, ModelsBoats.RAFT_TOP, 0.72)
	l.front.pos = l.front.base
	l.goer = Lighters.Hand.new()
	l.goer.node = _figure(who[2], who[3], l.node)
	l.goer.base = Vector3(0.17 * l.side, ModelsBoats.RAFT_TOP, 0.37)
	l.goer.pos = l.goer.base
	Chars.set_seat(l.goer.node, "floor")
	var goods: Array = LOADS[rng.randi() % LOADS.size()]
	for k in SLOTS.size():
		var n := MeshInstance3D.new()
		var id: String = goods[k % 3]
		n.mesh = ModelsBoats.piece(id)
		add_child(n)
		l.load.append([id, n, k])
	l.jobs = 3
	l.wake = BoatTrips.make_wake()
	add_child(l.wake)
	if not edge and not now:
		l.state = "wait"
	sail = l
	sailed += 1
	return true

func _figure(kind: String, variant: int, on: Node3D) -> Node3D:
	var n := Chars.make(kind, variant)
	Chars.set_seed(n, 5 + rng.randi() % 90)
	on.add_child(n)
	return n

func _clear_stack() -> void:
	for e: Array in stack:
		(e[1] as Node).queue_free()
	stack.clear()

func clear() -> void:
	_clear_stack()
	if sail != null:
		_end()

func _end() -> void:
	for e: Array in sail.load:
		(e[1] as Node).queue_free()
	if not sail.passing.is_empty():
		(sail.passing["node"] as Node).queue_free()
	if sail.goer.node.get_parent() != sail.node:
		sail.goer.node.queue_free()
	sail.node.queue_free()
	sail.wake.queue_free()
	sail = null

# ---------- the way ----------

## The way down the river past the market: {way, stop, berth, bank}, or {} where there is none. Row by row, half a tile at a
## time and never back: each step goes down, and at the most as far to the side.
func plan(m: Game.Bld) -> Dictionary:
	const H := 0.5
	note.clear()
	var door := g.door(m)
	var n := int(Terrain.N / H)
	var last := int((Terrain.SEA_Z + 3.5) / H)
	_keep_off()
	var over := 0.0 if _arms() else signf(Terrain.river_x(door.y) - door.x)   # (the far bank lies to this side)
	var rows: Array = []      # per row {column: [cost, the column it came from]}
	var first := -1
	for j in range(1, last + 1):
		var z := j * H
		var was: Dictionary = rows[-1] if not rows.is_empty() else {}
		var row := {}
		var mid := Terrain.river_x(z) if not _arms() else door.x
		if j % (6 if not _arms() else 2) == 0:   # (a few rows to a picture)
			await get_tree().process_frame
		for i in range(maxi(1, int((mid - 9.0) / H)) if not _arms() else 2, mini(n, int((mid + 9.0) / H)) if not _arms() else n - 2):
			var x := i * H
			if _shut.has(Vector2i(i, j)):
				continue
			var wd := Terrain.water_dist(x, z)
			if wd > -WIDE:
				continue
			var here := 0.7 * clampf(1.4 + wd, 0.0, 1.0) + absf(x - mid) * (0.02 if not _arms() else (0.05 if z < door.y + 3.0 else 0.0))
			here += float(_tight.get(Vector2i(i, j), 0.0))   # (past a rock with a little more room than it needs, where there is some)
			if was.is_empty():
				row[i] = [here, -1]
				continue
			var best := 1e9
			var by := -1
			for di: int in [0, -1, 1, -2, 2]:
				if was.has(i + di) and (absi(di) < 2 or not _shut.has(Vector2i(i + di / 2, j))):
					var c: float = float(was[i + di][0]) + here + [0.0, 0.25, 0.8][absi(di)]
					if c < best:
						best = c
						by = i + di
			if by >= 0:
				if _arms():
					pass
				elif z < door.y - 9.0:   # as long as it is well above the market, by the far bank
					best += 0.12 * maxf(0.0, 1.5 - over * (x - mid))
				elif z < door.y + 4.0 and z < Terrain.SEA_Z - 3.0:   # then over, and along the near one
					best += 0.12 * maxf(0.0, 3.0 + over * (x - mid)) + 0.1 * maxf(0.0, -wd - 1.1)
				row[i] = [best, by]
		if row.is_empty():   # a fall, or a place too narrow: the way begins below it
			if not rows.is_empty():
				note.append("barred at %.1f, the river %.1f, %d ways so far" % [z, mid, (rows[-1] as Dictionary).size()])
			rows.clear()
			first = -1
			continue
		if rows.is_empty():
			first = j
		rows.append(row)
	if first < 0 or (last - first) * H < 24.0 or first * H > door.y - 8.0:
		_none = "no way down the river (it begins at %.1f, the market lies at %.1f)" % [first * H, door.y]
		return {}
	var at := -1
	for i: int in rows[-1]:
		if at < 0 or float(rows[-1][i][0]) < float(rows[-1][at][0]):
			at = i
	var pts := PackedVector2Array()
	for k in range(rows.size() - 1, -1, -1):
		pts.append(Vector2(at * H, (first + k) * H))
		at = int(rows[k][at][1])
	pts.reverse()
	for turn in 3:   # rounded off; every point stays between its two neighbours, so it goes down all the same
		var q := pts.duplicate()
		for k in range(1, pts.size() - 1):
			q[k] = (pts[k - 1] + pts[k] * 2.0 + pts[k + 1]) * 0.25
		pts = q
	# where to put in: the bank on the market's side, as near as may be
	var best_ := 1e9
	var out := {}
	var s := 7.0
	var tried := 0
	var long := BoatTrips._length(pts)
	while s < long - 6.0:
		var e := BoatTrips._along(pts, s)
		var p: Vector2 = e[0]
		if absf(p.y - door.y) < NEAR and p.y < Terrain.SEA_Z - 2.0:
			var a := Vector2((e[1] as Vector2).y, -(e[1] as Vector2).x)
			a *= 1.0 if a.dot(door - p) > 0.0 else -1.0
			var f := _bank(p, a, e[1])
			if f.has("no"):
				note.append("%s: %s" % [p, f["no"]])
			elif not f.is_empty():
				var far := (f["bank"] as Vector2).distance_to(door)
				if far < NEAR and far < best_ and g.path_time(f["bank"], door) < 40.0:
					best_ = far
					out = {"way": pts, "stop": s, "berth": f["berth"], "bank": f["bank"]}
		s += 0.75
		tried += 1
		if tried % 3 == 0:
			await get_tree().process_frame
	_none = "" if not out.is_empty() else "no bank by the market to put in at"
	return out

## From a point of the way straight out to the bank: where the raft lies, and where one stands ashore.
func _bank(p: Vector2, out: Vector2, along: Vector2) -> Dictionary:
	var berth := Vector2.INF
	var r := 0.0
	while r < LAND:
		var q := p + out * r
		var ends := maxf(Terrain.water_dist(q.x + along.x * 0.8, q.y + along.y * 0.8), Terrain.water_dist(q.x - along.x * 0.8, q.y - along.y * 0.8))
		if maxf(ends, Terrain.water_dist(q.x, q.y)) < -0.46 and _open(q) and _open(q + along * 0.8) and _open(q - along * 0.8):
			berth = q
		var wd := Terrain.water_dist(q.x, q.y)
		if wd > 0.12:
			if berth == Vector2.INF:
				return {"no": "no room to lie, for rocks or boats"}
			var t := Vector2i(floori(q.x), floori(q.y))
			for br: Vector2i in g.terrain.bridge:   # (not with its nose under a bridge)
				if (Vector2(br) + Vector2(0.5, 0.5)).distance_to(berth) < 2.4:
					return {"no": "a bridge right by it"}
			if q.distance_to(berth) > 1.15 or g.occ.has(t) or g.terrain.ferry.has(t) or g.grid.is_point_solid(t):
				return {"no": "%s %.2f from the berth, taken %s" % [q, q.distance_to(berth), g.occ.has(t)]}
			return {"berth": berth, "bank": q}
		r += 0.08
	return {"no": "no bank within reach"}

## The visitors' boat at its mooring (Tours._fit_out), as three points along it; none where the place has none.
func visitors_boat() -> Array[Vector2]:
	var out: Array[Vector2] = []
	if g.tours != null and g.tours.route.has("boat"):
		var bt: Array = g.tours.route["boat"]
		for k in 3:
			out.append(Tours._v(bt) + BoatTrips._fwd(float(bt[2])) * (k - 1) * 0.6)
	return out

## The half tiles a raft keeps out of: rocks, piers, jetties, moored boats and the player's own; and those where it is tight.
func _keep_off() -> void:
	_shut.clear()
	_tight.clear()
	for sn: Vector3 in g.terrain.snags:
		_bar(Vector2(sn.x, sn.y), sn.z + 0.65)
	for sn: Vector3 in g.terrain.stones:
		_bar(Vector2(sn.x, sn.y), sn.z + 0.58)
	for b: Transform3D in g.terrain._berths:   # (moored sampans, and the player's own)
		_bar(Vector2(b.origin.x, b.origin.z), 1.15)
	var own := g.moving.rowboat()
	if own != Vector2.INF:
		_bar(own, 1.25)
	if g.boats != null:
		for bt: BoatTrips.Boat in g.boats.boats:
			for k in 3:
				_bar(bt.berth + BoatTrips._fwd(bt.berth_yaw) * (k - 1) * 0.8, 0.95)
	for p in visitors_boat():   # (it lies athwart the stream, and the raft is long)
		_bar(p, 1.05)
	for b in g.blds:
		if b.id in Solid.ON_WATER or b.id in Solid.DECKS or b.id == Moving.LANDING:
			var r := Rect2(b.cut).grow(0.55)
			for j in range(ceili(r.position.y * 2.0), floori(r.end.y * 2.0) + 1):
				for i in range(ceili(r.position.x * 2.0), floori(r.end.x * 2.0) + 1):
					_shut[Vector2i(i, j)] = true

func _bar(p: Vector2, r: float) -> void:
	var far := r + 0.6
	for j in range(ceili((p.y - far) * 2.0), floori((p.y + far) * 2.0) + 1):
		for i in range(ceili((p.x - far) * 2.0), floori((p.x + far) * 2.0) + 1):
			var d := Vector2(i, j).distance_to(p * 2.0) * 0.5
			var t := Vector2i(i, j)
			if d < r:
				_shut[t] = true
			elif d < far:
				_tight[t] = maxf(_tight.get(t, 0.0), 1.2 * (far - d) / 0.6)

func _open(p: Vector2) -> bool:
	return not _shut.has(Vector2i(roundi(p.x * 2.0), roundi(p.y * 2.0)))

## Is there still room where it means to put in?
func berth_free(l: Sail) -> bool:
	_keep_off()
	var along: Vector2 = BoatTrips._along(l.way, l.stop)[1]
	return _open(l.berth) and _open(l.berth + along * 0.8) and _open(l.berth - along * 0.8)

# ---------- on the way ----------

## A boat, a raft of logs or the player's own sampan right ahead: it is held back with the pole.
func _ahead(l: Sail) -> bool:
	var at := l.pos + Vector2(sin(l.yaw), cos(l.yaw)) * 1.7
	for u in g.agents.folk:
		if u.afloat and u.pos.distance_squared_to(at) < 1.2:
			return true
	for o in g.moving.rafts:
		if o.state in [LogRaft.PUSH, LogRaft.FLOAT, LogRaft.MOOR] and o.P.distance_squared_to(at) < 2.0:
			return true
	if g.boats != null:
		for bt: BoatTrips.Boat in g.boats.boats:
			if bt.state != "moor" and bt.pos.distance_squared_to(at) < 2.2:
				return true
	var own := g.moving.rowboat(true)
	return own != Vector2.INF and own.distance_squared_to(at) < 1.4

func _go(dt: float) -> void:
	var l := sail
	l.t += dt
	var was := l.pos
	var under_way: bool = l.state in ["down", "on"]
	match l.state:
		"wait":
			if g.sky.t >= FROM and not shut():
				_enter("down")
			elif (g.sky.t > CLEARED or g.sky.t < BEFORE) and (Agents.HEADLESS or not eye.is_on_screen()):
				_end()   # (it rained the whole evening)
				return
		"down", "on":
			var end := l.stop if l.state == "down" else l.long
			l.held = _ahead(l)
			var want := SPEED * clampf((end - l.s) / 0.9 + 0.15, 0.15, 1.0) if l.state == "down" else SPEED
			l.vel = move_toward(l.vel, 0.0 if l.held and l.t < 200.0 else want, dt * 0.5)
			l.s = minf(l.s + l.vel * dt, end)
			var e := BoatTrips._along(l.way, l.s)
			l.pos = e[0]
			l.yaw = lerp_angle(l.yaw, atan2((e[1] as Vector2).x, (e[1] as Vector2).y), minf(1.0, dt * 1.5))
			if l.s >= end - 0.02:
				if l.state == "on":
					_end()
					return
				l.s = l.stop
				_enter("in" if berth_free(l) else "on")   # (somebody has moored there meanwhile: it drifts by)
		"in":
			l.vel = 0.2
			l.pos = l.pos.move_toward(_from().lerp(l.berth, smoothstep(0.0, 1.0, l.t / 3.6)), dt * 0.8)
			if l.t > 3.9:
				_enter("land")
		"land":
			l.vel = 0.0
			_landing(l, dt)
		"off":
			l.vel = 0.2
			l.pos = l.berth.lerp(_from(), smoothstep(0.0, 1.0, l.t / 3.6))
			if l.t > 3.6:
				l.vel = 0.1
				_enter("on")
	upstream += maxf(0.0, was.y - l.pos.y - 0.0002) if under_way else 0.0
	shoal = maxf(shoal, Terrain.water_dist(l.pos.x, l.pos.y))
	_draw(l, dt)

func _enter(s: String) -> void:
	sail.state = s
	sail.t = 0.0

func _from() -> Vector2:
	return BoatTrips._along(sail.way, sail.stop)[0]

const HOP := 1.7      # when whoever goes ashore is there
const EACH := 2.7

func _landing(l: Sail, dt: float) -> void:
	var on := l.node.transform
	if l.t < HOP:   # up, and over onto the bank
		Chars.set_seat(l.goer.node, "")
		return
	if l.goer.node.get_parent() == l.node:
		l.goer.node.reparent(self)
		l.goer.base = _ashore(l)
		l.goer.pos = l.goer.base
		l.goer.face = l.yaw - l.side * PI * 0.5
	if l.passing.is_empty() and l.jobs > 0 and l.t > HOP + 0.5 + EACH * (3 - l.jobs):
		l.jobs -= 1
		var e: Array = l.load.pop_back()
		l.passing = {"id": e[0], "node": e[1], "t": 0.0, "a": on.affine_inverse() * (e[1] as Node3D).position}
	if not l.passing.is_empty():
		var p := l.passing
		p["t"] = float(p["t"]) + dt
		var t: float = p["t"]
		var high := ModelsBoats.high(p["id"])
		var a: Vector3 = on * (p["a"] as Vector3)
		var b := _stack_at(l, stack.size())
		var fm := on * Vector3(0.22 * l.side, ModelsBoats.RAFT_TOP, 0.28)
		var m := fm.lerp(l.goer.base, 0.5) + Vector3(0, 0.27 - high * 0.4, 0)
		var at := a.lerp(m, smoothstep(0.35, 1.05, t)) if t < 1.15 else m.lerp(b, smoothstep(1.25, 1.95, t))
		at.y += 0.09 * sin(smoothstep(0.35, 1.05, t) * PI) if t < 1.15 else 0.09 * sin(smoothstep(1.25, 1.95, t) * PI)
		var n: Node3D = p["node"]
		n.position = at
		var mid := at + Vector3(0, high * 0.5, 0)
		if t < 1.25:
			l.front.piece = mid
		if t > 0.88 and t < 2.08:
			l.goer.piece = mid
		if t >= PASS:
			stack.append([p["id"], n])
			landed += 1
			l.passing = {}
			if g.agents.sfx != null:
				g.agents.sfx.play_at("sack_drop", at, 0.3)
	elif l.jobs == 0 and l.t > HOP + 0.5 + EACH * 3.0 + 4.2:   # (a word and a wave, and back aboard)
		if l.goer.node.get_parent() != l.node:
			l.goer.node.reparent(l.node)
			l.goer.base = Vector3(0.17 * l.side, ModelsBoats.RAFT_TOP, 0.37)
			l.goer.pos = l.goer.base
			_enter("off")

func _ashore(l: Sail) -> Vector3:
	return Vector3(l.bank.x, g.agents.ground_y(l.bank), l.bank.y)

## Where the goods stand: on the bank behind whoever took them, side by side.
func _stack_at(l: Sail, k: int) -> Vector3:
	var in_ := (l.bank - l.berth).normalized()
	var p := l.bank + in_ * (0.28 + 0.03 * (k % 2)) + Vector2(in_.y, -in_.x) * (0.26 * (k - 1))
	return Vector3(p.x, g.agents.ground_y(p), p.y)

# ---------- what is seen ----------

func _draw(l: Sail, dt: float) -> void:
	var size := 1.0
	if l.state == "down" and l.way[0].y <= EDGE:
		size = lerpf(0.3, 1.0, clampf(l.t / HAZE, 0.0, 1.0))
	elif l.state == "on":
		size = lerpf(1.0, 0.3, clampf(1.0 - (l.long - l.s) / (HAZE * SPEED), 0.0, 1.0))
	var rough := 0.0
	for rp: Vector3 in Terrain.rapids():
		rough = maxf(rough, 1.0 - clampf(Vector2(rp.x, rp.y).distance_to(l.pos) / 1.6, 0.0, 1.0))
	var bob := sin(clock * 1.9) * (0.004 + 0.01 * rough)
	var tilt := Basis(Vector3(0, 0, 1), sin(clock * 1.3) * 0.01 + sin(clock * 6.0) * 0.025 * rough) * Basis(Vector3.RIGHT, sin(clock * 1.7) * 0.008)
	l.node.transform = Transform3D((Basis(Vector3.UP, l.yaw) * tilt).scaled(Vector3.ONE * size), Vector3(l.pos.x, Terrain.WATER_Y + 0.012 + bob, l.pos.y))
	eye.position = Vector3(l.pos.x, 0, l.pos.y)
	for e: Array in l.load:
		(e[1] as Node3D).transform = l.node.transform * Transform3D(Basis(Vector3.UP, 0.3 * (int(e[2]) % 3 - 1)), (SLOTS[int(e[2])] as Vector3) + Vector3(0, ModelsBoats.RAFT_DECK, 0))
	# the wake: a slow, wide one
	var fwd := Vector2(sin(l.yaw), cos(l.yaw))
	var stern := l.pos - fwd * 1.15 * size
	if l.vel > 0.3 and (l.trail.is_empty() or (l.trail[-1][0] as Vector2).distance_to(stern) > 0.18):
		l.trail.append([stern, Vector2(fwd.y, -fwd.x) * 2.0, clock, clampf(l.vel / 1.6, 0.2, 0.6)])
	var lasts := 1.6 if not Prefs.low else 1.0
	while not l.trail.is_empty() and clock - float(l.trail[0][2]) > lasts:
		l.trail.pop_front()
	BoatTrips.draw_foam(l.wake.mesh as ImmediateMesh, l.trail, [], clock, lasts, Terrain.WATER_Y + 0.018)
	# the three of them
	var seen := (not Agents.HEADLESS and eye.is_on_screen()) or Lighters.watched
	var zoom := g.agents.rig.zoom if g.agents.rig != null else 0.0
	var lod := 2 if zoom > 24.0 else (1 if zoom > 13.0 else 0)
	var tl := Vector2i(floori(l.pos.x), floori(l.pos.y))
	var under := g.terrain.bridge.has(tl) or g.terrain.bridge.has(Vector2i(floori(l.pos.x + fwd.x * 0.9), floori(l.pos.y + fwd.y * 0.9)))
	if seen:
		var an := "pole_boat"
		if under:
			an = "raft_duck"
		elif l.state in ["in", "off"]:
			an = "raft_fend"
		elif l.state in ["land", "wait"] or l.held:
			an = "raft_wait"
		Chars.pose_lod(l.pole, an, clock, lod)
	var ashore := l.goer.node.get_parent() != l.node
	var bye := l.state == "land" and l.jobs == 0 and l.passing.is_empty()
	# the one in the bows: on their feet, but down on their heels under a bridge
	l.front.base = Vector3(0.12 * l.side, ModelsBoats.RAFT_TOP, 0.3) if l.state == "land" and l.t > HOP else Vector3(-0.06 * l.side, ModelsBoats.RAFT_TOP, 0.72)
	l.front.face = l.side * PI * 0.5 if l.state in ["in", "land"] else 0.0
	hands_off = maxf(hands_off, Lighters.work(l.front, l.node.transform, dt, "squat" if under else ("wave" if bye or (l.state == "in" and l.t > 0.8) else "idle"), seen, lod, clock, false))
	if ashore:
		hands_off = maxf(hands_off, Lighters.work(l.goer, transform, dt, "wave" if bye and l.t > HOP + 0.5 + EACH * 3.0 + 1.6 else "idle", seen, lod, clock, true))
	elif l.state == "land":   # the step onto the bank
		var f := smoothstep(0.7, HOP - 0.05, l.t)
		var to: Vector3 = l.node.transform.affine_inverse() * _ashore(l)
		l.goer.node.position = l.goer.base.lerp(to, f) + Vector3(0, 0.1 * sin(f * PI), 0)
		l.goer.node.rotation = Vector3(0, lerp_angle(l.goer.node.rotation.y, l.side * PI * 0.5, minf(1.0, dt * 6.0)), 0)
		if seen:
			Chars.pose_lod(l.goer.node, "walk" if f > 0.0 and f < 1.0 else "idle", clock, lod)
	elif l.state == "off" and l.t < 1.0:   # ...and back
		var f := smoothstep(0.0, 0.9, l.t)
		var from: Vector3 = l.node.transform.affine_inverse() * _ashore(l)
		l.goer.node.position = from.lerp(l.goer.base, f) + Vector3(0, 0.1 * sin(f * PI), 0)
		if seen:
			Chars.pose_lod(l.goer.node, "walk", clock, lod)
	else:
		if l.state == "off":
			Chars.set_seat(l.goer.node, "floor")
		l.goer.node.position = l.goer.base
		l.goer.node.rotation = Vector3(0, lerp_angle(l.goer.node.rotation.y, l.side * 0.7, minf(1.0, dt * 3.0)), 0)
		if seen:
			Chars.pose_lod(l.goer.node, "wave" if l.state in ["in", "off"] else "boat_gaze", clock, lod)
