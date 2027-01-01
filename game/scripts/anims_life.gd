class_name AnimsLife
extends RefCounted
## Everyday movements that go with the routines in life.gd: dozing off, calling out, bending to lift a load, a log on the
## shoulder, a leaf or a paper umbrella in the rain. Same rules as the other anims_*.gd files (see anim.gd).

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const ROOT := Anim.ROOT
const HEAD := Anim.HEAD
const HIPS := Anim.HIPS
const CHEST := Anim.CHEST

static func install() -> void:
	for id: String in ["leaf_shade", "paper_umbrella", "hand_lamp"]:
		Anim.register_item(id, _item.bind(id), "r")
	Anim.register_item("log_shoulder", _item.bind("log_shoulder"), "shoulder")
	for id: String in ["stool_low", "sacks"]:
		Anim.register_item(id, _item.bind(id), "prop2")
	Anim.register("doze", {"fn": _doze, "len": 7.0, "seated": true, "face": "sleep", "blend": 0.5})
	Anim.register("shout", {"fn": _shout, "len": 2.4, "face": "talk"})
	Anim.register("call_in", {"fn": _call_in, "len": 3.0, "face": "happy"})
	Anim.register("lift_up", {"fn": _lift, "len": 1.0, "loop": false, "items": {"both": "@load"}, "face": "focus"})
	Anim.register("set_down", {"fn": _set_down, "len": 1.0, "loop": false, "items": {"both": "@load"}, "face": "focus"})
	Anim.register("carry_log", {"fn": _carry_log, "len": 0.68, "stride": 0.22, "rate_max": 3.0, "pace": 0.5, "items": {"shoulder": "log_shoulder"}})
	Anim.register("carry_pair", {"fn": _carry_pair, "len": 0.68, "stride": 0.22, "rate_max": 3.0, "pace": 0.5, "face": "focus"})
	Anim.register("rain_walk", {"fn": _rain_walk, "len": 0.6, "stride": 0.24, "rate_max": 3.1, "pace": 0.7, "items": {"r": "leaf_shade"}, "face": "focus"})
	Anim.register("shelter", {"fn": _shelter, "len": 8.0, "face": "calm"})
	Anim.register("lamp_up", {"fn": _lamp_up, "len": 3.2, "items": {"r": "hand_lamp"}, "face": "calm"})
	Anim.register("shelter_sit", {"fn": _shelter_sit, "len": 8.0, "seated": true, "face": "calm"})
	Anim.register("leaf_wait", {"fn": _leaf_wait, "len": 5.0, "items": {"r": "leaf_shade"}, "face": "calm"})

