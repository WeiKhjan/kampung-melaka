class_name RiceFeast
extends RefCounted
## THE DAY OF KAAMATAN: three things that people do together (Staged.Tale each; the eve is in rice_home.gd).
##
##   gongs()  six hanging gongs and a drum. The drum begins alone, then one gong after another wakes, from the smallest to
##            the deepest, each with one short word of its own; when all six speak it is a tune. Two rows of dancers
##            tread to it with their arms low; somebody calls, all arms open, and the rows float round one another and
##            have changed sides. At the end the gongs leave off one by one, and the last is stilled with a flat palm.
##   jar()    one big jar of rice wine for everybody, with a straw to each side. The woman of the house pours water on
##            it and lays a leaf on the rim; one leans in, sips, and turns an open palm to the next: now you.
##   arms()   arm against arm, two men on their bellies and children who cheer; the one who won pulls the other up.
##
## Read up in: the research on Kaamatan (docs/FEST_TALK.md). Six gongs and a drum and the open arms are sure for
## Penampang; the order in which they come in, the watched eagle and the call are told as people tell them. Dances of
## other districts are not mixed in, nor the bouncing floor, which is of the Murut. Nobody is drunk.

const KADAZAN := ["kadazan"]
const U := RiceHome.U
const D := RiceHome.D
const CAM := PI * 0.25

static func _venue(f: Festival, key: String, n: int, near: Vector2) -> Festival.Venue:
	if not f._venue.has(key):
		var c := RiceHome.clear(f, near, n, func(q: Vector2) -> float:
			var s := q.distance_to(near)
			for k: String in ["green", "bonfire", "rice_gongs", "rice_jar", "rice_yard"]:   # each has a ground of its own
				if k != key and f._venue.has(k):
					var o: Festival.Venue = f._venue[k]
					if maxf(absf(q.x - o.o.x - o.w * 0.5) - o.w * 0.5, absf(q.y - o.o.y - o.d * 0.5) - o.d * 0.5) < n * 0.5:
						s += 12.0
			return s)
		var v := Festival.Venue.new()
		v.w = n
		v.d = n
		v.o = c - Vector2(n, n) * 0.5
		f._venue[key] = v
	return f._venue[key]

static func gongs(f: Festival) -> Festival.Act:
	if f.g.run != null:   # (in a Cabaran every hand is counted: the plain dance at the hall, as ever)
		return FestActs.dance(f, f.hall(), "sumazau", KADAZAN, 8, 9)
	var a := Gongs.new()
	a.f = f
	a.v = _venue(f, "rice_gongs", 4, f.hall_gate() + Vector2(1.5, 1.5))
	a.comms = KADAZAN
	a.dress = "kadazan"
	a.plan((0.46 - f.hour()) * DaySky.DAY_LEN)
	return Festival.about(a, "rice_gongs")

static func jar(f: Festival) -> Festival.Act:
	if f.g.run != null:
		return null
	var a := Jar.new()
	a.f = f
	a.v = _venue(f, "rice_jar", 3, f.hall_gate() + Vector2(1.5, 1.5))
	a.comms = KADAZAN
	a.dress = "kadazan"
	a.plan()
	return Festival.about(a, "rice_jar")

static func arms(f: Festival) -> Festival.Act:
	if f.g.run != null:
		return null
	var a := Arms.new()
	a.f = f
	a.v = f.open_ground(3, 3, f.hall_gate() + Vector2(2, 2), "green")
	a.comms = KADAZAN
	a.dress = "kadazan"
	a.plan((0.44 - f.hour()) * DaySky.DAY_LEN)
	FestActs._cattle(f, a, 0.75, 0.8)
	return Festival.about(a, "mipulos")

