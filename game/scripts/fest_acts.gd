class_name FestActs
extends RefCounted
## What each feast looks like: plan() lists its scenes by the hour, the rest builds them. A scene is a list of marks
## (place, facing, animation, who); a procession is a route with people at places along it. Coordinates of a mark are
## those of its venue, as in the buildings' "# people:" notes: x to the right, z toward the front, angle 0 = front.

const BACK := PI
const RIGHT := PI * 0.5
const LEFT := -PI * 0.5

static func m(x: float, z: float, a: float, anim: String, more := {}) -> Dictionary:
	var d := {"x": x, "z": z, "a": a, "anim": anim}
	d.merge(more, true)
	return d

# ---------- scenes ----------

class Scene extends Festival.Act:
	var v: Festival.Venue
	var marks: Array = []
	var comms: Array = []
	var things: Array = []      # [mesh, x, z, angle, y]
	var todo: Array = []
	var _wait := 6.0
	func start(_snap: bool) -> void:
		mid = v.mid3() if mid == Vector3.ZERO else mid
		for e: Array in things:
			var q := f.prop(self, e[0], v.at(e[1], e[2]), v.rot + float(e[3]), float(e[4]) if e.size() > 4 else 0.0)
			if _walled(v.at(e[1], e[2])):
				q.set_meta("walled", true)
		todo = marks.duplicate()
		_fill()
	func _fill() -> void:
		var later: Array = []
		var bad := {}
		var got := {}
		for k: Dictionary in todo:
			var grp: String = k.get("grp", "")
			var p: Festival.Part = null
			if k.has("u"):   # this villager and nobody else
				p = f.take(k["u"])
			elif not bad.has(grp) or grp == "":
				p = f.cast(k.get("who", "own"), k.get("comm", comms), v.at(k["x"], k["z"]), int(k.get("fem", -1)))
				if p != null and k.has("from") and p.extra != "" and p.again <= 0.0:   # come ashore, not out of a house
					p.u.pos = (k["from"] as Vector2).clamp(Vector2(1.5, 1.5), Vector2(Terrain.N - 1.5, Terrain.N - 1.5))
					f.g.agents._place(p.u)
			if p == null:
				later.append(k)
				if grp != "":
					bad[grp] = true
					for e: Array in got.get(grp, []):
						f.let_go(e[0])
						parts.erase(e[0])
						later.append(e[1])
				continue
			if grp != "":
				if not got.has(grp):
					got[grp] = []
				got[grp].append([p, k])
			_seat(p, k)
			parts.append(p)
		todo = later
	func _seat(p: Festival.Part, k: Dictionary) -> void:
		p.act = self
		p.anim = k["anim"]
		p.lift = k.get("y", 0.0)
		p.face = wrapf(float(k["a"]) + v.rot, -PI, PI)
		p.seat = k.get("seat", "")
		p.items = k.get("it", {})
		p.off = k.get("off", 0.0)
		p.own_time = k.get("own", false)
		p.inside = k.get("in", false)
		p.walk = k.get("walk", "walk")
		p.next = k.get("next", [])
		p.next_t = randf_range(2.0, 6.0)
		f.send(p, v.at(k["x"], k["z"]), v)
		p.walled = _walled(p.goal)
	## Does another building than their own stand there?
	func _walled(at: Vector2) -> bool:
		var t := Vector2i(floori(at.x), floori(at.y))
		return f.g.is_solid(t) and f.g.occ.get(t) != v.b
	## The player has built, moved or pulled something down meanwhile: a scene goes along with its building and ends
	## when that is gone, and nobody is left standing in the walls of a house that has been put up over them.
	func keep_up() -> void:
		if v == null:
			return
		if v.b != null:
			if not f.g.blds.has(v.b):
				over = true
				return
			var n := f.of(v.b)
			if not n.o.is_equal_approx(v.o) or not is_equal_approx(n.rot, v.rot):
				_go_along(n)
		for k in range(parts.size() - 1, -1, -1):
			var p := parts[k]
			if not p.walled and p.mode != Festival.MARCH and _of_place(p) and _walled(p.goal):
				parts.remove_at(k)
				f.let_go(p)
		for q: Node3D in props:
			if q.visible and not q.has_meta("walled") and not (q is LionDance) and _walled(Vector2(q.position.x, q.position.z)):
				q.visible = false
	## Does this one stand where the scene is held, and so go where it goes? (In a flood most of them do not: Rescue.Evac.)
	func _of_place(_p: Festival.Part) -> bool:
		return true
	func _go_along(n: Festival.Venue) -> void:
		var was := v
		v = n
		var turn := n.rot - was.rot
		var ground := f.g.terrain
		for p in parts:
			if not _of_place(p):
				continue
			var q := f._local(was, p.goal)
			if p.face < 90.0:
				p.face = wrapf(p.face + turn, -PI, PI)
			p.u.lift = 0.0   # (off the floor that is no longer there; the lift comes back as they arrive)
			f.send(p, n.at(q.x, q.y), n)
			p.walled = _walled(p.goal)
		for q: Node3D in props:
			if q is LionDance or q.has_meta("elsewhere"):
				continue
			var at := Vector2(q.position.x, q.position.z)
			var l := f._local(was, at)
			var to := n.at(l.x, l.y)
			q.position = Vector3(to.x, q.position.y - ground.walk_y(at.x, at.y) + ground.walk_y(to.x, to.y), to.y)
			q.rotation.y += turn
			if _walled(to):
				q.set_meta("walled", true)
		var c := f._local(was, Vector2(mid.x, mid.z))
		mid = Vector3(n.at(c.x, c.y).x, mid.y, n.at(c.x, c.y).y)
	func tick(dt: float) -> void:
		_wait -= dt
		if _wait <= 0.0:
			_wait = 7.0
			if not todo.is_empty():
				_fill()

static func scene(f: Festival, v: Festival.Venue, comms: Array, marks: Array, things: Array = []) -> Scene:
	var a := Scene.new()
	a.f = f
	a.v = v
	a.comms = comms
	a.marks = marks
	a.things = things
	return a

## Several scenes run as one entry of the plan.
class Many extends Festival.Act:
	var list: Array = []
	func start(_snap: bool) -> void:
		for a: Festival.Act in list:
			if a.topic == "":
				a.topic = topic
			f.run(a, key + "_")
			if mid == Vector3.ZERO:
				mid = a.mid
	func tick(_dt: float) -> void:
		for a: Festival.Act in list:
			a.until = 9.0
	func stop_kids() -> void:
		for a: Festival.Act in list:
			f._close(a)

static func many(list: Array) -> Festival.Act:
	var out: Array = []
	for a: Variant in list:
		if a != null:
			out.append(a)
	if out.is_empty():
		return null
	if out.size() == 1:
		return out[0]
	var a := Many.new()
	a.list = out
	return a

# ---------- processions ----------

class March extends Festival.Act:
	var line := PackedVector2Array()
	var cum := PackedFloat32Array()
	var length := 0.0
	var rows: Array = []        # marks with "back" and "side" instead of x and z; "anim" is worn at halts, "walk" on the way
	var comms: Array = []
	var riders: Array = []      # [node, back, side, turn, y]
	var s := 0.0
	var pace := 0.36
	var halts: Array = []       # [point, seconds, Callable(k)], in the order of the route
	var hold := 0.0
	var troop := 0.0
	var state := 0              # 0 gathering, 1 on the way, 2 there
	var then := Callable()      # called on arrival; returns the act that takes over (or null)
	var then_key := "show"
	var stay := 0.0             # seconds spent at the end before that
	func setup_line(l: PackedVector2Array) -> void:
		line = l
		cum.resize(line.size())
		length = 0.0
		for k in line.size():
			if k > 0:
				length += line[k].distance_to(line[k - 1])
			cum[k] = length
	func at(q: float) -> Vector2:
		if line.size() < 2:
			return line[0] if line.size() == 1 else Vector2.ZERO
		q = clampf(q, 0.0, length)
		var k := clampi(cum.bsearch(q), 1, line.size() - 1)
		var seg := cum[k] - cum[k - 1]
		return line[k - 1].lerp(line[k], (q - cum[k - 1]) / seg if seg > 0.001 else 0.0)
	func dir_at(q: float) -> Vector2:
		var d := at(minf(length, q + 0.25)) - at(maxf(0.0, q - 0.25))
		return d.normalized() if d.length_squared() > 0.0001 else Vector2(0, 1)
	func slot(back: float, side: float) -> Vector2:
		var d := dir_at(s - back)
		return at(s - back) + Vector2(-d.y, d.x) * side
	func nearest(p: Vector2) -> float:
		var best := 0.0
		var bd := 1e9
		for k in line.size():
			var d := line[k].distance_squared_to(p)
			if d < bd:
				bd = d
				best = cum[k]
		return best
	## Joined midway: where, between a tenth and three quarters of the way, the whole line can best be seen.
	func _open_stretch(from: float) -> float:
		var best := lerpf(from, length, 0.35)
		var bh := 1e9
		for k in 14:
			var q := lerpf(from, length, 0.1 + 0.05 * k)
			var h := 0.0
			for j in 5:
				var p := at(q - troop * j * 0.25)
				h += f.hidden(floori(p.x), floori(p.y)) * (1.5 if j == 0 else 1.0)
			if h < bh - 0.01:
				bh = h
				best = q
		return best
	func start(snap: bool) -> void:
		for r: Dictionary in rows:
			troop = maxf(troop, r["back"])
		s = minf(troop, length * 0.8)
		if snap:
			s = _open_stretch(s)
		mid = Vector3(at(s).x, 0, at(s).y)
		for h: Array in halts:
			h[0] = nearest(h[0]) if h[0] is Vector2 else float(h[0])
		for r: Dictionary in rows:
			var to := slot(r["back"], r["side"])
			var p: Festival.Part = f.take(r["u"]) if r.has("u") else f.cast(r.get("who", "own"), r.get("comm", comms), to, int(r.get("fem", -1)))
			if p == null:
				continue
			p.act = self
			p.back = r["back"]
			p.side = r["side"]
			p.anim = r["anim"]
			p.walk = "walk"
			p.items = r.get("it", {})
			p.off = r.get("off", 0.0)
			p.lift = r.get("y", 0.0)
			p.set_meta("w", r.get("walk", "walk"))
			parts.append(p)
			f.send(p, to, null)
			if snap:
				p.u.pos = to
				p.mode = Festival.MARCH
				p.u.node.rotation.y = atan2(dir_at(s - p.back).x, dir_at(s - p.back).y)
		if snap:
			state = 1
		_ride(1.0)
	func tick(dt: float) -> void:
		mid = Vector3(at(s - troop * 0.3).x, 0, at(s - troop * 0.3).y)
		var moving := false
		match state:
			0:
				var here := 0
				for p in parts:
					here += int(p.mode != Festival.GO)
				if t > 24.0 or (here >= parts.size() * 0.8 and t > 3.0):
					state = 1
			1:
				if hold > 0.0:
					hold -= dt
				else:
					moving = true
					s += pace * dt
					if not halts.is_empty() and s >= float(halts[0][0]):
						var h: Array = halts.pop_front()
						hold = h[1]
						if h.size() > 2 and (h[2] as Callable).is_valid():
							(h[2] as Callable).call(self)
					if s >= length:
						s = length
						state = 2
			2:
				stay -= dt
				if stay <= 0.0:
					over = true
					if then.is_valid():
						var th := then
						var ff := f
						var kk := then_key
						var un := until
						(func() -> void:
							var n: Festival.Act = th.call()
							if n != null:
								n.until = minf(n.until, un)
								ff.run(n, kk)).call_deferred()
		for p in parts:
			_follow(p, dt, moving)
		_ride(dt)
		if hold > 0.0 or state != 1:
			_halt(dt)
	func _halt(_dt: float) -> void: pass
	func _follow(p: Festival.Part, dt: float, moving: bool) -> void:
		var u := p.u
		var to := slot(p.back, p.side)
		var d := to - u.pos
		var far := d.length()
		if p.mode == Festival.GO:
			if state == 0:
				return
			p.again -= dt
			if far > 1.3:
				if p.again <= 0.0:
					p.again = 3.0
					f.send(p, to, null)
					p.speed = 1.7
				return
		p.mode = Festival.MARCH
		var mv := pace * (1.0 if far < 0.03 else 1.7) * dt
		if far <= mv + 0.004 or f.snap_for > 0:
			u.pos = to
		else:
			u.pos += d / far * mv
		var look := dir_at(s - p.back) if far < 0.25 else d
		u.node.rotation.y = lerp_angle(u.node.rotation.y, atan2(look.x, look.y), minf(1.0, dt * 5.0))
		u.lift = p.lift
		u.anim = p.get_meta("w") if moving or far > 0.06 else f.fit(u, p.anim)
	func _ride(dt: float) -> void:
		for r: Array in riders:
			var n: Node3D = r[0]
			var q := slot(r[1], r[2])
			var d := dir_at(s - float(r[1]))
			n.position = Vector3(q.x, f.g.terrain.walk_y(q.x, q.y) + float(r[4]), q.y)
			n.rotation.y = lerp_angle(n.rotation.y, atan2(d.x, d.y) + float(r[3]), minf(1.0, dt * 4.0))

