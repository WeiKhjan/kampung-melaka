class_name Sledge
extends Node3D
## The buffalo sledge of a Livestock Pen (from the pen's second level): a low wooden sledge on two runners, no wheels,
## drawn by THE pen's buffalo (PenBeast) in a wooden yoke with two rope traces, and driven by one of the pen's workers,
## who walks at the animal's shoulder with a light switch. It fetches what lies at a site that is "too far", and heavy
## goods (Moving.RIDES) from full piles, six batches a trip, and brings them to the store the site carries to.
##   Nothing waits for it. While it is free (or on its way to a site) the workers there leave the pile to it; when it
## is busy elsewhere, has no driver, or the pile is nearly full, they carry as they always did (Moving.holds).
##   A trip: the buffalo is called to the yoke place, comes out by the gate, the driver takes the sledge down from the
## fence and puts the animal to it a little way off; out to the site, where it stands and is patted while the driver
## loads in two or three lifts; to the store, unloaded in as many; home, the driver sometimes riding the empty sledge;
## the animal is let into its yard again, the sledge stood against the fence. Then it rests before the next.
##   The driver is held as a festival holds its people (Unit.director) and counts as at work in the pen meanwhile, so
## the pen makes what it made (Moving.tick). Not in a save: see Moving.

const BATCHES := 6          # a full sledge
const LIFT := 2             # batches the driver lifts at a time
const HITCH := 0.95         # from the buffalo's middle back to the sledge's
const DRAG := 0.62          # ... and from the driver's hand, when the sledge is drawn by its rope
const BERTH := 1.0          # tiles before a door the buffalo stops (the sledge is behind it: no door is ever blocked)
const OFF_GATE := 1.3       # how far from its own gate the two are put together
const PACE_GRASS := 0.55    # of a walker's pace on grass: over grass,
const PACE_PATH := 0.67     # on a plain path,
const PACE_ROAD := 1.0      # on a road of the second or third level
const TURN := 1.5           # radians a second
const REST := 25.0          # seconds in its yard between two trips
const RUNS := 3             # loads in a row before it goes home for that rest
const FAR_MIN := 3          # batches that must lie at a far site before it sets out,
const HEAVY_MIN := 4        # ... and of a heavy good at a site that is not far
const SIDE := 0.31          # the driver beside the buffalo's shoulder
const DECK := 0.062         # the sledge's deck above the ground
const HALF := 0.42          # half its length
static var ROOM_ALWAYS := false   # checks: people are given room although nothing is drawn

enum { PARKED, CALL, EXIT, PUT_TO, OUT, LOAD, HAUL, UNLOAD, HOME, TAKE_OFF, IN }
const NAMES := ["parked", "call", "exit", "put_to", "out", "load", "haul", "unload", "home", "take_off", "in"]

var m: Moving
var g: Game
var pen: Game.Bld
var at_i := 0               # where the pen stood when the trip began (moved: the trip ends)
var at_j := 0
var beast: PenBeast
var driver: Agents.Unit
var state := PARKED
var t := 0.0                # seconds in this state
var step := 0               # within a state
var st := 0.0               # ... and seconds in that
var rest := 8.0
var trips := 0
var runs := 0               # loads fetched since it last left its yard
var homes := 0              # times it has gone home
var src: Game.Bld
var dst: Game.Bld
var r := ""
var lk := ""
var q := 1.0                # a batch of it
var aboard := 0.0
var hand := 0.0             # in the driver's arms just now
var lifts := 0
var last_up := 0            # lifts onto it, and off it, the last time (checks)
var last_down := 0
var riding := false
var bad := {}               # sites it found no way to, and until when it does not try again
# the buffalo, the sledge
var P := Vector2.ZERO
var H := 0.0
var S := Vector2.ZERO
var SH := 0.0
var vel := 0.0
var slack := HITCH
var lean := 1.0             # 1: stood against the fence
var ahead := 0.42         # how far before its middle people keep clear of the buffalo (Moving.give_room)
var girth := 0.29            # how far to either side of its middle it has to be clear (Moving.give_room)
var drawn_by := 0           # 0 nobody, 1 the driver's rope, 2 the buffalo
var route := PackedVector2Array()
var ri := 0
var left := 0.0             # tiles of the route still ahead
var stop := 0.0
var wait := 0.0             # seconds it has stood for somebody in its way
var nudge := 0.0
var moved := 0.0            # tiles the sledge has been drawn (checks)
var carried := 0.0          # goods it has brought in (checks)
var lost := 0.0             # goods that went nowhere (checks: must stay 0)
var pace_mul := 1.0         # checks may hurry it
# what is seen
var holder: Node3D
var rig: PenBeast.Rig
var far: MeshInstance3D
var yoke: MeshInstance3D
var sled: Node3D
var deck: MeshInstance3D
var load_mi: MeshInstance3D
var traces: Array[MeshInstance3D] = []
var _shown := -1
var _fly := 3.0
var _doors: Array[Vector2] = []

func _init(mv: Moving, b: Game.Bld) -> void:
	m = mv
	g = mv.g
	pen = b
	name = "Sledge"