## What the three have in common: places counted from the middle of the ground, to the right and towards the player.
class Yard extends Staged.Tale:
	func mown() -> void:   # no high grass where they dance and sit
		for i in int(v.w):
			for j in int(v.d):
				var q := Vector2(i + 0.5, j + 0.5)
				if q.distance_to(Vector2(v.w, v.d) * 0.5) < v.w * 0.5:
					tufts.append(q)
	func at(u: float, d: float) -> Vector2:
		return Vector2(v.w, v.d) * 0.5 + U * u + D * d
	func who(r: String, u: float, d: float, a: float, anim: String, more := {}) -> void:
		var k := {"role": r, "own": true}
		k.merge(more, true)
		var q := at(u, d)
		marks.append(FestActs.m(q.x, q.y, a, anim, k))
	func cue(r: String, c: Vector3, point: Variant = null) -> void:
		var p := part(r)
		if p == null or p.mode != Festival.AT:
			return
		var rig: Anim.Rig = p.u.node.get_meta(&"rig")
		rig.cue = c
		if point != null:
			rig.cue2 = p.u.node.transform.affine_inverse() * (point as Vector3)
	func led(r: String, u: float, d: float, a: float, dt: float) -> void:
		var p := part(r)
		if p == null or p.mode != Festival.AT:
			return
		var q := at(u, d)
		var to := v.at(q.x, q.y)
		p.u.pos = to if dt <= 0.0 else p.u.pos.move_toward(to, dt * 0.9)
		p.goal = p.u.pos
		p.face = wrapf(a + v.rot, -PI, PI)
		if dt <= 0.0:
			p.u.node.rotation.y = p.face
			f.g.agents._place(p.u)
	func one(id: String, u: float, d: float, lift := 0.0) -> MeshInstance3D:
		var n := MeshInstance3D.new()
		n.mesh = ModelsRice.mesh(id)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var q := at(u, d)
		put(n, q.x, q.y, lift)
		n.rotation.y = v.rot + CAM
		return n
	func spot(u: float, d: float, y: float) -> Vector3:
		var q := at(u, d)
		return world(q.x, y, q.y)

# ---------- the gongs and the dance ----------