static func march(f: Festival, stops: Array, comms: Array, rows: Array, pace := 0.36) -> March:
	var a := March.new()
	a.f = f
	a.comms = comms
	a.rows = rows
	a.pace = pace
	a.setup_line(f.route(stops))
	return a

## A place in a procession.
static func r(back: float, side: float, walk: String, halt := "", more := {}) -> Dictionary:
	var d := {"back": back, "side": side, "walk": walk, "anim": halt if halt != "" else walk}
	d.merge(more, true)
	return d

## The lion with its band and a tail of children, calling at houses.
class LionMarch extends March:
	var lions: Array[LionDance] = []
	var _beat := 0.0
	func start(snap: bool) -> void:
		for k in lions.size():
			f.add_child(lions[k])
			props.append(lions[k])
			riders.append([lions[k], 0.15, -0.42 if k == 0 and lions.size() > 1 else (0.42 if k == 1 else 0.0), 0.0, 0.0])
		var cart := f.prop(self, ModelsFest.mesh("lion_drum"), at(0))
		riders.append([cart, 1.75, 0.0, -PI * 0.5, 0.0])
		super.start(snap)
	func tick(dt: float) -> void:
		var was := s
		super.tick(dt)
		_beat -= dt
		if _beat <= 0.0:
			_beat = 1.2
			f.sound("lion_drum_hit", mid, 0.6)
			if randi() % 2 == 0:
				f.sound("cymbal_crash", mid, 0.35)
		for q in lions.size():
			var l := lions[q]
			l.rotation = Vector3.ZERO
			l.heading = atan2(dir_at(s).x, dir_at(s).y)
			l.speed = (s - was) / maxf(dt, 0.001)
			if s > was:
				l.play("walk")
	func _halt(_dt: float) -> void:
		for q in lions.size():
			var c := fmod(hold + q * 3.0, 14.0)
			lions[q].speed = 0.0
			lions[q].play("dance" if c > 6.0 else ("rear" if c > 3.5 else "bow"))

## Lions in the square of the hall, plucking the greens.
class LionShow extends Scene:
	var lions: Array[LionDance] = []
	var _beat := 0.0
	func start(snap: bool) -> void:
		for l in lions:
			f.add_child(l)
			props.append(l)
		super.start(snap)
	func tick(dt: float) -> void:
		super.tick(dt)
		_beat -= dt
		if _beat <= 0.0:
			_beat = 1.2
			f.sound("lion_drum_hit", mid, 0.6)
			if randi() % 2 == 0:
				f.sound("cymbal_crash", mid, 0.35)
		var y := f.g.terrain.walk_y(v.at(2, 2.9).x, v.at(2, 2.9).y) + 0.03
		for k in lions.size():
			var l := lions[k]
			var c := fposmod(t + k * 9.0, 30.0)
			var a := t * 0.42 + k * PI
			var p := Vector2(2.0 + 0.62 * sin(a), 2.95 + 0.42 * sin(a) * cos(a) * 1.6 + (0.12 if k == 0 else -0.12))
			var a2 := a + 0.05
			var q := Vector2(2.0 + 0.62 * sin(a2), 2.95 + 0.42 * sin(a2) * cos(a2) * 1.6 + (0.12 if k == 0 else -0.12))
			if lions.size() > 1:
				p = Vector2(1.4 + k * 1.2 + 0.2 * sin(t * 0.5 + k * 1.6), 2.95 + 0.2 * cos(t * 0.5 + k * 1.6))
				q = Vector2(1.4 + k * 1.2, 4.4)
			var w := v.at(p.x, p.y)
			var w2 := v.at(q.x, q.y)
			l.position = Vector3(w.x, y, w.y)
			l.heading = lerp_angle(l.heading, atan2(w2.x - w.x, w2.y - w.y), minf(1.0, dt * 3.0))
			l.speed = 0.2
			l.play("dance" if c < 15.0 else ("rear" if c < 19.0 else ("dance" if c < 23.0 else ("eat" if c < 27.0 and k == 0 else "bow"))))

## People walking a loop through a fixed place: [x, z, animation on the way there, speed].
class Loop extends Scene:
	var loop: Array = []
	var walkers := 3
	var gap := 6.0
	var _st: Array = []         # [part, leg, wait]
	func start(snap: bool) -> void:
		super.start(snap)
		for k in walkers:
			var p := f.cast("own", comms, v.at(loop[0][0], loop[0][1]), 0 if k % 3 != 2 else 1)
			if p == null:
				break
			p.act = self
			p.anim = "idle"
			parts.append(p)
			var leg := 0
			f.send(p, v.at(loop[0][0], loop[0][1] + k * 0.34), v)
			if snap and k > 0:
				leg = 1 + k % (loop.size() - 1)
				p.u.pos = v.at(lerpf(loop[leg - 1][0], loop[leg][0], 0.5), lerpf(loop[leg - 1][1], loop[leg][1], 0.5))
				p.mode = Festival.MARCH
			_st.append([p, leg, k * gap])
	func tick(dt: float) -> void:
		super.tick(dt)
		for e: Array in _st:
			var p: Festival.Part = e[0]
			if not parts.has(p) or p.mode == Festival.GO:
				continue
			p.mode = Festival.MARCH
			p.dressed = true
			if e[2] > 0.0:
				e[2] = float(e[2]) - dt
				p.u.anim = "doa" if e[1] == 0 else str(loop[e[1]][2])
				continue
			var k: int = (int(e[1]) + 1) % loop.size()
			var to := v.at(loop[k][0], loop[k][1])
			var d := to - p.u.pos
			var mv: float = loop[k][3] * dt
			p.u.anim = loop[k][2]
			if d.length() <= mv:
				p.u.pos = to
				e[1] = k
				e[2] = float(loop[k][4]) if (loop[k] as Array).size() > 4 else 0.0
			else:
				p.u.pos += d.normalized() * mv
				p.u.node.rotation.y = lerp_angle(p.u.node.rotation.y, atan2(d.x, d.y), minf(1.0, dt * 6.0))

## Dragon boats racing round an oval off the shore, with the crowd on the beach.
class Boats extends Scene:
	var boats: Array = []       # [node, parts, lane, s]
	var oval := March.new()
	var n_boats := 2
	var _beat := 0.0
	func start(snap: bool) -> void:
		super.start(snap)
		for k in n_boats:
			var crew: Array = []
			for q in 5:
				var p := f.cast("own", comms, v.at(2, 1), 0)
				if p == null:
					break
				p.act = self
				p.mode = Festival.GO
				f.send(p, v.at(1.0 + k * 1.6 + 0.2 * (q % 3), 1.6), v)
				crew.append(p)
				parts.append(p)
			if crew.size() < 3:
				for p: Festival.Part in crew:
					parts.erase(p)
					f.let_go(p)
				break
			var n := f.prop(self, ModelsStage.mesh("dragon_boat:%d" % k), Vector2.ZERO)
			boats.append([n, crew, 0.62 if k == 0 else -0.62, 3.0 if snap else 0.0])
	func tick(dt: float) -> void:
		super.tick(dt)
		_beat -= dt
		if _beat <= 0.0:
			_beat = 1.1
			f.sound("lion_drum_hit", mid, 0.4)
		var ready := t > 26.0
		if not ready:
			ready = true
			for b: Array in boats:
				for p: Festival.Part in b[1]:
					if p.mode == Festival.GO:
						ready = false
		for k in boats.size():
			var b: Array = boats[k]
			if ready:
				b[3] = float(b[3]) + dt * (0.95 + 0.16 * sin(t * 0.21 + k * 2.2)) * clampf(float(b[3]) * 0.5 + 0.2, 0.2, 1.0)
			var s := fposmod(float(b[3]), oval.length)
			var c := oval.at(s)
			var d := oval.dir_at(s)
			if s < 0.3 or s > oval.length - 0.3:
				d = Vector2(1, 0)
			c += Vector2(-d.y, d.x) * float(b[2])
			var n: Node3D = b[0]
			n.position = Vector3(c.x, Terrain.WATER_Y + 0.045 + sin(t * 1.7 + k) * 0.008, c.y)
			n.rotation = Vector3(sin(t * 5.7) * 0.012, lerp_angle(n.rotation.y, atan2(d.x, d.y), minf(1.0, dt * 3.0)), sin(t * 1.3 + k) * 0.03)
			var crew: Array = b[1]
			for q in crew.size():
				var p: Festival.Part = crew[q]
				if not parts.has(p) or not ready:
					continue
				p.mode = Festival.MARCH
				p.dressed = true
				var z: float = [1.12, 0.31, 0.0, -0.31, -0.62][q]
				var x: float = 0.0 if q == 0 else (0.075 if q % 2 == 0 else -0.075)
				var w := n.transform * Vector3(x, 0.03, z)
				p.u.pos = Vector2(w.x, w.z)
				p.u.lift = w.y - f.g.terrain.walk_y(w.x, w.z)
				p.u.node.rotation.y = n.rotation.y + (PI if q == 0 else 0.0)
				p.u.anim = "boat_drum" if q == 0 else ("paddle_l" if q % 2 == 0 else "paddle_r")

# ---------- building blocks ----------

## People round a mat or table: the far side and the ends first, so that faces show.
static func round_mat(cx: float, cz: float, w: float, d: float, n: int, who: Array, more := {}) -> Array:
	var seats: Array = []
	var k := maxi(2, int(w / 0.42))
	for q in k:
		seats.append([cx + (q - (k - 1) * 0.5) * 0.42, cz - d * 0.5 - 0.17, 0.0])
	seats.append([cx - w * 0.5 - 0.17, cz, RIGHT])
	seats.append([cx + w * 0.5 + 0.17, cz, LEFT])
	for q in k:
		seats.append([cx + (q - (k - 1) * 0.5) * 0.42 + 0.1, cz + d * 0.5 + 0.17, BACK])
	var acts_ := [["eat", 6.0], ["talk", 5.0], ["laugh", 3.0], ["eat", 6.0], ["listen", 4.0]]
	var out: Array = []
	for q in mini(n, seats.size()):
		var e: Array = seats[q]
		var turn := acts_.duplicate()
		for z in q % 5:
			turn.append(turn.pop_front())
		var o := {"who": who[q % who.size()], "seat": "side" if q % 3 == 1 else "floor", "next": turn, "own": true}
		o.merge(more, true)
		out.append(m(e[0], e[1], e[2], turn[0][0], o))
	return out

## Rows of people before the front of a building, on whatever ground is free there.
static func crowd(f: Festival, b: Game.Bld, n: int, anims: Array, who := "own", more := {}) -> Array:
	var v := f.of(b)
	var out: Array = []
	for row in 4:
		for q in 7:
			if out.size() >= n:
				return out
			var x := v.w * 0.5 + (((q + 1) / 2) * (1 if q % 2 == 1 else -1)) * 0.6 + (0.3 if row % 2 == 1 else 0.0)   # stand: elbow room
			var z := v.d + 0.42 + row * 0.62
			if row == 0 and f._decor_for == "deepavali" and absf(x - v.w * 0.5) < 0.45:
				continue   # stand: the kolam lies here
			if not f.free_at(v.at(x, z)):
				continue
			var k := out.size()
			var o := {"who": who, "own": true}
			o.merge(more, true)
			out.append(m(x, z, BACK + (0.5 if k % 3 == 1 else (-0.4 if k % 5 == 3 else 0.0)), anims[k % anims.size()], o))
	return out