func _ready() -> void:
	holder = Node3D.new()
	holder.visible = false
	add_child(holder)
	rig = PenBeast.Rig.new(PenBeast.SIZE)
	holder.add_child(rig.root)
	far = MeshInstance3D.new()
	far.mesh = Models.mesh("kerbau_pen")
	far.scale = Vector3.ONE * PenBeast.SIZE
	far.visible = false
	holder.add_child(far)
	yoke = MeshInstance3D.new()
	yoke.mesh = ModelsMoving.yoke()
	rig.body.add_child(yoke)
	sled = Node3D.new()
	sled.set_meta(&"shade_size", Vector2(1.0, 1.7))
	sled.add_to_group(&"afoot")   # (Soles)
	add_child(sled)
	deck = MeshInstance3D.new()
	deck.mesh = ModelsMoving.sledge()
	sled.add_child(deck)
	load_mi = MeshInstance3D.new()
	load_mi.visible = false
	sled.add_child(load_mi)
	for k in 2:
		var tr := MeshInstance3D.new()
		tr.mesh = ModelsMoving.trace()
		tr.visible = false
		tr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(tr)
		traces.append(tr)
	_park()

# ---------- the pen's own places ----------

func _w(x: float, z: float) -> Vector2:
	return g.agents._world(pen, x, z)

func _foot() -> Vector2:          # where the sledge stands against the fence (left of the gate, outside)
	return _w(0.4, 2.015)

func _stand() -> Vector2:         # ... and the driver to take it down or stand it up: at its far side from the gate
	return _w(0.05, 2.42)

func _outward() -> Vector2:
	return (_w(0.4, 3.0) - _w(0.4, 2.0)).normalized()

func _gate_out() -> Vector2:
	return _w(ModelsPen.GATE.x, 2.45)

static func _ang(d: Vector2) -> float:
	return atan2(d.x, d.y)

static func _vec(a: float) -> Vector2:
	return Vector2(sin(a), cos(a))

static func _tile(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int(floor(p.x)), 0, Terrain.N - 1), clampi(int(floor(p.y)), 0, Terrain.N - 1))

## Does it stand ready: a pen of the second level, somebody at work there, nothing wrong with the place.
func alive() -> bool:
	return pen != null and g.blds.has(pen) and pen.lvl >= 2 and pen.workers > 0 and pen.woe == "" and pen.node != null

## Free to set out now: at home, in the hours of work.
func idle_now() -> bool:
	return alive() and state == PARKED and g.phase() == "work" and g.on_shift(pen)

## Free to come soon: at home, or on its way home with nothing aboard.
func soon() -> bool:
	return alive() and (state == PARKED or state >= HOME) and g.phase() == "work" and g.on_shift(pen)

func name_of() -> String:
	return NAMES[state]

# ---------- every step of the game ----------

func tick(dt: float) -> void:
	t += dt
	st += dt
	if state == PARKED:
		rest -= dt
		if rest <= 0.0:
			rest = 2.0
			if idle_now() and _gate_free():
				_begin()
		return
	if not _sound():
		cancel()
		return
	match state:
		CALL: _call(dt)
		EXIT: _exit(dt)
		PUT_TO: _put_to(dt)
		OUT: _out(dt)
		LOAD: _load(dt)
		HAUL: _haul(dt)
		UNLOAD: _unload(dt)
		HOME: _home(dt)
		TAKE_OFF: _take_off(dt)
		IN: _in(dt)
	_fly -= dt
	if _fly <= 0.0 and state >= EXIT:   # its ears and tail are never quite still
		_fly = 1.5 + fposmod(t * 7.3 + trips, 4.0)
		if int(t * 3.0) % 2 == 0:
			rig.flick(int(t) % 2)
		else:
			rig.swish(1.0 if int(t) % 2 == 0 else -1.0)

## Is everything the trip needs still there?
func _sound() -> bool:
	if not alive() or pen.i != at_i or pen.j != at_j:
		return false
	if driver == null or not g.agents.folk.has(driver) or driver.gone or driver.work != pen or not is_instance_valid(driver.node) or driver.director != self:
		return false
	if state >= EXIT and state != IN and PenBeast.of(pen) != beast:
		return false   # (the pen was built anew: its animal stands in the yard again)
	if state < UNLOAD and state >= OUT and (src == null or not g.blds.has(src)):
		return false
	if state >= OUT and state <= UNLOAD and (dst == null or not g.blds.has(dst)):
		return false
	var limit := 45.0 if state in [CALL, EXIT, PUT_TO, TAKE_OFF, IN] else (90.0 if state in [LOAD, UNLOAD] else 300.0)
	return t < limit / maxf(pace_mul, 0.2) + 1.0 or state == UNLOAD   # (never stuck: whatever takes far too long is given up)

func _enter(s: int) -> void:
	state = s
	t = 0.0
	step = 0
	st = 0.0

func _sub(k: int) -> void:
	step = k
	st = 0.0

# ---------- choosing ----------

## The gate must be open to the world: the tile before it is free ground.
func _gate_free() -> bool:
	return not g.grid.is_point_solid(_tile(_gate_out()))

