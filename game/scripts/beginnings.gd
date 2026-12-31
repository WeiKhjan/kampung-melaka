class_name Beginnings
extends RefCounted
## SMALL BEGINNINGS: everyday scenes of the Iban, seen all year and not only on a feast. Short stories on one clock
## (Staged.Tale, ActMarch.Way), here the two that go somewhere and come home:
##
##   bath   the morning an Iban child is born to the longhouse: a boy with a red cloth on a pole goes before it, the
##          grandmother carries it in a woven cloth to the river. The grandfather steps in to the knees and lays his flat
##          hand on the water; three times water runs from a shell over the small belly; a cry, and everybody laughs. Back
##          into the cloth, and home again with the child in front; at three doors somebody touches the cloth
##   pun    the last of the hill rice: the grandmother cuts ear by ear, with the knife hidden in her palm, along a way that
##          never breaks, until one tuft is left. From that she takes the ears with her bare hand, into the smallest
##          basket, and carries it home herself, in front. The stalks stay standing, with a creeper and a red thread
##
## (hill_days.gd: the bird before work begins, the sowing after it, the treading of the yarn.)
##
## When: the bath on the day of a birth, before the guests come. The others go by the days of the kampung (small_day), one
## on a day that has nothing else at that hour; nothing is stored and nothing is drawn by lot. Nobody is called from work:
## those who have time take part, and kin from up the river. They look on nothing of the player's and change nothing of it.
## Read up in: docs/FEST_TALK.md names the books and what is our own staging. Never shown: a fowl killed, an offering,
## words said to the river or the rice. None of it in a Cabaran run.

const IBAN := ["iban"]
const TOPICS := ["bath_iban", "padi_pun", "bird_day", "bird_home", "sowing", "yarn_tread"]     # what is explained there (SaysWhy, FestTalk)
const U := RiceHome.U
const D := RiceHome.D
const BATH_HOURS := [0.0, 0.195]
const PUN_HOURS := [0.21, 0.34]
const EVERY := 7               # days in which the small round comes about once; most days have something of their own and leave it out

## Which of the small days it is: "sow", "yarn", "pun" or "". The rice is sown before it is cut.
static func small_day(day: int) -> String:
	return {0: "sow", 1: "yarn", 3: "pun", 4: "sow", 5: "yarn", 6: "pun"}.get(day % EVERY, "")

static func off(f: Festival) -> bool:
	return f.g.run != null

static func folk(f: Festival) -> int:
	var n := 0
	for u: Agents.Unit in f.g.agents.folk:
		n += int(u.comm == "iban" and u.age > 0 and not u.gone)
	return n

## From Weddings.new_day, after everything else has taken its hours.
static func new_day(f: Festival) -> void:
	if off(f):
		return
	var e := f.events
	if str(e.now.get("kind", "")) == "birth" and str(e.now.get("comm", "")) == "iban" and f.threads.open_hours(BATH_HOURS):
		_plan(f, BATH_HOURS, bath, "bath_iban")
		return
	if not f.today.is_empty() or not f.threads.quiet_day() or folk(f) < 3 or f.g.day < 3:
		return
	match small_day(f.g.day):
		"sow":
			if f.threads.open_hours([HillDays.BIRD_HOURS[0], HillDays.SOW_HOURS[1]]):
				_plan(f, HillDays.BIRD_HOURS, HillDays.bird, "bird_day" if HillDays.good_day(f.g.day) else "bird_home")
				if HillDays.good_day(f.g.day):
					_plan(f, HillDays.SOW_HOURS, HillDays.sowing, "sowing")
		"yarn":
			if f.threads.open_hours(HillDays.YARN_HOURS):
				_plan(f, HillDays.YARN_HOURS, HillDays.yarn, "yarn_tread")
		"pun":
			if f.threads.open_hours(PUN_HOURS):
				_plan(f, PUN_HOURS, pun, "padi_pun")