## Onlookers at the hall: the verandah (faces to the square), children on the ground before it, a few at the sides.
static func onlookers(v: Festival.Venue, n: int, who := "any", kids := 4, anim := "watch") -> Array:
	var fl: float = [0.0, 0.12, 0.16, 0.2][v.lvl()]
	var out: Array = []
	for q in kids:
		out.append(m(1.0 + q * 0.62 + (0.1 if q > 1 else 0.0), 2.14, 0.0, anim, {"who": "kid", "comm": Festival.ALL, "seat": "floor", "own": true}))
	var spots := [[1.45, 1.5, fl, 0.0], [2.55, 1.5, fl, 0.0], [1.0, 1.48, fl, 0.1], [3.0, 1.48, fl, -0.1], [3.72, 2.7, 0.03, LEFT], [2.0, 1.45, fl, 0.0], [0.6, 1.5, fl, 0.2], [3.72, 3.1, 0.03, LEFT], [3.4, 1.5, fl, -0.2],
		[4.3, 2.4, 0.0, LEFT], [4.35, 3.0, 0.0, LEFT], [0.75, 4.35, 0.0, BACK - 0.3], [4.3, 3.6, 0.0, LEFT - 0.4], [1.2, 4.45, 0.0, BACK], [3.1, 4.4, 0.0, BACK + 0.3]]
	for q in mini(n, spots.size()):
		var e: Array = spots[q]
		out.append(m(e[0], e[1], e[3], anim, {"y": e[2], "who": who, "own": true, "next": [[anim, 8.0], ["clap", 4.0], [anim, 7.0], ["cheer", 3.0]]}))
	return out

static func sq(v: Festival.Venue) -> float:
	return [0.0, 0.025, 0.035, 0.035][v.lvl()]

static func top(v: Festival.Venue) -> float:
	return [0.0, 0.03, 0.18, 0.22][v.lvl()]

## Musicians on the stage of the hall (or at the edge of the open ground).
static func band(v: Festival.Venue, anims: Array, who := "own", comms: Array = []) -> Array:
	var out: Array = []
	for q in anims.size():
		var o := {"y": top(v), "who": who, "grp": ""}
		if not comms.is_empty():
			o["comm"] = comms
		if anims[q] in ["sape", "rebana_sit"]:
			o["seat"] = "floor"
		elif anims[q] == "erhu":
			o["seat"] = "stool"
		out.append(m(0.45, [2.37, 2.05, 2.69][q % 3], RIGHT, anims[q], o))
	return out

## A dance on the square, with onlookers.
static func dance(f: Festival, v: Festival.Venue, kind: String, comms: Array, n := 6, seen := 6, who := "own") -> Scene:
	var y := sq(v)
	var l: Array = []
	match kind:
		"sumazau":   # men and women in two facing rows
			for q in n:
				l.append(m(1.25 + (q / 2) * 0.52, 2.62 if q % 2 == 0 else 3.3, 0.0 if q % 2 == 0 else BACK, "sumazau", {"y": y, "fem": q % 2, "who": who}))
			l.append_array(band(v, ["gong_beat", "drum_stand"], who, comms))
		"ngajat":
			for q in n:
				l.append(m(1.3 + (q % 3) * 0.7, 2.6 + (q / 3) * 0.62, 0.0, "ngajat", {"y": y, "fem": 0 if q < 2 or q % 2 == 0 else 1, "who": who}))
			l.append_array(band(v, ["gong_beat", "gong_beat", "drum_stand"], who, comms))   # (gongs and a drum lead the ngajat; the sape is of the Orang Ulu)
		"joget":
			for q in n:
				l.append(m(1.3 + (q / 2) * 0.66, 2.85, RIGHT if q % 2 == 0 else LEFT, "joget", {"y": y, "fem": q % 2, "who": who, "grp": "j%d" % (q / 2)}))
				l[l.size() - 1]["x"] = 1.1 + (q / 2) * 0.95 + (0.5 if q % 2 == 1 else 0.0)
				l[l.size() - 1]["z"] = 2.75 + (q / 2 % 2) * 0.45
			l.append_array(band(v, ["rebana_sit", "flute", "rebana_sit"], who))
		"kolattam":
			for q in n:
				var a := TAU * q / n
				l.append(m(2.0 + sin(a) * 0.55, 2.95 + cos(a) * 0.55, a + PI, "kolattam", {"y": y, "fem": 1 if q % 3 else 0, "who": who}))
			l.append_array(band(v, ["drum_stand", "flute"], who, comms))
		"silat":
			for q in 4:
				l.append(m([1.55, 2.45, 1.55, 2.45][q], [2.65, 2.65, 3.3, 3.3][q], RIGHT if q % 2 == 0 else LEFT, "silat", {"y": y, "who": "@pendekar", "comm": ["melayu"], "off": 0.0 if q % 2 == 0 else 1.3}))
			l.append_array(band(v, ["kompang", "kompang", "gong_beat"], who, ["melayu"]))
	l.append_array(onlookers(v, seen, "any" if comms.size() > 1 else "own", 4 if seen > 3 else 0))
	return scene(f, v, comms, l)

## A feast spread at the hall. `mats`: names from ModelsFest / ModelsStage.
static func table(f: Festival, v: Festival.Venue, mats: Array, comms: Array, n: int) -> Scene:
	var l: Array = []
	var things: Array = []
	var y := sq(v)
	for k in mats.size():
		var id: String = mats[k]
		var big := id == "long_feast"
		var c := Vector2(2.0, 2.95) if k == 0 else Vector2(2.0, 5.0)
		if k > 0 and not (f.free_at(v.at(1.3, 4.6)) and f.free_at(v.at(2.7, 4.6)) and f.free_at(v.at(1.3, 5.4)) and f.free_at(v.at(2.7, 5.4))):
			continue
		things.append([ModelsStage.mesh(id) if not id.begins_with("feast_") else ModelsFest.mesh(id), c.x, c.y, 0.0, y if k == 0 else 0.0])
		var who := ["own", "own", "guest", "own", "guest", "kin"] if comms.size() == 1 else ["any"]
		l.append_array(round_mat(c.x, c.y, 2.3 if big else 1.2, 0.62 if big else 0.9, 14 if big else 8, who, {"y": y if k == 0 else 0.0}))
	return scene(f, v, comms, l.slice(0, n), things)

const SPILL_MATS := 10   # at most so many mats are spread away from the hall
const FEAST_OF := {"melayu": "feast_raya", "cina": "feast_cny", "india": "feast_deepavali", "kadazan": "feast_kaamatan", "iban": "feast_gawai"}

## The hall holds only so many. Whoever of the feasting communities is still free once it is full sits down to eat on
## mats spread elsewhere: before their place of worship, among their homes, at the market, by the palace gate.
## Only villagers are seated here ("rest": nobody is made up to fill a mat). It begins a little after the hall's
## feast, band and children's scenes, so that those find their people first.
static func spill(f: Festival, comms: Array, mats: Array = []) -> Festival.Act:
	var n := 0
	for u: Agents.Unit in f.g.agents.folk:
		if comms.has(u.comm) and f.at_leisure(u):
			n += 1
	if n < 3:
		return null
	var anchors: Array = []
	for c: String in comms:
		if int(f.g.comm.get(c, 0)) > 0 and f.g.find(Festival.FAITH[c]) != null:
			anchors.append([f.gate_of(Festival.FAITH[c]), FEAST_OF[c]])
	for k in 3:
		var hs := f.homes(comms)
		if hs.size() > k * 3:
			anchors.append([f.g.door(hs[k * 3]), ""])
	anchors.append([_market(f), ""])
	anchors.append([gate(f, "istana"), ""])
	var used: Array[Rect2] = []
	var hv := f.hall()
	used.append(Rect2(hv.o - Vector2(2, 2), Vector2(hv.w + 4, hv.d + 4)))
	if f._venue.has("bonfire"):   # (nobody sits down to eat in the fire of the harvest evening)
		used.append(Rect2(f._venue["bonfire"].o, Vector2(f._venue["bonfire"].w, f._venue["bonfire"].d)))
	var list: Array = []
	var left := mini(ceili(n / 7.0), SPILL_MATS)
	var ak := 0
	while left > 0 and ak < anchors.size() * 3:
		var e: Array = anchors[ak % anchors.size()]
		var near: Vector2 = e[0] + Vector2(0.0, 5.0 * (ak / anchors.size()))
		ak += 1
		var row := mini(left, 3)
		var v: Festival.Venue = null
		for tries in 4:
			v = f.open_ground(1 + 2 * row, 3, near)
			var r := Rect2(v.o - Vector2(0.5, 0.5), Vector2(v.w + 1, v.d + 1))
			var clash := false
			for o: Rect2 in used:
				clash = clash or o.intersects(r)
			for q in int(v.w * v.d):
				clash = clash or not f.free_at(v.o + Vector2(q % int(v.w) + 0.5, q / int(v.w) + 0.5))
			if not clash:
				break
			v = null
			near += Vector2(4.0, 3.0).rotated(tries * 1.9)
		if v == null:
			continue
		used.append(Rect2(v.o, Vector2(v.w, v.d)))
		var l: Array = []
		var things: Array = []
		for q in row:
			var id: String = mats[(list.size() + q) % mats.size()] if not mats.is_empty() else str(e[1])
			if id == "":
				id = FEAST_OF[comms[(list.size() + q) % comms.size()]]
			var cx := 1.5 + q * 2.0
			things.append([ModelsFest.mesh(id), cx, 1.5, 0.0])
			l.append_array(round_mat(cx, 1.5, 1.2, 0.9, 7, ["rest"]))
		var a := scene(f, v, comms, l, things)
		list.append(a)
		left -= row
	return many(list)

## One mat before each of the first few homes; hosts, guests of the other communities, a child or two.
static func open_houses(f: Festival, comms: Array, mesh_id: String, n: int, seats := 6, extra := Callable()) -> Festival.Act:
	var hs := f.yards(comms)
	var list: Array = []
	var mesh: Mesh = ModelsFest.mesh(mesh_id) if mesh_id.begins_with("feast_") else ModelsStage.mesh(mesh_id)
	var small := not mesh_id.begins_with("feast_")
	for k in mini(n, hs.size()):
		var v := hs[k]
		var cx := v.w * 0.5
		var cz := v.d + 0.85
		var l := round_mat(cx, cz, 0.72 if small else 1.2, 0.42 if small else 0.9, seats, ["own", "guest", "own", "guest", "kin", "guest", "own"])
		if f.free_at(v.at(cx + 1.2, v.d + 0.6)):
			l.append(m(cx + 1.05, v.d + 0.62, LEFT + 0.3, "greet", {"who": "own", "own": true, "next": [["greet", 4.0], ["wave", 3.0], ["talk", 5.0], ["laugh", 3.0]]}))
		var a := scene(f, v, comms, l, [[mesh, cx, cz, 0.0]])
		a.mid = Vector3(v.at(cx, cz).x, 0, v.at(cx, cz).y)
		if extra.is_valid():
			extra.call(a, k)
		list.append(a)
	if list.is_empty():
		return table(f, f.hall(), [mesh_id], comms, 10)
	return many(list)

static func elder_pairs(comms: Array, n: int, kind := "salam") -> Callable:
	return func(a: Scene, k: int) -> void:
		if k >= n:
			return
		var cx := a.v.w * 0.5
		var x := cx - 1.05
		if not a.f.free_at(a.v.at(x, a.v.d + 0.6)):
			return
		if kind == "salam":
			a.marks.push_front(m(x, a.v.d + 0.95, BACK, "salam_elder", {"who": "kid", "grp": "s"}))
			a.marks.push_front(m(x, a.v.d + 0.49, 0.0, "salam_receive", {"who": "own", "grp": "s", "seat": "stool"}))
			a.things.append([stool(), x, a.v.d + 0.49, 0.0])
		else:
			a.marks.push_front(m(x, a.v.d + 0.78, BACK, "ang_pow_take", {"who": "kid", "grp": "s"}))
			a.marks.push_front(m(x, a.v.d + 0.4, 0.0, "ang_pow", {"who": "own", "grp": "s"}))