## The best thing to fetch just now: [site, good] or nothing.
func choose() -> Array:
	var best: Game.Bld = null
	var bs := 0.0
	var here := g.door(pen)
	for b in g.blds:
		if not SiteStock.has_pile(b.id) or b.drop == null or not g.blds.has(b.drop) or b.woe != "" or b == pen or D.B[b.id].get("abroad", false) or D.B[b.id].has("counter"):
			continue   # (a warung's meals stay on its counter for the guests)
		if float(bad.get(b.uid, 0.0)) > g.agents.clock:
			continue
		var res := g.out_res(b)
		if res == "":
			continue
		var unit = g.piles.unit(b)
		if unit <= 0.0:
			continue
		var is_far := m.far_raw(b)
		if not is_far and not Moving.rides(res, "sledge"):
			continue
		var have := floorf(g.stock_of(b, res) / unit + 0.01)
		if have < (FAR_MIN if is_far else HEAVY_MIN):
			continue
		if res != "emas" and g.cap - float(g.res[res]) < have * unit:
			continue
		if m.claimed(b, self) or m.by_lane(b):
			continue
		if is_far and m.served.get(b.uid) != self and m.served.has(b.uid):
			continue   # (another pen's sledge looks after that one)
		var sc := have * (2.0 if is_far else 1.0) - here.distance_to(g.door(b)) * 0.08
		if best == null or sc > bs:
			best = b
			bs = sc
	return [best, g.out_res(best)] if best != null else []

## Why it is not on its way to this site just now, in a few words (for the checks, and for whoever wonders).
func why_not(b: Game.Bld) -> String:
	if state != PARKED:
		return "under way (%s)" % name_of()
	if not alive():
		return "its pen is not at work"
	if g.phase() != "work" or not g.on_shift(pen):
		return "not the hours of work"
	if not _gate_free():
		return "its gate is shut in"
	var job := choose()
	if job.is_empty() or job[0] != b:
		return "it chooses %s (there: %.1f batches, far: %s, lane: %s, served by it: %s)" % ["nothing" if job.is_empty() else (job[0] as Game.Bld).id, g.stock_of(b, g.out_res(b)) / maxf(g.piles.unit(b), 0.001), m.far_raw(b), m.by_lane(b), m.served.get(b.uid) == self]
	var bst := PenBeast.of(pen)
	if bst == null or bst.is_away():
		return "no animal in the yard"
	if _way(_gate_out(), g.door(b)).is_empty():
		return "no way there"
	if _a_driver() == null:
		return "nobody at work in the pen to drive it"
	return "resting"

func _begin() -> void:
	var job := choose()
	if job.is_empty():
		return
	var b: Game.Bld = job[0]
	beast = PenBeast.of(pen)
	if beast == null or beast.is_away():
		rest = 10.0
		return
	var way := _way(_gate_out(), g.door(b))
	if way.is_empty():
		bad[b.uid] = g.agents.clock + 120.0
		return
	var who := _a_driver()
	if who == null:
		rest = 5.0
		return
	driver = who
	driver.director = self
	_job(b, job[1])
	runs = 1
	at_i = pen.i
	at_j = pen.j
	beast.call_to_yoke()
	_enter(CALL)

## One of the pen's workers who is at work there just now.
func _a_driver() -> Agents.Unit:
	for u in g.agents.folk:
		if u.work == pen and u.state == "work" and u.director == null and not u.led and u.ill <= 0.0 and u.age == 1 and u.node.visible and not g.agents.on_holiday(u):
			return u
	return null

# ---------- ways ----------

## A way over land from a to c, as the points of the tiles it leads over; nothing if there is none without a boat.
func _way(a: Vector2, c: Vector2) -> PackedVector2Array:
	var ta := _tile(a)
	var tb := _tile(c)
	var out := PackedVector2Array()
	if ta == tb:
		out.append(a)
		out.append(c)
		return out
	var sa := g.grid.is_point_solid(ta)
	var sb := g.grid.is_point_solid(tb)
	if sa:
		g.grid.set_point_solid(ta, false)
	if sb:
		g.grid.set_point_solid(tb, false)
	var pts := g.grid.get_point_path(ta, tb)
	if sa:
		g.grid.set_point_solid(ta, true)
	if sb:
		g.grid.set_point_solid(tb, true)
	if pts.size() < 2:
		return out
	for p in pts:
		if g.terrain.ferry.get(_tile(p), 0) == 1:
			return out   # (that way goes by sampan: not for a buffalo)
		if Gorge.on and g.terrain.bridge.has(_tile(p)):
			return out   # (nor over a hanging bridge of bamboo)
	out.append(a)
	for k in range(1, pts.size() - 1):
		out.append(pts[k])
	out.append(c)
	return out

## How many steps of a fifth of a tile from a to c lie on ground that is built on (the tile it stands on does not count).
func _built(a: Vector2, c: Vector2) -> int:
	var n := 0
	var steps := maxi(1, int(ceil(a.distance_to(c) / 0.2)))
	var own := _tile(P)
	for k in range(1, steps + 1):
		var t := _tile(a.lerp(c, float(k) / steps))
		if t != own and g.grid.is_point_solid(t):
			n += 1
	return n

