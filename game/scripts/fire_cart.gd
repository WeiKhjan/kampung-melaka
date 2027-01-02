class_name FireCart
extends Node3D
## The buffalo cart of a fire watch: two wheels, water jars, squirts and hooks aboard, one buffalo in the shafts. It stands
## ready in the watch's yard, its tail under the shed, its head to the gate. For a fire farther off than a short run
## (FAR_FROM) the men climb on as the drum goes and it is driven there at a trot, stops a little way off where there is
## room, they jump down with their tools and run the last bit; it waits with its driver, is turned round, takes them home
## when the cheering is over, and is backed into its yard again.
##   One cart to a watch: if it is out, or if no cart can get there (over water, a hanging bridge, between trees), the men
## run as they do for a fire near by (Rescue.FireAct._team); they are in time either way (Hazard.Fire.due).
##   It keeps to the middle of free tiles: never over a plot, a tree, water or steep ground. People are shown going round it
## (Moving.give_room). Only for show: no dice of the game's, nothing in a save, and none in a short run.
##   The trip is a scene of its own (Trip), whose people are the driver and, on the way home, the crew.

const FAR_FROM := 9.0                # tiles of way from which the cart is taken
const TROT := 4.0                    # tiles a second at a trot,
const TROT_MOST := 4.9               # ...and at most, when it has very far to go;
const FRESH := [1.0, 1.07, 1.14]     # the beast of a higher level is the better one
const IN := 10.5                     # seconds: a way that would take it longer is gone faster
const OFF := [1.0, 0.75, 0.5]        # seconds until everybody is on and it is off, by the level
const DOWN := 0.4                    # seconds for the jump down
const HOME := 1.5                    # tiles a second on the way home
const HITCH := 0.76                  # from the buffalo's middle back to the axle
const WHEEL := 0.17                  # radius of a wheel
const GAUGE := 0.205                 # a wheel's distance from the middle
const DECK := 0.215
const HALF := 0.33                   # half the length of the bed
const WIDE := 0.26                   # half its width, hubs and all
const BEAST := Vector2(1.52, 1.53)   # where the buffalo stands in the yard (the watch's own coordinates),
const GATE := Vector2(1.52, 2.52)    # and where the axle stands when the cart is turned before its gate
const ROOM := 2.6                    # tiles from the front of the burning house at which it likes to stop
const SEATS := [Vector2(-0.085, 0.2), Vector2(0.085, -0.19), Vector2(-0.085, -0.19), Vector2(0.085, 0.2)]   # the driver, then the crew (from the axle: to the side, forward)

enum { YARD, BOARD, OUT, GET_DOWN, WAIT, TURN, CALL, BACK, GATE_TURN, BACK_IN, NARROW }
const NAMES := ["yard", "board", "out", "get down", "wait", "turn", "call", "back", "gate turn", "back in", "narrow"]

var hz: Hazard
var g: Game
var watch: Game.Bld
var state := YARD
var t := 0.0                 # seconds in this state
var trip: Trip
var fire: Hazard.Fire
var driver: Agents.Unit      # (Moving.give_room asks for it)
var drawn_by := 2            # (the same)
var ahead := 0.42            # (the same: how far before the buffalo's middle the way has to be clear)
var girth := 0.37            # (the same: how far to either side; the wheels are wider than the runners of a sledge)
var P := Vector2.ZERO        # the buffalo
var H := 0.0
var S := Vector2.ZERO        # the axle
var SH := 0.0
var vel := 0.0
var pace := 4.0
var route := PackedVector2Array()
var marks := PackedFloat32Array()   # how far along the route each of its points lies
var gone := 0.0
var spin := [0.0, 0.0]       # how far each wheel has turned (left, right)
var moved := [0.0, 0.0]      # ...and how far each has rolled (checks)
var trips := 0
var _turn := {}
var _land: AStarGrid2D        # the land as it was when it set out for home
var _at := [-1, -1, 0.0, -1]  # where and at what level the watch stood when the cart was put there
# what is seen
var holder: Node3D
var rig: PenBeast.Rig
var far: MeshInstance3D
var body: MeshInstance3D
var wheels: Array[MeshInstance3D] = []
var shafts: Array[MeshInstance3D] = []
var _fly := 3.0

