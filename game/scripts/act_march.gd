class_name ActMarch
extends RefCounted
## A MARCH WITH AN ACT AT ITS STOP: the tool for every procession that goes somewhere to do something there and comes
## home again. (FestActs.March walks people from place to place; what they walk for did not happen.)
##
## A Way is a Staged.Tale: one clock, and the same second always gives the same picture, at any speed, after loading,
## with --tale=SECONDS and in the checks. How to use it (the example is rice_home.gd):
##
##   class Mine extends ActMarch.Way:
##       func plan() -> void:                                    # places are tiles of the MAP here, not of a yard
##           file = ["priest", "a", "b", "c"]                    # one behind the other, from the head
##           beside = {"lamp": Vector2(0.5, 0.0)}                # walks along: so far before the head, so far to its left
##           gap = 0.28; pace = 0.27
##           begin("home", points, 14.0)                         # the first stop: the ground from the tail to the head
##           leg("field", points, 40.0)                          # the way there; the head halts at its last point for 40 s
##           leg("back", points, 25.0)                           # ... and so on; the last stop ends the story (length)
##           score["a"] = [[0.0, "line_walk", {"file": true}],   # in the file: the tool leads them
##               [when("field", 6.0), "talk", {"to": place}],    # out of it: a beat like any other of a Tale
##               [when("field", 20.0), "line_walk", {"file": true}]]   # and back into it
##           marks.append(stand("a"))                            # where they gather before the clock begins
##       func build() -> void: ...                               # the things
##       func act(c, dt) -> void: ...                            # what happens at second c (Tale.stage belongs to the tool)
##
##   when(stop, c)     the second of the story at which the head has been at that stop for c seconds (c < 0: before it comes)
##   at_stop(stop)     true while the head stands there
##   {"kept": true}    in a beat: somebody has stepped out and their place is kept (the one who leads and does the act).
##                     Without it the others close the gap in CLOSE seconds, and whoever comes back goes to the end.
##   hold(role, c)     0..1: how far they hold on to the one before them. "line_walk" lays the left hand on that shoulder,
##                     wherever it is and however tall the two are; "line_light" the same with a light in the right hand;
##                     "line_bear" is for the head, who carries something before the breast. Other walks work as well.
##   eye[stop]         what the camera looks at there (else the middle of the file); on the way it goes with the file.
##   ring(...)         a way round a place, so that the file stands in a bow about it and nobody has to turn on the spot.
##   soften(points)    takes the corners off a way (Festival.route has done so already).
## People take to the clock only while they stand in the file: somebody who comes late walks up from where they are.

const CLOSE := 2.4             # seconds in which those behind close a gap
const EASE := 1.6              # ... and in which the file gets under way or comes to rest

## A way round `mid` that comes from `from` and stops when a file of the length `long` stands before the side `face`
## (a direction): [the points to that stop, the points from there on round and out again towards `from`].
static func ring(mid: Vector2, r: float, from: Vector2, face: Vector2, long: float) -> Array:
	var a0 := (from - mid).angle()
	var best := 1.0
	var sweep := 99.0
	for d: float in [1.0, -1.0]:
		var s := fposmod(d * (face.angle() + d * long * 0.5 / r - a0), TAU)
		if s < long * 0.75 / r:   # (the end of the file would still be on its way in)
			s += TAU
		if s < sweep:
			sweep = s
			best = d
	var way: Array = []
	for part: Vector2 in [Vector2(0.0, sweep), Vector2(sweep, TAU if sweep < TAU else TAU * 2.0)]:
		var pts := PackedVector2Array()
		var n := maxi(3, int(ceilf((part.y - part.x) / 0.16)))
		for k in n + 1:
			pts.append(mid + Vector2.from_angle(a0 + best * lerpf(part.x, part.y, float(k) / n)) * r)
		way.append(pts)
	return way

static func soften(pts: PackedVector2Array, times := 2) -> PackedVector2Array:
	for pass_ in times:
		if pts.size() < 3:
			break
		var out := PackedVector2Array([pts[0]])
		for k in pts.size() - 1:
			out.append(pts[k].lerp(pts[k + 1], 0.25))
			out.append(pts[k].lerp(pts[k + 1], 0.75))
		out.append(pts[pts.size() - 1])
		pts = out
	return pts

static func long(pts: PackedVector2Array) -> float:
	var s := 0.0
	for k in pts.size() - 1:
		s += pts[k].distance_to(pts[k + 1])
	return s