## Round the corners of a way (twice), keeping its ends.
static func _round(pts: PackedVector2Array) -> PackedVector2Array:
	var cur := pts
	for pass_ in 2:
		if cur.size() < 3:
			break
		var nx := PackedVector2Array()
		nx.append(cur[0])
		for k in range(cur.size() - 1):
			var a := cur[k]
			var c := cur[k + 1]
			if k > 0:
				nx.append(a.lerp(c, 0.25))
			if k < cur.size() - 2:
				nx.append(a.lerp(c, 0.75))
		nx.append(cur[cur.size() - 1])
		cur = nx
	return cur

## Sets out for a place: the way there from where the buffalo stands; when that begins behind its back, a loop to the
## side first, so that it does not walk over its own sledge. False if there is no way.
func _to(dest: Vector2, berth: float, lead: PackedVector2Array = PackedVector2Array()) -> bool:
	var from := P if lead.is_empty() else lead[lead.size() - 1]
	var way := _way(from, dest)
	if way.is_empty():
		return false
	var pts := PackedVector2Array()
	if not lead.is_empty():
		pts.append(P)
		for k in range(lead.size() - 1):
			pts.append(lead[k])
	elif way.size() >= 2 and drawn_by == 2:
		var hv := _vec(H)
		var first := (way[1] - way[0]).normalized()
		if first.dot(hv) < -0.25:
			var sv := Vector2(hv.y, -hv.x)
			var skip := 1
			while skip < way.size() - 1 and way[skip].distance_to(P) < 1.5:
				skip += 1
			# the side, and the width, on which nothing stands in the way of the loop (none: it turns where it stands)
			for wide: float in [0.85, 0.6]:
				for sg: float in [1.0, -1.0]:
					var l1 := P + hv * 0.35 + sv * sg * wide * 0.6
					var l2 := P - hv * 0.3 + sv * sg * wide
					if pts.is_empty() and _built(P, l1) + _built(l1, l2) + _built(l2, way[skip]) == 0:
						pts.append(P)
						pts.append(l1)
						pts.append(l2)
			if not pts.is_empty():
				way = way.slice(skip)
	pts.append_array(way)
	route = _round(pts)
	ri = 1
	left = 0.0
	for k in range(route.size() - 1):
		left += route[k].distance_to(route[k + 1])
	stop = _berth(berth)
	wait = 0.0
	return true

## How far before the end it stops: `least`, and more where the buffalo or the sledge would stand at somebody's door.
func _berth(least: float) -> float:
	if least <= 0.0:
		return 0.0
	_doors.clear()
	var end := route[route.size() - 1]
	for b in g.blds:
		if b.id == "jalan" or D.flat(b.id) or absf(b.center().x - end.x) > 6.0 or absf(b.center().z - end.y) > 6.0:
			continue
		_doors.append(g.door(b))
	var out := least
	for tries in 4:
		var a := _back_along(out)
		var c := _back_along(out + HITCH)
		var clear := true
		for d in _doors:
			if d.distance_to(a) < 0.62 or d.distance_to(c) < 0.62:
				clear = false
				break
		if clear or out + HITCH + 0.5 > left:
			break
		out += 0.5
	return minf(out, maxf(left - 0.05, 0.0))

## The point of the route so far before its end.
func _back_along(d: float) -> Vector2:
	var k := route.size() - 1
	while k > 0:
		var seg := route[k].distance_to(route[k - 1])
		if seg >= d:
			return route[k].lerp(route[k - 1], d / maxf(seg, 0.0001))
		d -= seg
		k -= 1
	return route[0]

func _pace_at(p: Vector2) -> float:
	var b := g.road_at(_tile(p))
	if b != null:
		return PACE_ROAD if b.lvl >= 2 else PACE_PATH
	return PACE_GRASS

## One step along the route. True when it has come to where it stops.
func _go(dt: float) -> bool:
	if ri >= route.size() or left <= stop + 0.01:
		_still(dt)
		return true
	var goal := D.WALK * Agents.EASE * _pace_at(P) * pace_mul
	goal *= clampf((left - stop) / 0.45, 0.3, 1.0)
	var d := route[ri] - P
	var want := _ang(d) if d.length_squared() > 0.000001 else H
	var diff := angle_difference(H, want)
	var turned := clampf(diff, -TURN * dt * pace_mul, TURN * dt * pace_mul)
	H = wrapf(H + turned, -PI, PI)
	goal *= clampf(1.0 - absf(diff) / 1.3, 0.12, 1.0)
	if _someone_ahead():   # it waits for whoever stands in its way, and after a while goes on slowly (they are seen to give it room)
		wait += dt
		if wait < 2.5:
			goal = 0.0
		else:
			goal *= 0.45
			if wait > 5.0:
				wait = 0.0
	else:
		wait = maxf(wait - dt * 2.0, 0.0)
	vel = move_toward(vel, goal, dt * (0.9 if goal > vel else 1.8) * maxf(pace_mul, 1.0))
	var mv := minf(vel * dt, left - stop)
	var done := 0.0
	while mv > 0.0 and ri < route.size():
		var seg := route[ri] - P
		var ln := seg.length()
		if ln <= mv:
			P = route[ri]
			ri += 1
			mv -= ln
			done += ln
		else:
			P += seg / ln * mv
			done += mv
			mv = 0.0
	left -= done
	rig.step(done, turned, dt)
	_follow(dt)
	return ri >= route.size() or left <= stop + 0.01

