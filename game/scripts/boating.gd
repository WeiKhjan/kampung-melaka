class_name Boating
extends RefCounted
## Out on the water, while walking as a villager (Walk). A sampan lies at the bank nearest the palace; one gets into it there,
## or at any jetty, landing or harbour (where one is always to be had). The same stick then steers: the boat takes its time to
## gather way and to turn, slides along the banks, and is slowed by stones. It is poled, or a sail is raised, which is faster
## and comes down by itself before a bridge. One can fish from it, and step ashore wherever there is ground beside it; the boat
## stays there. Whoever is let go of on the water, or on a bank the kampung cannot be reached from, is home again.
##
## Where a boat can go is asked of Terrain.water_dist, so every place, and every new one, has its waters without a list.
## Rocks and moored boats are in Terrain.snags and Terrain.stones. The boat is not saved: it is at its berth again next time.

const POLE := 1.4            # tiles a second, poled ...
const SAIL := 2.7            # ...and under sail
const TURN := 1.9            # radians a second
const DEPTH := 0.3           # how far from the bank the middle of the boat keeps
const TIP := 0.52            # from the middle to the bow, and to the stern
const BIG := 40              # tiles of water a boat can get about on: less is a pond, and has no boat
const NEAR := 1.6            # how near the boat one must be to get in
const ASHORE := 1.35         # how far one can step from the boat
const HOP := 0.45            # seconds that takes
const HINT := 14.0           # seconds at the start of a walk in which an arrow shows where the boat lies

var w: Walk
var g: Game
var a: Agents
var on := false              # somebody is in it
var sail := false            # the sail is wanted up
var up := 0.0                # how far it is up
var pos := Vector2.INF       # the middle of the boat
var yaw := 0.0
var vel := 0.0
var spin := 0.0
var heave := 0.0
var rough := 0.0             # among stones just now
var node: Node3D
var _mast: Node3D
var _wake: MeshInstance3D
var _trail: Array = []       # [where, across, when, how strong]
var _t := 0.0
var _hop := 0.0              # seconds left of getting in or out
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _out := false            # getting out
var _safe := Vector2.INF     # the last place on foot the kampung can be reached from
var _zoom := 0.0             # seconds in which the view eases to `_zoom_to`
var _zoom_to := 0.0
var _look := 0.0             # when the berth is looked at again
var _size := PackedInt32Array()   # per tile of water: how many a boat can get to from it
var _hint := 0.0
var _told := false
var _stroke := 0.0
var _bank := false           # is there ground to step out on: as last looked for, when and where
var _bank_t := 0.0
var _bank_at := Vector2.INF

func _init(walk: Walk) -> void:
	w = walk
	g = walk.g
	a = walk.a
	Anim.register("helm", {"fn": AnimsTour._sail, "len": 5.0, "seated": true, "face": "happy"})

# ---------- where there is water enough ----------

## May the middle of a boat be here?
func floats(q: Vector2) -> bool:
	return Terrain.water_dist(q.x, q.y) < -DEPTH + 0.02 and _open(q)

## Nothing built here, inside the land's edges, and not under the falls.
func _open(q: Vector2) -> bool:
	if q.x < 0.7 or q.y < 0.7 or q.x > Terrain.N - 0.7 or q.y > Terrain.N - 0.7:
		return false
	return not g.occ.has(a._tile(q)) and a.pier_at(q) == null and q.distance_to(Terrain.fall_at()) > 1.4

## The water a tile belongs to: how many tiles a boat can get to from it (0 on land). A jetty may cut a narrow river in two.
func water_size(t: Vector2i) -> int:
	var n := Terrain.N
	if t.x < 0 or t.y < 0 or t.x >= n or t.y >= n:
		return 0
	if _size.is_empty():
		_size.resize(n * n)
		var seen := PackedByteArray()
		seen.resize(n * n)
		for k in n * n:
			if seen[k] == 1 or not _passes(k % n, k / n):
				continue
			var all := PackedInt32Array([k])
			seen[k] = 1
			var i := 0
			while i < all.size():
				var c := Vector2i(all[i] % n, all[i] / n)
				i += 1
				for d: Vector2i in Game.SIDES:
					var q := c + d
					if q.x >= 0 and q.y >= 0 and q.x < n and q.y < n and seen[q.y * n + q.x] == 0 and _passes(q.x, q.y):
						seen[q.y * n + q.x] = 1
						all.append(q.y * n + q.x)
			for c in all:
				_size[c] = all.size()
	return _size[t.y * n + t.x]

func _passes(i: int, j: int) -> bool:
	return g.terrain.tile(i, j) == Terrain.WATER and floats(Vector2(i + 0.5, j + 0.5))