static var _stool: ArrayMesh
static func stool() -> ArrayMesh:
	if _stool == null:
		var b := MB.new()
		b.box(0.24, 0.022, 0.2, 0, 0.108, 0, Color(0.55, 0.38, 0.22), MB.WOOD)
		for x: float in [-0.09, 0.09]:
			b.box(0.024, 0.11, 0.17, x, 0, 0, Color(0.45, 0.3, 0.18), MB.WOOD)
		_stool = b.build()
	return _stool

static func worship(f: Festival, comm: String, n := 14) -> Festival.Act:
	var b := f.g.find(Festival.FAITH[comm])
	if b == null:
		return null
	var v := f.of(b)
	var l: Array = []
	match comm:
		"melayu":   # the prayer itself is indoors and is not shown
			for q in n / 2:
				l.append(m(1.2, 1.95, BACK, "idle", {"in": true}))
			l.append_array(crowd(f, b, n - l.size(), ["doa", "idle", "doa"]))
		"cina":
			if b.lvl < 2:
				l = [m(1.5, 2.4, BACK, "incense"), m(1.2, 2.3, BACK, "doa", {"own": true}), m(1.8, 2.3, BACK, "incense", {"off": 4.0})]
			else:
				l = [m(1.15, 2.72, BACK, "incense"), m(1.85, 2.72, BACK, "incense", {"off": 4.0}), m(0.7, 2.6, BACK, "bow_low", {"own": true})]
			l.append_array(crowd(f, b, n - 3, ["incense", "talk", "doa", "bow_low", "incense", "listen"]))
			l.append(m(2.6, 3.6, LEFT, "ang_pow_take", {"who": "kid", "own": true}))
		"india":
			l = [m(1.05, 1.42, BACK, "aarti", {"y": 0.15}), m(1.95, 1.42, BACK, "doa", {"y": 0.15, "own": true}), m(2.2, 2.75, BACK, "aarti", {"off": 3.0}), m(0.75, 2.85, BACK, "doa", {"own": true})]
			l.append_array(crowd(f, b, n - 4, ["doa", "aarti", "listen", "doa", "talk"]))
		"kadazan":
			l = [m(1.2, 2.45, RIGHT, "listen", {"own": true, "seat": "floor", "y": 0.06}), m(1.55, 2.7, RIGHT + 0.4, "listen", {"own": true, "y": 0.06})]
			l.append_array(crowd(f, b, n - 2, ["listen", "idle", "talk", "listen"]))
		"iban":
			l = [m(1.45, 2.55, LEFT, "miring", {"who": "@lemambang"}), m(1.95, 2.62, LEFT, "listen", {"seat": "floor", "own": true})]
			l.append_array(crowd(f, b, n - 2, ["listen", "idle", "talk", "listen"]))
	return Festival.about(scene(f, v, [comm], l), "worship")

## Out of the mosque: they embrace and ask one another's pardon.
static func embraces(f: Festival, comm := "melayu", n := 5) -> Festival.Act:
	var b := f.g.find(Festival.FAITH[comm])
	var v := f.of(b) if b != null else f.hall()
	var l: Array = []
	for k in n:
		for row in 3:
			var x: float = v.w * 0.5 + [0.0, 1.05, -1.05, 0.5, -0.55][k]
			var z := v.d + 0.5 + row * 0.45 + (0.55 if k > 2 else 0.0)
			if f.free_at(v.at(x - 0.15, z)) and f.free_at(v.at(x + 0.15, z)):
				l.append(m(x - 0.15, z, RIGHT, "embrace", {"grp": "e%d" % k, "off": k * 1.7, "fem": k % 2}))
				l.append(m(x + 0.15, z, LEFT, "embrace", {"grp": "e%d" % k, "off": k * 1.7, "fem": k % 2}))
				break
	return scene(f, v, [comm], l)

static func graves(f: Festival, what: String) -> Festival.Act:
	var b := f.g.find("kubur" if what != "qingming" else "kubur_cina")
	if b == null:
		return null
	var v := f.of(b)
	if what != "qingming":   # water poured along the old graves, petals scattered on them, the Yasin read
		# (they stand on the grass at the foot of the back row and on the path: Pusara)
		var l := [m(0.42, 1.5, BACK, "grave_pray"), m(0.72, 1.56, BACK, "grave_pray", {"fem": 1, "off": 1.0}), m(2.58, 1.5, BACK, "grave_tend", {"own": true}), m(1.34, 1.62, BACK, "doa", {"own": true, "off": 3.0}),
			m(1.68, 1.56, BACK, "doa", {"own": true}), m(1.62, 2.4, BACK, "doa", {"who": "kid", "own": true}), m(1.5, 2.7, BACK, "carry", {"own": true, "it": {"both": "offer_tray"}}),
			m(2.28, 1.56, BACK, "strew", {"own": true, "fem": 1})]
		var a := scene(f, v, ["melayu"], l, [[ModelsFest.mesh("offer_ziarah"), 0.72, 1.36, 0.0]])
		a.tick_cb = func(x: Festival.Act, dt: float) -> void: f.strew.lead(x, dt, "petals", v.at(2.58, 1.05), 0.03)
		return Festival.about(many([a, f.events.visitors("melayu", _held(l))]), "grave")
	# Qingming: the tombs swept, red candles and joss sticks lit before them, tea and oranges set out, paper money
	# burnt for the forebears and strips of coloured paper laid on the mounds (the old tomb is on the upper terrace)
	var up := func(x: float, z: float) -> float: return Pusara.lift("kubur_cina", Vector2(x, z))
	var l := [m(2.24, 0.92, BACK, "incense", {"y": up.call(2.24, 0.92)}), m(2.5, 0.92, BACK, "strew", {"y": up.call(2.5, 0.92), "own": true, "fem": 1}), m(1.5, 0.92, RIGHT, "bow_low", {"y": up.call(1.5, 0.92), "own": true}),
		m(2.36, 1.22, BACK, "grave_pray", {"y": up.call(2.36, 1.22)}), m(2.16, 2.62, RIGHT, "paper_burn", {"y": 0.0}), m(0.7, 2.5, BACK - 0.3, "sweep", {"y": 0.0, "own": true}),
		m(1.3, 2.75, BACK, "carry", {"it": {"both": "offer_tray"}, "own": true}), m(1.7, 2.45, BACK, "watch", {"who": "kid", "own": true}), m(1.5, 1.5, BACK, "sweep", {"own": true, "y": up.call(1.5, 1.5), "off": 2.0})]
	var things: Array = [[ModelsFest.mesh("offer_qingming"), 2.36, 0.74, 0.0, 0.385], [ModelsRite.mesh("candles"), 2.2, 0.7, 0.0, 0.385], [ModelsRite.mesh("candles"), 2.52, 0.7, 0.0, 0.385]]
	var a := scene(f, v, ["cina"], l, things)
	a.tick_cb = func(x: Festival.Act, dt: float) -> void: f.strew.lead(x, dt, "tomb", v.at(2.36, 0.47), 0.46)
	return Festival.about(many([a, f.events.visitors("cina", _held(l))]), "grave")

## Where the people of a scene stand, for another scene at the same place to keep clear of.
static func _held(marks: Array) -> Array:
	var out: Array = []
	for k: Dictionary in marks:
		out.append(Vector2(k["x"], k["z"]))
	return out

## Before their feast the Indian, Kadazan and Iban families go to their own resting ground: what they bring is set
## down for those who are no longer at the table, a lamp is lit, a prayer said. Without such a ground they go to
## the newer graves at the river or the edge of the forest, if there are any.
static func remember(f: Festival, c: String) -> Festival.Act:
	var b := f.g.find(D.GRAVE_OF[c])
	if b == null:
		return Festival.about(f.events.visitors(c), "grave")
	var v := f.of(b)
	var l: Array = []
	var things: Array = []
	var kind := ""
	var aim := Vector2.ZERO
	match c:
		"india":   # rice, flowers and a coconut on a leaf before the platform, a lamp lit, flowers scattered on its step
			kind = "bunga"
			aim = v.at(1.5, 1.42)
			things = [[ModelsRite.mesh("offer_india"), 1.5, 1.62, 0.0, 0.0], [ModelsStage.mesh("leaf_lamp"), 1.22, 1.42, 0.0, 0.06], [ModelsStage.mesh("leaf_lamp"), 1.78, 1.42, 0.0, 0.06]]
			l = [m(1.5, 1.98, BACK, "doa", {"own": true}), m(1.22, 1.64, BACK + 0.5, "strew", {"own": true, "fem": 1}), m(1.78, 1.66, BACK - 0.4, "doa", {"own": true, "fem": 1}),
				m(1.32, 2.36, BACK, "doa", {"who": "kid", "own": true}), m(1.7, 2.62, BACK, "carry", {"own": true, "it": {"both": "offer_tray"}}), m(2.3, 1.52, LEFT, "doa", {"who": "@sami", "own": true})]
		"kadazan":   # cooked rice and a little jar of rice wine at the standing stones
			things = [[ModelsRite.mesh("offer_kadazan"), 1.5, 1.12, 0.0, 0.0]]
			l = [m(1.5, 1.5, BACK, "grave_tend", {"own": true}), m(1.22, 1.9, BACK, "listen", {"own": true, "fem": 1, "seat": "floor"}), m(1.78, 1.95, BACK, "listen", {"own": true, "seat": "floor"}),
				m(1.5, 2.35, BACK, "listen", {"who": "kid", "own": true, "seat": "floor"}), m(1.72, 1.16, LEFT, "chant", {"who": "@bobohizan", "own": true}), m(1.4, 2.72, BACK, "carry", {"own": true, "it": {"both": "offer_tray"}})]
		_:   # Iban: the plates of an offering laid out on the path between the huts
			l = [m(1.5, 1.62, BACK, "miring", {"own": true}), m(1.2, 2.08, BACK, "listen", {"own": true, "fem": 1, "seat": "floor"}), m(1.8, 2.12, BACK, "listen", {"own": true, "seat": "floor"}),
				m(1.5, 2.5, BACK, "listen", {"who": "kid", "own": true, "seat": "floor"}), m(0.5, 1.72, BACK, "grave_tend", {"own": true}), m(1.74, 1.3, LEFT, "chant", {"who": "@lemambang", "own": true})]
	var a := scene(f, v, [c], l, things)
	if kind != "":
		a.tick_cb = func(x: Festival.Act, dt: float) -> void: f.strew.lead(x, dt, kind, aim, 0.07)
	return Festival.about(many([a, f.events.visitors(c, _held(l))]), "grave")

## Children with sparklers and lanterns before their homes.
static func children(f: Festival, comms: Array, anim: String, n: int) -> Festival.Act:
	var hs := f.yards(comms)
	var list: Array = []
	for k in mini(3, hs.size()):
		var v := hs[hs.size() - 1 - k]
		var l: Array = []
		for q in ceili(n / 3.0):
			l.append(m(v.w * 0.5 - 0.5 + q * 0.5, v.d + 0.7 + (q % 2) * 0.3, (q - 1) * 0.5, anim, {"who": "kid", "own": true}))
		list.append(scene(f, v, comms, l))
	return many(list)

static func sky_show(f: Festival, pal: String) -> Festival.Act:
	var a := Festival.Act.new()
	a.f = f
	var v := f.hall()
	a.mid = v.mid3()
	var secs := 34.0
	var n := {"c": 0.0}
	a.tick_cb = func(x: Festival.Act, dt: float) -> void:
		n["c"] = float(n["c"]) - dt
		if float(n["c"]) <= 0.0:
			n["c"] = secs * 0.8
			f.fw.show_at(x.mid + Vector3(0, 0, -0.5), 3.2, secs, Fireworks.PAL[pal])
			for q: Vector2 in [Vector2(1.0, 3.75), Vector2(3.0, 3.65)]:
				var w := v.at(q.x, q.y)
				f.fw.fountain(Vector3(w.x, f.g.terrain.walk_y(w.x, w.y), w.y), 9.0, (Fireworks.PAL[pal] as Array)[0])
	return a