func _still(dt: float) -> void:
	vel = 0.0
	rig.step(0.0, 0.0, dt)
	_follow(dt)

## The sledge comes after whatever draws it.
func _follow(dt: float) -> void:
	var to := P
	var ln := HITCH
	if drawn_by == 1 and driver != null:
		to = driver.pos
		ln = DRAG
	elif drawn_by == 2:
		slack = move_toward(slack, HITCH, dt * 0.3)
		ln = slack
	else:
		return
	var d := to - S
	var dist := d.length()
	if dist > ln:
		var was := S
		S = to - d / dist * ln
		moved += was.distance_to(S)
		SH = lerp_angle(SH, _ang(d), 1.0 - exp(-dt * 12.0))

## Somebody right before its head? (Every few steps: who stands there does not change quickly.)
var _ahead := false
var _ahead_t := 0.0
func _someone_ahead() -> bool:
	_ahead_t -= 1.0
	if _ahead_t > 0.0:
		return _ahead
	_ahead_t = 6.0
	_ahead = false
	var at := P + _vec(H) * 0.52
	for u in g.agents.folk:
		if u == driver or not u.node.visible or u.pos.distance_squared_to(at) > 0.09:
			continue
		if u.vel < 0.05 or (u.pos - P).dot(_vec(H)) > 0.0:
			_ahead = true
			break
	if not _ahead:
		for o in m.sledges:   # two sledges: the one that came later lets the other by
			if o != self and o.state >= OUT and o.state <= HOME and o.P.distance_squared_to(at) < 0.8 and m.sledges.find(o) < m.sledges.find(self):
				_ahead = true
	return _ahead

# ---------- the driver ----------

## Walks the driver straight to a point (they follow the buffalo's own way, or step round the sledge). True when there.
func _drv(to: Vector2, dt: float, anim := "walk", pace := 1.25) -> bool:
	var u := driver
	var d := to - u.pos
	var ln := d.length()
	var sp := D.WALK * pace * maxf(pace_mul, 1.0)
	if ln <= maxf(sp * dt, 0.012):
		u.pos = to
		u.vel = 0.0
		return true
	u.pos += d / ln * sp * dt
	u.vel = sp
	u.anim = anim
	g.agents._face(u, d, dt)
	return false

## The same over the kampung's ways (round what stands between), for the lifts at a pile and a store.
func _drv_way(to: Vector2, dt: float, anim := "walk") -> bool:
	var u := driver
	if u.pos.distance_to(to) < 0.06:
		u.vel = 0.0
		return true
	if u.pi >= u.path.size():
		if _tile(u.pos) == _tile(to) or st > 9.0:   # (the last bit, or a way that cannot be found: straight there)
			return _drv(to, dt, anim, 1.3)
		g.agents.go(u, to, true)
		if u.path.is_empty():
			return _drv(to, dt, anim, 1.3)
	u.speed = D.WALK * 1.3 * maxf(pace_mul, 1.0)
	u.anim = anim
	if g.agents.step(u, dt):
		u.pos = to if u.pos.distance_to(to) < 0.3 else u.pos
		return u.pos.distance_to(to) < 0.06
	return false

func _drv_face(d: Vector2, dt: float) -> void:
	if d.length_squared() > 0.0001:
		driver.node.rotation.y = lerp_angle(driver.node.rotation.y, _ang(d), 1.0 - exp(-dt * 9.0))

func _shoulder() -> Vector2:
	var hv := _vec(H)
	return P + hv * 0.12 - Vector2(hv.y, -hv.x) * SIDE   # on its right

func _beside_sledge() -> Vector2:
	var hv := _vec(SH)
	return S - Vector2(hv.y, -hv.x) * 0.34

## At the buffalo's shoulder, going as it goes.
func _lead(dt: float) -> void:
	var u := driver
	if riding:
		u.pos = S - _vec(SH) * 0.1
		u.node.rotation.y = SH
		u.vel = 0.0
		u.anim = "sledge_ride"
		u.dv = Vector3(0, DECK, 0)
		return
	u.dv = Vector3.ZERO
	var to := _shoulder()
	if u.pos.distance_to(to) > 0.25:
		_drv(to, dt, "walk", 1.5)
		return
	u.pos = to
	u.vel = vel
	u.node.rotation.y = lerp_angle(u.node.rotation.y, H, 1.0 - exp(-dt * 8.0))
	u.anim = "sledge_lead" if vel > 0.04 else "sledge_stand"

func _item(slot: String, id: String) -> void:
	if not Agents.HEADLESS and driver != null and is_instance_valid(driver.node):
		Chars.set_item(driver.node, slot, id)

# ---------- the trip ----------