static func _item(id: String) -> ArrayMesh:
	var b := MB.new()
	var wood := Color(0.5, 0.33, 0.19)
	var cane := Color(0.82, 0.68, 0.4)
	match id:
		"stool_low":   # a carved block seat, 0.13 high, standing under whoever sits
			b.box(0.17, 0.022, 0.13, 0, 0.108, -0.01, wood.lightened(0.18), MB.WOOD)
			for s: float in [-1.0, 1.0]:
				b.box(0.022, 0.108, 0.11, s * 0.06, 0, -0.01, wood, MB.WOOD)
			b.box(0.1, 0.02, 0.02, 0, 0.04, -0.01, wood.darkened(0.1), MB.WOOD)
		"sacks":   # full baskets with their lids on: a seat when there is nowhere left to put anything
			b.lathe(PackedVector2Array([Vector2(0.085, 0), Vector2(0.105, 0.05), Vector2(0.1, 0.112), Vector2(0.0, 0.13)]), 0, 0, -0.015, cane, MB.WEAVE, 10)
			b.torus(0.102, 0.008, 0, 0.108, -0.015, cane.darkened(0.25), MB.ROPE, 10, 4)
			b.lathe(PackedVector2Array([Vector2(0.07, 0), Vector2(0.09, 0.045), Vector2(0.084, 0.1)]), 0.2, 0, -0.05, cane.darkened(0.08), MB.WEAVE, 9)
			b.sph(0.08, 0.2, 0.1, -0.05, Color(0.93, 0.76, 0.32), MB.EARTH, Vector3(1, 0.45, 1), 8, 4)
			b.lathe(PackedVector2Array([Vector2(0.06, 0), Vector2(0.078, 0.04), Vector2(0.072, 0.085)]), -0.18, 0, -0.07, cane.lightened(0.06), MB.WEAVE, 9)
			b.sph(0.07, -0.18, 0.085, -0.07, Color(0.72, 0.3, 0.2), MB.EARTH, Vector3(1, 0.45, 1), 8, 4)
		"leaf_shade":   # a banana leaf held up as an umbrella: the fist round a long stalk, the blade arching well clear of the head
			var g := Color(0.3, 0.58, 0.22)
			var rib := Color(0.74, 0.83, 0.44)
			b.tube(PackedVector3Array([Vector3(0, -0.075, 0), Vector3(0.004, 0.1, 0.0), Vector3(0.022, 0.25, -0.004), Vector3(0.05, 0.335, -0.008)]), 0.0115, Color(0.58, 0.72, 0.32), MB.BAMBOO, 6, 0.007)
			b.torus(0.0125, 0.004, 0, -0.075, 0, Color(0.5, 0.62, 0.28), MB.BAMBOO, 6, 3)   # where it was cut from the plant
			var n := 9
			var mid := PackedVector3Array()
			var wide := PackedFloat32Array()
			for k in n + 1:
				var q := float(k) / n
				mid.append(Vector3(lerpf(-0.14, 0.32, q), 0.34 + sin(q * PI) * 0.05 - q * q * 0.075, 0.0))
				wide.append(pow(sin(PI * clampf(q * 0.9 + 0.07, 0.0, 1.0)), 0.6) * 0.2)
			b.tube(mid, 0.0075, rib, MB.COL, 4, 0.003)
			for k in n:
				for sd: float in [-1.0, 1.0]:
					# each half of the blade hangs from the midrib: nearly level beside it, drooping at the edge; old leaves are torn to the rib
					var torn := (k * 3 + (1 if sd > 0.0 else 0)) % 4 == 0
					var a0 := mid[k]
					var a1 := mid[k + 1] - Vector3(0.012 if torn else 0.0, 0, 0)
					var w0 := wide[k]
					var w1 := wide[k + 1]
					var m0 := a0 + Vector3(0, -0.012, sd * w0 * 0.55)
					var m1 := a1 + Vector3(0, -0.012, sd * w1 * 0.55)
					var e0 := a0 + Vector3(-0.006, -0.05 - 0.015 * (k % 3), sd * w0)
					var e1 := a1 + Vector3(-0.006, -0.05 - 0.015 * ((k + 1) % 3) + (0.02 if torn else 0.0), sd * w1)
					var c := g.lightened(0.09 * (k % 2))
					Models._w_poly(b, PackedVector3Array([a0, a1, m1, m0]), c.lightened(0.08), MB.LEAF, Vector3(0, 1, sd * 0.15))
					Models._w_poly(b, PackedVector3Array([m0, m1, e1, e0]), c.darkened(0.1), MB.LEAF, Vector3(0, 0.75, sd * 0.65))
					if k % 2 == 0:   # a side vein
						b.tube(PackedVector3Array([a0 + Vector3(0, 0.002, 0), m0 + Vector3(0.012, 0.003, 0), e0 + Vector3(0.02, 0.003, 0)]), 0.0022, rib.darkened(0.12), MB.COL, 3)
			for k in 3:   # rain running off the tip and the edges
				var d := mid[n] + Vector3(-0.02 - 0.12 * k, -0.07 - 0.02 * k, 0.0 if k == 0 else (0.15 if k == 1 else -0.14))
				b.sph(0.006, d.x, d.y, d.z, Color(0.8, 0.9, 0.98), MB.GLAZE, Vector3(0.8, 1.5, 0.8), 5, 3)
		"paper_umbrella":   # oiled paper on bamboo ribs
			b.cyl(0.006, 0.006, 0.42, 0, -0.08, 0, cane.darkened(0.2), MB.BAMBOO, 5)
			b.cyl(0.0, 0.2, 0.085, 0, 0.262, 0, Color(0.78, 0.26, 0.18), MB.CLOTH, 14)
			b.torus(0.197, 0.006, 0, 0.264, 0, Color(0.92, 0.76, 0.36), MB.ROPE, 14, 3)
			b.torus(0.12, 0.004, 0, 0.301, 0, Color(0.95, 0.86, 0.6), MB.ROPE, 14, 3)
			b.sph(0.013, 0, 0.352, 0, Color(0.92, 0.76, 0.36), MB.WOOD, Vector3.ONE, 6, 4)
		"hand_lamp":   # a coconut-oil lamp on a carrying hoop
			b.torus(0.03, 0.004, 0, -0.03, 0, wood, MB.WOOD, 8, 3, Vector3(PI * 0.5, 0, 0))
			b.lathe(PackedVector2Array([Vector2(0.012, -0.1), Vector2(0.034, -0.086), Vector2(0.036, -0.07), Vector2(0.018, -0.066)]), 0, 0, 0, Color(0.9, 0.66, 0.26), MB.GOLD, 9)
			b.flame(0, -0.068, 0, 0.022, 0.07, 1, 0, 0.0, 0.0, 0.2)
		"log_shoulder":   # along z over the right shoulder
			for q: Array in [[0.0, 0.0, 0.36], [0.034, 0.03, 0.3]]:
				b.tube(PackedVector3Array([Vector3(float(q[0]), 0.012 + float(q[1]), -float(q[2])), Vector3(float(q[0]), 0.012 + float(q[1]), float(q[2]) - 0.06)]), 0.034, Color(0.42, 0.29, 0.18), MB.WOOD, 8)
				for s: float in [-1.0, 1.0]:
					b.sph(0.03, float(q[0]), 0.012 + float(q[1]), -float(q[2]) if s < 0.0 else float(q[2]) - 0.06, Color(0.86, 0.68, 0.44), MB.WOOD, Vector3(1, 1, 0.12), 8, 4)
	b.pattern(0, 2.0)   # (small in the hand: the grain is as fine)
	return b.build()