## A string of paper or oil lamps held by children, one or two mothers with them.
static func lantern_walk(f: Festival, comm: String, stops: Array, n := 9) -> March:
	var rows: Array = []
	for k in n:
		rows.append(r(0.3 + k * 0.42, -0.17 if k % 2 == 0 else 0.17, "lantern_walk", "lantern_walk", {"who": "kid", "off": k * 0.37}))
	rows.push_front(r(0.0, 0.0, "stroll", "idle", {"who": "own", "fem": 1}))
	rows.append(r(0.6 + n * 0.42, 0.1, "stroll", "talk", {"who": "own"}))
	rows.append(r(0.9 + n * 0.42, -0.2, "stroll", "listen", {"who": "own"}))
	return march(f, stops, [comm], rows, 0.3)

static func gate(f: Festival, id: String) -> Vector2:
	var b := f.g.find(id)
	return f.g.door(b) if b != null else f.hall_gate()

# ---------- the feasts ----------

## Scenes of a feast: [from, until, how to build it, key]. `eve`: those of the evening before.
static func plan(f: Festival, id: String, eve: bool) -> Array:
	# (the hall is asked for as each scene begins: the player may move it or pull it down in the course of the day)
	var c: Array = Festival.entry(id)["comm"]
	match id:
		"raya":
			if eve:
				return [[0.47, 0.62, func() -> Festival.Act: return raya_eve(f), "main"]]
			return [[-0.03, 0.045, func() -> Festival.Act: return worship(f, "melayu"), "main"],
				[0.045, 0.1, func() -> Festival.Act: return embraces(f), "main"],
				[0.1, 0.19, func() -> Festival.Act: return graves(f, "raya"), "main"],
				[0.11, 0.46, func() -> Festival.Act: return open_houses(f, c, "feast_raya", 3, 7, elder_pairs(c, 2)), "show"],
				[0.24, 0.44, func() -> Festival.Act: return play(f, c), "play"],
				[0.46, 0.64, func() -> Festival.Act: return table(f, f.hall(), ["feast_raya", "feast_raya"], c, 16), "main"],
				[0.505, 0.64, func() -> Festival.Act: return spill(f, c), "spill"],
				[0.47, 0.64, func() -> Festival.Act: return scene(f, f.hall(), c, band(f.hall(), ["rebana_sit", "flute", "rebana_sit"])), "band"],
				[0.5, 0.62, func() -> Festival.Act: return children(f, c, "sparkler", 6), "kids"],
				[0.53, 0.61, func() -> Festival.Act: return sky_show(f, "raya"), "fw"]]
		"cny":
			if eve:
				return [[0.47, 0.6, func() -> Festival.Act: return open_houses(f, c, "feast_cny", 2, 8), "main"],
					[0.52, 0.63, func() -> Festival.Act: return crackers(f, c), "crack"],
					[0.585, 0.635, func() -> Festival.Act: return long_crackers(f, c, gate(f, "tokong")), "crack"]]   # the old year is seen out
			return [[-0.03, 0.08, func() -> Festival.Act: return worship(f, "cina", 16), "main"],
				[-0.025, 0.05, func() -> Festival.Act: return crackers(f, c), "crack"],   # the doors are opened to the new year with a string at each
				[0.0, 0.08, func() -> Festival.Act: return long_crackers(f, c, gate(f, "tokong")), "crack"],
				[0.08, 0.155, func() -> Festival.Act: return open_houses(f, c, "feast_cny", 2, 4, elder_pairs(c, 2, "ang_pow")), "main"],
				[0.16, 0.44, func() -> Festival.Act: return lion_round(f), "main"],
				[0.46, 0.64, func() -> Festival.Act: return table(f, f.hall(), ["feast_cny", "feast_cny"], c, 16), "main"],
				[0.505, 0.64, func() -> Festival.Act: return spill(f, c), "spill"],
				[0.47, 0.64, func() -> Festival.Act: return scene(f, f.hall(), c, band(f.hall(), ["erhu", "flute"])), "band"],
				[0.5, 0.62, func() -> Festival.Act: return children(f, c, "sparkler", 6), "kids"],
				[0.53, 0.61, func() -> Festival.Act: return sky_show(f, "cny"), "fw"],
				[0.5, 0.63, func() -> Festival.Act: return long_crackers(f, c, f.hall_gate()), "crack"],
				[0.555, 0.635, func() -> Festival.Act: return crackers(f, c), "crack"]]   # red crackers in the yards again at nightfall
		"chapgoh":
			return [] if eve else [[0.46, 0.63, func() -> Festival.Act: return oranges(f), "main"],
				[0.52, 0.6, func() -> Festival.Act: return crackers(f, c), "crack"],
				[0.5, 0.6, func() -> Festival.Act: return long_crackers(f, c, gate(f, "tokong")), "crack"],
				[0.47, 0.62, func() -> Festival.Act: return lantern_walk(f, "cina", [_home(f, c), gate(f, "tokong"), f.hall_gate()], 6), "walk"]]
		"qingming":
			return [] if eve else [[-0.02, 0.19, func() -> Festival.Act: return graves(f, "qingming"), "main"]]
		"duanwu":
			return [] if eve else [[0.08, 0.3, func() -> Festival.Act: return boats(f), "main"],
				[0.02, 0.44, func() -> Festival.Act: return open_houses(f, c, "bakchang", 2, 3), "home"]]
		"ghost":
			return [] if eve else [[0.46, 0.63, func() -> Festival.Act: return puppets(f), "main"], [0.47, 0.63, func() -> Festival.Act: return offerings(f), "show"]]
		"autumn":
			return [] if eve else [[0.47, 0.63, func() -> Festival.Act: return lantern_walk(f, "cina", [_home(f, c), gate(f, "tokong"), f.hall_gate(), gate(f, "istana"), _home(f, c, 1)], 10), "main"],
				[0.46, 0.63, func() -> Festival.Act: return open_houses(f, c, "mooncake", 2, 5), "home"]]
		"solstice":
			return [] if eve else [[0.46, 0.62, func() -> Festival.Act: return open_houses(f, c, "tangyuan", 3, 5, kneading), "main"]]
		"ponggal":
			return [[0.48, 0.61, func() -> Festival.Act: return kolams(f, c, "kolam_draw"), "main"]] if eve else [[-0.03, 0.2, func() -> Festival.Act: return ponggal(f), "main"]]
		"thaipusam":
			return [[0.48, 0.61, func() -> Festival.Act: return kolams(f, c, "lamp_light"), "main"]] if eve else [[-0.02, 0.3, func() -> Festival.Act: return kavadi(f), "main"],
				[0.0, 0.3, func() -> Festival.Act: return coconuts(f), "home"],
				[0.46, 0.6, func() -> Festival.Act: return worship(f, "india", 10), "main"]]
		"theemithi":
			return [] if eve else [[0.33, 0.56, func() -> Festival.Act: return firewalk(f), "main"]]
		"deepavali":
			if eve:
				return [[0.1, 0.19, func() -> Festival.Act: return remember(f, "india"), "main"],
					[0.47, 0.62, func() -> Festival.Act: return kolams(f, c, "both"), "main"]]
			return [[-0.03, 0.1, func() -> Festival.Act: return worship(f, "india"), "main"],
				[0.11, 0.46, func() -> Festival.Act: return open_houses(f, c, "feast_deepavali", 3, 7, elder_pairs(c, 2)), "main"],
				[0.24, 0.44, func() -> Festival.Act: return dance(f, f.hall(), "kolattam", c, 6), "show"],
				[0.46, 0.64, func() -> Festival.Act: return dance(f, f.hall(), "kolattam", c, 8, 8), "main"],
				[0.505, 0.64, func() -> Festival.Act: return spill(f, c), "spill"],
				[0.47, 0.62, func() -> Festival.Act: return children(f, c, "sparkler", 8), "kids"],
				[0.53, 0.61, func() -> Festival.Act: return sky_show(f, "deepavali"), "fw"]]
		"kaamatan":
			if eve:
				return [[0.1, 0.19, func() -> Festival.Act: return remember(f, "kadazan"), "main"],
					[0.47, 0.6, func() -> Festival.Act: return magavau(f), "main"]]
			return [[0.09, 0.46, func() -> Festival.Act: return harvest_march(f), "main"],
				[0.2, 0.44, func() -> Festival.Act: return buffalo(f, c), "play"],
				[0.46, 0.64, func() -> Festival.Act: return table(f, f.hall(), ["feast_kaamatan", "feast_kaamatan"], c, 16), "main"],
				[0.505, 0.64, func() -> Festival.Act: return spill(f, c), "spill"],
				[0.47, 0.64, func() -> Festival.Act: return scene(f, f.hall(), c, band(f.hall(), ["gong_beat", "drum_stand", "gong_beat"])), "band"],
				[0.48, 0.645, func() -> Festival.Act: return HarvestFire.evening(f, "kadazan"), "bonfire"]]
		"gawai":
			if eve:
				return [[0.1, 0.19, func() -> Festival.Act: return remember(f, "iban"), "main"],
					[0.44, 0.65, func() -> Festival.Act: return LongMat.night(f), "main"]]
			return [[0.09, 0.28, func() -> Festival.Act: return gallery(f), "home"],
				[0.1, 0.45, func() -> Festival.Act: return dance(f, f.hall(), "ngajat", c, 6, 8), "main"],
				[0.22, 0.44, func() -> Festival.Act: return roosters(f, c), "play"],
				[0.46, 0.64, func() -> Festival.Act: return table(f, f.hall(), ["feast_gawai", "feast_gawai"], c, 16), "main"],
				[0.505, 0.64, func() -> Festival.Act: return spill(f, c), "spill"],
				[0.47, 0.64, func() -> Festival.Act: return scene(f, f.hall(), c, band(f.hall(), ["gong_beat", "drum_stand", "gong_beat"])), "band"],
				[0.48, 0.645, func() -> Festival.Act: return HarvestFire.evening(f, "iban"), "bonfire"]]
		"haji":
			return [] if eve else [[-0.03, 0.045, func() -> Festival.Act: return worship(f, "melayu"), "main"], [0.05, 0.2, func() -> Festival.Act: return sharing(f), "main"]]
		"maulid":
			return [] if eve else [[0.46, 0.63, func() -> Festival.Act: return maulid(f), "main"]]
		"fair":
			return [] if eve else [[0.41, 0.62, func() -> Festival.Act: return fair(f), "main"], [0.42, 0.61, func() -> Festival.Act: return play(f, Festival.ALL), "play"]]
		"sultan":
			return [] if eve else [[-0.03, 0.14, func() -> Festival.Act: return royal(f), "main"]]
		"sukan":
			return SportDay.plan(f, eve)
		"founding":
			if eve:
				return [[0.5, 0.61, func() -> Festival.Act: return lantern_walk(f, f.g.founder(), [gate(f, "istana"), f.hall_gate()], 8), "main"]]
			return [[-0.02, 0.16, func() -> Festival.Act: return parade(f), "main"],
				[0.16, 0.22, func() -> Festival.Act: return dance(f, f.hall(), "silat", Festival.ALL, 4, 12), "main"],
				[0.22, 0.28, func() -> Festival.Act: return dance(f, f.hall(), "sumazau" if _has(f, "kadazan") else "joget", ["kadazan"] if _has(f, "kadazan") else Festival.ALL, 6, 12), "main"],
				[0.28, 0.34, func() -> Festival.Act: return dance(f, f.hall(), "kolattam", ["india"] if _has(f, "india") else Festival.ALL, 6, 12), "main"],
				[0.34, 0.4, func() -> Festival.Act: return dance(f, f.hall(), "ngajat" if _has(f, "iban") else "joget", ["iban"] if _has(f, "iban") else Festival.ALL, 6, 12), "main"],
				[0.4, 0.46, func() -> Festival.Act: return lions_at_hall(f, 2) if _has(f, "cina") else dance(f, f.hall(), "joget", Festival.ALL, 6, 12), "main"],
				[0.2, 0.45, func() -> Festival.Act: return play(f, Festival.ALL), "play"],
				[0.46, 0.65, func() -> Festival.Act: return table(f, f.hall(), ["long_feast", "long_feast"], Festival.ALL, 28), "main"],
				[0.505, 0.65, func() -> Festival.Act: return spill(f, Festival.ALL), "spill"],
				[0.47, 0.65, func() -> Festival.Act: return scene(f, f.hall(), Festival.ALL, band(f.hall(), ["kompang", "flute", "gong_beat"], "any") + onlookers(f.hall(), 9, "any", 0, "fireworks_watch")), "band"],
				[0.52, 0.64, func() -> Festival.Act: return sky_show(f, "raya"), "fw"]]
	return []