func _call(dt: float) -> void:
	# the driver to where the sledge stands; the animal to the yoke place
	var here := _stand()
	var there := _drv_way(here, dt)
	if there:
		driver.anim = "idle"
		_drv_face(_foot() - driver.pos, dt)
	if PenBeast.of(pen) != beast or beast.is_away():
		cancel()
		return
	if (beast.at_yoke() and there) or t > 30.0:
		if not beast.at_yoke():
			beast.dismiss()
			cancel()
			return
		P = beast.yoke_place()
		H = _ang(beast.yoke_heading())
		beast.set_away(true)
		rig.stand_fresh()
		rig.down = 0.0
		rig.down_to = 0.0
		holder.visible = true
		var lead := PackedVector2Array([_w(ModelsPen.GATE.x, ModelsPen.GATE.y), _gate_out()])
		if not _to(g.door(src), BERTH, lead):
			cancel()
			return
		# it goes OFF_GATE past its gate and stands there to be put to the sledge
		var past := P.distance_to(lead[0]) + lead[0].distance_to(lead[1]) + OFF_GATE
		stop = maxf(left - past, stop)
		_enter(EXIT)

func _exit(dt: float) -> void:
	var there := _go(dt)
	match step:
		0:   # the sledge is taken down from the fence
			driver.anim = "sledge_take"
			driver.vel = 0.0
			_drv_face(_foot() - driver.pos, dt)
			lean = 1.0 - smoothstep(0.2, 0.9, st / 1.0)
			if st >= 1.0:
				lean = 0.0
				S = _foot() + _outward() * HALF
				SH = _ang(_outward())
				drawn_by = 1
				_sub(1)
		1:   # ... and drawn after the animal by its rope
			var hv := _vec(H)
			if _drv(P - hv * 0.5, dt, "sledge_drag", 1.15) and there:
				drawn_by = 2
				slack = maxf(HITCH, S.distance_to(P))
				_enter(PUT_TO)

func _put_to(dt: float) -> void:
	_still(dt)
	match step:
		0:
			if _drv(_shoulder(), dt, "walk", 1.1):
				_sub(1)
		1:
			driver.anim = "sledge_harness"
			driver.vel = 0.0
			_drv_face(P - driver.pos, dt)
			if st > 2.4 / maxf(pace_mul, 1.0):
				trips += 1
				m.first("sledge", self, func() -> Vector3: return Vector3(P.x, 0.0, P.y) if state != PARKED else Vector3.INF)
				stop = _berth(BERTH)
				_enter(OUT)

func _out(dt: float) -> void:
	_lead(dt)
	if _go(dt):
		lifts = 0
		_enter(LOAD)
	elif g.phase() != "work" and aboard <= 0.0:   # the day is over before it got there: home
		_turn_home()

func _load(dt: float) -> void:
	_still(dt)
	var u := driver
	match step:
		0:   # a pat for the animal first
			u.anim = "sledge_pat"
			u.vel = 0.0
			u.pos = _shoulder()
			u.node.rotation.y = lerp_angle(u.node.rotation.y, _ang(P - u.pos), 1.0 - exp(-dt * 8.0))
			if st > 1.7 / maxf(pace_mul, 1.0):
				_sub(1)
		1:   # to the pile
			if _drv_way(g.door(src), dt):
				var room := 99999.0 if r == "emas" else maxf(g.cap - float(g.res[r]) - aboard, 0.0)
				var n := minf(floorf(minf(g.stock_of(src, r), room) / q + 0.01), minf(LIFT, BATCHES - roundf(aboard / q))) * q
				if n > 0.0:
					g.piles._why[src.uid] = ["sledge", g.piles.clock]   # (the reason this load leaves its pile: SiteStock.took)
				hand = g.pickup(src, r, n) if n > 0.0 else 0.0
				if hand <= 0.0:
					_sub(4)
				else:
					_item("both", Cargo.item(Cargo.pack(lk, 0, Cargo.size_of(lk, hand))))
					_sub(2)
		2:   # up with it, and to the sledge
			if st < 0.6 / maxf(pace_mul, 1.0):
				u.anim = Cargo.UP[0]
				u.vel = 0.0
			elif _drv_way(_beside_sledge(), dt, "carry"):
				_sub(3)
		3:   # down onto the sledge
			u.anim = Cargo.DOWN[0]
			u.vel = 0.0
			_drv_face(S - u.pos, dt)
			if st > 0.5 / maxf(pace_mul, 1.0):
				aboard += hand
				hand = 0.0
				lifts += 1
				_item("both", "")
				_show_load()
				var more := aboard < BATCHES * q - 0.01 and lifts < 3 and g.stock_of(src, r) >= q - 0.01
				_sub(1 if more else 4)
		4:   # back to its shoulder, and off
			if _drv(_shoulder(), dt, "walk", 1.3):
				if aboard <= 0.0:
					_turn_home()
				elif _to(g.door(dst), BERTH):
					last_up = lifts
					_enter(HAUL)
				else:
					cancel()

func _haul(dt: float) -> void:
	_lead(dt)
	if _go(dt):
		lifts = 0
		_enter(UNLOAD)