## The way out from the nearest bank.
func _off(q: Vector2) -> Vector2:
	const E := 0.12
	return Vector2(Terrain.water_dist(q.x - E, q.y) - Terrain.water_dist(q.x + E, q.y), Terrain.water_dist(q.x, q.y - E) - Terrain.water_dist(q.x, q.y + E)).normalized()

static func _dir(y: float) -> Vector2:
	return Vector2(sin(y), cos(y))

## A boat at q, heading y, pushed off banks, rocks and moored boats. INF where it does not fit at all.
func _fit(q: Vector2, y: float) -> Vector2:
	var f := _dir(y)
	for turn in 6:
		var moved := false
		for e: float in [0.0, TIP, -TIP]:
			var p := q + f * e
			var inside := p.clamp(Vector2(0.75, 0.75), Vector2(Terrain.N - 0.75, Terrain.N - 0.75))
			if p != inside:   # the edge of the land
				q += inside - p
				moved = true
				continue
			var deep := Terrain.water_dist(p.x, p.y) + (DEPTH if e == 0.0 else 0.04)
			if deep > 0.0:
				q += _off(p) * (deep + 0.004)
				moved = true
			elif not _open(p):   # off a jetty or whatever else is built there
				var b: Game.Bld = g.occ.get(a._tile(p), a.pier_at(p))
				var c := q - f * e if b == null else Rect2(b.i, b.j, b.w(), b.d()).get_center()
				q += (p - c).normalized() * 0.08 if b != null else Vector2.ZERO
				moved = b != null
			for s: Vector3 in g.terrain.snags:
				var o := p - Vector2(s.x, s.y)
				if absf(o.x) < s.z + 0.2 and absf(o.y) < s.z + 0.2 and o.length() < s.z + 0.2:
					q += (o.normalized() if o.length() > 0.01 else f) * (s.z + 0.204 - o.length())
					moved = true
		if not moved:
			break
	for e: float in [0.0, TIP, -TIP]:
		var p := q + f * e
		if not _open(p) or Terrain.water_dist(p.x, p.y) > (-DEPTH + 0.03 if e == 0.0 else 0.0):
			return Vector2.INF
	return q

## A berth by the bank within r of a point, the boat lying along it: [where, heading], or [].
func berth(at: Vector2, r: float) -> Array:
	var k := 0.0
	while k <= r:
		for n in 16:
			var q := at + Vector2.from_angle(TAU * n / 16.0) * k
			if floats(q) and water_size(a._tile(q)) >= BIG:
				var o := _off(q)
				var y := atan2(-o.y, o.x)   # (across the way out)
				var p := _fit(q, y)
				if p != Vector2.INF and _bridge(p) < 0.01:
					return [p, y]
		k += 0.3
	return []

## Ground beside a point of the water to step out on, rather straight ahead. INF when there is none.
func bank(q: Vector2, ahead := Vector2.ZERO) -> Vector2:
	var best := Vector2.INF
	var bs := 1e9
	for r: float in [0.45, 0.65, 0.85, 1.05, 1.2, ASHORE]:
		if r - 0.35 > bs:
			break
		for n in 16:
			var d := Vector2.from_angle(TAU * n / 16.0)
			var p := q + d * r
			var sc := r - 0.35 * d.dot(ahead)
			if sc >= bs or (Terrain.water_dist(p.x, p.y) < -0.05 and a.pier_at(p) == null and not g.occ.has(a._tile(p))):
				continue
			if w._room(p, d, 0.1) >= 0.0 and not g.terrain.bridge.has(a._tile(p)):
				bs = sc
				best = p
	return best

## Can the kampung be reached on foot from here?
func home_side(p: Vector2) -> bool:
	if a.pier_at(p) != null:
		return true
	var t := a._tile(p)
	if g.terrain.bridge.has(t) and g.reachable(t.x, t.y):   # (out on a bridge there is only water beside one)
		return true
	for d: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if g.reachable(t.x + d.x, t.y + d.y) and g.terrain.tile(t.x + d.x, t.y + d.y) != Terrain.WATER:
			return true
	return false

## How far under a bridge a point of the water is: 0 clear of it, 1 beneath the planks.
func _bridge(q: Vector2, far := 1.15, close := 0.62) -> float:
	var k := 0.0
	for e: Array in g.terrain._decks:
		if q.x > e[0] and q.x < e[1]:
			k = maxf(k, 1.0 - smoothstep(close, far, absf(q.y - float(e[2]))))
	return k

# ---------- the boat when nobody is in it ----------