static func _has(f: Festival, c: String) -> bool:
	return int(f.g.comm.get(c, 0)) >= 3

static func _home(f: Festival, comms: Array, k := 0) -> Vector2:
	var hs := f.homes(comms)
	return f.g.door(hs[(k * 3) % hs.size()]) if not hs.is_empty() else f.hall_gate()

static func raya_eve(f: Festival) -> Festival.Act:
	var c := ["melayu"]
	var list: Array = []
	var hs := f.yards(c)
	for k in mini(2, hs.size()):
		var v := hs[k]
		var x := v.w * 0.5
		# everyone a good step from the next: two weaving side by side, the lemang and its minder to one side, the
		# child with the sparkler out in front, the cannon and its man to the other side
		var l := [m(x - 0.6, v.d + 0.5, 0.25, "ketupat_weave", {"fem": 1, "own": true}), m(x + 0.2, v.d + 0.5, -0.2, "ketupat_weave", {"fem": 1, "own": true}), m(x + 0.95, v.d + 1.5, BACK, "point", {"own": true, "next": [["idle", 5.0], ["point", 3.0], ["talk", 4.0]]}),
			m(x - 0.2, v.d + 1.5, 0.6, "sparkler", {"who": "kid", "own": true})]
		list.append(scene(f, v, c, l, [[ModelsStage.mesh("lemang"), x + 0.9, v.d + 0.75, 0.0]]))
		if k == 0 and f.free_at(v.at(x - 1.55, v.d + 1.2)):   # bamboo cannon, pointed away from the house
			var at := v.at(x - 1.6, v.d + 1.0)
			list[0].things.append([ModelsFest.mesh("meriam_buluh"), x - 1.6, v.d + 1.0, 0.0])
			list[0].marks.append(m(x - 1.18, v.d + 1.0, LEFT, "cannon", {"own": true, "fem": 0}))
			var n := {"c": 5.0}
			list[0].tick_cb = func(_a: Festival.Act, dt: float) -> void:
				n["c"] = float(n["c"]) - dt
				if float(n["c"]) <= 0.0:
					n["c"] = 7.0
					f.fw.cannon(Vector3(at.x, f.g.terrain.walk_y(at.x, at.y) + 0.27, at.y) + Basis(Vector3.UP, v.rot) * Vector3(0, 0, 0.42), Basis(Vector3.UP, v.rot) * Vector3(0, 0.3, 1))
					f.sound("bamboo_cannon", Vector3(at.x, 0, at.y))
	var b := f.g.find("masjid")
	if b != null:   # the great drum of the mosque
		var v := f.of(b)
		var a := scene(f, v, c, [m(1.06, 2.45, LEFT, "drum_lion", {"fem": 0, "it": {"prop": "none"}})] + crowd(f, b, 5, ["doa", "listen", "talk"]))
		var n := {"c": 0.0}
		a.tick_cb = func(x: Festival.Act, dt: float) -> void:
			n["c"] = float(n["c"]) - dt
			if float(n["c"]) <= 0.0:
				n["c"] = 9.0
				f.sound("beduk", x.mid)
		list.append(a)
	return many(list)

static func crackers(f: Festival, c: Array) -> Festival.Act:
	var hs := f.yards(c)
	var list: Array = []
	for k in mini(2 if Prefs.low else 3, hs.size()):
		var v := hs[k]
		var x := v.w * 0.5 + 0.7
		var a := scene(f, v, c, [m(x, v.d + 1.1, BACK, "cracker", {"fem": 0}), m(x - 1.1, v.d + 1.0, 0.8, "fireworks_watch", {"who": "kid", "own": true}), m(x - 1.4, v.d + 0.7, 0.8, "cheer", {"who": "kid", "own": true})])
		var n := {"c": 4.0 + k * 3.0}
		a.tick_cb = func(_a: Festival.Act, dt: float) -> void:
			n["c"] = float(n["c"]) - dt
			if float(n["c"]) <= 0.0:
				n["c"] = 9.0
				var w := v.at(x, v.d + 0.78)
				f.fw.crackers(Vector3(w.x, f.g.terrain.walk_y(w.x, w.y) + 0.35, w.y), 5.0)
		list.append(a)
	return many(list)

## The long string of red crackers on its tall pole, before a temple or the hall: one man lights it and runs, the
## others stand back with their hands over their ears, and the ground is red with paper when it is over.
static func long_crackers(f: Festival, c: Array, near: Vector2) -> Festival.Act:
	var v := f.open_ground(3, 2, near, "crack%d,%d" % [int(near.x), int(near.y)])
	if v == null:
		return null
	var a := scene(f, v, c, [m(1.95, 1.15, LEFT, "cracker", {"fem": 0, "it": {"prop": "none", "prop2": "none"}}), m(0.5, 1.5, RIGHT + 0.3, "fireworks_watch", {"own": true}), m(0.85, 1.85, RIGHT + 0.6, "cheer", {"who": "kid", "own": true}),
		m(2.6, 1.6, LEFT - 0.4, "fireworks_watch", {"who": "kid", "own": true}), m(2.35, 1.9, LEFT - 0.7, "clap", {"own": true, "fem": 1}), m(1.2, 1.95, BACK, "cheer", {"own": true})])
	var n := {"c": 5.0}
	a.tick_cb = func(_a: Festival.Act, dt: float) -> void:
		n["c"] = float(n["c"]) - dt
		if float(n["c"]) <= 0.0:
			n["c"] = 19.0
			var w := v.at(1.5, 0.8)
			f.fw.crackers(Vector3(w.x, f.g.terrain.walk_y(w.x, w.y) + 0.35, w.y), 12.0, -999.0, 1.8)
	return a

## The lion holds two grown men: it has to be bigger than one.
static func big_lion(k: int) -> LionDance:
	var l := LionDance.make(k)
	l.scale = Vector3.ONE * 1.5
	return l

static func lion_round(f: Festival) -> Festival.Act:
	var c := ["cina"]
	if f.hour() > 0.34:
		return lions_at_hall(f, 2)
	var hs := f.yards(c)
	var stops: Array = [gate(f, "tokong")]
	for k in mini(3, hs.size()):
		stops.append(hs[k].at(1.0, 2.9))
	stops.append(f.hall_gate())
	var a := LionMarch.new()
	a.f = f
	a.comms = c
	a.pace = 0.5
	a.setup_line(f.route(stops))
	for k in (1 if Prefs.low else 2):
		a.lions.append(big_lion(k))
	a.rows = [r(2.18, 0.0, "drum_push", "drum_lion", {"fem": 0}), r(1.65, 0.55, "cymbals_w", "cymbals", {"fem": 0}), r(1.65, -0.55, "gong_w", "gong_beat"), r(-0.75, 0.1, "buddha_w", "buddha_tease", {"who": "kin", "fem": 0}),
		r(2.4, 0.2, "walk", "clap", {"who": "kid"}), r(2.55, -0.2, "walk", "cheer", {"who": "kid"}), r(2.85, 0.1, "walk", "watch", {"who": "kid"}), r(3.1, -0.25, "stroll", "clap"), r(3.3, 0.25, "stroll", "watch"), r(3.6, 0.0, "stroll", "clap")]
	for k in mini(3, hs.size()):
		var w := hs[k].at(1.0, 2.9)
		a.halts.append([w, 14.0, func(_x: Festival.Act) -> void: f.fw.crackers(Vector3(w.x + 0.5, f.g.terrain.walk_y(w.x, w.y) + 0.35, w.y + 0.3), 6.0)])
	a.until = 0.44
	a.then = func() -> Festival.Act: return lions_at_hall(f, 2)
	a.then_key = "main"
	return a

static func lions_at_hall(f: Festival, n := 2) -> Festival.Act:
	var v := f.hall()
	var y := sq(v)
	var a := LionShow.new()
	a.f = f
	a.v = v
	a.comms = ["cina"]
	for k in (1 if Prefs.low else n):
		a.lions.append(big_lion(k))
	a.things = [[ModelsFest.mesh("lion_drum"), 0.95, 3.35, 0.0, y], [ModelsFest.mesh("cai_qing"), 3.1, 3.5, -0.5, y]]
	a.marks = [m(0.53, 3.35, RIGHT, "drum_lion", {"y": y + 0.11, "fem": 0}), m(0.95, 3.93, RIGHT + 0.4, "cymbals", {"y": y}), m(0.95, 2.76, RIGHT - 0.2, "gong_beat", {"y": y}), m(2.75, 3.62, LEFT, "buddha_tease", {"y": y, "who": "kin", "fem": 0})]
	a.marks.append_array(onlookers(v, 13, "own", 4))
	return a

static func oranges(f: Festival) -> Festival.Act:
	var bk := f.bank(f._heart())
	var v := shore_venue(f, bk)
	var l: Array = []
	for q in 5:
		l.append(m(0.6 + q * 0.5, 1.7, 0.15 * (q - 2), "throw_fruit", {"fem": 1, "off": q * 1.3}))
	l.append(m(1.4, 1.0, 0.2, "talk", {"own": true, "fem": 0}))
	l.append(m(1.9, 1.05, -0.4, "laugh", {"own": true, "fem": 0}))
	for q in 3:
		l.append(m(0.7 + q * 0.75, 1.3, 0.0, "lantern_walk", {"who": "kid", "own": true}))
	return scene(f, v, ["cina"], l)

## A 3 x 2 patch of ground whose front is the water.
static func shore_venue(_f: Festival, bk: Array) -> Festival.Venue:
	var v := Festival.Venue.new()
	v.w = 3.0
	v.d = 2.0
	var dir: Vector2 = bk[1]
	v.rot = atan2(dir.x, dir.y)
	var c: Vector2 = bk[0] + dir * 0.38   # the front edge
	v.o = c - dir * 1.0 - Vector2(1.5, 1.0)
	return v

static func boats(f: Festival) -> Festival.Act:
	var a := Boats.new()
	a.f = f
	a.comms = ["cina"]
	var z0 := Terrain.SEA_Z
	var best := Terrain.N * 0.5
	var bs := 1e9
	for i in range(9, Terrain.N - 9):
		var s := absf(i - Terrain.N * 0.52) * 0.4
		for q in range(-1, 3):
			s += 0.0 if f.free_at(Vector2(i + q + 0.5, z0 - 1.5)) else 5.0
		for q in range(-7, 8):
			for j in range(0, 5):
				if f.g.occ.has(Vector2i(i + q, int(z0) + j)):
					s += 1.0
		if s < bs:
			bs = s
			best = i
	var z := z0 - 1.0   # the water's edge
	while f.free_at(Vector2(best + 0.5, z + 0.5)) and z < Terrain.N - 6:
		z += 1.0
	var v := Festival.Venue.new()
	v.w = 4.0
	v.d = 2.0
	v.o = Vector2(best - 1.0, z - 2.0)
	a.v = v
	var pts := PackedVector2Array()
	var zc := maxf(z0 + 1.9, z + 1.9)
	for q in 13:
		pts.append(Vector2(lerpf(-5.5, 5.5, q / 12.0) + best + 1.0, zc - 0.95))
	for q in range(1, 8):
		pts.append(Vector2(best + 6.5 + sin(PI * q / 8.0) * 1.3, zc - cos(PI * q / 8.0) * 0.95))
	for q in 13:
		pts.append(Vector2(lerpf(5.5, -5.5, q / 12.0) + best + 1.0, zc + 0.95))
	for q in range(1, 9):
		pts.append(Vector2(best - 4.5 - sin(PI * q / 8.0) * 1.3, zc + cos(PI * q / 8.0) * 0.95))
	a.oval.setup_line(pts)
	a.n_boats = 1 if int(f.g.comm.get("cina", 0)) < 8 else 2
	a.mid = Vector3(best + 1.0, 0, z + 0.3)
	for q in 9:
		a.marks.append(m(0.1 + (q % 5) * 0.8 + (0.4 if q > 4 else 0.0), 1.55 if q < 5 else 1.0, 0.0, "cheer", {"who": ["own", "kid", "any"][q % 3], "own": true, "next": [["cheer", 4.0], ["watch", 5.0], ["clap", 4.0], ["wave", 3.0]]}))
	a.things = [[ModelsStage.mesh("banner:1"), -0.4, 1.6, 0.0, 0.18], [ModelsStage.mesh("banner:0"), 4.3, 1.6, 0.0, 0.18]]
	return a