## The scene of one trip.
class Trip extends Festival.Act:
	var cart: FireCart
	func tick(dt: float) -> void:
		cart.tick(dt)
	func where() -> Vector3:
		return Vector3(cart.P.x, 0, cart.P.y)

func _init(h: Hazard, b: Game.Bld) -> void:
	hz = h
	g = h.g
	watch = b
	name = "FireCart"

func _ready() -> void:
	holder = Node3D.new()
	add_child(holder)
	rig = PenBeast.Rig.new(PenBeast.SIZE)
	holder.add_child(rig.root)
	far = MeshInstance3D.new()
	far.mesh = Models.mesh("kerbau_pen")
	far.scale = Vector3.ONE * PenBeast.SIZE
	far.visible = false
	holder.add_child(far)
	var yoke := MeshInstance3D.new()
	yoke.mesh = ModelsMoving.yoke()
	rig.body.add_child(yoke)
	body = MeshInstance3D.new()
	body.set_meta(&"shade_size", Vector2(1.0, 1.6))
	body.add_to_group(&"afoot")   # (Soles)
	add_child(body)
	for k in 2:
		var w := MeshInstance3D.new()
		w.mesh = ModelsMoving.cart_wheel()
		w.position = Vector3(GAUGE * (-1.0 if k == 0 else 1.0), WHEEL, 0)
		body.add_child(w)
		wheels.append(w)
		var s := MeshInstance3D.new()
		s.mesh = ModelsMoving.shaft()
		add_child(s)
		shafts.append(s)
	park()

static func _ang(d: Vector2) -> float:
	return atan2(d.x, d.y)

static func _vec(a: float) -> Vector2:
	return Vector2(sin(a), cos(a))

static func _tile(p: Vector2) -> Vector2i:
	return Vector2i(clampi(floori(p.x), 0, Terrain.N - 1), clampi(floori(p.y), 0, Terrain.N - 1))

func name_of() -> String:
	return NAMES[state]

# ---------- in the yard ----------

func _w(p: Vector2) -> Vector2:
	return g.agents._world(watch, p.x, p.y)

func _outward() -> float:
	return _ang(_w(GATE) - _w(BEAST))

func _there() -> Array:
	return [watch.i, watch.j, watch.rot, watch.lvl]

## Into its yard, here and now: nothing of a trip is left.
func park() -> void:
	var was := trip
	trip = null
	fire = null
	driver = null
	_land = null
	state = YARD
	t = 0.0
	vel = 0.0
	ahead = 0.42
	_at = _there()
	P = _w(BEAST)
	H = _outward()
	SH = H
	S = P - _vec(H) * HITCH
	if rig != null:
		rig.trot(0.0)
		rig.stand_fresh()
		body.mesh = ModelsMoving.fire_cart(watch.lvl)
	if was != null and g.fest != null and g.fest.acts.has(was):
		for p in was.parts:
			p.u.dv = Vector3.ZERO
		g.fest._close(was)

## Once in a while (Hazard.tick): the watch has been moved, turned or raised; the trip's scene was closed by somebody else.
func look() -> void:
	if state == YARD:
		if _at != _there():
			park()
	elif g.fest == null or trip == null or not g.fest.acts.has(trip) or g.works.busy(watch):
		park()

func _enter(s: int) -> void:
	state = s
	t = 0.0

# ---------- ways ----------