class Gongs extends Yard:
	const EVERY := 4.0                       # so long after one the next wakes
	const FIRST := 5.0
	const ALL := FIRST + EVERY * 6.0 + 1.0   # now all six play
	const ROUND := 24.0                      # one round of the dance
	const BEAT := 0.4
	const BAR := 8
	## The word of each gong: on which of the eight beats of a bar it sounds. The smallest four times, the deepest once.
	const WORDS: Array = [[0, 2, 4, 6], [1, 3, 5, 7], [0, 3, 6], [2, 5], [4, 7], [0]]
	const ROW := -1.3                        # how far back the frame stands
	const CALL := 14.0
	const OPEN := 15.0
	const SINK := 21.8
	const MIDST := 0.42                      # the middle of the two rows
	const WIDE := 0.32                       # half the way between them
	var rounds := 3
	var pairs := 3
	var close_ := 0.0                        # they begin to leave off
	var frame: MeshInstance3D
	var hung: MultiMesh
	func plan(left: float) -> void:
		ends = 0.46
		patience = 20.0
		rounds = clampi(int((left - 16.0 - ALL - 16.0) / ROUND), 2, 8)
		close_ = ALL + ROUND * rounds
		length = close_ + 17.0
		pairs = 2 if Prefs.low else 3
		solid = [[at(-0.7, ROW), 0.25], [at(0.0, ROW), 0.3], [at(0.7, ROW), 0.25]]
		keep = [[at(0, 0.3), 0.9], [at(-0.6, 0.4), 0.7], [at(0.6, 0.4), 0.7], [at(0, 1.3), 0.7]]
		mown()
		who("D", 1.27, ROW + 0.12, CAM - 0.35, "drum_stand", {"fem": 0, "must": true})
		score["D"] = [[0.0, "drum_stand", {"a": CAM - 0.35}], [length - 5.0, "laugh", {"a": CAM - 0.6}]]
		for k in 6:
			var r := "G%d" % k
			var x := ModelsRice.gong_x(k)
			who(r, x, ROW - 0.2, CAM, "listen", {"fem": k % 2, "must": k < 3})
			var on := FIRST + EVERY * k
			score[r] = [[0.0, "listen", {"a": CAM}], [on - 1.6, "one_gong", {"a": CAM}], [close_ + 2.0 * k + (5.5 if k == 5 else 0.4), "clap" if k % 2 == 0 else "laugh", {"a": CAM}]]
		for k in pairs:
			for s: int in [-1, 1]:
				var r := ("M%d" if s < 0 else "W%d") % k
				var q := _dancer(0.0, k, s)
				who(r, q.x, q.y, q.z, "listen", {"fem": 0 if s < 0 else 1})
				score[r] = [[0.0, "clap" if k == 1 else "listen", {"a": q.z}], [ALL - 5.0 + 0.3 * k, "rice_fly", {"a": q.z}], [close_ + 1.0 + 0.4 * k + 0.2 * s, "clap", {"a": CAM}], [length - 5.0 + 0.3 * k, "laugh", {"a": q.z}]]
		if not Prefs.low:
			who("K", 1.36, 0.6, CAM - 0.9, "listen", {"who": "kid"})
			score["K"] = [[0.0, "listen", {"a": CAM - 0.9}], [ALL - 3.0, "rice_fly", {"a": CAM - 0.9}], [close_ + 1.5, "clap", {"a": CAM - 0.9}]]
			who("E", -1.36, 0.3, CAM + 0.9, "listen", {"who": "guest"})
			score["E"] = [[0.0, "listen", {"a": CAM + 1.2}], [ALL + 3.0, "clap"], [ALL + 12.0, "talk"], [ALL + 18.0, "clap"], [close_, "clap", {"a": CAM + 1.0}]]
		var c := at(0, -0.15)
		var w := v.at(c.x, c.y)
		mid = Vector3(w.x, 0, w.y)

	## Where a dancer is: [to the right, towards the player, facing]. Two rows, one behind the other and in its gaps, all
	## turned to the player and a little to one another. As the arms open, each pair floats half a round about the place
	## between them, the rows pass through each other, and they stand where the others stood.
	func _dancer(c: float, k: int, s: int) -> Vector3:
		var t := c - ALL
		var n := clampi(int(floorf(t / ROUND)), 0, rounds - 1)
		var u := clampf(t - n * ROUND, 0.0, ROUND)
		var w := smoothstep(OPEN + 0.4, SINK - 0.2, u)
		var a := PI * (n + w)
		var near := 1.0 - 0.2 * smoothstep(1.0, 11.0, u) * (1.0 - smoothstep(OPEN, SINK, u))   # (little by little they come nearer)
		return Vector3((k - (pairs - 1) * 0.5) * 0.62 + s * (cos(a) * 0.15 - sin(a) * 0.2), MIDST + s * cos(a) * WIDE * near, CAM - s * 0.3 * cos(a) + 0.35 * sin(PI * w))
	func open_(c: float) -> float:
		var t := c - ALL
		if t < 0.0 or t >= ROUND * rounds:
			return 0.0
		var u := fposmod(t, ROUND)
		return smoothstep(OPEN, OPEN + 1.3, u) * (1.0 - smoothstep(SINK, SINK + 1.8, u))
	func _call(c: float) -> float:
		var t := c - ALL
		if t < 0.0 or t >= ROUND * rounds:
			return 0.0
		var u := fposmod(t, ROUND)
		return smoothstep(CALL - 0.7, CALL, u) * (1.0 - smoothstep(OPEN, OPEN + 0.5, u))

	func build() -> void:
		frame = one("gong_frame", 0, ROW)
		var to := Node3D.new()
		f.add_child(to)
		props.append(to)
		to.transform = frame.transform
		hung = Staged.many(to, ModelsRice.mesh("gong"), 6)
		hung.visible_instance_count = 6

	## Seconds since gong k last sounded and until it sounds again (99: not at all).
	func _strokes(k: int, c: float) -> Vector2:
		var from := FIRST + EVERY * k
		var till := close_ + 2.0 * k
		var last := 99.0
		var next := 99.0
		var bar := BAR * BEAT
		var n0 := int(floorf((c - from) / bar))
		var first: int = WORDS[k][0]
		for n in range(maxi(n0 - 1, 0), n0 + 3):
			for b: int in WORDS[k]:
				var t := from + n * bar + (b - first) * BEAT
				if t > till:
					continue
				if t <= c:
					last = minf(last, c - t)
				else:
					next = minf(next, t - c)
		return Vector2(last, next)

	func stage(c: float, dt: float) -> void:
		if hung == null or frame == null or not is_instance_valid(frame):
			return
		for k in 6:
			var t := _strokes(k, c)
			var size := ModelsRice.gong_size(k)
			var swing := 0.0
			if t.x < 90.0:
				swing = 0.16 * exp(-t.x * 1.5) * sin(t.x * 8.0 + 0.6)
			var still := smoothstep(close_ + 12.6, close_ + 13.4, c) if k == 5 else 0.0
			hung.set_instance_transform(k, Transform3D(Basis(Vector3.RIGHT, swing * (1.0 - still)) * Basis.from_scale(Vector3.ONE * size), Vector3(ModelsRice.gong_x(k), ModelsRice.GONG_BAR, 0)))
			var r := "G%d" % k
			var p := part(r)
			if p != null and p.anim == "one_gong":
				var boss: Vector3 = frame.transform * Vector3(ModelsRice.gong_x(k), ModelsRice.GONG_BAR + ModelsRice.GONG_C * size, -0.05 * size)
				var x := t.x if t.x < t.y * 0.8 or t.y > 90.0 else -t.y
				cue(r, Vector3(x, 0.55 if k == 5 else 0.12, still * (1.0 - smoothstep(close_ + 15.0, close_ + 15.5, c))), boss)
			var from := FIRST + EVERY * k
			once("wake%d" % k, from, func() -> void: f.sound("gong_small" if k < 4 else "gong_big", frame.position, 0.45 + 0.05 * k))
		if c > ALL and c < close_:
			var bars := int((c - ALL) / (BAR * BEAT * 2.0))
			once("tune%d" % bars, ALL + bars * BAR * BEAT * 2.0, func() -> void: f.sound("gong_phrase", frame.position, 0.55))
		if c < close_ + 11.0:
			var b := int(c / 0.8)
			once("drum%d" % b, b * 0.8, func() -> void: f.sound("hand_drum", frame.position, 0.3 if c > ALL else 0.45))
		once("last", close_ + 10.2, func() -> void: f.sound("gong_big", frame.position, 0.8))
		var open := open_(c)
		var call_ := _call(c)
		var beat := c / 0.8
		for k in pairs:
			for s: int in [-1, 1]:
				var r := ("M%d" if s < 0 else "W%d") % k
				var p := part(r)
				if p == null or p.anim != "rice_fly":
					continue
				var q := _dancer(c, k, s)
				led(r, q.x, q.y, q.z, dt)
				cue(r, Vector3(open_(c - 0.12 * k), beat, call_ if s < 0 and k == 0 else 0.0))
		var kid := part("K")
		if kid != null and kid.anim == "rice_fly":   # a child at the edge does the same, half a beat behind
			cue("K", Vector3(open_(c - 0.9), beat - 0.5, 0.0))
		if open + call_ > 0.0:
			var n := int((c - ALL) / ROUND)
			once("call%d" % n, ALL + n * ROUND + CALL, func() -> void: f.sound("work_call", spot(-0.5, 0.2, 0.3), 0.6))
		once("end", length - 4.6, func() -> void: cry("laugh", 0.6))