func _unload(dt: float) -> void:
	_still(dt)
	var u := driver
	if t > 80.0 / maxf(pace_mul, 0.2):   # (taking far too long: the rest goes in at once)
		_bring(aboard + hand)
		aboard = 0.0
		hand = 0.0
		_item("both", "")
		_show_load()
		_sub(3)
		t = 0.0
	match step:
		0:   # a lift off the sledge
			if _drv(_beside_sledge(), dt, "walk", 1.3):
				_drv_face(S - u.pos, dt)
				u.anim = Cargo.UP[0]
				u.vel = 0.0
				if hand <= 0.0:
					hand = minf(LIFT * q, aboard)
					aboard -= hand
					_item("both", Cargo.item(Cargo.pack(lk, 0, Cargo.size_of(lk, hand))))
					_show_load()
					st = 0.0
				elif st > 0.6 / maxf(pace_mul, 1.0):
					_sub(1)
		1:   # to the store's door
			if _drv_way(g.door(dst), dt, "carry"):
				_sub(2)
		2:
			u.anim = Cargo.DOWN[0]
			u.vel = 0.0
			if st > 0.5 / maxf(pace_mul, 1.0):
				_bring(hand)
				hand = 0.0
				lifts += 1
				_item("both", "")
				_sub(0 if aboard > 0.01 else 3)
		3:
			if _drv(_shoulder(), dt, "walk", 1.3):
				last_down = lifts
				if not _again():
					riding = homes % 2 == 0   # every other time the driver rides home on the empty sledge
					homes += 1
					_turn_home()

## More lies waiting and the day is not over: straight on to the next pile, without going home in between (RUNS loads
## in a row at the most: then the animal has its rest in the yard).
func _again() -> bool:
	if runs >= RUNS or g.phase() != "work" or not g.on_shift(pen):
		return false
	var job := choose()
	if job.is_empty():
		return false
	var b: Game.Bld = job[0]
	if not _to(g.door(b), BERTH):
		bad[b.uid] = g.agents.clock + 120.0
		return false
	_job(b, job[1])
	runs += 1
	trips += 1
	_enter(OUT)
	return true

func _job(b: Game.Bld, res: String) -> void:
	src = b
	dst = b.drop
	r = res
	lk = Cargo.look(r, b.id)
	q = g.piles.unit(b)
	aboard = 0.0
	hand = 0.0
	riding = false

## Goods off the sledge go into the store (and count as brought in from where they were made).
func _bring(n: float) -> void:
	if n <= 0.0:
		return
	var fits := n
	if r != "emas" and D.is_store(dst.id):
		fits = clampf(g.cap - float(g.res[r]), 0.0, n)
	if fits > 0.0:
		g.dropoff(src if src != null and g.blds.has(src) else null, dst, r, fits, Vector3(driver.pos.x, 1.0, driver.pos.y))
		carried += fits
	if n - fits > 0.01:   # (the stores have filled up meanwhile: what does not go in lies on its pile again)
		_back(n - fits)

## Goods that cannot go on: onto the pile they came from again, or into the stores when that is gone; nothing is lost.
func _back(n: float) -> void:
	var back := 0.0
	if src != null and g.blds.has(src):
		back = g.stock_put(src, r, n)
		if back > 0.0:   # (as if it had never been taken up)
			g.piles.taken[r] = maxf(float(g.piles.taken.get(r, 0.0)) - back, 0.0)
			g.piles.show(src)
	if n - back > 0.01:
		var got := g.add(r, n - back, Vector3(P.x, 1.0, P.y))
		if n - back - got > 0.001:
			lost += n - back - got

func _turn_home() -> void:
	if not _to(_gate_out(), OFF_GATE):
		cancel()
		return
	_enter(HOME)

func _home(dt: float) -> void:
	_lead(dt)
	if _go(dt):
		riding = false
		driver.dv = Vector3.ZERO
		_enter(TAKE_OFF)

func _take_off(dt: float) -> void:
	_still(dt)
	match step:
		0:
			if _drv(_shoulder(), dt, "walk", 1.2):
				_sub(1)
		1:
			driver.anim = "sledge_harness"
			driver.vel = 0.0
			_drv_face(P - driver.pos, dt)
			if st > 1.8 / maxf(pace_mul, 1.0):
				# the animal goes in by its gate; the driver takes the sledge by its rope
				route = PackedVector2Array([P])
				var way := _way(P, _gate_out())
				for i in range(1, way.size()):
					route.append(way[i])
				route.append(_w(ModelsPen.GATE.x, ModelsPen.GATE.y))
				route.append(_w(ModelsPen.YOKE.x, ModelsPen.YOKE.y))
				route = _round(route)
				ri = 1
				left = 0.0
				for i in range(route.size() - 1):
					left += route[i].distance_to(route[i + 1])
				stop = 0.0
				drawn_by = 1
				_enter(IN)

func _in(dt: float) -> void:
	var there := true
	if holder.visible:
		there = _go(dt)
		if there:   # it is in its yard again
			holder.visible = false
			if PenBeast.of(pen) == beast and beast.is_away():
				beast.set_away(false)
	else:
		_follow(dt)
	match step:
		0:   # the sledge is drawn to the fence
			if _drv(_stand(), dt, "sledge_drag", 1.15) or st > 20.0:
				drawn_by = 0
				_from = Transform3D(Basis(Vector3.UP, SH), Vector3(S.x, g.agents.ground_y(S), S.y))
				_sub(1)
		1:   # ... and stood up against it
			driver.anim = "sledge_take" if st < 1.0 else "idle"
			driver.vel = 0.0
			_drv_face(_foot() - driver.pos, dt)
			lean = smoothstep(0.1, 0.9, st / 1.0)
			if st >= 1.0 and there:
				_done()