## The land as a cart sees it: what stands on it, trees, water without a bridge and steep ground are closed.
static func land(g: Game) -> AStarGrid2D:
	var a := AStarGrid2D.new()
	a.region = Rect2i(0, 0, Terrain.N, Terrain.N)
	a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	a.update()
	var tr := g.terrain
	var n := Terrain.N
	var free := PackedByteArray()
	free.resize(n * n)
	for j in n:
		for i in n:
			var q := Vector2i(i, j)
			if g.grid.is_point_solid(q) or tr.is_tree(i, j):
				a.set_point_solid(q)
				continue
			var o: Game.Bld = g.occ.get(q)
			var road := o != null and (o.id == "jalan" or o.id == "laluan")
			var shut: bool = (o != null and not road) or tr.ferry.get(q, 0) == 1 or (Gorge.on and tr.bridge.has(q))
			if not shut and not road and Terrain.hill(i + 0.5, j + 0.5) > 0.02:   # (no cart goes up steps)
				var h := tr.walk_y(i + 0.5, j + 0.5)
				for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
					shut = shut or absf(tr.walk_y(i + 0.5 + d.x, j + 0.5 + d.y) - h) > STEEP
			if shut:
				a.set_point_solid(q)
			else:
				free[j * n + i] = 1 if road else (2 if FireCart._wet(q) else 3)
	for k in free.size():   # rather along a road, not with its feet in the sea, and where there is a choice not close along walls and trees
		if free[k] > 0:
			var i := k % n
			var close := i == 0 or i == n - 1 or k < n or k >= n * (n - 1) or free[k - 1] == 0 or free[k + 1] == 0 or free[k - n] == 0 or free[k + n] == 0
			var w := [0.0, 0.8, 2.0, 1.0][free[k]] as float * (1.4 if close else 1.0)
			if w != 1.0:
				a.set_point_weight_scale(Vector2i(i, k / n), w)
	return a

## At the very edge of the water?
static func _wet(q: Vector2i) -> bool:
	return Terrain.water_dist(q.x + 0.5, q.y + 0.5) < 0.7

const SWING := 0.24
const STEEP := 0.22          # a rise from one tile to the next

static func _open(a: AStarGrid2D, q: Vector2i) -> bool:
	return a.region.has_point(q) and not a.is_point_solid(q)

## How much of the line between two points lies on closed ground: tenths of a tile, as a share of a tile.
static func _shut(a: AStarGrid2D, from: Vector2, to: Vector2) -> float:
	var n := 0.0
	var steps := maxi(1, ceili(from.distance_to(to) / 0.1))
	for k in range(steps + 1):
		n += 0.0 if _open(a, _tile(from.lerp(to, float(k) / steps))) else 0.1
	return n

static func _line(a: AStarGrid2D, from: Vector2i, to: Vector2i) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q: Vector2i in a.get_id_path(from, to):
		out.append(Vector2(q.x + 0.5, q.y + 0.5))
	return out

static func _length(r: PackedVector2Array) -> float:
	var n := 0.0
	for k in range(1, r.size()):
		n += r[k].distance_to(r[k - 1])
	return n

## Where the cart would stop for a fire there, and the way: the tiles' middles from its gate on. Nothing: no cart gets near.
func _way_to(v: Festival.Venue, a: AStarGrid2D) -> PackedVector2Array:
	var none := PackedVector2Array()
	var start := _tile(_w(GATE))
	if not _open(a, start):
		return none
	var front := v.at(v.w * 0.5, v.d + 0.8)
	var spots: Array = []
	var c := _tile(front)
	for dj in range(-6, 7):
		for di in range(-6, 7):
			var q := c + Vector2i(di, dj)
			if not _open(a, q):
				continue
			var d := front.distance_to(Vector2(q.x + 0.5, q.y + 0.5))
			if d < 1.9 or d > 6.0:
				continue
			var tight := 0
			for e: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
				tight += 0 if _open(a, q + e) and not FireCart._wet(q + e) else 1
			spots.append([absf(d - ROOM) + 0.3 * tight, q])
	spots.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var best := none
	var bn := 1e9
	for e: Array in spots.slice(0, 16):
		var r := FireCart._line(a, start, e[1])
		if r.size() >= 2 and g.path_time(r[r.size() - 1], front) * D.WALK < 9.0:   # (and from there they can run the rest)
			var hv := (r[r.size() - 1] - r[r.size() - 2]).normalized()   # is there room to turn it round?
			var s := r[r.size() - 1] - hv * HITCH
			var n := minf(_sweep(a, s, s, _ang(hv), PI), _sweep(a, s, s, _ang(hv), -PI))
			if n < bn:
				bn = n
				best = r
			if n < 1.0:
				break
	return best