static func puppets(f: Festival) -> Festival.Act:
	var near := gate(f, "tokong") if f.g.find("tokong") != null else f._heart()
	return PotehiShow.play(f, f.open_ground(3, 4, near, "opera"))

static func offerings(f: Festival) -> Festival.Act:
	return JossFire.yards(f)

static func kneading(a: Scene, _k: int) -> void:
	a.marks.push_front(m(a.v.w * 0.5 - 0.85, a.v.d + 0.55, 0.4, "knead", {"fem": 1, "own": true}))
	a.marks.push_front(m(a.v.w * 0.5 - 0.95, a.v.d + 1.0, 1.0, "knead", {"who": "kid", "own": true}))

static func ponggal(f: Festival) -> Festival.Act:
	var c := ["india"]
	var hs := f.yards(c)
	var list: Array = []
	for k in mini(2, hs.size()):
		var v := hs[k]
		var x := v.w * 0.5
		var z := v.d + 0.85
		var a := scene(f, v, c, [m(x - 0.62, z - 0.1, RIGHT, "cheer", {"fem": 1, "own": true, "next": [["clap", 4.0], ["cheer", 3.0], ["doa", 6.0]]}), m(x + 0.05, z - 0.62, 0.0, "doa", {"own": true, "fem": 0}), m(x + 0.62, z - 0.2, LEFT, "clap", {"fem": 1, "own": true, "next": [["clap", 4.0], ["doa", 5.0], ["laugh", 3.0]]}),
			m(x - 0.45, z + 0.5, 2.4, "cheer", {"who": "kid", "own": true}), m(x + 0.5, z + 0.45, -2.4, "clap", {"who": "kid", "own": true})], [[ModelsStage.mesh("ponggal"), x, z, 0.0]])
		if k == 0:
			_cattle(f, a, x + 1.35, z)
		_boil(f, a, x, z)
		list.append(a)
	if list.is_empty():
		var v := f.hall()
		var a := scene(f, v, c, [m(1.4, 2.9, RIGHT, "cheer", {"own": true}), m(2.6, 2.9, LEFT, "doa", {"own": true})], [[ModelsStage.mesh("ponggal"), 2.0, 2.9, 0.0]])
		_boil(f, a, 2.0, 2.9)
		return a
	return many(list)

## The milk in the pot: it rises, trembling, stands over the rim, runs down the sides and sinks back.
static func _boil(f: Festival, a: Scene, x: float, z: float) -> void:
	var n := {"t": 4.0}
	a.tick_cb = func(sc: Festival.Act, dt: float) -> void:
		if not n.has("froth"):
			var at: Vector2 = a.v.at(x, z)
			n["froth"] = f.prop(sc, ModelsStage.mesh("ponggal_froth"), at, 0.0, 0.232, false)
			n["runs"] = f.prop(sc, ModelsStage.mesh("ponggal_runs"), at, 0.0, 0.252, false)
		n["t"] = float(n["t"]) + dt
		var c := fposmod(float(n["t"]), 12.0) / 12.0
		if not is_instance_valid(n["froth"]) or not is_instance_valid(n["runs"]):
			return
		var up := smoothstep(0.05, 0.5, c) * (1.0 - smoothstep(0.78, 0.98, c))
		var down := smoothstep(0.44, 0.62, c) * (1.0 - smoothstep(0.86, 1.0, c))
		var shake := sin(float(n["t"]) * 11.0) * 0.05 * up
		n["froth"].scale = Vector3(0.9 + 0.13 * up - shake * 0.3, 0.12 + 0.95 * up + shake, 0.9 + 0.13 * up + shake * 0.3)
		n["runs"].scale = Vector3(0.96 + 0.04 * down, maxf(0.02, down), 0.96 + 0.04 * down)
		n["runs"].visible = down > 0.02

## A buffalo in garlands and a new blanket, stroked by its keeper.
static func _cattle(f: Festival, a: Scene, x: float, z: float) -> void:
	if not f.free_at(a.v.at(x, z)):
		return
	a.marks.append(m(x - 0.1, z - 0.45, 0.4, "talk", {"own": true, "fem": 0}))
	var n := Chars.make_animal("kerbau")
	var w := a.v.at(x + 0.15, z)
	n.position = Vector3(w.x, f.g.terrain.walk_y(w.x, w.y), w.y)
	n.rotation.y = a.v.rot + 0.7
	f.add_child(n)
	a.props.append(n)
	var d := MeshInstance3D.new()
	d.mesh = ModelsStage.mesh("cattle_dress")
	n.add_child(d)
	var was := a.tick_cb
	a.tick_cb = func(q: Festival.Act, dt: float) -> void:
		if was.is_valid():
			was.call(q, dt)
		if not Agents.HEADLESS:
			Chars.pose_animal(n, 0.0, q.t)

static func kolams(f: Festival, c: Array, what: String) -> Festival.Act:
	var hs := f.yards(c)
	var list: Array = []
	for k in mini(3, hs.size()):
		var v := hs[k]
		var x := v.w * 0.5
		var l: Array = []
		if what != "lamp_light":
			l.append(m(x - 0.3, v.d + 0.5, 0.0, "kolam_draw", {"fem": 1, "own": true}))
		if what != "kolam_draw":
			l.append(m(x + 0.55, v.d + 0.5, 0.0, "lamp_light", {"fem": 1, "own": true}))
		l.append(m(x - 1.02, v.d + 0.72, RIGHT, "watch", {"who": "kid", "own": true}))   # stand: beside the pattern, not before it
		if what == "both":
			l.append(m(x + 1.0, v.d + 1.2, LEFT, "sparkler", {"who": "kid", "own": true}))
		list.append(scene(f, v, c, l))
	var b := f.g.find("kuil")
	if b != null:
		list.append(scene(f, f.of(b), c, crowd(f, b, 5, ["aarti", "doa", "talk"])))
	return many(list)

static func kavadi(f: Festival) -> Festival.Act:
	var c := ["india"]
	var to := gate(f, "kuil")
	var bk := f.bank(to.lerp(f._heart(), 0.4))
	var from: Vector2 = bk[0]
	if from.distance_to(to) < 9.0:
		from = f.hall_gate()
	var a := march(f, [from, gate(f, "istana"), to] if from.distance_to(to) < 12.0 else [from, to], c, [
		r(0.0, 0.0, "stroll", "bell", {"who": "@sami"}), r(0.55, -0.2, "drum_walk", "drum_stand", {"fem": 0}), r(0.55, 0.2, "drum_walk", "drum_stand", {"fem": 0, "off": 0.3}),
		r(1.25, 0.0, "kavadi_walk", "", {"fem": 0}), r(1.95, 0.0, "kavadi_walk", "", {"fem": 0, "off": 1.7}),
		r(2.5, -0.18, "pot_walk", "", {"fem": 1}), r(2.55, 0.2, "pot_walk", "", {"fem": 1, "off": 0.4}), r(2.95, -0.18, "pot_walk", "", {"fem": 1, "off": 0.7}), r(3.0, 0.2, "pot_walk", "", {"fem": 1, "off": 0.2}),
		r(3.4, 0.0, "stroll", "clap"), r(3.6, -0.25, "stroll", "doa"), r(3.7, 0.25, "stroll", "clap"), r(4.0, 0.0, "walk", "clap", {"who": "kid"}), r(4.2, 0.2, "stroll", "doa", {"who": "guest"})], 0.2)
	a.then = func() -> Festival.Act: return milk(f)
	a.then_key = "main"
	a.until = 0.3
	return a

static func milk(f: Festival) -> Festival.Act:
	var b := f.g.find("kuil")
	if b == null:
		return null
	return scene(f, f.of(b), ["india"], [m(1.05, 1.42, BACK, "milk_step", {"y": 0.15, "fem": 1}), m(1.95, 1.42, BACK, "aarti", {"y": 0.15})] + crowd(f, b, 8, ["pot_walk", "doa", "kavadi_walk", "doa", "pot_walk", "talk"]))

static func coconuts(f: Festival) -> Festival.Act:
	var b := f.g.find("kuil")
	if b == null:
		return null
	var v := f.of(b)
	for x: float in [v.w + 0.5, -0.5]:
		for z: float in [v.d + 0.5, v.d - 0.4]:
			if f.free_at(v.at(x, z)) and f.free_at(v.at(x, z - 0.4)):
				return scene(f, v, ["india"], [m(x, z - 0.32, 0.0, "coconut", {"fem": 0})], [[ModelsStage.mesh("coconut_stone"), x, z, 0.0]])
	return null

static func firewalk(f: Festival) -> Festival.Act:
	var c := ["india"]
	var v := f.open_ground(4, 5, gate(f, "kuil"), "pit")
	var a := Loop.new()
	a.f = f
	a.v = v
	a.comms = c
	a.things = [[ModelsFest.mesh("fire_pit"), 2.0, 2.4, 0.0]]
	a.loop = [[2.0, 4.35, "doa", 0.7, 5.0], [2.0, 3.95, "walk", 0.6], [2.0, 0.82, "firewalk", 0.45], [2.0, 0.45, "milk_step", 0.4, 5.0], [3.3, 0.45, "stroll", 0.7], [3.35, 4.35, "stroll", 0.8]]
	a.walkers = 3
	a.gap = 9.0
	a.marks = [m(1.4, 0.5, 0.0, "bell", {"who": "@sami"}), m(0.72, 3.4, RIGHT, "drum_stand", {"fem": 0}), m(0.72, 3.0, RIGHT, "drum_stand", {"fem": 0, "off": 0.3})]
	for q in 9:
		a.marks.append(m(0.62 - 0.32 * (q % 2), 0.8 + q * 0.24 if q < 8 else 4.2, RIGHT, ["doa", "watch", "doa"][q % 3], {"who": ["own", "own", "guest"][q % 3], "own": true}))
	a.marks.append(m(3.75, 2.0, LEFT, "doa", {"who": "guest", "own": true}))
	a.marks.append(m(3.75, 2.5, LEFT, "watch", {"who": "any", "own": true}))
	return a

static func magavau(f: Festival) -> Festival.Act:
	var b := f.g.find("sawah")
	var to := f.g.door(b) if b != null else f.hall_gate()
	var c := ["kadazan"]
	var rows: Array = [r(0.0, 0.0, "magavau_lead", "", {"who": "@bobohizan"})]
	for k in 7:
		rows.append(r(0.3 * (k + 1), 0.0, "magavau", ""))
	return march(f, [_home(f, c), to, gate(f, "kaamatan")], c, rows, 0.13)

static func harvest_march(f: Festival) -> Festival.Act:
	var c := ["kadazan"]
	if f.hour() > 0.34:
		return dance(f, f.hall(), "sumazau", c, 8, 9)
	var a := march(f, [gate(f, "kaamatan"), gate(f, "istana"), f.hall_gate()], c, [
		r(0.0, 0.0, "stroll", "chant", {"who": "@bobohizan"}), r(0.5, 0.22, "gong_w", "gong_beat", {"fem": 0}), r(0.5, -0.22, "drum_walk", "drum_stand", {"fem": 0}),
		r(1.05, 0.0, "carry", "", {"fem": 1, "it": {"both": "offer_tray"}}), r(1.45, -0.2, "stroll", "wave", {"fem": 1}), r(1.45, 0.2, "stroll", "wave", {"fem": 1}),
		r(1.9, 0.2, "banner_w", "", {"it": {"r": "banner_3"}}), r(1.9, -0.2, "stroll", "cheer"), r(2.3, 0.15, "walk", "cheer", {"who": "kid"}), r(2.45, -0.15, "walk", "cheer", {"who": "kid"}), r(2.8, 0.0, "stroll", "clap"), r(3.1, 0.2, "stroll", "clap")], 0.36)
	a.until = 0.46
	a.then = func() -> Festival.Act: return dance(f, f.hall(), "sumazau", c, 8, 9)
	a.then_key = "main"
	return a