static func one(id: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = ModelsBegin.mesh(id)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

static func _plan(f: Festival, hours: Array, make: Callable, topic: String) -> void:
	f._plan.append([hours[0], hours[1], func() -> Festival.Act:
		var a: Festival.Act = make.call(f)
		return Festival.about(a, topic) if a != null else null, "main", null, false])

## The ground beside the rice field of the kampung for a patch of 3 by 3; `key`: each kind of day has its own.
static func patch(f: Festival, key: String, away := Vector2.INF) -> Vector2:
	var k := "begin:" + key
	if f._venue.has(k):
		return f._venue[k]
	var b := f.g.find("sawah")
	var by := f.g.door(b) if b != null else _home(f, f.hall_gate())
	if b != null:
		by = by.lerp(f.of(b).at(1.5, 1.5), 0.3)
	var wood := key == "bird"      # (the bird is heard at the edge of the forest)
	if wood:
		var most := -1e9
		var field := by
		for j in range(4, Terrain.N - 4, 2):
			for i in range(4, Terrain.N - 4, 2):
				var q := Vector2(i + 0.5, j + 0.5)
				if q.distance_to(field) < 20.0 and f.free_at(q):
					var w := 0.7 * minf(trees(f, q), 14.0) - q.distance_to(field) * 0.35 - 2.0 * f.hidden(i, j) - 1.0 * f.hidden(i - 1, j) - 1.0 * f.hidden(i, j + 1)
					if w > most:
						most = w
						by = q
	var at := RiceHome.clear(f, by, 3, func(q: Vector2) -> float:
		var s := q.distance_to(by) * 0.4
		for n in 9:
			@warning_ignore("integer_division")
			s += (0.6 if wood else 0.16) * f.hidden(floori(q.x) - 1 + n % 3, floori(q.y) - 1 + n / 3)
		if wood:
			s -= 0.5 * minf(trees(f, q), 8.0)
			for n in 9:        # nothing with a roof just before them
				s += 1.5 * float(f.g.occ.has(Vector2i(floori(q.x) - 2 + n, floori(q.y) + 2)) and n < 5) + 1.5 * float(f.g.occ.has(Vector2i(floori(q.x) + 2, floori(q.y) - 6 + n)) and n > 3)
		return s + (40.0 if away != Vector2.INF and maxf(absf(q.x - away.x), absf(q.y - away.y)) < 3.0 else 0.0))
	f._venue[k] = at
	return at

static func trees(f: Festival, q: Vector2) -> float:
	var n := 0.0
	for j in range(-4, 5):
		for i in range(-4, 5):
			n += float(f.g.is_tree(floori(q.x) + i, floori(q.y) + j) or f.g.terrain.tile(floori(q.x) + i, floori(q.y) + j) == Terrain.JUNGLE)
	return n

static func _home(f: Festival, near: Vector2) -> Vector2:
	var best := f.hall_gate()
	var least := 1e9
	for h in f.homes(IBAN):
		if h.id == "istana":
			continue
		var q := f.g.door(h)
		var s := q.distance_to(near) - (6.0 if h.id == "rumah_panjang" else 0.0)
		if s < least:
			least = s
			best = q
	return best

# ---------- where the river is ----------

## A place where a family can go down to the water: [the edge, the way to the water, the free side along the bank], [] if
## there is none. Rather where the player looks at them over the water than at their backs.
static func river(f: Festival, near: Vector2) -> Array:
	if f._venue.has("begin:river"):
		return f._venue["begin:river"]
	var ter := f.g.terrain
	var best: Array = []
	var least := 1e9
	for j in range(3, Terrain.N - 3):
		for i in range(3, Terrain.N - 3):
			var c := Vector2(i + 0.5, j + 0.5)
			var far := c.distance_to(near)
			if far >= least or not f.free_at(c) or f.g.occ.has(Vector2i(i, j)):
				continue
			for q: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
				if ter.tile(i + q.x, j + q.y) != Terrain.WATER or ter.tile(i + q.x * 2, j + q.y * 2) != Terrain.WATER or ter.bridge.has(Vector2i(i, j) + q):
					continue
				for d: int in [1, -1]:
					var s := Vector2(q.y, q.x) * d
					var qv := Vector2(q)
					if not (f.free_at(c + s) and f.free_at(c - qv) and f.free_at(c + s - qv)):
						continue
					var cost := far + f.hidden(i, j) * 2.0 + (0.0 if qv.dot(D) > 0.0 else 6.0) + (0.0 if Terrain.river_dist(c.x, c.y) < 2.5 or Terrain.brook_dist(c.x, c.y) < 2.5 else 7.0)
					cost += 0.0 if f.free_at(c - s) else 2.0
					if cost < least:
						var e := edge(c, qv)
						if e != Vector2.INF:
							least = cost
							best = [e, qv, s]
	f._venue["begin:river"] = best
	return best

## The first point from c on in the direction q at which the ground is under the water.
static func edge(c: Vector2, q: Vector2) -> Vector2:
	for k in 70:
		var p := c + q * (0.02 * k)
		if Terrain.water_dist(p.x, p.y) < -0.19:
			return p
	return Vector2.INF

# ---------- the first bath ----------

static func bath(f: Festival) -> Festival.Act:
	if off(f):
		return null
	var a := Bath.new()
	a.comms = IBAN
	a.dress = "iban"
	a.lay_out(f)
	return a if not a.stops.is_empty() else null

class Bath extends ActMarch.Way:
	const LOW := 12.5              # seconds at the river: the cloth is opened, the child is held down
	const PALM := 4.0              # the flat hand on the water
	const POURS := [16.0, 20.5, 25.0]
	const UP := 29.0
	const WRAP := 32.6
	const GO := 39.0
	var yard := Vector2.ZERO
	var e := Vector2.ZERO          # the edge of the water
	var q := Vector2.ZERO          # the way in
	var g_ := Vector2.ZERO         # which way she faces
	var gm := Vector2.ZERO
	var gf := Vector2.ZERO
	var babe: MeshInstance3D
	var water: MeshInstance3D
	var doors: Array[Vector2] = []

	func _init() -> void:
		ends = Beginnings.BATH_HOURS[1]
		patience = 18.0
		gap = 0.32

	func plan() -> void:
		var home := Beginnings._home(f, f.hall_gate())
		var r := Beginnings.river(f, home)
		if r.is_empty():
			return
		e = r[0]
		q = r[1]
		var s: Vector2 = r[2]
		home = Beginnings._home(f, e)
		var from := e.lerp(home, minf(1.0, 6.4 / maxf(home.distance_to(e), 0.1)))
		yard = RiceHome.clear(f, from, 3, func(p: Vector2) -> float: return p.distance_to(from) * 0.8 + maxf(0.0, 4.2 - p.distance_to(e)) * 5.0)
		file.assign(["F", "GF", "GM", "MO", "FA", "N", "G"] if not Prefs.low else ["F", "GF", "GM", "MO", "FA"])
		# the way
		var sd := 1.0 if (e - yard).dot(U) >= 0.0 else -1.0
		var long_ := gap * (file.size() - 1)
		var out := yard + U * sd * long_ * 0.5
		var p_ := e - q * 0.42
		var land := p_ - q * 0.9
		var way := PackedVector2Array([out, out + U * sd * 0.25])
		for w in f.route([out + U * sd * 0.4, land]):
			if w.distance_to(out) > 0.6 and w.distance_to(land) > 0.6 and (w - e).dot(-q) > 1.0:
				way.append(w)
		way.append(land)       # (straight down to the water: home again they go by the side of it, and nobody meets anybody)
		way.append(p_)
		way = ActMarch.soften(way)
		var turn := p_ + s * 0.78 - q * 1.15
		var back_ := PackedVector2Array([p_, p_ + s * 0.42 - q * 0.05, p_ + s * 0.74 - q * 0.42, turn])
		var row := yard + D * 0.05
		for w in f.route([turn, row + U * sd * 1.25]):
			if w.distance_to(turn) > 0.35 and (w - yard).dot(U * sd) > 1.0:
				back_.append(w)
		for k in 3:
			doors.append(row + U * sd * (0.62 - 0.62 * k))
		back_.append(row + U * sd * 1.15)
		back_.append(doors[0])
		back_ = ActMarch.soften(back_)
		back_.append(doors[0])
		pace = clampf((ActMarch.long(way) + ActMarch.long(back_)) / 46.0, 0.28, 0.42)
		begin("home", PackedVector2Array([yard - U * sd * long_ * 0.5, out]), 7.0)
		leg("river", way, 46.0)
		leg("d0", back_, 3.6)
		leg("d1", PackedVector2Array([doors[1]]), 3.6)
		leg("d2", PackedVector2Array([doors[2]]), 9.0)
		# at the water
		var t := Vector2(q.y, q.x)
		t = t if t.dot(D) > 0.0 or (is_zero_approx(t.dot(D)) and t.dot(U) > 0.0) else -t
		g_ = (q * 0.5 + t).normalized()
		gm = e + q * 0.1       # (wet to the ankles; he to the knees)
		var in_ := q * 0.42
		while Terrain.water_dist(gm.x + in_.x, gm.y + in_.y) > -0.36 and in_.length() < 0.7:
			in_ += q * 0.02
		gf = gm + in_ - t * 0.06
		eye = {"home": yard, "river": gm - q * 0.1, "d0": yard + U * sd * 0.3, "d1": yard + U * sd * 0.1, "d2": yard}
		tufts = [yard, yard + U, yard - U, gm - q * 0.5, gm - q * 0.5 + t * 0.6, gm - q * 0.5 - t * 0.6]
		keep = [[gm - q * 0.4, 0.7], [yard, 0.9]]
		_score(t, sd)
		var who := {"GM": {"fem": 1, "old": true, "must": true}, "GF": {"fem": 0, "old": true, "must": true}, "F": {"who": "kid", "fem": 0}, "MO": {"fem": 1, "must": true}, "FA": {"fem": 0}, "N": {"fem": 1}, "G": {"fem": 0},
			"D0": {"fem": 1}, "D1": {"fem": 0}, "D2": {"who": "kid"}}
		for r_: String in score:
			marks.append(stand(r_, who[r_]))

	func _score(t: Vector2, sd: float) -> void:
		var rv := "river"
		var inn := {"file": true}
		var to := func(a: Vector2, b: Vector2) -> float: return RiceHome.toward(a, b)
		var face := atan2(g_.x, g_.y)
		var see := Vector3(gm.x, 0.3, gm.y)
		var mo := gm - q * 0.4 + t * 0.05
		var near := gm - q * 0.3 + t * 0.09
		var up := when(rv, GO)
		# those nearest step back into the file one after the other; the rest join as it goes by them, and no way crosses another
		var joins := func(n: int, x: float) -> float: return leaves(rv) + 0.8 + (n * gap - x) / pace
		score["GM"] = [[0.0, "bb_child", inn], [when(rv, 0.6), "bb_child", {"to": gm, "a": face, "speed": 0.5}], [when(rv, LOW + 1.6), "bb_child", {"a": face, "it": {"r": "bb_shell"}}], [when(rv, UP + 0.6), "bb_child", {"a": face}], [up, "bb_child", inn]]
		score["GF"] = [[0.0, "line_walk", inn], [when(rv, 0.2), "hd_act", {"to": gf, "a": face, "speed": 0.6}], [when(rv, LOW - 1.0), "watch", {"a": to.call(gf, gm + g_ * 0.1)}], [when(rv, POURS[1] - 1.2), "laugh"], [when(rv, POURS[2]), "watch"], [when(rv, WRAP + 1.6), "laugh"], [when(rv, 45.0), "wave"], [joins.call(file.size() - 1, -0.2), "line_walk", inn]]   # (he comes out when they have gone by, and is the last)
		score["MO"] = [[0.0, "line_walk", inn], [when(rv, 0.8), "hd_both", {"to": mo, "a": to.call(mo, gm + g_ * 0.12)}], [when(rv, LOW + 0.5), "hd_both", {"it": {"both": "hd_pua_folded"}}], [when(rv, UP + 1.2), "hd_both", {"to": near, "a": to.call(near, gm + g_ * 0.12), "it": {"both": "hd_pua_folded"}}], [when(rv, WRAP + 0.5), "hd_both"], [when(rv, WRAP + 2.8), "laugh", {"to": gm - q * 0.46 + t * 0.28}], [up + 0.3, "line_walk", inn]]
		var fa := gm - q * 0.3 - t * 0.44
		var n_ := gm - q * 0.66 - t * 0.64
		var fl := gm - q * 0.76 + t * 0.44
		var go_ := gm - q * 1.02 - t * 0.6
		score["F"] = [[0.0, "bb_flag", inn], [when(rv, 1.2), "bb_flag", {"to": fl, "a": to.call(fl, gm)}], [up + 1.0, "bb_flag", inn]]
		score["FA"] = [[0.0, "line_walk", inn], [when(rv, 1.4), "listen", {"to": fa, "a": to.call(fa, gm), "look": see}], [when(rv, POURS[1] - 1.4), "laugh"], [when(rv, POURS[2] - 1.0), "listen", {"look": see}], [when(rv, WRAP + 1.4), "clap"], [joins.call(4 if file.has("G") else 3, -0.1), "line_walk", inn]]
		if file.has("N"):
			score["N"] = [[0.0, "line_walk", inn], [when(rv, 2.0), "talk", {"to": n_, "a": to.call(n_, gm)}], [when(rv, PALM), "listen", {"look": see}], [when(rv, POURS[1] - 1.0), "laugh"], [when(rv, POURS[2] + 1.0), "listen", {"look": see}], [when(rv, WRAP + 2.0), "clap"], [joins.call(5, 0.1), "line_walk", inn]]
			score["G"] = [[0.0, "gong_w", inn], [when(rv, 2.2), "listen", {"to": go_, "a": to.call(go_, gm)}], [when(rv, WRAP + 1.8), "gong_beat"], [joins.call(3, 0.5), "gong_w", inn]]
		for k in 3:
			var at := doors[k] - U * sd * 0.2 - D * 0.27
			var look := U * sd
			score["D%d" % k] = [[0.0, "wave", {"to": at, "a": to.call(at, yard + U * sd * 2.0)}], [10.0, "talk", {"a": atan2(look.x, look.y) + 0.5}], [when("d%d" % k, -5.0), "wave", {"a": atan2(look.x, look.y)}], [when("d%d" % k, -0.4), "bb_touch", {"a": to.call(at, doors[k] - U * sd * 0.13)}], [when("d%d" % k, 3.8), "laugh", {"a": to.call(at, doors[2] - U * sd * 0.2 - D * 0.1) if k < 2 else 0.785}]]
		var last := when("d2", 4.4)
		for r: String in ["MO", "FA", "N", "GF"]:
			if score.has(r):
				score[r].append([last + 0.3 * file.find(r), "talk" if r == "FA" else "laugh", {"kept": true, "a": 0.785 + (0.8 if file.find(r) % 2 == 0 else -0.8)}])

	func hold(_r: String, _c: float) -> float:
		return 0.0

	func build() -> void:
		babe = put(Beginnings.one("babe_pua"), yard.x, yard.y) as MeshInstance3D
		water = put(Beginnings.one("pour"), gm.x, gm.y) as MeshInstance3D
		water.visible = false

	## How far she holds it down: 0..1.
	func low(c: float) -> float:
		var d2 := when("d2", 0.0) - when("river", 0.0)     # (and a little for the child at the last door)
		return smoothstep(LOW, LOW + 1.5, c) * (1.0 - smoothstep(UP, UP + 1.5, c)) + smoothstep(d2 - 0.4, d2 + 0.6, c) * (1.0 - smoothstep(d2 + 3.2, d2 + 4.2, c))

	## Where the child is at second c: on her arms, and nowhere else.
	func child_at(c: float) -> Transform3D:
		var p := part("GM")
		if p == null:
			return Transform3D()
		var h := AnimsBegin.HELD.lerp(AnimsBegin.LOWERED, low(c - when("river", 0.0)))
		return p.u.node.transform * Transform3D(Basis(Vector3.RIGHT, 0.3) * Basis(Vector3.BACK, 0.34), h)   # (the face up, and a little to the side one sees)

	func act(c: float, _dt: float) -> void:
		if babe == null or not is_instance_valid(babe):
			return
		var p := part("GM")
		babe.visible = p != null and p.u.node.visible
		water.visible = false
		if p == null:
			return
		var rc := c - when("river", 0.0)
		var at := child_at(c)
		babe.transform = at
		var bare := rc > LOW - 0.1 and rc < WRAP + 0.3
		babe.mesh = ModelsBegin.mesh("babe_bath" if bare else "babe_pua")
		var rig: Anim.Rig = p.u.node.get_meta(&"rig")
		rig.cue = Vector3(0, 0, low(rc))
		# three times from the river over the small belly
		for k in POURS.size():
			var u: float = rc - float(POURS[k])
			if u < -2.4 or u > 1.9 or p.anim != "bb_child":
				continue
			var dip := p.u.node.transform * Vector3(-0.15, 0.0, 0.17)
			dip.y = Terrain.WATER_Y + 0.035
			var over_ := at * Vector3(-0.004, 0.125, -0.03)
			var w := smoothstep(-2.4, -1.5, u) * (1.0 - smoothstep(1.1, 1.9, u))
			var tip := smoothstep(-0.1, 0.25, u) * (1.0 - smoothstep(0.85, 1.2, u))
			rig.cue = Vector3(1.5 * tip, w, low(rc))
			rig.cue2 = p.u.node.transform.affine_inverse() * dip.lerp(over_, smoothstep(-1.2, -0.25, u))
			water.visible = tip > 0.6
			water.position = at * Vector3(-0.004, 0.118, 0.0)
			water.scale = Vector3.ONE * 0.95
			once("dip%d" % k, when("river", float(POURS[k]) - 1.4), func() -> void: _ring(dip, 0.6))
			once("run%d" % k, when("river", float(POURS[k]) + 0.4), func() -> void:
				_ring(at.origin, 0.55)
				cry("water_plop", 0.6))
		_others(c, rc, at)
		once("cry", when("river", float(POURS[0]) + 0.6), func() -> void: cry("baby_cry", 0.35))
		once("laugh", when("river", float(POURS[0]) + 3.2), func() -> void: cry("laugh", 0.6))
		once("glad", when("river", WRAP + 2.0), func() -> void: cry("laugh", 0.5))
		for k in 3:
			once("gong%d" % k, when("river", WRAP + 2.0 + 1.1 * k), func() -> void: cry("gong_small", 0.3))

	func _ring(at: Vector3, size: float) -> void:
		if f.g.water != null:
			f.g.water.ring(Vector2(at.x, at.z), size)

	func _others(c: float, rc: float, at: Transform3D) -> void:
		var gp := part("GF")
		if gp != null and gp.anim == "hd_act" and gp.mode == Festival.AT:
			var on := gp.u.node.transform * Vector3(-0.05, 0.0, 0.215)
			on.y = Terrain.WATER_Y + 0.022
			var w := smoothstep(PALM - 0.2, PALM + 1.4, rc) * (1.0 - smoothstep(LOW - 2.8, LOW - 1.5, rc))
			aim("GF", on, w)
			once("palm", when("river", PALM + 1.4), func() -> void: _ring(on, 0.8))
		var m := part("MO")
		if m != null and m.anim == "hd_both" and m.mode == Festival.AT:   # she opens the cloth, and lays it round again
			var open_ := smoothstep(LOW - 2.4, LOW - 1.4, rc) * (1.0 - smoothstep(LOW + 0.5, LOW + 1.4, rc))
			var shut := smoothstep(WRAP - 0.9, WRAP + 0.1, rc) * (1.0 - smoothstep(WRAP + 1.5, WRAP + 2.4, rc))
			var side_ := at.origin.lerp(m.u.node.position + Vector3(0, at.origin.y - m.u.node.position.y, 0), 0.2)
			aim("MO", side_ + Vector3(0, 0.02, 0), maxf(open_, shut), 0.055)
		for k in 3:
			var d := part("D%d" % k)
			if d == null or d.anim != "bb_touch" or d.mode != Festival.AT:
				continue
			var u := c - when("d%d" % k, 0.0)
			aim("D%d" % k, at * Vector3(-0.045, 0.05 if k < 2 else 0.01, 0.0), smoothstep(0.1, 1.0, u) * (1.0 - smoothstep(2.6, 3.4, u)))

# ---------- the rice that is cut last ----------

static func pun(f: Festival) -> Festival.Act:
	if off(f):
		return null
	var a := Pun.new()
	a.comms = IBAN
	a.dress = "iban"
	a.lay_out(f)
	return a

class Pun extends ActMarch.Way:
	const TURNS := 1.35            # how often the way winds round the last tuft
	const WIDE := 1.02
	const TAKE := [3.6, 6.4, 9.2]  # seconds at the tuft: her bare hand is at the ears
	const GIVEN := 12.6            # she takes the basket
	const STAY := 18.0
	var mid_ := Vector2.ZERO
	var tufts_: MultiMesh
	var stood: Array[Vector2] = []  # where the rice stands along the way...
	var along: Array[float] = []    # ...and how far along the line that is
	var left_: Array[bool] = []     # for the check: which of them still stand
	var ears: MultiMesh
	var ear_at: Array[Vector3] = []
	var basket: MeshInstance3D

	func _init() -> void:
		ends = Beginnings.PUN_HOURS[1]
		gap = 0.3
		pace = 0.23

	func plan() -> void:
		mid_ = Beginnings.patch(f, "pun")
		file.assign(["GM", "W", "K", "M"] if not Prefs.low else ["GM", "W", "K"])
		var spiral := PackedVector2Array()
		var last := (-D).angle()
		for k in 61:
			var q := k / 60.0
			spiral.append(mid_ + Vector2.from_angle(last - TURNS * TAU * (1.0 - q)) * lerpf(WIDE, 0.29, q))
		var dir := (spiral[1] - spiral[0]).normalized()
		begin("edge", PackedVector2Array([spiral[0] - dir * 0.7, spiral[0]]), 4.0)
		leg("pun", spiral, STAY)
		leg("out", ActMarch.soften(PackedVector2Array([spiral[-1], mid_ + Vector2.from_angle(last + 0.7) * 0.4, mid_ + Vector2.from_angle(last + 1.5) * 0.62, mid_ + Vector2.from_angle(last + 2.3) * 0.98, mid_ + D * 1.3 + U * 0.5, mid_ + D * 1.38 - U * 0.1, mid_ + D * 1.38 - U * 0.75])), 9.0)
		eye = {"edge": mid_, "pun": mid_, "out": mid_ + D * 0.6}
		var s0: float = float(stop("edge")[3]) + 0.2
		while s0 < float(stop("pun")[3]) - 0.22:
			stood.append(spot(s0))
			along.append(s0)
			left_.append(true)
			s0 += 0.19
		tufts = [mid_, mid_ + U, mid_ - U, mid_ + D, mid_ - D, mid_ + U * 0.8 + D * 0.8, mid_ - U * 0.8 + D * 0.8, mid_ + U * 0.8 - D * 0.8, mid_ - U * 0.8 - D * 0.8]
		keep = [[mid_, 1.2]]
		solid = [[mid_, 0.12]]
		_score()
		var who := {"GM": {"fem": 1, "old": true, "must": true}, "W": {"fem": 1, "must": true}, "K": {"who": "kid", "must": true}, "M": {"fem": 0}, "O": {"fem": 0, "old": true}, "G": {"who": "guest"}}
		for r: String in score:
			marks.append(stand(r, who[r]))

	func _score() -> void:
		var inn := {"file": true}
		var pn := "pun"
		var cam := atan2(D.x, D.y)
		var gm := mid_ - D * 0.27
		var k_at := mid_ - D * 0.2 - U * 0.36
		var see := Vector3(mid_.x, 0.2, mid_.y)
		var go_ := leaves(pn)
		score["GM"] = [[0.0, "bb_reap", inn], [when(pn, 0.4), "hd_act", {"kept": true, "to": gm, "a": cam, "speed": 0.5}], [when(pn, GIVEN - 1.4), "hd_both", {"kept": true, "a": RiceHome.toward(gm, k_at) * 0.6 + cam * 0.4}], [go_ - 1.0, "line_bear", inn]]
		score["W"] = [[0.0, "line_walk", {"file": true, "it": {"back": "rice_basket"}}], [when(pn, -9.0), "line_walk", {"file": true, "it": {"back": "rice_basket_full"}}]]
		score["K"] = [[0.0, "line_bear", inn], [when(pn, 0.6), "line_bear", {"to": k_at, "a": RiceHome.toward(k_at, mid_), "speed": 0.7}], [when(pn, GIVEN + 1.4), "clap", {"a": RiceHome.toward(k_at, gm)}], [go_ + 1.2, "line_walk", inn]]
		var m_at := mid_ - D * 0.72 - U * 0.16
		if file.has("M"):
			score["M"] = [[0.0, "line_walk", inn], [when(pn, 1.0), "line_walk", {"to": m_at, "a": RiceHome.toward(m_at, mid_), "speed": 0.7, "look": see}], [go_ + 1.8, "line_walk", inn]]
		var w_at := mid_ - D * 0.72 + U * 0.52
		score["W"].append([when(pn, 0.8), "line_walk", {"to": w_at, "a": RiceHome.toward(w_at, mid_), "speed": 0.7, "it": {"back": "rice_basket_full"}, "look": see}])
		score["W"].append([go_ + 5.0, "line_walk", {"file": true, "it": {"back": "rice_basket_full"}}])
		var o := mid_ + U * 1.42 + D * 0.12
		var g := mid_ + U * 1.36 + D * 0.62
		score["O"] = [[0.0, "talk", {"to": o, "a": RiceHome.toward(o, mid_)}], [9.0, "watch"], [18.0, "talk", {"a": RiceHome.toward(o, g)}], [when(pn, 1.0), "watch", {"a": RiceHome.toward(o, mid_), "look": see}], [when("out", 2.0), "clap", {"a": RiceHome.toward(o, mid_ + D * 1.2)}]]
		score["G"] = [[0.0, "listen", {"to": g, "a": RiceHome.toward(g, mid_)}], [18.0, "listen", {"a": RiceHome.toward(g, o)}], [when(pn, 1.6), "watch", {"a": RiceHome.toward(g, mid_), "look": see}], [when("out", 2.4), "clap", {"a": RiceHome.toward(g, mid_ + D * 1.2)}]]
		var end := when("out", 3.4)
		for r: String in ["W", "K", "M"]:
			if score.has(r):
				score[r].append([end + 0.4 * file.find(r), "laugh" if r != "M" else "talk", {"kept": true, "a": cam + (0.7 if r == "K" else -0.7), "it": {"back": "rice_basket_full"} if r == "W" else {}}])

	func hold(_r: String, _c: float) -> float:
		return 0.0

	func build() -> void:
		thing(ModelsBegin.mesh("stubble"), mid_.x, mid_.y)
		thing(ModelsBegin.mesh("pun"), mid_.x, mid_.y)
		var to := Node3D.new()
		f.add_child(to)
		props.append(to)
		tufts_ = Staged.many(to, ModelsBegin.mesh("tuft"), stood.size())
		tufts_.visible_instance_count = stood.size()
		ears = Staged.many(to, ModelsRice.mesh("ear"), 6)
		ears.visible_instance_count = 6
		ear_at.resize(6)
		basket = put(Beginnings.one("small_basket"), mid_.x, mid_.y) as MeshInstance3D

	const BEFORE := Vector3(0.0, 0.232, 0.15)     # the basket between two hands
	func _basket(pc: float) -> Transform3D:
		var k := part("K")
		var g := part("GM")
		var in_k := k.u.node.transform * Transform3D(Basis(), BEFORE) if k != null else Transform3D(Basis(), world(mid_.x - U.x * 0.2, 0.2, mid_.y - U.y * 0.2))
		var in_g := g.u.node.transform * Transform3D(Basis(), BEFORE) if g != null else in_k
		return in_k.interpolate_with(in_g, smoothstep(GIVEN, GIVEN + 1.3, pc))

	func act(c: float, _dt: float) -> void:
		if basket == null or not is_instance_valid(basket):
			return
		var pc := c - when("pun", 0.0)
		var h := head(c)
		var g := part("GM")
		var next := -1
		for k in stood.size():
			var gone := smoothstep(along[k] - 0.2, along[k] - 0.13, h)
			left_[k] = gone < 0.5
			if gone < 0.5 and next < 0:
				next = k
			var foot := world(stood[k].x, 0.0, stood[k].y)
			var bs := Basis(Vector3.UP, k * 1.9)
			if gone > 0.0 and g != null:
				foot = foot.lerp(g.u.node.transform * Vector3(0.05, 0.02, 0.1), gone)
			tufts_.set_instance_transform(k, Transform3D(bs.scaled(Vector3.ONE * maxf(1.0 - gone, 0.001)), foot))
			once("cut%d" % k, _when_at(along[k] - 0.17), func() -> void: cry("rustle", 0.3))
		var bt := _basket(pc)
		basket.transform = bt
		var k_ := part("K")
		if k_ != null and k_.anim == "line_bear":
			(k_.u.node.get_meta(&"rig") as Anim.Rig).cue.z = 1.0 - smoothstep(GIVEN + 0.9, GIVEN + 1.3, pc)
		_ears(pc, bt)
		if g == null:
			return
		var rig: Anim.Rig = g.u.node.get_meta(&"rig")
		if g.anim == "bb_reap" and next >= 0 and c > 1.0:
			var u := clampf((along[next] - 0.13 - h) / 0.19, 0.0, 1.0)     # 1: she has just cut the one before
			rig.cue.y = smoothstep(0.75, 0.3, u)
			rig.cue2 = g.u.node.transform.affine_inverse() * (world(stood[next].x, 0.15, stood[next].y))
		elif g.anim == "hd_both" and g.mode == Festival.AT:
			aim("GM", bt.origin, smoothstep(GIVEN - 1.3, GIVEN - 0.2, pc), 0.055)
		elif g.anim == "line_bear":
			rig.cue.z = 1.0

	## The second at which the head is so far along the line, on the way to the tuft.
	func _when_at(s: float) -> float:
		return leaves("edge") + ActMarch.EASE * 0.5 + (s - float(stop("edge")[3])) / pace

	func _stem(k: int) -> Transform3D:
		var s := ModelsBegin.STEMS[k]
		return Transform3D(Basis(Vector3.UP, atan2(s.x, s.y) + 0.4 * k), world(mid_.x + s.x, 0.222, mid_.y + s.y))

	func _ears(pc: float, bt: Transform3D) -> void:
		var g := part("GM")
		var hand := world(mid_.x, 0.3, mid_.y)
		var w := 0.0
		for n in TAKE.size():
			var u: float = pc - float(TAKE[n])
			if u > -1.0 and u < 1.7 and g != null and g.anim == "hd_act" and g.mode == Festival.AT:
				var a := _stem(n * 2).origin.lerp(_stem(n * 2 + 1).origin, 0.5) + Vector3(0, 0.03, 0)
				hand = a.lerp(bt.origin + Vector3(0, 0.06, 0), smoothstep(0.25, 1.15, u)) + Vector3(0, 0.05 * Anim.bump(u, 0.25, 1.15), 0)
				w = smoothstep(-1.0, -0.15, u) * (1.0 - smoothstep(1.25, 1.7, u))
				aim("GM", hand, w)
				once("take%d" % n, when("pun", TAKE[n] + 0.1), func() -> void: cry("rustle", 0.35))
		for k in 6:
			@warning_ignore("integer_division")
			var u: float = pc - float(TAKE[k / 2])
			var xf := _stem(k)
			var lie := bt * Transform3D(Basis(Vector3.UP, k * 1.1) * Basis(Vector3.RIGHT, 0.95), Vector3(0.018 * sin(k * 1.1 + 2.6), -0.045 + 0.004 * k, 0.018 * cos(k * 1.1 + 2.6)))
			if u > 1.15:
				xf = lie
			elif u > 0.12:
				var held := Transform3D(Basis(Vector3.UP, 0.8 * k) * Basis(Vector3.RIGHT, 0.4), hand + Vector3(0.008 * (k % 2), -0.03, 0))
				xf = xf.interpolate_with(held, smoothstep(0.12, 0.3, u)).interpolate_with(lie, smoothstep(0.85, 1.15, u))
			ears.set_instance_transform(k, xf)
			ear_at[k] = xf.origin