func _set_route(pts: PackedVector2Array, a: AStarGrid2D) -> void:
	# round a corner with something on its inner side it swings out, as the cart behind cuts the corner
	var out := pts.duplicate()
	for k in range(1, pts.size() - 1):
		var turn := (pts[k + 1] - pts[k]).normalized() - (pts[k] - pts[k - 1]).normalized()
		if turn.length() > 0.3 and not _open(a, _tile(pts[k] + turn.normalized() * 0.8)):
			out[k] -= turn.normalized() * SWING
	route = Sledge._round(out)
	marks = PackedFloat32Array([0.0])
	for k in range(1, route.size()):
		marks.append(marks[k - 1] + route[k].distance_to(route[k - 1]))
	gone = 0.0

func _along(d: float) -> Vector2:
	var k := clampi(marks.bsearch(d), 1, route.size() - 1)
	var seg := marks[k] - marks[k - 1]
	return route[k - 1].lerp(route[k], clampf((d - marks[k - 1]) / maxf(seg, 0.0001), 0.0, 1.0))

## The axle goes from where it was to `to`, the cart turns to `h`: the wheels turn as far as each has rolled.
func _roll(to: Vector2, h: float) -> void:
	var fwd := (to - S).dot(_vec(lerp_angle(SH, h, 0.5)))
	var dh := angle_difference(SH, h)
	for k in 2:
		var ds := fwd + dh * GAUGE * (1.0 if k == 0 else -1.0)
		spin[k] = fposmod(spin[k] + ds / WHEEL, TAU)
		moved[k] += absf(ds)
	S = to
	SH = h

## A step along the route. True at its end.
func _go(dt: float, goal: float) -> bool:
	var left := marks[marks.size() - 1] - gone
	if left <= 0.01:
		vel = 0.0
		rig.step(0.0, 0.0, dt)
		return true
	goal = minf(goal, maxf(0.35, sqrt(2.0 * 7.0 * left)))
	var want := _ang(_along(gone + 0.28) - _along(gone - 0.12))
	var diff := angle_difference(H, want)
	goal *= clampf(1.15 - absf(diff) / 1.5, 0.35, 1.0)
	vel = move_toward(vel, goal, dt * (5.0 if goal > vel else 9.0))
	var ds := minf(vel * dt, left)
	gone += ds
	P = _along(gone)
	var turned := clampf(diff, -dt * (2.0 + vel * 1.6), dt * (2.0 + vel * 1.6))
	H = wrapf(H + turned, -PI, PI)
	rig.trot(vel)
	rig.step(ds, turned, dt)
	var d := P - S
	_roll(P - d.normalized() * HITCH, _ang(d))
	return false

# ---------- a trip ----------

## Off to a fire, if it is far enough and a cart can get there. The crew must be cast already; false: they run.
func set_out(f: Hazard.Fire, act: Rescue.FireAct) -> bool:
	if state != YARD or g.run != null or g.fest == null or not watch.node.visible or g.works.busy(watch):
		return false
	var crew := act.team.filter(func(p: Festival.Part) -> bool: return p.extra != "")
	var walk := g.path_time(g.door(watch), act.v.at(act.v.w * 0.5, act.v.d + 0.5))
	if crew.is_empty() or walk * D.WALK < FAR_FROM * 0.8:
		return false
	var open := FireCart.land(g)
	var way := _way_to(act.v, open)
	if way.is_empty() or FireCart._length(way) < FAR_FROM - ROOM:
		return false
	var l := clampi(watch.lvl, 1, 3) - 1
	var ln := FireCart._length(way) + P.distance_to(way[0])
	var v := clampf(ln / IN, TROT, TROT_MOST) * float(FRESH[l]) * (1.0 + 0.2 * Rescue.hero(g))
	var rest := g.path_time(way[way.size() - 1], act.v.at(act.v.w * 0.5, act.v.d + 0.5)) * D.WALK
	var due := float(OFF[l]) + ln / v + 1.2 + DOWN + rest / Rescue.RUN
	if due > walk * D.WALK / Rescue.haste(walk) / Rescue.FAR_RUN + 2.5:   # (it would have to go a long way round: they are there sooner on foot)
		return false
	park()
	pace = v
	var who: Festival.Part = g.fest.cast("@bomba", D.COMM, _w(GATE))
	if who == null:
		return false
	var pts := PackedVector2Array([P])
	pts.append_array(way)
	_set_route(pts, open)
	trip = Trip.new()
	trip.cart = self
	trip.mid = act.mid
	fire = f
	driver = who.u
	who.act = trip
	trip.parts.append(who)
	who.u.pos = _w(Vector2(1.0, 1.9))
	f.due = due + 1.0
	g.fest.run(trip, "fire_cart")
	trips += 1
	for p in [who] + crew:
		p.mode = Festival.MARCH
		p.u.path = PackedVector2Array()
		p.u.pi = 0
		p.u.node.visible = true
	rig.down_to = 0.0
	_from.clear()
	for p: Festival.Part in [who] + crew:
		_from[p] = p.u.pos
	g.sound.emit("cart", Vector3(P.x, 0, P.y))
	_enter(BOARD)
	return true

