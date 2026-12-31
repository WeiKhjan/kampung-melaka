class_name LogRaft
extends Node3D
## A raft of logs on its way down the river, from a Log Landing to the bank nearest the stores (Moving plans the way:
## Moving.plan). Thirty logs are lashed together with rattan at the landing, where everybody can see it done; one
## woodcutter poles the raft downstream, never up; at the bank it is broken up, the logs are carried into the store,
## and the raftsman walks home to their camp.
##   The raftsman is held as a festival holds its people (Unit.director). Not in a save: the logs count as lying at
## the landing (Moving.stock_for_save). If the landing is pulled down or moved on the way, or the raftsman is lost,
## the logs go into the stores at once (or back onto the landing's stack while the raft is still being tied): none
## is lost.

const LOGS := 30.0          # logs in a raft
const SPEED := 0.72         # tiles a second: the current and the pole
const LOAD := 20.0          # logs the raftsman carries into the store at a time

enum { COME, LASH, PUSH, FLOAT, MOOR, BREAK, CARRY }
const NAMES := ["come", "lash", "push", "float", "moor", "break", "carry"]

var m: Moving
var g: Game
var landing: Game.Bld
var at_i := 0
var at_j := 0
var man: Agents.Unit
var state := COME
var t := 0.0
var step := 0
var st := 0.0
var n := 0.0                # logs on the raft
var bank := 0.0             # ... laid on the bank at the far end
var hand := 0.0             # ... on the raftsman's shoulder
var start := Vector2.ZERO   # the water at the landing
var route := PackedVector2Array()
var ri := 1
var P := Vector2.ZERO
var H := 0.0
var vel := 0.0
var moor := Vector2.ZERO
var _lie := Vector2.INF     # where it lies at the bank (_berth)
var land := Vector2.ZERO
var store: Game.Bld
var done := false           # (Moving takes it off its list)
var floated := 0.0          # tiles it has gone (checks)
var upstream := 0.0         # ... of them against the river (checks: must stay 0)
var brought := 0.0          # logs it has brought into the stores (checks)
var lost := 0.0             # logs that went nowhere (checks: must stay 0)
var pace_mul := 1.0         # checks may hurry it
var raft_mi: MeshInstance3D
var wave: MeshInstance3D
var bank_mi: MeshInstance3D
var _k := -1
var _bk := -1
var _hold := false

func _init(mv: Moving, l: Game.Bld, who: Agents.Unit, pl: Dictionary) -> void:
	m = mv
	g = mv.g
	landing = l
	at_i = l.i
	at_j = l.j
	man = who
	man.director = self
	route = pl["route"]
	moor = pl["moor"]
	land = pl["land"]
	store = pl["store"]
	start = route[0]
	P = start
	H = 0.0
	name = "LogRaft"

func _ready() -> void:
	raft_mi = MeshInstance3D.new()
	raft_mi.visible = false
	add_child(raft_mi)
	wave = MeshInstance3D.new()
	wave.mesh = ModelsMoving.bow_wave()
	wave.visible = false
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raft_mi.add_child(wave)
	bank_mi = MeshInstance3D.new()
	bank_mi.visible = false
	add_child(bank_mi)

func name_of() -> String:
	return NAMES[state]

func _enter(s: int) -> void:
	state = s
	t = 0.0
	step = 0
	st = 0.0

func _sub(k: int) -> void:
	step = k
	st = 0.0

static func _ang(d: Vector2) -> float:
	return atan2(d.x, d.y)

static func _vec(a: float) -> Vector2:
	return Vector2(sin(a), cos(a))

func _fast() -> float:
	return maxf(pace_mul, 1.0)

## Where the raftsman stands to tie the raft: on the landing, at the water's edge.
func _edge() -> Vector2:
	var c := Vector2(landing.i + 0.5, landing.j + 0.5)
	return c + (start - c) * 0.34

# ---------- every step of the game ----------

func tick(dt: float) -> void:
	t += dt
	st += dt
	if not _sound():
		cancel()
		return
	match state:
		COME: _come(dt)
		LASH: _lash(dt)
		PUSH: _push(dt)
		FLOAT: _float(dt)
		MOOR: _moor(dt)
		BREAK: _break(dt)
		CARRY: _carry(dt)

func _sound() -> bool:
	if man == null or not g.agents.folk.has(man) or man.gone or not is_instance_valid(man.node) or man.director != self:
		return false
	if not g.blds.has(landing) or landing.i != at_i or landing.j != at_j:
		return false
	if state == CARRY and (store == null or not g.blds.has(store)):
		store = g.drop_for(land, "kayu")
		if store == null:
			return false
	var limit := 60.0 if state in [COME, LASH, PUSH, MOOR, BREAK] else 400.0
	return t < limit / maxf(pace_mul, 0.2) + 1.0 or state == COME or state == CARRY