## Finds it a berth: by the bank nearest the palace from which one can walk to it.
func lay() -> void:
	var ist := g.find("istana")
	pos = Vector2.INF
	_trail.clear()
	if ist == null:
		return
	_size.clear()
	var from := g.door(ist)
	var l: Array = []
	for j in Terrain.N:
		for i in Terrain.N:
			var c := Vector2(i + 0.5, j + 0.5)
			if g.terrain.tile(i, j) == Terrain.WATER and water_size(Vector2i(i, j)) >= BIG and Terrain.water_dist(c.x, c.y) > -1.6:
				l.append([c.distance_to(from) - 0.03 * minf(water_size(Vector2i(i, j)), 500.0), c])   # (near, and rather where there is far to go)
	l.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for e: Array in l:
		var b := berth(e[1], 0.0)
		if b.is_empty():
			continue
		var s := bank(b[0])
		if s != Vector2.INF and home_side(s):
			pos = b[0]
			yaw = b[1]
			_safe = s
			break

## Every frame, whether anybody walks or not.
func frame(dt: float) -> void:
	if g.find("istana") == null:
		return
	_t += dt
	_hint = maxf(0.0, _hint - dt)
	if not on and _t > _look:
		_look = _t + 2.0
		if pos == Vector2.INF or _fit(pos, yaw) == Vector2.INF:   # (something has been built there)
			lay()
	if _zoom > 0.0 and w.mode == "walk":
		_zoom -= dt
		w._glide = false
		w.rig.zoom = lerpf(w.rig.zoom, _zoom_to, 1.0 - exp(-dt * 2.6))
	if pos == Vector2.INF:
		if node != null:
			node.visible = false
		return
	if node == null:
		_make()
	node.visible = true
	up = move_toward(up, 1.0 if on and sail and _bridge(pos, 2.6, 1.7) < 0.5 and _hop <= 0.0 else 0.0, dt * 1.7)
	_mast.visible = up > 0.02
	_mast.scale = Vector3(1.0, maxf(0.02, up), 1.0)
	var sea := smoothstep(0.6, 3.5, -Terrain.water_dist(pos.x, pos.y))
	var still := Transform3D(Basis(Vector3.UP, yaw), Vector3(pos.x, water_y(), pos.y))
	var lie := Terrain.moored_pose(_t * (1.0 + 0.5 * rough), still)
	heave = (lie.origin.y - still.origin.y) * (1.0 + sea)
	var roll := -spin * 0.05 * clampf(vel, 0.0, 1.5) - 0.05 * up * sea + 0.05 * rough * sin(_t * 9.0)
	node.transform = Transform3D(lie.basis * Basis(Vector3.BACK, roll), Vector3(pos.x, still.origin.y + heave, pos.y))
	_foam()

func water_y() -> float:
	return Terrain.WATER_Y if g.haz.level <= 0.0 else g.haz.water_y()

func _make() -> void:
	node = Node3D.new()
	var hull := MeshInstance3D.new()
	hull.mesh = Rescue.sampan()
	node.add_child(hull)
	_mast = Node3D.new()
	var b := MB.new()
	var wood := MB.C("8a6239")
	var cloth := MB.C("c0522c")
	b.cyl(0.012, 0.016, 0.98, 0, 0.05, 0.14, wood, MB.WOOD, 5)
	for k in 4:   # four cloths, each a little narrower than the one below, set a little across the boat
		b.box(0.012, 0.165, 0.62 - k * 0.07, -0.03, 0.26 + k * 0.165, 0.1 - k * 0.02, cloth.lightened(0.07 * (k % 2)), MB.COTTON, Vector3(0, 0.35, 0))
	b.box(0.014, 0.03, 0.64, -0.03, 0.245, 0.1, MB.C("e2c98a"), MB.ROPE, Vector3(0, 0.35, 0))
	b.box(0.014, 0.022, 0.42, -0.03, 0.92, 0.04, wood.darkened(0.2), MB.WOOD, Vector3(0, 0.35, 0))
	b.box(0.004, 0.06, 0.13, 0, 1.0, 0.08, MB.C("d0a52a"), MB.SILK)
	_mast.add_child(b.instance())
	node.add_child(_mast)
	a.add_child(node)
	_wake = MeshInstance3D.new()
	_wake.mesh = ImmediateMesh.new()
	_wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.render_priority = 2
	_wake.material_override = m
	a.add_child(_wake)