# ---------- the jar ----------

class Jar extends Yard:
	const ROUND := 34.0
	const POUR := 1.4
	const LEAF := 5.0
	const SIP := 8.0             # the first leans in...
	const NEXT := 8.0            # ... and so long after each the next
	const EMPTY := 32.0
	const R := 0.47              # how far from the jar they sit
	var rounds := 3
	var gourd: MeshInstance3D
	var water: MeshInstance3D
	var leaf: MeshInstance3D
	func plan() -> void:
		length = ROUND * rounds + 4.0
		ends = 0.64
		patience = 24.0
		solid = [[at(0, 0), 0.2]]
		keep = [[at(0, 0), 0.6], [at(0, 0.7), 0.6]]
		mown()
		var look := {"look": _pt(0.0, 0.0, 0.3)}
		for k in 3:
			var a: float = ModelsRice.SEATS[k]
			var q := Vector2(cos(a), sin(a)) * R
			var face := CAM + atan2(-q.x, -q.y)
			who("S%d" % k, q.x, q.y, face, "rice_sip", {"seat": "floor", "must": k == 0, "fem": [0, 1, 0][k]} if k != 1 else {"seat": "floor", "who": "rest", "comm": ["iban", "cina"]})
			score["S%d" % k] = [[0.0, "rice_sip", {"seat": "floor", "a": face}]]
		var w := Vector2(-0.5, 0.42)
		var wa := CAM + atan2(-w.x, -w.y)
		who("W", w.x, w.y, wa, "row_pass", {"fem": 1, "must": true})
		score["W"] = [[0.0, "row_pass", {"seat": "kneel", "a": wa}.merged(look)]]
		for n in rounds:   # the jar is empty: she laughs, and begins again
			score["W"].append([ROUND * n + EMPTY - 1.4, "laugh", {"seat": "kneel", "a": wa}])
			score["W"].append([ROUND * (n + 1), "row_pass", {"seat": "kneel", "a": wa}.merged(look)])
		if not Prefs.low:
			who("X", 0.84, -0.36, CAM - 1.0, "drink", {"seat": "floor", "who": "rest", "comm": ["melayu"]})
			score["X"] = [[0.0, "listen", {"seat": "floor", "a": CAM - 1.1}], [12.0, "drink", {"seat": "floor", "a": CAM - 0.8}], [18.0, "talk", {"seat": "floor", "a": CAM - 1.4}], [30.0, "laugh", {"seat": "floor"}], [35.0, "listen", {"seat": "floor", "a": CAM - 1.0}],
				[50.0, "drink", {"seat": "floor"}], [58.0, "talk", {"seat": "floor", "a": CAM - 1.3}], [66.0, "laugh", {"seat": "floor"}], [70.0, "listen", {"seat": "floor"}], [90.0, "talk", {"seat": "floor"}]]
			who("Y", -0.86, -0.36, CAM + 1.0, "talk", {"seat": "floor", "old": true})
			score["Y"] = [[0.0, "talk", {"seat": "floor", "a": CAM + 1.1}], [16.0, "listen", {"seat": "floor", "a": CAM + 0.8}], [30.5, "laugh", {"seat": "floor"}], [36.0, "talk", {"seat": "floor", "a": CAM + 1.2}], [62.0, "laugh", {"seat": "floor"}], [68.0, "listen", {"seat": "floor", "a": CAM + 0.7}], [86.0, "clap", {"seat": "floor"}]]
		var c := at(0, -0.1)
		var m := v.at(c.x, c.y)
		mid = Vector3(m.x, 0, m.y)
	func _pt(u: float, d: float, y: float) -> Vector3:   # (a point as the score wants it)
		var q := at(u, d)
		return Vector3(q.x, y, q.y)
	func build() -> void:
		one("jar_mat", 0, 0, 0.014)
		one("jar", 0, 0, 0.022)
		gourd = one("gourd", -0.62, 0.52)
		water = one("stream", 0, 0)
		leaf = one("leaf", 0, 0)
		if not Prefs.low:
			one("fruit", 0.66, 0.02, 0.012)
	func stage(c: float, _dt: float) -> void:
		if gourd == null or not is_instance_valid(gourd):
			return
		var n := mini(int(c / ROUND), rounds - 1)
		var u := c - n * ROUND
		var top := spot(0, 0, ModelsRice.JAR_TOP + 0.02)
		# she lifts the gourd, lets water run in, and sets it down again
		var rest := Transform3D(Basis(Vector3.UP, CAM + 0.5), spot(-0.6, 0.6, 0.055))
		var way := Basis(Vector3.UP, v.rot + CAM + atan2(0.5, -0.42))
		var tip := smoothstep(POUR, POUR + 0.7, u) * (1.0 - smoothstep(POUR + 2.0, POUR + 2.6, u))
		var over := Transform3D(way * Basis(Vector3.RIGHT, 0.95 * tip), top + way * Vector3(0, 0.115, -0.1))
		var up := smoothstep(0.2, POUR - 0.1, u) * (1.0 - smoothstep(POUR + 2.5, POUR + 3.5, u))
		gourd.transform = rest.interpolate_with(over, up)
		water.visible = tip > 0.75 and up > 0.98
		if water.visible:
			var mouth := gourd.transform * Vector3(0, 0, 0.084)
			water.transform = Transform3D(Basis.from_scale(Vector3(1, maxf(mouth.y - top.y + 0.05, 0.01), 1)), mouth)
		once("pour%d" % n, n * ROUND + POUR + 0.4, func() -> void: cry("pour_water", 0.7))
		# a leaf on the rim: so far may the water stand
		var on := smoothstep(LEAF, LEAF + 1.1, u) * (1.0 - smoothstep(EMPTY - 1.6, EMPTY - 0.6, u))
		var held := spot(-0.36, 0.3, 0.2)
		leaf.visible = on > 0.02 and u > LEAF + 0.1
		var edge := spot(-0.05, 0.045, ModelsRice.JAR_TOP + 0.016)
		leaf.transform = Transform3D(Basis(Vector3.UP, CAM + 0.8) * Basis(Vector3.RIGHT, 0.25), held.lerp(edge, on))
		var w := part("W")
		if w != null and w.anim == "row_pass":
			if u < LEAF - 0.1:
				cue("W", Vector3(0, smoothstep(0.1, 0.5, u) * (1.0 - smoothstep(POUR + 3.0, POUR + 3.5, u)), 0), gourd.position)
			else:
				cue("W", Vector3(0, smoothstep(LEAF, LEAF + 0.4, u) * (1.0 - smoothstep(LEAF + 1.2, LEAF + 1.9, u)), 0), leaf.position)
		# one after another: lean in, sip, sit back, and an open palm to the next
		for k in 3:
			var s := u - SIP - NEXT * k
			var lean := smoothstep(0.0, 1.2, s) * (1.0 - smoothstep(4.6, 5.7, s))
			var palm := smoothstep(5.8, 6.5, s) * (1.0 - smoothstep(7.8, 8.5, s))
			var a: float = ModelsRice.SEATS[k]
			var end := spot(cos(a) * ModelsRice.STRAW_R, sin(a) * ModelsRice.STRAW_R, ModelsRice.STRAW_Y + 0.012)
			cue("S%d" % k, Vector3(0, lean, palm * (1.0 if k < 2 else -0.8)), end)
		once("laugh%d" % n, n * ROUND + EMPTY - 1.2, func() -> void: cry("laugh", 0.45))