## Showing off a buffalo in ribbons, and arm-wrestling beside it.
static func buffalo(f: Festival, c: Array) -> Festival.Act:
	var v := f.open_ground(3, 3, f.hall_gate() + Vector2(2, 2), "green")
	var a := scene(f, v, c, [m(0.7, 2.0, RIGHT, "laugh", {"seat": "floor", "own": true, "fem": 0}), m(1.2, 2.0, LEFT, "talk", {"seat": "floor", "own": true, "fem": 0}), m(0.95, 1.55, 0.0, "cheer", {"own": true, "next": [["cheer", 4.0], ["clap", 4.0]]}), m(2.5, 2.4, BACK, "watch", {"who": "kid", "own": true})])
	_cattle(f, a, 1.9, 1.5)
	return a

static func gallery(f: Festival) -> Festival.Act:
	var b := f.g.find("rumah_panjang")
	var c := ["iban"]
	if b == null:
		return open_houses(f, c, "feast_gawai", 2, 7)
	var v := f.of(b)
	var y: float = [0.55, 0.55, 0.61, 0.65][b.lvl]
	var l: Array = []
	for q in 6:   # one cup is poured for a guest at a time; the others talk, eat and look on
		l.append(m(0.55 + q * 0.44, 1.12, 0.0, ["talk", "listen", "tuak_toast", "laugh", "listen", "talk"][q], {"y": y, "seat": "floor", "off": q * 0.8, "who": ["own", "own", "guest"][q % 3]}))
	l.append(m(1.3, 1.45, 2.8, "greet", {"y": y, "fem": 1, "next": [["greet", 3.0], ["talk", 5.0], ["listen", 5.0]]}))
	l.append_array(crowd(f, b, 4, ["wave", "talk", "greet", "laugh"], "guest"))
	return scene(f, v, c, l)

## Fine cocks shown off at arm's length: a display, not a fight.
static func roosters(f: Festival, c: Array) -> Festival.Act:
	var v := f.open_ground(3, 3, f.hall_gate() + Vector2(2, 2), "green")
	var a := scene(f, v, c, [m(0.9, 1.2, 0.4, "point", {"own": true, "fem": 0, "next": [["point", 4.0], ["talk", 5.0]]}), m(2.0, 1.2, -0.4, "laugh", {"own": true, "fem": 0, "next": [["laugh", 3.0], ["listen", 5.0]]}), m(1.45, 1.0, 0.0, "watch", {"own": true}), m(1.0, 2.4, 2.8, "watch", {"who": "kid", "own": true}), m(1.9, 2.4, -2.8, "watch", {"who": "kid", "own": true})])
	var cocks: Array = []
	for k in 2:
		var n := Chars.make_animal("ayam")
		var w := v.at(1.1 + k * 0.75, 1.75)
		n.position = Vector3(w.x, f.g.terrain.walk_y(w.x, w.y), w.y)
		n.rotation.y = 0.5 - k * 2.0
		n.scale = Vector3.ONE * 1.2
		f.add_child(n)
		a.props.append(n)
		cocks.append(n)
	a.tick_cb = func(q: Festival.Act, _dt: float) -> void:
		if not Agents.HEADLESS:
			for k in 2:
				Chars.pose_animal(cocks[k], 0.0, q.t + k * 2.0)
	return a

static func sharing(f: Festival) -> Festival.Act:
	var c := ["melayu"]
	var b := f.g.find("masjid")
	var v := f.of(b) if b != null else f.hall()
	var x := v.w * 0.5
	var z := v.d + 0.7
	var spot := v.at(x, z)
	if b == null or not f.free_at(spot) or f.hidden(floori(spot.x), floori(spot.y)) > 0.9:
		v = f.open_ground(3, 3, gate(f, "masjid"), "share")
		x = 1.5
		z = 1.4
	var l := [m(x - 0.35, z - 0.45, 0.0, "carry", {"own": true, "it": {"both": "offer_tray"}, "fem": 0}), m(x + 0.3, z - 0.45, 0.0, "point", {"own": true, "next": [["point", 3.0], ["talk", 5.0]]})]
	for q in 5:
		l.append(m(x - 0.8 + q * 0.4, z + 0.5 + (q % 2) * 0.2, BACK, ["listen", "talk", "greet", "laugh", "listen"][q], {"who": ["any", "own"][q % 2], "own": true}))
	l.append(m(x + 0.8, z, LEFT, "carry", {"it": {"both": "offer_tray"}, "own": true, "fem": 1}))
	return scene(f, v, c, l, [[ModelsStage.mesh("meat_share"), x, z, 0.0]])

static func maulid(f: Festival) -> Festival.Act:
	var c := ["melayu"]
	var from := gate(f, "masjid") if f.g.find("masjid") != null else _home(f, c)
	var rows: Array = [r(0.0, 0.0, "banner_w", "", {"it": {"r": "banner_5"}, "fem": 0})]
	for k in 6:
		rows.append(r(0.5 + (k / 2) * 0.42, -0.2 if k % 2 == 0 else 0.2, "kompang_walk", "kompang", {"fem": 0 if k < 4 else -1}))
	rows.append(r(1.85, 0.2, "banner_w", "", {"it": {"r": "manggar_0"}}))
	rows.append(r(1.85, -0.2, "banner_w", "", {"it": {"r": "manggar_0"}}))
	for k in 5:
		rows.append(r(2.3 + k * 0.35, -0.18 if k % 2 == 0 else 0.18, "lantern_walk", "", {"who": "kid", "off": k * 0.3}))
	for k in 4:
		rows.append(r(4.1 + k * 0.35, -0.2 if k % 2 == 0 else 0.2, "stroll", "clap"))
	return march(f, [from, gate(f, "istana"), f.hall_gate(), from], c, rows, 0.32)

static func fair(f: Festival) -> Festival.Act:
	var v := f.hall()
	var y := sq(v)
	var l: Array = []
	var things: Array = []
	for k in 3:   # stalls along the steps, buyers in front of them in full view
		var x := 1.05 + k * 0.95
		things.append([ModelsStage.mesh("stall:%d" % [0, 1, 3][k]), x, 2.5, 0.0, y])
		l.append(m(x, 2.13, 0.0, "talk", {"y": y, "who": "any", "own": true, "next": [["talk", 4.0], ["wave", 3.0], ["point", 3.0]]}))
		for q in 2:
			l.append(m(x - 0.22 + q * 0.42, 3.05 + q * 0.12, BACK, ["listen", "point"][q], {"y": y, "who": "any", "own": true, "next": [["listen", 4.0], ["point", 3.0], ["talk", 4.0], ["laugh", 2.0]]}))
	for k in 4:   # a dance of whoever feels like it
		l.append(m(1.0 + k * 0.62, 3.72, 0.0, "joget", {"y": y, "who": "any", "fem": k % 2, "own": true, "off": k * 0.4}))
	l.append_array(band(v, ["rebana_sit", "flute", "gong_beat"], "any"))
	l.append(m(3.3, 3.5, LEFT, "cheer", {"y": y, "who": "kid", "own": true}))
	return scene(f, v, Festival.ALL, l, things)

## Games on open ground: tops, takraw in a ring, a kite, tag.
static func play(f: Festival, c: Array) -> Festival.Act:
	var v := f.open_ground(3, 3, f.hall_gate() + Vector2(-2, 3), "play")
	return scene(f, v, c, [m(0.7, 0.8, 0.5, "gasing", {"who": "any", "fem": 0, "own": true}), m(1.35, 0.75, -0.3, "watch", {"who": "kid", "own": true}), m(0.7, 1.9, RIGHT, "sepak", {"who": "any", "fem": 0, "grp": "k"}), m(1.8, 1.9, LEFT, "sepak_b", {"who": "any", "fem": 0, "grp": "k"}),
		m(2.5, 2.3, 0.75, "sparkler" if f.hour() > 0.46 else "kite", {"who": "kid", "own": true}), m(1.95, 0.7, LEFT, "congkak", {"who": "any", "fem": 1, "grp": "c", "seat": ""}), m(1.35, 1.25, 0.0, "clap", {"who": "kid", "own": true})])

static func royal(f: Festival) -> Festival.Act:
	var rows: Array = [r(0.0, -0.2, "banner_w", "", {"who": "@pendekar", "it": {"r": "banner_0"}}), r(0.0, 0.2, "banner_w", "", {"who": "@pendekar", "it": {"r": "banner_0"}})]
	for k in 4:
		rows.append(r(0.55 + (k / 2) * 0.42, -0.2 if k % 2 == 0 else 0.2, "kompang_walk", "kompang", {"who": "any", "fem": 0}))
	rows.append(r(1.65, 0.0, "stroll", "wave", {"who": "@laksamana"}))
	# in a kampung of one's own the Sultan himself walks here with his people (Court), and room is left for them;
	# in a Cabaran run it is the yellow parasol alone, as it always was
	var court := f.g.court != null and f.g.court.marches()
	var more := Court.ROOM if court else 0.0
	if not court:
		rows.append(r(1.95, 0.05, "procession", "", {"who": "any", "fem": 0}))
	rows.append(r(2.35 + more, -0.2, "procession", "", {"who": "any", "it": {"r": "panji"}}))
	rows.append(r(2.35 + more, 0.2, "procession", "", {"who": "any", "it": {"r": "panji"}}))
	for k in 6:
		rows.append(r(2.85 + more + (k / 2) * 0.4, -0.2 if k % 2 == 0 else 0.2, "stroll", ["wave", "clap", "cheer"][k % 3], {"who": "kid" if k == 2 or k == 3 else "any"}))
	var a := march(f, [gate(f, "istana"), _market(f), f.hall_gate()], Festival.ALL, rows, 0.32)
	if court:
		f.g.court.join(a)
	a.until = 0.14
	a.then = func() -> Festival.Act: return dance(f, f.hall(), "silat", Festival.ALL, 4, 10)
	a.then_key = "main"
	return a

static func _market(f: Festival) -> Vector2:
	for id: String in ["pasar", "kedai", "warung"]:
		if f.g.find(id) != null:
			return gate(f, id)
	return _home(f, Festival.ALL)

## Founding Day: each community under its own colour, one behind another, to the great hall.
static func parade(f: Festival) -> Festival.Act:
	var rows: Array = []
	var b := 0.0
	for k in 5:
		var c: String = Festival.ALL[k]
		if not _has(f, c):
			continue
		rows.append(r(b, 0.0, "banner_w", "", {"comm": [c], "it": {"r": "banner_%d" % k}}))
		var walk: Array = [["kompang_walk", "kompang"], ["cymbals_w", "cymbals"], ["drum_walk", "drum_stand"], ["gong_w", "gong_beat"], ["gong_w", "gong_beat"]][k]
		rows.append(r(b + 0.42, -0.2, walk[0], walk[1], {"comm": [c], "fem": 0}))
		rows.append(r(b + 0.42, 0.2, walk[0], walk[1], {"comm": [c], "fem": 0, "off": 0.0}))
		for q in 4:
			rows.append(r(b + 0.85 + (q / 2) * 0.38, -0.2 if q % 2 == 0 else 0.2, "stroll", ["wave", "cheer", "clap", "wave"][q], {"comm": [c]}))
		rows.append(r(b + 1.6, 0.0, "walk", "cheer", {"comm": [c], "who": "kid"}))
		b += 2.05
	var a := march(f, [gate(f, "pelabuhan") if f.g.find("pelabuhan") != null else _market(f), _market(f), gate(f, "istana"), f.hall_gate()], Festival.ALL, rows, 0.42)
	a.until = 0.16
	return a