## Two thin lines of foam that part behind the boat and fade.
func _foam() -> void:
	const LAST := 1.9
	var f := _dir(yaw)
	var stern := pos - f * TIP * 0.7
	if vel > 0.25 and (_trail.is_empty() or (_trail[-1][0] as Vector2).distance_to(stern) > 0.13):
		_trail.append([stern, Vector2(f.y, -f.x), _t, clampf(vel / 2.0, 0.2, 1.0)])
	while not _trail.is_empty() and _t - float(_trail[0][2]) > LAST:
		_trail.pop_front()
	var im := _wake.mesh as ImmediateMesh
	im.clear_surfaces()
	if _trail.size() < 3:
		return
	var y := water_y() + 0.018
	for side: float in [-1.0, 1.0]:
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for e: Array in _trail:
			var old := (_t - float(e[2])) / LAST
			var o: Vector2 = (e[1] as Vector2) * side
			var p: Vector2 = e[0] + o * (0.09 + old * 0.34)
			var q := p + o * (0.05 + 0.09 * old)
			im.surface_set_color(Color(0.95, 0.98, 1.0, 0.85 * (1.0 - old) * float(e[3])))
			im.surface_add_vertex(Vector3(p.x, y, p.y))
			im.surface_add_vertex(Vector3(q.x, y, q.y))
		im.surface_end()

# ---------- in and out ----------

## A walk begins: where the boat lies is shown for a while.
func greet() -> void:
	_hint = HINT
	if pos != Vector2.INF and not _told:
		_told = true
		w.ui.toast(L.t("boat_hint"), 0)

## The landing, jetty or harbour at hand, where a boat is always to be had.
func _pier() -> Game.Bld:
	var u := w.who
	var b := a.pier_at(u.pos)
	if b == null:
		b = w.near_place()
	return b if b != null and b.id in Solid.ON_WATER and not g.works.is_site(b) and b.woe == "" else null

func can_board() -> bool:
	if on or w.who == null or w.act != "":
		return false
	return (pos != Vector2.INF and w.who.pos.distance_to(pos) < NEAR) or _pier() != null

func board() -> void:
	var u := w.who
	if not can_board():
		return
	if pos == Vector2.INF or u.pos.distance_to(pos) >= NEAR:   # one of the jetty's own
		_size.clear()
		var l := berth(u.pos, 3.4)
		if l.is_empty():
			w.ui.toast(L.t("boat_none"), 1)
			return
		pos = l[0]
		yaw = l[1]
		_trail.clear()
	if home_side(u.pos):
		_safe = u.pos
	on = true
	sail = false
	vel = 0.0
	spin = 0.0
	_hint = 0.0
	_hop = HOP
	_out = false
	_from = u.pos
	u.aboard = true
	u.deck_y = u.node.position.y
	u.vel = 0.0
	u.seat = ""
	_view(5.2)
	g.sound.emit("water_plop", Vector3(pos.x, 0, pos.y))

func can_land() -> bool:
	if not on or _hop > 0.0 or vel > 1.6:
		return false
	if _t > _bank_t or _bank_at.distance_to(pos) > 0.25:   # (looked for now and then, not every frame)
		_bank_t = _t + 0.4
		_bank_at = pos
		_bank = bank(pos, _dir(yaw)) != Vector2.INF
	return _bank

func land() -> void:
	var to := bank(pos, _dir(yaw))
	if not on or to == Vector2.INF:
		return
	_from = w.who.pos
	_to = to
	_hop = HOP
	_out = true
	vel = 0.0
	spin = 0.0
	sail = false
	_view(w.view.zoom())   # back to how near the player likes to walk

func toggle_sail() -> void:
	sail = not sail
	_view(6.4 if sail else 5.2)
	g.sound.emit("creak", w.who.node.position)

func _view(z: float) -> void:
	_zoom = 1.8
	_zoom_to = z

func _step_out(u: Agents.Unit, p: Vector2) -> void:
	on = false
	sail = false
	vel = 0.0
	spin = 0.0
	_hop = 0.0
	u.aboard = false
	u.pos = p
	u.lift = maxf(0.0, w.stand(p, 0.1))
	u.sl = u.lift
	u.vel = 0.0
	u.seat = ""
	u.gy_till = -1.0
	if home_side(p):
		_safe = p
	w._acts_key = "-"

## The walk is over (the player lets go, or a festival calls): nobody is left on the water or on a far bank.
func quit(u: Agents.Unit) -> void:
	var was := on
	on = false
	sail = false
	_hop = 0.0
	vel = 0.0
	if u != null and (was or (_safe != Vector2.INF and not home_side(u.pos))):
		if u.pos.distance_to(_safe) > 4.0:
			w.ui.notes.news(L.t("boat_home", [a.name_of(u)]), 0)
		_step_out(u, _safe)
		u.path = PackedVector2Array()   # whoever has called them sends them on from here (Festival._part)
		u.pi = 0
		_size.clear()
		var l := berth(_safe, 2.4)
		if l.is_empty():
			lay()
		else:
			pos = l[0]
			yaw = l[1]
			_trail.clear()
	elif was:
		lay()