var _from := {}              # a part -> where they were when they began to climb on or to jump down

func _crew() -> Array:
	if state in [BOARD, OUT, GET_DOWN]:
		var act := fire.act as Rescue.FireAct if fire != null else null
		return act.team.filter(func(p: Festival.Part) -> bool: return p.extra != "") if act != null else []
	return trip.parts.slice(1)

func _seat(k: int) -> Vector2:
	var hv := _vec(SH)
	var left := Vector2(hv.y, -hv.x)
	if k >= SEATS.size():   # no more room: they run at the buffalo's side
		return P - _vec(H) * 0.05 + Vector2(_vec(H).y, -_vec(H).x) * 0.34
	return S + left * SEATS[k].x + hv * SEATS[k].y

## Everybody in their place on the cart, or so far on the way up to it.
func _aboard(up := 1.0) -> void:
	var all: Array = [trip.parts[0]] + _crew()
	for k in all.size():
		var p: Festival.Part = all[k]
		if p.mode != Festival.MARCH:
			continue
		var u := p.u
		var to := _seat(k)
		var runs := k >= SEATS.size()
		if up >= 1.0:
			u.pos = to
			u.node.rotation.y = H if runs else SH
			u.dv = Vector3.ZERO if runs else Vector3(0, DECK, 0)
			u.anim = ("run" if vel > 1.8 else ("walk" if vel > 0.05 else "idle")) if runs else ("sledge_ride" if k == 0 else "sit_floor")
			u.vel = vel if runs else 0.0
		else:
			var from: Vector2 = _from.get(p, u.pos)
			var q := clampf(up * 1.25 - 0.06 * k, 0.0, 1.0)
			u.pos = from.lerp(to, smoothstep(0.0, 1.0, q))
			u.dv = Vector3.ZERO if runs else Vector3(0, DECK * smoothstep(0.55, 0.95, q) + 0.1 * sin(PI * clampf((q - 0.5) * 2.0, 0.0, 1.0)), 0)
			u.anim = "run" if q < 0.95 else ("idle" if runs else "sit_floor")
			var d := to - from
			if d.length() > 0.05:
				u.node.rotation.y = lerp_angle(_ang(d), SH, smoothstep(0.7, 1.0, q))

func _driver_stands(dt: float) -> void:
	var p := trip.parts[0]
	var hv := _vec(H)
	var to := P + hv * 0.12 - Vector2(hv.y, -hv.x) * 0.33
	var u := p.u
	var d := to - u.pos
	u.dv = u.dv.move_toward(Vector3.ZERO, dt * 1.2)
	if d.length() > 0.03:
		u.pos += d.limit_length(dt * maxf(1.3, vel * 1.3))
		u.anim = "walk"
		u.vel = 1.0
		u.node.rotation.y = lerp_angle(u.node.rotation.y, _ang(d) if d.length() > 0.12 else H, 1.0 - exp(-dt * 9.0))
	else:
		u.vel = 0.0
		u.anim = ("sledge_pat" if fmod(t, 9.0) < 3.0 else "sledge_stand") if vel == 0.0 else "sledge_lead"
		u.node.rotation.y = lerp_angle(u.node.rotation.y, H, 1.0 - exp(-dt * 9.0))

## Anybody the trip cannot do without is gone, or the watch is.
func _sound() -> bool:
	return trip != null and not trip.parts.is_empty() and trip.parts[0].u == driver and not driver.gone and is_instance_valid(driver.node) \
		and g.blds.has(watch) and watch.node != null and t < 90.0