var _from := Transform3D.IDENTITY   # where the sledge lay when it was taken up

## Home, the sledge at the fence, the driver back at work.
func _done() -> void:
	_release()
	_park()
	rest = REST / maxf(pace_mul, 1.0)
	src = null
	dst = null
	state = PARKED
	t = 0.0

func _release() -> void:
	if driver != null:
		driver.dv = Vector3.ZERO
		if driver.director == self:
			_item("both", "")
			_item("r", "")
			driver.director = null
	driver = null

func _park() -> void:
	lean = 1.0
	drawn_by = 0
	vel = 0.0
	if holder != null:
		holder.visible = false
		for tr in traces:
			tr.visible = false
		load_mi.visible = false
	_shown = -1

## The trip ends here and now (the pen was moved or pulled down, the driver called away, no way on): what is aboard
## goes back to the pile it came from, or into the stores when that is gone; nothing is lost.
func cancel() -> void:
	if aboard + hand > 0.0:
		_back(aboard + hand)
	aboard = 0.0
	hand = 0.0
	if beast != null and is_instance_valid(beast) and g.blds.has(pen) and PenBeast.of(pen) == beast:
		if beast.is_away():
			beast.set_away(false)
		elif state == CALL:
			beast.dismiss()
	beast = null
	_release()
	_park()
	src = null
	dst = null
	state = PARKED
	t = 0.0
	rest = 12.0

## What it has on board, for a save: [the site it came from, the good, how much] or nothing.
func cargo() -> Array:
	return [src, r, aboard + hand] if aboard + hand > 0.0 and src != null else []

# ---------- what is seen ----------

func _show_load() -> void:
	var n := int(roundf(aboard / maxf(q, 0.0001)))
	if n == _shown or load_mi == null:
		return
	_shown = n
	load_mi.visible = n > 0
	if n > 0 and not Agents.HEADLESS:
		load_mi.mesh = ModelsMoving.sledge_load(lk, mini(n, BATCHES))

func _process(dt: float) -> void:
	if holder == null or pen == null or not g.blds.has(pen) or pen.node == null or not is_instance_valid(pen.node):
		if holder != null:   # the pen is gone: so is all of this, at once
			holder.visible = false
			sled.visible = false
			for tr in traces:
				tr.visible = false
		return
	var a = g.agents
	var flat := Transform3D(Basis(Vector3.UP, SH), Vector3(S.x, a.ground_y(S) + 0.004, S.y))
	if state == PARKED or lean > 0.0:
		var foot := _foot()
		var up := Transform3D(Basis(Vector3.UP, _ang(_outward())) * Basis(Vector3.RIGHT, -1.88), Vector3(foot.x, a.ground_y(foot) + 0.01, foot.y)) * Transform3D(Basis(), Vector3(0, 0, HALF))
		if state == PARKED or lean >= 1.0:
			sled.transform = up
		elif state == IN:
			sled.transform = _from.interpolate_with(up, lean)
		else:
			var down := Transform3D(Basis(Vector3.UP, _ang(_outward())), Vector3(foot.x, a.ground_y(foot) + 0.004, foot.y)) * Transform3D(Basis(), Vector3(0, 0, HALF))
			sled.transform = down.interpolate_with(up, lean)
	else:
		sled.transform = flat
	sled.visible = pen.lvl >= 2
	if not holder.visible:
		for tr in traces:
			tr.visible = false
		return
	holder.position = Vector3(P.x, a.ground_y(P), P.y)
	holder.rotation.y = H
	var cam: CamRig = a.rig
	var near := cam == null or cam.zoom < CamRig.FAR
	rig.root.visible = near
	far.visible = not near
	rig.nod_to = 0.3 if vel > 0.05 else (0.2 if state == LOAD and step == 0 else 0.0)   # it plods with its head low
	if not Agents.HEADLESS and near:
		rig.pose(dt, Prefs.low)
	# the traces: from the ends of the yoke back to the sledge's nose
	var hitched := drawn_by == 2 and (state != PUT_TO or (step == 1 and st > 1.2)) and (state != TAKE_OFF or step == 0 or st < 0.9)
	for k in 2:
		var tr := traces[k]
		tr.visible = hitched
		if not hitched:
			continue
		var sd := -1.0 if k == 0 else 1.0
		var from := holder.transform * (Vector3(sd * 0.135, 0.3, 0.17) * PenBeast.SIZE)
		var to := sled.transform * Vector3(sd * 0.15, DECK + 0.01, HALF - 0.04)
		var d := to - from
		var ln := d.length()
		if ln < 0.01:
			tr.visible = false
			continue
		var z := d / ln
		var x := Vector3.UP.cross(z).normalized()
		tr.transform = Transform3D(Basis(x, z.cross(x), z).scaled(Vector3(1, 1, ln)), from)
	# the driver (held: nobody else poses them)
	if driver != null and driver.director == self and is_instance_valid(driver.node):
		driver.at += dt
		a._place(driver)
		if not Agents.HEADLESS and driver.node.visible:
			Chars.pose(driver.node, driver.anim, driver.at)
	m.give_room(self)