class Way extends Staged.Tale:
	var file: Array[String] = []
	var beside := {}
	var gap := 0.28
	var pace := 0.27
	var hurry := 0.8               # how fast somebody walks up who is behind
	var eye := {}                  # name of a stop -> Vector2
	var stops: Array = []          # [name, second the head comes, second it goes, how far along the line that is]
	var line := PackedVector2Array()
	var _cum := PackedFloat32Array()
	var _out := {}                 # role -> [[from, till, kept], ...]: when they are out of the file
	var _dt := 0.0
	var _look_in := 1.0

	## ---- for the subclass ----
	func plan() -> void: pass
	func act(_c: float, _dt_: float) -> void: pass
	func hold(_r: String, _c: float) -> float: return 1.0

	## ---- the way ----
	## Everything in tiles of the map. To be called once by whoever makes the act, before it is run.
	func lay_out(f_: Festival) -> void:
		f = f_
		v = Festival.Venue.new()
		v.o = Vector2.ZERO
		v.w = 0
		v.d = 0
		plan()
		if stops.is_empty():
			return
		length = float(stops[-1][2])
		for r: String in score:
			if not (file.has(r) or beside.has(r)):
				continue
			var l: Array = []
			for b: Array in score[r]:
				var o: Dictionary = b[2] if b.size() > 2 else {}
				if not l.is_empty() and float(l[-1][1]) > 1e8:
					if o.has("file"):
						l[-1][1] = float(b[0])
					elif not o.has("kept"):
						l[-1][2] = false
				elif not o.has("file"):
					l.append([float(b[0]), 1e9, o.has("kept")])
			_out[r] = l
		var e := _look(0.0)
		mid = Vector3(e.x, 0, e.y)
	func begin(name: String, pts: PackedVector2Array, secs: float) -> void:
		_add(pts)
		stops.append([name, 0.0, secs, _cum[-1]])
	func leg(name: String, pts: PackedVector2Array, secs: float) -> void:
		var s0: float = _cum[-1]
		_add(pts)
		var t: float = float(stops[-1][2]) + (_cum[-1] - s0) / pace + EASE
		stops.append([name, t, t + secs, _cum[-1]])
	func _add(pts: PackedVector2Array) -> void:
		for q in pts:
			if line.is_empty():
				line.append(q)
				_cum.append(0.0)
			elif q.distance_to(line[-1]) > 0.02:
				_cum.append(_cum[-1] + q.distance_to(line[-1]))
				line.append(q)
	func stop(name: String) -> Array:
		for e: Array in stops:
			if e[0] == name:
				return e
		return [name, 0.0, 0.0, 0.0]
	func when(name: String, c: float) -> float:
		return float(stop(name)[1]) + c
	func leaves(name: String) -> float:
		return float(stop(name)[2])
	func at_stop(name: String) -> bool:
		return clock >= float(stop(name)[1]) and clock <= float(stop(name)[2])
	## How far along the line the head is at second c.
	func head(c: float) -> float:
		for k in range(stops.size() - 1, -1, -1):
			var e: Array = stops[k]
			if c >= float(e[1]):
				if c <= float(e[2]) or k == stops.size() - 1:
					return e[3]
				var n: Array = stops[k + 1]
				var whole := float(n[1]) - float(e[2])
				var u := c - float(e[2])
				var ea := minf(EASE, whole * 0.4)
				var q := u * u / (2.0 * ea) if u < ea else (u - ea * 0.5 if u < whole - ea else whole - ea - (whole - u) * (whole - u) / (2.0 * ea))
				return lerpf(e[3], n[3], q / (whole - ea))
		return stops[0][3]
	func spot(s: float) -> Vector2:
		if s <= 0.0:   # (the tail may stand a little before the beginning of the line)
			return line[0] + (line[0] - line[1]).normalized() * -s
		var k := clampi(_cum.bsearch(s), 1, line.size() - 1)
		return line[k - 1].lerp(line[k], clampf((s - _cum[k - 1]) / maxf(_cum[k] - _cum[k - 1], 0.0001), 0.0, 1.0))
	func ahead(s: float) -> Vector2:
		s = minf(s, _cum[-1] - 0.02)
		return (spot(s + 0.09) - spot(s - 0.09)).normalized()

	## ---- the order of the file ----
	func in_file(r: String, c: float) -> bool:
		for e: Array in _out.get(r, []):
			if c >= float(e[0]) and c < float(e[1]):
				return false
		return true
	func _rank(r: String, c: float) -> int:
		var n := file.find(r)
		for e: Array in _out.get(r, []):
			if not e[2] and c >= float(e[1]):
				n = file.find(r) + 100 * int(1 + float(e[1]) * 10.0)   # (who comes back first stands first)
		return n
	## How much of a place somebody takes up (0 when the others have closed up).
	func _room(r: String, c: float) -> float:
		if part(r) == null and clock > 0.0:
			return 0.0
		for e: Array in _out.get(r, []):
			if c >= float(e[0]) and c < float(e[1]) and not e[2]:
				return 1.0 - smoothstep(0.7, 0.7 + CLOSE, c - float(e[0]))
		return 1.0
	func back(r: String, c: float) -> float:
		var me := _rank(r, c)
		var n := 0.0
		for q in file:
			if q != r and _rank(q, c) < me:
				n += _room(q, c)
		return n * gap
	## The one straight before somebody in the file, "" for the head.
	func before(r: String, c: float) -> String:
		var me := _rank(r, c)
		var best := ""
		var br := -1
		for q in file:
			var k := _rank(q, c)
			if q != r and k < me and k > br and in_file(q, c) and part(q) != null:
				br = k
				best = q
		return best

	## ---- people ----
	## Where they gather for the first second: their place in the file, or that of their first beat.
	func stand(r: String, more := {}) -> Dictionary:
		var b: Array = score[r][0]
		var o: Dictionary = b[2] if b.size() > 2 else {}
		var at: Vector2 = o["to"] if o.has("to") else _place_of(r, 0.0)
		var h := ahead(head(0.0))
		var d := {"role": r, "own": true}
		d.merge(more, true)
		return FestActs.m(at.x, at.y, o["a"] if o.has("a") else atan2(h.x, h.y), b[1], d)
	func _place_of(r: String, c: float) -> Vector2:
		if beside.has(r):
			var b: Vector2 = beside[r]
			var h := ahead(head(c) + b.x)
			return spot(minf(head(c) + b.x, _cum[-1])) + Vector2(h.y, -h.x) * b.y
		return spot(head(c) - back(r, c))
	func _led(p: Festival.Part, r: String) -> bool:
		if p == null or p.mode != Festival.AT or not _beat.has(r) or float(_beat[r][1]) < 0.0:
			return false
		var b: Array = score[r][int(_beat[r][0])]
		return b.size() > 2 and (b[2] as Dictionary).has("file")
	func _lead_file(c: float, dt: float) -> void:
		for r: String in file + beside.keys():
			var p := part(r)
			if not _led(p, r):
				continue
			var to := _place_of(r, c)
			var h := ahead(head(c) + (float((beside[r] as Vector2).x) if beside.has(r) else -back(r, c)))
			var was := p.u.pos
			p.u.pos = to if dt <= 0.0 else was.move_toward(to, dt * hurry)
			p.goal = p.u.pos
			if p.u.pos.distance_to(to) > 0.08:
				h = to - p.u.pos
			p.face = atan2(h.x, h.y)
			if dt <= 0.0:
				p.u.node.rotation.y = p.face
				f.g.agents._place(p.u)
		for r in file:
			var p := part(r)
			if not _led(p, r):
				continue
			var q := part(before(r, c))
			var rig: Anim.Rig = p.u.node.get_meta(&"rig")
			rig.cue.y = 0.0
			if q == null:
				continue
			var s := q.u.node.transform * Vector3(0.066, 0.318, -0.012)
			var near := 1.0 - smoothstep(gap * 1.2, gap * 1.6, p.u.pos.distance_to(q.u.pos))
			rig.cue.y = near * clampf(hold(r, c), 0.0, 1.0)
			rig.cue2 = p.u.node.transform.affine_inverse() * s
	func _look(c: float) -> Vector2:
		var here := spot(head(c) - gap * (file.size() - 1) * 0.5)
		for e: Array in stops:
			if eye.has(e[0]):
				var w := smoothstep(float(e[1]) - 4.0, float(e[1]) + 1.0, c) * (1.0 - smoothstep(float(e[2]) - 1.0, float(e[2]) + 4.0, c))
				if e == stops[0]:
					w = 1.0 - smoothstep(float(e[2]) - 1.0, float(e[2]) + 4.0, c)
				here = here.lerp(eye[e[0]], w)
		return here

	## ---- the machinery ----
	func tick(dt: float) -> void:
		if stops.is_empty():
			over = true
			return
		_look_in -= dt
		if _look_in < 0.0:   # the player has built across the way: they go home
			_look_in = 1.0
			for k in range(0, line.size(), 2):
				if _cum[k] > head(maxf(clock, 0.0)) and _walled(line[k]):
					over = true
					return
		super.tick(dt)
	func stage(c: float, dt: float) -> void:
		if stops.is_empty():
			return
		_lead_file(c, dt)
		var e := _look(c)
		mid = Vector3(e.x, 0, e.y)
		act(c, dt)
	func _of_place(p: Festival.Part) -> bool:
		for r: String in file:
			if role.get(r) == p:
				return false
		return true