func tick(dt: float) -> void:
	t += dt
	if not _sound():
		park()
		return
	var l := clampi(watch.lvl, 1, 3) - 1
	match state:
		BOARD:
			rig.step(0.0, 0.0, dt)
			_aboard(t / float(OFF[l]))
			if t >= float(OFF[l]):
				_enter(OUT)
		OUT:
			ahead = 0.42 + 0.3 * vel
			var there := _go(dt, pace)
			_aboard()
			if there or not _wanted() or t > fire.due + 2.0:
				_drop()
		GET_DOWN:
			vel = 0.0
			rig.step(0.0, 0.0, dt)
			_driver_stands(dt)
			for p: Festival.Part in _crew():
				if p.mode != Festival.MARCH:
					continue
				var q := clampf(t / DOWN, 0.0, 1.0)
				var hv := _vec(SH)
				var side := Vector2(hv.y, -hv.x) * (signf((_from[p] - S).dot(Vector2(hv.y, -hv.x))) + 0.001)
				p.u.pos = (_from[p] as Vector2).lerp(S + side * 0.42 + hv * (_from[p] - S).dot(hv), q)
				p.u.dv = Vector3(0, DECK * (1.0 - q * q) + 0.12 * sin(PI * q), 0)
				p.u.anim = "run"
			if t >= DOWN:
				_let_run()
				ahead = 0.42
				_enter(WAIT)
		WAIT:
			rig.trot(0.0)
			rig.step(0.0, 0.0, dt)
			_driver_stands(dt)
			if t > 1.5 and not _wanted() and not g.fest.acts.has(fire.act):
				_begin_home()
		TURN:
			if _turning(dt):
				_enter(CALL)
				for p in _crew():
					g.fest.send(p, _w_cart(Vector2(0.12 * (1 if p.u.pos.x > S.x else -1), -0.55)), null)
			_driver_stands(dt)
		CALL:
			rig.step(0.0, 0.0, dt)
			if t < 12.0 and _crew().any(func(p: Festival.Part) -> bool: return p.mode == Festival.GO):
				_driver_stands(dt)
				_from.clear()
			else:
				if _from.is_empty():
					_up_t = t
					for p: Festival.Part in trip.parts:
						_from[p] = p.u.pos
						p.mode = Festival.MARCH
				_aboard((t - _up_t) / 1.3)
				if t - _up_t >= 1.3:
					_enter(BACK)
		BACK:
			var there := _go(dt, HOME * (1.5 if marks[marks.size() - 1] > 25.0 else 1.0))
			_aboard()
			if there:
				var men := _crew()
				for k in men.size():   # down at the tail, to either side of it: clear of the buffalo as it comes round
					var p: Festival.Part = men[k]
					p.u.dv = Vector3.ZERO
					p.u.pos = _w_cart(Vector2(0.36 if k % 2 == 0 else -0.36, -0.42 - 0.24 * (k / 2)))
					g.fest.let_go(p)
				trip.parts.resize(1)
				_enter(GATE_TURN if _turn_to(_w(GATE), _outward()) < 1.0 else NARROW)
		GATE_TURN:
			if _turning(dt):
				_enter(BACK_IN)
			_driver_stands(dt)
		NARROW:   # no room before the gate to turn it: it is taken in when nobody looks, or after a while
			rig.step(0.0, 0.0, dt)
			_driver_stands(dt)
			if t > 1.0 and not driver.seen or t > 30.0:
				park()
		BACK_IN:
			var to := _w(BEAST)
			var step_ := minf(dt * 0.55, P.distance_to(to))
			vel = -0.55
			rig.step(-step_, 0.0, dt)
			P = P.move_toward(to, step_)
			H = _outward()
			_roll(P - _vec(H) * HITCH, H)
			_driver_stands(dt)
			if P.distance_to(to) < 0.005:
				park()

var _up_t := 0.0

func _w_cart(p: Vector2) -> Vector2:
	var hv := _vec(SH)
	return S + Vector2(hv.y, -hv.x) * p.x + hv * p.y

func _wanted() -> bool:
	return fire != null and hz.fires.has(fire)

func _drop() -> void:
	_from.clear()
	for p: Festival.Part in _crew():
		_from[p] = p.u.pos
	_enter(GET_DOWN)