# ---------- the raftsman on land ----------

func _walk(to: Vector2, dt: float, anim := "walk", pace := 1.2) -> bool:
	var u := man
	var d := to - u.pos
	var ln := d.length()
	var sp := D.WALK * pace * _fast()
	if ln <= maxf(sp * dt, 0.012):
		u.pos = to
		u.vel = 0.0
		return true
	u.pos += d / ln * sp * dt
	u.vel = sp
	u.anim = anim
	g.agents._face(u, d, dt)
	return false

func _walk_way(to: Vector2, dt: float, anim := "walk") -> bool:
	var u := man
	if u.pos.distance_to(to) < 0.06:
		u.vel = 0.0
		return true
	if u.pi >= u.path.size():
		if Sledge._tile(u.pos) == Sledge._tile(to) or st > 60.0:
			return _walk(to, dt, anim, 1.3)
		g.agents.go(u, to, true)
		if u.path.is_empty():
			return _walk(to, dt, anim, 1.3)
	u.speed = D.WALK * 1.25 * _fast()
	u.anim = anim
	if g.agents.step(u, dt):
		u.pos = to if u.pos.distance_to(to) < 0.3 else u.pos
		return u.pos.distance_to(to) < 0.06
	return false

func _turn_to(d: Vector2, dt: float) -> void:
	if d.length_squared() > 0.0001:
		man.node.rotation.y = lerp_angle(man.node.rotation.y, _ang(d), 1.0 - exp(-dt * 9.0))

func _item(slot: String, id: String) -> void:
	if not Agents.HEADLESS and man != null and is_instance_valid(man.node):
		Chars.set_item(man.node, slot, id)

# ---------- the trip ----------

func _come(dt: float) -> void:
	match step:
		0:   # to the landing
			if _walk_way(g.door(landing), dt) or t > 90.0 / maxf(pace_mul, 0.2):
				_sub(1)
		1:   # ... and onto it, to the water's edge
			if _walk(_edge(), dt) or st > 8.0:
				n = g.stock_take(landing, "kayu", LOGS)
				if n < LOGS - 0.01:   # (somebody has taken some of them meanwhile)
					cancel()
					return
				m.show_stack(landing)
				_enter(LASH)

## The logs are rolled in one by one and tied: two cross poles, rattan round every log.
func _lash(dt: float) -> void:
	man.anim = "raft_lash"
	man.vel = 0.0
	_turn_to(start - man.pos, dt)
	if t > 6.5 / _fast():
		_enter(PUSH)

func _push(dt: float) -> void:
	# aboard, the pole against the bank, and off
	var on := P - _vec(H) * 0.22
	if step == 0:
		if _walk(on, dt, "walk", 0.9) or st > 4.0:
			man.pos = on
			_item("r", "raft_pole")
			_sub(1)
	else:
		man.anim = "raft_push"
		man.vel = 0.0
		man.node.rotation.y = lerp_angle(man.node.rotation.y, H, 1.0 - exp(-dt * 6.0))
		if st > 1.5 / _fast():
			m.first("raft", self, func() -> Vector3: return Vector3(P.x, 0.0, P.y) if not done and state <= MOOR else Vector3.INF)
			_enter(FLOAT)

func _float(dt: float) -> void:
	_hold = _boat_ahead()
	var goal := 0.0 if _hold else SPEED * pace_mul
	if ri >= route.size() - 1:
		goal *= clampf(P.distance_to(route[route.size() - 1]) / 0.6, 0.25, 1.0)
	vel = move_toward(vel, goal, dt * 0.6 * _fast())
	var mv := vel * dt
	var was := P
	while mv > 0.0 and ri < route.size():
		var seg := route[ri] - P
		var ln := seg.length()
		if ln <= mv:
			P = route[ri]
			ri += 1
			mv -= ln
		else:
			P += seg / ln * mv
			mv = 0.0
	floated += was.distance_to(P)
	upstream += maxf(was.y - P.y, 0.0)   # (the river runs toward greater z)
	if ri < route.size():
		var d := route[mini(ri + 1, route.size() - 1)] - P
		H = lerp_angle(H, _ang(d), 1.0 - exp(-dt * 1.6 * _fast()))
	_ride(dt)
	if ri >= route.size():
		vel = 0.0
		_enter(MOOR)