# ---------- under way ----------

## One step with somebody aboard; way: where the stick points on the map (its length: how hard).
func step(u: Agents.Unit, way: Vector2, dt: float) -> void:
	u.off = Vector2.ZERO
	u.lift = 0.0
	if _hop > 0.0:
		_hop -= dt
		var k := smoothstep(0.0, 1.0, clampf(1.0 - _hop / HOP, 0.0, 1.0))
		var goal := _to if _out else _seat()
		u.pos = _from.lerp(goal, k)
		var high := a.ground_y(goal) + maxf(0.0, w.stand(goal, 0.1)) if _out else _board_y()
		u.deck_y = lerpf(u.deck_y, high, k) + 0.1 * sin(k * PI) * minf(1.0, dt * 12.0)
		a._face(u, goal - _from, dt)
		u.anim = "stroll"
		u.vel = 0.0
		if _hop <= 0.0:
			if _out:
				_step_out(u, _to)
			w._acts_key = "-"
		return
	var want := clampf(way.length(), 0.0, 1.0)
	var top := lerpf(POLE, SAIL, up) * (1.0 if u.age == 1 else 0.85) * (1.0 - 0.5 * rough)
	var goal_v := 0.0
	var turn := 0.0
	if want > 0.12:
		var left := angle_difference(yaw, atan2(way.x, way.y))
		turn = clampf(left * 2.6, -TURN, TURN)
		goal_v = top * (0.45 + 0.55 * want) * want * maxf(0.2, 0.5 + 0.5 * cos(left))
	spin = move_toward(spin, turn, dt * 6.0)
	vel = move_toward(vel, goal_v, dt * (1.3 if goal_v > vel else 0.8))
	var y := yaw + spin * dt
	var f := _dir(y)
	var to := pos + f * vel * dt
	rough = move_toward(rough, 0.0, dt * 2.0)
	for s: Vector3 in g.terrain.stones:   # stones in the stream: round them, slowly, or between them
		if absf(s.x - to.x) < 0.7 and absf(s.y - to.y) < 0.7:
			var o := to - Vector2(s.x, s.y)
			var over := s.z + 0.2 - o.length()
			if over > 0.0:
				rough = minf(1.0, rough + dt * 5.0)
				to += (o - f * minf(0.0, o.dot(f))).normalized() * over * dt * 5.0
	var got := _fit(to, y)
	if got == Vector2.INF:
		y = yaw
		for t: Array in [[pos, yaw + spin * dt], [Vector2(to.x, pos.y), yaw], [Vector2(pos.x, to.y), yaw], [pos, yaw]]:   # along whatever stands there
			got = _fit(t[0], t[1])
			if got != Vector2.INF:
				y = t[1]
				break
	if got != Vector2.INF:
		var made := (got - pos).dot(f) / maxf(dt, 0.0001)
		vel = clampf(vel, 0.0, maxf(0.0, made) + 0.25)
		pos = got
		yaw = y
	else:
		vel = 0.0
	u.vel = vel
	u.pos = _seat()
	u.deck_y = _board_y()
	if w.act != "":   # a line is out: they turn to it, and the boat drifts to a stop
		return
	u.node.rotation.y = lerp_angle(u.node.rotation.y, yaw, 1.0 - exp(-dt * 9.0))
	u.anim = "helm" if up > 0.5 or _bridge(pos) > 0.3 else ("pole_boat" if vel > 0.08 or want > 0.12 else "idle")
	w._way = f
	if vel > 0.4 and up < 0.5:   # the pole going in
		_stroke -= dt
		if _stroke <= 0.0:
			_stroke = 3.0
			g.sound.emit("water_plop", u.node.position)

## Whoever is in it stands a little aft of the middle, and sits further aft under sail.
func _seat() -> Vector2:
	return pos - _dir(yaw) * lerpf(0.2, 0.3, up)

## The height of the boards; under a bridge one ducks right down.
func _board_y() -> float:
	return water_y() + 0.035 + heave - 0.3 * _bridge(_seat())

## The arrow to the boat (drawn with the stick): at the start of a walk, and whenever it is close by.
func hint() -> Vector2:
	if on or pos == Vector2.INF or w.who == null or w.act != "" or w.meet.on():
		return Vector2.INF
	var far := w.who.pos.distance_to(pos)
	return pos if far >= NEAR and (_hint > 0.0 or far < 6.0) else Vector2.INF