## From the cart to the fire on foot.
func _let_run() -> void:
	var act := fire.act as Rescue.FireAct if fire != null else null
	for p: Festival.Part in _crew():
		p.u.dv = Vector3.ZERO
		if p.mode == Festival.MARCH:
			p.mode = Festival.GO
			g.fest.send(p, p.goal if _wanted() else p.u.pos, act.v if act != null else null)

## The fire is out and the cheering over (Hazard, before that scene is closed): the crew belongs to the trip again.
func take_back(act: Rescue.FireAct) -> void:
	if trip == null or fire == null or fire.act != act:
		return
	if state in [BOARD, OUT, GET_DOWN]:   # (it went out while they were on the road)
		_let_run()
		vel = 0.0
		_enter(WAIT)
	for p: Festival.Part in act.team:
		if p.extra != "" and act.parts.has(p):
			act.parts.erase(p)
			p.act = trip
			p.walk = "walk"
			p.speed = 1.5
			p.next = []
			trip.parts.append(p)

## The way home from where it stands; turned into it first. None (somebody has built on it): it is in its yard at once.
func _begin_home() -> void:
	var a := FireCart.land(g)
	_land = a
	var from := _tile(S)
	var to := _tile(_w(GATE))
	if not _open(a, from) and a.region.has_point(from):
		a.set_point_solid(from, false)
	var way := FireCart._line(a, from, to) if _open(a, to) else PackedVector2Array()
	if way.size() < 2:
		park()
		return
	# at the gate the axle comes to where it is turned, if there is room for the buffalo beyond it
	var last := (way[way.size() - 1] - way[way.size() - 2]).normalized()
	if _open(a, _tile(way[way.size() - 1] + last * (HITCH + 0.4))):
		way.append(way[way.size() - 1] + last * HITCH)
	# which way to face, and where to join the way: what stands round it must let the buffalo stand there
	var h := _ang(way[1] - S)
	var join := 1
	var bs := 1e9
	for q in 24:
		var v := _vec(TAU * q / 24.0)
		var p := S + v * HITCH
		var n := 4.0 * (_shut(a, S, S + v * (HITCH + 0.42)) + _shut(a, S + v * 0.3 + Vector2(v.y, -v.x) * 0.2, p + Vector2(v.y, -v.x) * 0.2) + _shut(a, S + v * 0.3 - Vector2(v.y, -v.x) * 0.2, p - Vector2(v.y, -v.x) * 0.2))
		if FireCart._wet(_tile(p)):
			n += 1.0
		var by := angle_difference(SH, _ang(v))
		n += 0.5 * minf(_sweep(a, S, S, SH, by), _sweep(a, S, S, SH, by - TAU * signf(by)) if by != 0.0 else 1e9)
		for k in range(1, mini(5, way.size())):
			var d := way[k] - p
			var w := n + 0.15 * k + (absf(v.angle_to(d)) if d.length() > 0.2 else 0.0) + 4.0 * _shut(a, p, way[k])
			if w < bs:
				bs = w
				h = _ang(v)
				join = k
	way = way.slice(join)
	way.insert(0, S + _vec(h) * HITCH)
	_set_route(way, a)
	_turn_to(S, h, a)
	_enter(TURN)

## What is in the way of the buffalo and the cart as the cart turns by so much, its axle going from s0 to s1: 0 nothing.
func _sweep(a: AStarGrid2D, s0: Vector2, s1: Vector2, h: float, by: float) -> float:
	var n := 0.0
	for k in range(1, 13):
		var q := k / 12.0
		var v := _vec(h + by * q)
		var w := _vec(h + by * q + clampf(by, -1.1, 1.1) * sin(PI * q) * 0.9)   # (see _turning)
		var s := s0.lerp(s1, q)
		var p := s + v * HITCH
		for c: Vector2 in [p, p + w * 0.36, p - w * 0.26, s - v * 0.33 + Vector2(v.y, -v.x) * 0.2, s - v * 0.33 - Vector2(v.y, -v.x) * 0.2]:
			var t := _tile(c)
			if not _open(a, t) and g.occ.get(t) != watch:
				n += 1.0
			elif FireCart._wet(t) and c != s:
				n += 0.1
	return n