# ---------- arm against arm ----------

class Arms extends Yard:
	const ROUND := 18.0
	const WON: Array[float] = [1.0, -1.0, -1.0, 1.0, -1.0]   # who wins, round after round: 1 the one at the right
	const DOWN := 9.6
	const RISE := 12.6
	const X := 0.27
	const Z := 0.5
	var _w := 1.0
	func plan(left: float) -> void:
		ends = 0.44
		patience = 24.0
		var rounds := clampi(int((left - 14.0) / ROUND), 2, 12)
		length = ROUND * rounds + 3.0
		solid = [[at(0, Z), 0.3]]
		keep = [[at(0, Z), 0.6], [at(0, Z + 0.7), 0.6]]
		mown()
		for s: int in [-1, 1]:
			var r := "A" if s < 0 else "B"
			var face := CAM - s * PI * 0.5
			who(r, s * X, Z, face, "row_pass", {"fem": 0, "must": true})
			var l: Array = []
			for n in rounds:
				l.append([n * ROUND, "row_pass", {"seat": "kneel", "a": face}])
				l.append([n * ROUND + 1.6, "mipulos", {"a": face}])
				l.append([n * ROUND + RISE, "row_pass", {"seat": "kneel", "a": face}])
				l.append([n * ROUND + RISE + 2.0, "laugh", {"seat": "kneel", "a": face}])
			score[r] = l
		var kids := [["K1", -0.42, 0.02], ["K2", 0.06, -0.12], ["K3", 0.5, 0.05]]
		for e: Array in kids.slice(0, 2 if Prefs.low else 3):
			var face := CAM + atan2(-float(e[1]), Z - float(e[2]))
			who(e[0], e[1], e[2], face, "cheer", {"who": "kid"})
			var l: Array = []
			for n in rounds:
				var o := {"a": face}
				l.append_array([[n * ROUND + 0.2 * kids.find(e), "listen", o], [n * ROUND + 3.0 + 0.6 * kids.find(e), "clap" if kids.find(e) == 1 else "cheer", o], [n * ROUND + 7.4, "listen", o], [n * ROUND + DOWN + 0.4 + 0.2 * kids.find(e), "cheer", o], [n * ROUND + RISE + 1.0, "laugh" if kids.find(e) != 1 else "clap", o]])
			score[e[0]] = l
		who("O", -0.86, 0.3, CAM + 1.2, "listen", {"who": "guest"} if not Prefs.low else {"fem": 0})
		score["O"] = [[0.0, "listen", {"a": CAM + 1.2}], [6.0, "talk", {"a": CAM + 0.8}], [DOWN + 0.6, "clap", {"a": CAM + 1.2}], [ROUND, "talk"], [ROUND + DOWN, "laugh"], [ROUND * 2.0, "listen", {"a": CAM + 1.2}]]
		var c := at(0, 0.2)
		var m := v.at(c.x, c.y)
		mid = Vector3(m.x, 0, m.y)
	func build() -> void:
		one("arm_mat", 0, Z, 0.014)
	## How far the hands are down, -1 (to the left of the player) .. 1; and how hard it goes.
	func lean(u: float, n: int) -> float:
		var win := WON[n % WON.size()]
		var fight := smoothstep(2.6, 4.0, u) * (1.0 - smoothstep(DOWN - 1.4, DOWN - 0.4, u))
		var sway := (0.34 * sin((u - 2.6) * 1.35) - 0.16 * win) * fight
		return sway + win * smoothstep(DOWN - 1.2, DOWN, u) * (1.0 - smoothstep(RISE - 0.8, RISE, u))
	func stage(c: float, _dt: float) -> void:
		var n := int(c / ROUND)
		var u := c - n * ROUND
		var w := lean(u, n)
		var by := spot(0, Z, 0.0)
		var side := Vector3(D.x, 0, D.y).rotated(Vector3.UP, v.rot)
		# the locked hands go over in a bow, towards the player or away
		var hands := by + side * sin(w * 1.25) * 0.125 + Vector3(0, 0.034 + cos(w * 1.25) * 0.118, 0)
		var hard := smoothstep(2.6, 4.0, u) * (1.0 - smoothstep(DOWN, DOWN + 0.6, u))
		var joy := smoothstep(DOWN + 0.3, DOWN + 1.0, u)
		for r: String in ["A", "B"]:
			var p := part(r)
			if p == null:
				continue
			if p.anim == "mipulos":
				cue(r, Vector3(0, hard, joy), hands)
			elif p.anim == "row_pass":
				var hold_ := smoothstep(RISE + 0.1, RISE + 0.6, u) * (1.0 - smoothstep(RISE + 1.4, RISE + 2.0, u))
				cue(r, Vector3(0, hold_, 0), by + Vector3(0, 0.2 + 0.05 * hold_, 0))
		once("down%d" % n, n * ROUND + DOWN, func() -> void: cry("cheer", 0.5))
		once("laugh%d" % n, n * ROUND + RISE + 1.4, func() -> void: cry("laugh", 0.5))