## The raftsman on the raft: poling, fending off at a bend, down under a bridge.
func _ride(dt: float) -> void:
	var u := man
	u.pos = P - _vec(H) * 0.22
	u.vel = 0.0
	u.node.rotation.y = lerp_angle(u.node.rotation.y, H, 1.0 - exp(-dt * 6.0))
	var tl := Sledge._tile(P)
	var ahead := Sledge._tile(P + _vec(H) * 0.8)
	if g.terrain.bridge.has(tl) or g.terrain.bridge.has(ahead):
		u.anim = "raft_duck"
	elif _hold:
		u.anim = "raft_wait"
	elif ri < route.size() - 1 and absf(angle_difference(_ang(route[ri] - P), _ang(route[mini(ri + 2, route.size() - 1)] - route[ri]))) > 0.3:
		u.anim = "raft_fend"
	else:
		u.anim = "pole_boat"

## A sampan crossing right ahead: the raft is held back with the pole until it is past.
var _scan := 0.0
var _boat := false
func _boat_ahead() -> bool:
	_scan -= 1.0
	if _scan > 0.0:
		return _boat
	_scan = 8.0
	_boat = false
	var at := P + _vec(H) * 1.0
	for u in g.agents.folk:
		if u.afloat and u != man and u.pos.distance_squared_to(at) < 1.0:
			_boat = true
			break
	var own := m.rowboat(true)
	if not _boat and own != Vector2.INF and own.distance_squared_to(at) < 1.2:
		_boat = true   # (the player themselves, out on the water just ahead)
	if not _boat:
		for o in m.rafts:   # two rafts: the one behind keeps its distance
			if o != self and o.state == FLOAT and o.P.distance_squared_to(at) < 1.6 and o.P.y > P.y:
				_boat = true
	return _boat

func _moor(dt: float) -> void:
	match step:
		0:   # in to the bank
			var to := _berth()
			P = P.move_toward(to, dt * 0.25 * _fast())
			_ride(dt)
			man.anim = "raft_fend"
			if P.distance_to(to) < 0.01 or st > 4.0:
				_item("r", "")
				_sub(1)
		1:   # ashore
			if _walk(_shore(), dt, "walk", 0.9) or st > 5.0:
				_enter(BREAK)

## Where it lies while it is broken up: as near the bank as it still floats clear of it (the bank is drawn out
## into the water tiles: nearer than this the logs would lie inside it), and clear of rocks and moored boats.
func _berth() -> Vector2:
	if _lie == Vector2.INF:
		_lie = moor
		var d := (land - moor).normalized()
		var along := Vector2(-d.y, d.x)
		for side: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
			for k in range(6, -9, -1):
				var q := moor + d * (k * 0.1) + along * side
				if _floats(q):
					_lie = q
					return _lie
	return _lie

## Has the raft room to lie here: water all round it, no rock and no moored boat in its way?
func _floats(q: Vector2) -> bool:
	if Terrain.water_dist(q.x, q.y) > -0.45 or g.terrain.tile(int(floorf(q.x)), int(floorf(q.y))) != Terrain.WATER or g.terrain.ferry.has(Vector2i(int(floorf(q.x)), int(floorf(q.y)))):
		return false
	for sn: Vector3 in g.terrain.snags:
		if q.distance_to(Vector2(sn.x, sn.y)) < sn.z + 0.6:
			return false
	var own := m.rowboat()   # (the player's own sampan lies by the bank nearest the palace as well)
	if own != Vector2.INF and q.distance_to(own) < Later.of("boating").TIP + 0.8:
		return false
	for b: Transform3D in g.terrain._berths:   # (a moored sampan is longer than its snag)
		var c := Vector2(b.origin.x, b.origin.z)
		var ax := Vector2(b.basis.z.x, b.basis.z.z).normalized() * 0.6
		if Moving.seg_dist(q, c - ax, c + ax) < 0.9:
			return false
	return true

func _shore() -> Vector2:
	return land + (moor - land) * 0.22

## The lashings are cut, the logs rolled up onto the bank.
func _break(dt: float) -> void:
	man.anim = "raft_lash"
	man.vel = 0.0
	_turn_to(P - man.pos, dt)
	var e := clampf((t * _fast() - 1.4) / 3.2, 0.0, 1.0)
	var out := LOGS * e
	if out > bank + 0.5 or e >= 1.0:
		var mv := minf(n, (LOGS if e >= 1.0 else floorf(out / 5.0) * 5.0) - bank)
		if mv > 0.0:
			n -= mv
			bank += mv
	if e >= 1.0 and n <= 0.01:
		n = 0.0
		_enter(CARRY)