## The cart is turned on its wheels, the buffalo walking round it: on the side where there is room, and the shorter way.
## Comes to how little room there is (0: nothing in the way).
func _turn_to(at: Vector2, h: float, a: AStarGrid2D = null) -> float:
	var by := angle_difference(SH, h)
	if a == null:
		a = _land
	var best := by
	var bs := 1e9
	for w: float in [by, by - TAU * signf(by) if by != 0.0 else 0.0]:
		var n := absf(w) * 0.2
		n += _sweep(a, S, at, SH, w)
		if n < bs:
			bs = n
			best = w
	bs -= absf(best) * 0.2
	_turn = {"s": S, "h": SH, "by": best, "to": at, "secs": maxf(absf(best) * HITCH, S.distance_to(at)) / 0.8 + 0.25}
	return bs

func _turning(dt: float) -> bool:
	var q := clampf(t / float(_turn["secs"]), 0.0, 1.0)
	var e := smoothstep(0.0, 1.0, q)
	var was := P
	_roll((_turn["s"] as Vector2).lerp(_turn["to"], e), float(_turn["h"]) + float(_turn["by"]) * e)
	SH = wrapf(SH, -PI, PI)
	P = S + _vec(SH) * HITCH
	var hh := wrapf(SH + clampf(float(_turn["by"]), -1.1, 1.1) * sin(PI * q) * 0.9, -PI, PI)   # (it walks the way it goes, more or less)
	vel = was.distance_to(P) / maxf(dt, 0.0001)
	rig.trot(0.0)
	rig.step(was.distance_to(P), angle_difference(H, hh), dt)
	H = hh
	return q >= 1.0

# ---------- what is seen ----------

func _process(dt: float) -> void:
	if holder == null or not g.blds.has(watch) or watch.node == null or not is_instance_valid(watch.node):
		visible = false
		return
	visible = watch.node.visible and (state != YARD or not g.works.busy(watch))
	if not visible:
		return
	if state == YARD and _at != _there():
		park()
	var a = g.agents
	var yp := _ground(P)
	var ys := _ground(S)
	holder.position = Vector3(P.x, yp, P.y)
	holder.rotation.y = H
	var tilt := -atan2(yp - ys, HITCH)
	body.transform = Transform3D(Basis(Vector3.UP, SH) * Basis(Vector3.RIGHT, tilt), Vector3(S.x, ys, S.y))
	for k in 2:
		wheels[k].rotation.x = spin[k]
	var cam: CamRig = a.rig
	var near := cam == null or cam.zoom < CamRig.FAR
	rig.root.visible = near
	far.visible = not near
	rig.nod_to = 0.05 if vel > 2.0 else (0.28 if vel > 0.05 else 0.12)
	rig.alert = 1.0 if vel > 2.0 else 0.0
	rig.down_to = 1.0 if state == YARD and g.sky.is_night() and not g.sky.raining else 0.0
	rig.settle(dt if state == YARD else dt * 4.0)
	_fly -= dt
	if _fly <= 0.0:
		_fly = 2.0 + fposmod(t * 7.3 + trips, 4.0)
		rig.flick(int(t) % 2)
		rig.swish(1.0 if int(t) % 2 == 0 else -1.0)
	if not Agents.HEADLESS and near:
		rig.pose(dt, Prefs.low)
	for k in 2:   # the shafts: from the front of the bed to the ends of the yoke
		var sd := -1.0 if k == 0 else 1.0
		var from := body.transform * Vector3(sd * 0.15, DECK - 0.015, HALF - 0.08)
		var to := holder.transform * (Vector3(sd * 0.137, 0.3 - 0.122 * rig.down, 0.168) * PenBeast.SIZE)
		var z := (to - from).normalized()
		var x := Vector3.UP.cross(z).normalized()
		shafts[k].transform = Transform3D(Basis(x, z.cross(x), z * from.distance_to(to)), from)
	if state != YARD:
		g.moving.give_room(self)

## The ground under it; in the yard, the floor of the yard.
func _ground(p: Vector2) -> float:
	var y: float = g.agents.ground_y(p)
	if watch.lvl >= 2:
		var c := Vector2(watch.center().x, watch.center().z)
		var d := p - c
		y = maxf(y, 0.04 * (1.0 - smoothstep(0.95, 1.1, maxf(absf(d.x), absf(d.y)))))
	return y