## Nodding off on a stool: the head sinks in little steps, a start, a look round, and down it goes again.
static func _doze(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.STOOL if r.sit < 0 else r.sit)
	var c := r.ph * 7.0
	var sink := smoothstep(0.4, 4.6, c) * (1.0 - Anim.seg(c, 5.0, 5.2))
	var wake := Anim.hill(c, 5.0, 5.2, 6.2, 6.9)
	var b := sin(t * 1.5)
	p[J.HIPR] = Vector3(0.1, 0, 0)
	p[J.CHEST] = Vector3(0.12 + sink * 0.2 - wake * 0.14 + b * 0.02, 0, sink * 0.07)
	p[J.HEAD] = Vector3(0.12 + sink * 0.42 + absf(sin(c * 1.7)) * 0.05 * sink - wake * 0.2, wake * sin((c - 5.0) * 3.4) * 0.5, sink * 0.16)
	Anim.hand(p, BOTH, Vector3(0.05, 0.155, 0.11), HIPS, 0.4)
	p[J.FACE] = Vector3(clampf(0.55 + sink * 0.6 - wake * 1.2, 0.0, 1.0), 0.12 * sink, wake * 0.8)
	if wake > 0.3:
		p[J.EXPR].x = 5.0

## Hands cupped round the mouth: "the tree is coming down!"
static func _shout(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 2.4
	var up := Anim.hill(c, 0.05, 0.3, 1.9, 2.3)
	var push := Anim.bump(c, 0.3, 0.9) + Anim.bump(c, 1.0, 1.8)
	p[J.FOOT_L] = Vector3(0.008, 0, 0.03)
	p[J.FOOT_R] = Vector3(-0.01, 0, -0.024)
	p[J.HIPS] = Vector3(0, -0.006 - push * 0.004, push * 0.012)
	p[J.CHEST] = Vector3(-0.06 + push * 0.14, sin(t * 1.4) * 0.1, 0)
	p[J.HEAD] = Vector3(-0.16 + push * 0.05, sin(t * 1.4) * 0.12, 0)
	Anim.reach(p, BOTH, Vector3(0.05, 0.375, 0.165), up, HEAD, 0.55)
	p[J.FACE] = Vector3(0.1 * push, 0.3 + push * 0.6, 0.6)
	p[J.EXPR].x = 5.0

## A parent calling the children home: a hand beside the mouth, the other one beckoning.
static func _call_in(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 3.0
	var up := Anim.hill(c, 0.05, 0.35, 2.5, 2.95)
	var push := Anim.bump(c, 0.4, 1.0) + Anim.bump(c, 1.3, 2.0)
	p[J.HIPS] = Vector3(0.008, -0.004, push * 0.006)
	p[J.CHEST] = Vector3(-0.02 + push * 0.08, 0, 0.04)
	p[J.HEAD] = Vector3(-0.12, sin(t * 0.9) * 0.2, 0.06)
	Anim.reach(p, L, Vector3(0.062, 0.38, 0.15), up, HEAD, 0.5)
	Anim.reach(p, R, Vector3(-0.17, 0.4 + sin(t * 7.0) * 0.03, 0.09 + sin(t * 7.0) * 0.02), up, CHEST, 0.4)
	p[J.HND_R] = Vector3(sin(t * 7.0) * 0.7 * up, 0, 0)
	p[J.FACE] = Vector3(0, 0.2 + push * 0.5, 0.4)
	p[J.EXPR].x = 1.0

## Down on the knees' bend, arms round the load, and up with the back.
static func _bend(p: PackedVector3Array, r: Anim.Rig, e: float, strain: float) -> void:
	var s := 0.8 if r.skirt else 1.0
	p[J.FOOT_L] = Vector3(0.016, 0, 0.022 * s)
	p[J.FOOT_R] = Vector3(-0.016, 0, -0.018 * s)
	p[J.LEG_L] = Vector3(0, 0.25, 0.25 * e)
	p[J.LEG_R] = Vector3(0, 0.25, 0.25 * e)
	var back := e * (1.14 - 0.34 * r.heft)   # (what is heavy: from the knees, the back straight)
	p[J.HIPS] = Vector3(0, -(0.048 + 0.016 * r.heft) * e, -0.03 * e)
	p[J.HIPR] = Vector3(0.38 * back, 0, 0)
	p[J.CHEST] = Vector3(0.52 * back - 0.12 * strain * r.heft, 0, 0)
	p[J.HEAD] = Vector3(-0.34 * back, 0, 0)
	Anim.hand(p, BOTH, Vector3(0.078, 0.2, 0.147).lerp(Vector3(0.09, 0.05, 0.21), e), ROOT, 0.5)
	p[J.LOAD_P] = Vector3(0, 0.032 * (1.0 - e), 0.016 * (1.0 - e))
	p[J.LOAD_R].x = -p[J.HIPR].x - p[J.CHEST].x   # (upright, however bent)
	p[J.EXPR].x = 4.0 if strain * r.heft > 0.3 else 0.0

static func _lift(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_bend(p, r, 1.0 - smoothstep(0.3, 0.95, r.ph), Anim.hill(r.ph, 0.25, 0.4, 0.6, 0.9))

static func _set_down(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_bend(p, r, smoothstep(0.05, 0.7, r.ph), 0.0)

static func _tread(p: PackedVector3Array, r: Anim.Rig, s: float, duty: float, lift: float) -> float:
	r.stride = 2.0 * s / duty
	var a := r.ph * TAU
	AnimsCore._step(p, L, r.ph, s, lift, duty)
	AnimsCore._step(p, R, fposmod(r.ph + 0.5, 1.0), s, lift, duty)
	return a

## A log over the right shoulder, the head tilted out of its way, the free arm swinging wide.
static func _carry_log(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var q := AnimsCore._haste(r)
	var s := lerpf(0.05, 0.084, q) * (lerpf(0.82, 0.88, q) if r.skirt else 1.0) * Heft.steps(r)
	AnimsCore._gait(p, r.ph * TAU, 0.0075, 0.008, 0.08, 0.06)
	var a := _tread(p, r, s, lerpf(0.56, 0.4, q), 0.027 + q * 0.008)
	p[J.LOAD_P] = Vector3(0, -cos(a * 2.0 - 1.4) * 0.005, 0)
	p[J.LOAD_R] = Vector3(sin(a * 2.0 - 1.0) * 0.03 - 0.1, 0.05, 0)
	Anim.hand(p, R, Vector3(-0.115, 0.335, 0.125), CHEST, 0.2)
	Anim.arm(p, L, -cos(a) * 0.6, 0.26, 0.1, 0.4)
	p[J.CHEST].z += 0.07
	p[J.HEAD] += Vector3(0.03, 0.06, -0.14)
	Heft.bear(p, r, 0.22)

## The pair turn towards the shared pole and pass it between shoulders.
## Both hands take the weight halfway through the turn.
static func _carry_pair(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	_carry_log(p, r, t, k)
	var side := r.cue.x   # -1 on the left shoulder, +1 on the right
	p[J.CHEST].z -= 0.07 * (1.0 - side)
	p[J.HEAD].z += 0.14 * (1.0 - side)
	Anim.arm(p, R, cos(r.ph * TAU) * 0.6, 0.26, 0.1, 0.4)
	p[J.IK_R] = Vector3.ZERO
	Anim.reach(p, R, Vector3(-0.115, 0.335, 0.125), smoothstep(-0.78, 0.0, side), CHEST, 0.2)
	Anim.reach(p, L, Vector3(0.115, 0.335, 0.125), 1.0 - smoothstep(0.0, 0.78, side), CHEST, 0.2)

## Hurrying through the rain with a leaf or an umbrella held over the head.
static func _rain_walk(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var q := AnimsCore._haste(r)
	var s := lerpf(0.06, 0.09, q) * (lerpf(0.8, 0.86, q) if r.skirt else 1.0)
	AnimsCore._gait(p, r.ph * TAU, 0.007, 0.006, 0.12, 0.16)
	var a := _tread(p, r, s, lerpf(0.52, 0.38, q), 0.036)
	var leaf: bool = r.ids[0] == "leaf_shade"
	# the fist is up beside the brow, well forward, so that the stalk it grips is plain to see
	Anim.hand(p, R, Vector3(-0.14 if leaf else -0.085, (0.435 if leaf else 0.385) + sin(a * 2.0) * 0.004, 0.125 if leaf else 0.1), CHEST, 0.35)
	p[J.ITEM_R] = Vector3((-0.1 if leaf else -0.02) + sin(t * 2.0) * 0.03, 0, -0.1 if leaf else -0.14)
	Anim.arm(p, L, -cos(a) * 0.75, 0.16, 0.12, 0.9)
	p[J.HEAD].x += 0.08

## Under the eaves: arms wrapped, a look at the sky, a palm held out to feel whether it is over yet.
static func _shelter(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 8.0
	var look := Anim.hill(c, 1.2, 1.8, 3.2, 3.9)
	var feel := Anim.hill(c, 4.4, 5.1, 6.6, 7.2)
	var sh := sin(t * 0.9)
	p[J.HIPS] = Vector3(sh * 0.009, -0.004, 0)
	p[J.HIPR] = Vector3(0, 0, sh * 0.04)
	p[J.CHEST] = Vector3(0.05 - look * 0.1 + feel * 0.05 + sin(t * 21.0) * 0.006, 0, -sh * 0.06)
	p[J.HEAD] = Vector3(0.05 - look * 0.42 - feel * 0.06, look * 0.2 + feel * -0.2, 0)
	p[J.LEG_L] = Vector3(0, 0.2, 0.1)
	p[J.LEG_R] = Vector3(0, 0.2, 0.1)
	Anim.hand(p, L, Vector3(-0.02, 0.232, 0.105), CHEST, 0.5)
	Anim.hand(p, R, Vector3(0.012, 0.212, 0.112).lerp(Vector3(-0.1, 0.25, 0.24), feel), CHEST, 0.4)
	p[J.FACE].z = look * 0.6

## The same sitting on a verandah.
static func _shelter_sit(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 8.0
	var look := Anim.hill(c, 1.2, 1.8, 3.2, 3.9)
	var feel := Anim.hill(c, 4.4, 5.1, 6.6, 7.2)
	Anim.seat(p, Anim.SIDE if r.skirt and r.female else Anim.CROSSED)
	p[J.CHEST] += Vector3(0.06 - look * 0.06 + sin(t * 1.7) * 0.01, 0, 0)
	p[J.HEAD] = Vector3(0.04 - look * 0.36 - feel * 0.05, look * 0.2 + feel * -0.2, 0)
	Anim.hand(p, L, Vector3(0.05, 0.12, 0.1), HIPS, 0.4)
	Anim.hand(p, R, Vector3(-0.05, 0.12, 0.1).lerp(Vector3(-0.09, 0.17, 0.23), feel), HIPS, 0.4)
	p[J.FACE].z = look * 0.6

## Where there is no roof: standing still under a banana leaf.
static func _leaf_wait(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	Anim.hand(p, R, Vector3(-0.13, 0.435 + sin(t * 1.3) * 0.004, 0.125), CHEST, 0.35)
	p[J.ITEM_R] = Vector3(-0.1 + sin(t * 1.7) * 0.03, 0, -0.06)
	Anim.hand(p, L, Vector3(0.02, 0.21, 0.11), CHEST, 0.4)
	p[J.HEAD] = Vector3(-0.06, sin(t * 0.43 + r.seed) * 0.2, 0)

## Reaching up to light a street lamp, then standing back to see it burn.
static func _lamp_up(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var up := Anim.hill(r.ph, 0.08, 0.3, 0.62, 0.85)
	p[J.FOOT_L] = Vector3(0.004, 0, 0.02)
	p[J.HIPS] = Vector3(0, up * 0.02, up * 0.014)
	p[J.LEG_L] = Vector3(up * 0.6, 0.15, 0.05)
	p[J.LEG_R] = Vector3(up * 0.6, 0.15, 0.05)
	p[J.CHEST] = Vector3(-0.08 * up, -0.1 * up, 0)
	p[J.HEAD] = Vector3(-0.42 * up, 0, 0.05)
	Anim.hand(p, R, Vector3(-0.1, 0.2, 0.12).lerp(Vector3(-0.05, 0.52, 0.17), up), ROOT, 0.3)
	Anim.arm(p, L, 0.15 + sin(t) * 0.04, 0.16, 0.0, 0.3)
	p[J.EXPR].x = 1.0