func _carry(dt: float) -> void:
	var u := man
	match step:
		0:   # a load on the shoulder
			if _walk(_shore(), dt):
				var room := g.cap - float(g.res["kayu"])
				if room < minf(LOAD, bank) and t < 120.0 / maxf(pace_mul, 0.2):
					u.anim = "squat"   # the stores are full: they wait by the logs
					u.vel = 0.0
					return
				u.anim = Cargo.UP[3]
				u.vel = 0.0
				if hand <= 0.0:
					hand = minf(LOAD, bank)
					bank -= hand
					_item("shoulder", Cargo.item(Cargo.pack("kayu", 3, 1)))
					st = 0.0
				elif st > 0.6 / _fast():
					_sub(1)
		1:   # into the store
			if _walk_way(g.door(store), dt, "carry_log"):
				_sub(2)
		2:
			u.anim = Cargo.DOWN[3]
			u.vel = 0.0
			if st > 0.5 / _fast():
				var before := float(g.res["kayu"])
				g.dropoff(null, store, "kayu", hand, Vector3(u.pos.x, 1.0, u.pos.y))
				var got := float(g.res["kayu"]) - before
				brought += got
				lost += hand - got
				hand = 0.0
				_item("shoulder", "")
				if bank > 0.01:
					_sub(3)
				else:
					_finish()
		3:   # back for the rest
			if _walk_way(_shore(), dt):
				t = 0.0
				_sub(0)

func _finish() -> void:
	_release()
	done = true

func _release() -> void:
	if man != null:
		man.dv = Vector3.ZERO
		if man.director == self:
			_item("r", "")
			_item("shoulder", "")
			man.director = null
	man = null

## The trip ends here and now: while the raft is still being tied the logs go back onto the landing's stack, later
## into the stores; what finds no room in either is counted as lost (the checks see that it is nothing).
func cancel() -> void:
	var all := n + bank + hand
	if all > 0.0:
		var back := 0.0
		if state <= LASH and g.blds.has(landing):
			back = g.stock_put(landing, "kayu", all)
			m.show_stack(landing)
		if all - back > 0.01:
			var got := g.add("kayu", all - back, Vector3(P.x, 1.0, P.y))
			brought += got
			lost += all - back - got
	n = 0.0
	bank = 0.0
	hand = 0.0
	_release()
	done = true

## What is on the way, for a save: it counts as lying at the landing.
func cargo() -> float:
	return n + bank + hand

# ---------- what is seen ----------

func _process(dt: float) -> void:
	if raft_mi == null or done:
		return
	var a = g.agents
	var clock = a.clock
	# the raft: the logs come in one by one while it is tied; all of them while it floats; fewer as it is broken up
	var k := 0
	if state == LASH:
		k = clampi(1 + int(t * _fast() / 0.62), 1, 8)
	elif state in [PUSH, FLOAT, MOOR]:
		k = 8
	elif state == BREAK:
		k = clampi(int(ceilf(n / LOGS * 7.0)), 0, 7)
	if k != _k:
		_k = k
		raft_mi.visible = k > 0
		if k > 0 and not Agents.HEADLESS:
			raft_mi.mesh = ModelsMoving.raft(k)
	var rough := 0.0
	for rp: Vector3 in Terrain.rapids():
		rough = maxf(rough, 1.0 - clampf(Vector2(rp.x, rp.y).distance_to(P) / 1.6, 0.0, 1.0))
	var bob := sin(clock * 2.1) * (0.004 + 0.012 * rough)
	var roll := sin(clock * 1.5 + 1.0) * (0.012 + 0.05 * rough) + sin(clock * 6.0) * 0.03 * rough
	raft_mi.transform = Transform3D(Basis(Vector3.UP, H) * Basis(Vector3(0, 0, 1), roll) * Basis(Vector3.RIGHT, sin(clock * 1.9) * 0.01 + sin(clock * 5.0) * 0.03 * rough), Vector3(P.x, Terrain.WATER_Y + bob, P.y))
	wave.visible = state == FLOAT and vel > 0.1
	if wave.visible:
		var s := clampf(vel / SPEED, 0.3, 1.2)
		wave.scale = Vector3(1.0, 1.0, 0.7 + 0.3 * s + 0.08 * sin(clock * 7.0))
	# the logs on the bank
	var bk := clampi(int(ceilf(bank / 5.0)), 0, 8)
	if bk != _bk:
		_bk = bk
		bank_mi.visible = bk > 0
		if bk > 0 and not Agents.HEADLESS:
			bank_mi.mesh = ModelsMoving.landing_logs(bk)
			var side := land + (moor - land) * 0.05
			var d := (moor - land).normalized()
			bank_mi.transform = Transform3D(Basis(Vector3.UP, _ang(d) + PI * 0.5), Vector3(side.x - d.y * 0.3, a.ground_y(land) + 0.01, side.y + d.x * 0.3))
	# the raftsman (held: nobody else poses them)
	if man != null and man.director == self and is_instance_valid(man.node):
		man.at += dt
		if (state == PUSH and step == 1) or state == FLOAT or (state == MOOR and step == 0):
			man.node.position = Vector3(man.pos.x, Terrain.WATER_Y + 0.052 + bob, man.pos.y)
		else:
			a._place(man)
		if not Agents.HEADLESS and man.node.visible:
			Chars.pose(man.node, man.anim, man.at)
