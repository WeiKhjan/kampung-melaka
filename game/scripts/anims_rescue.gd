class_name AnimsRescue
extends RefCounted
## What people do when the long rain comes (see Hazard and Rescue): the neighbours' pails at a fire, the trained hands
## of the fire watch, wading, bailing and banking a door against the water, and the sampan that fetches people out.
##
##   the neighbours   pail_throw, pail_pass, pail_run, beat_fire, bail, wave_help, wade, wade_load
##   the fire watch   squirt, hook_pull, drum_alarm, command, sandbag, pole_boat, help_aboard
##
## Look at one:  --sheet="s:petani:0:pail_throw:8"

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const ROOT := Anim.ROOT
const HEAD := Anim.HEAD
const CHEST := Anim.CHEST
const NONE := Vector3(0.001, 0.001, 0.001)   # size of a prop that is not there

const WOOD := Color(0.56, 0.41, 0.26)
const CANE := Color(0.8, 0.7, 0.42)
const WATER := Color(0.62, 0.84, 0.94)
const SACK := Color(0.8, 0.7, 0.5)

static func install() -> void:
	for id: String in ["pail", "water_arc", "water_fan", "squirt", "water_jet", "tub", "thatch_hook", "wet_sack", "boat_pole", "sack", "sack_pile",
			"kentung", "drum_stick", "bundle"]:
		Anim.register_item(id, _item.bind(id), {"pail": "r", "squirt": "r", "thatch_hook": "r", "wet_sack": "r", "boat_pole": "r", "drum_stick": "r", "sack": "both",
			"bundle": "head"}.get(id, "prop"))
	Anim.register("pail_throw", {"fn": _pail_throw, "len": 2.8, "items": {"r": "pail", "prop": "water_arc", "prop2": "tub"}, "face": "focus"})
	Anim.register("pail_pass", {"fn": _pail_pass, "len": 2.4, "items": {"r": "pail"}, "face": "focus"})
	Anim.register("pail_run", {"fn": _pail_run, "len": 0.5, "stride": 0.3, "rate_max": 3.2, "pace": 1.3, "items": {"r": "pail", "l": "pail"}, "face": "focus"})
	Anim.register("beat_fire", {"fn": _beat_fire, "len": 1.3, "items": {"r": "wet_sack"}, "face": "focus"})
	Anim.register("bail", {"fn": _bail, "len": 2.2, "items": {"r": "pail", "prop": "water_fan"}, "face": "focus"})
	Anim.register("wave_help", {"fn": _wave_help, "len": 1.6, "face": "talk"})
	Anim.register("wade", {"fn": _wade, "len": 1.1, "stride": 0.16, "rate_max": 1.6, "pace": 0.45, "face": "focus"})
	Anim.register("wade_load", {"fn": _wade_load, "len": 1.1, "stride": 0.16, "rate_max": 1.6, "pace": 0.45, "items": {"head": "bundle"}, "face": "focus"})
	Anim.register("squirt", {"fn": _squirt, "len": 3.2, "items": {"r": "squirt", "prop": "water_jet", "prop2": "tub"}, "face": "focus"})
	Anim.register("hook_pull", {"fn": _hook_pull, "len": 2.6, "items": {"r": "thatch_hook"}, "face": "focus"})
	Anim.register("drum_alarm", {"fn": _drum_alarm, "len": 1.2, "items": {"r": "drum_stick", "prop": "kentung"}, "face": "talk"})
	Anim.register("command", {"fn": _command, "len": 4.0, "face": "talk"})
	Anim.register("sandbag", {"fn": _sandbag, "len": 4.4, "items": {"prop": "sack_pile"}, "face": "focus"})
	Anim.register("pole_boat", {"fn": _pole_boat, "len": 3.0, "items": {"r": "boat_pole"}, "face": "focus"})
	Anim.register("help_aboard", {"fn": _help_aboard, "len": 3.4, "face": "calm"})

# ---------- things ----------

static func _item(id: String) -> ArrayMesh:
	var b := MB.new()
	var iron := Color(0.3, 0.3, 0.33)
	match id:
		"pail":   # hung by its handle from the origin, open towards +y
			b.lathe(PackedVector2Array([Vector2(0.03, -0.12), Vector2(0.045, -0.055), Vector2(0.039, -0.055), Vector2(0.036, -0.066)]), 0, 0, 0, WOOD.lightened(0.12), MB.WOOD, 11)
			b.torus(0.04, 0.004, 0, -0.08, 0, iron, MB.IRON, 11, 3)
			b.cyl(0.037, 0.037, 0.002, 0, -0.066, 0, WATER, MB.GLAZE, 11)
			b.tube(PackedVector3Array([Vector3(-0.043, -0.06, 0), Vector3(-0.03, -0.016, 0), Vector3(0, 0, 0), Vector3(0.03, -0.016, 0), Vector3(0.043, -0.06, 0)]), 0.0045, CANE, MB.ROPE, 5)
		"water_arc":   # a pailful in the air: thick where it leaves the pail (origin), breaking up along +z
			for k in 6:
				var u := k / 5.0
				b.sph(lerpf(0.034, 0.014, u), sin(u * 5.0) * 0.012, sin(u * PI) * 0.03, u * 0.2, WATER.lerp(Color.WHITE, u * 0.5), MB.GLAZE, Vector3(1.0, 0.75, 1.5), 6, 4)
		"water_fan":   # water flung out of a pail sideways: a low sheet along +z
			for k in 5:
				var u := k / 4.0
				b.sph(lerpf(0.03, 0.012, u), (k % 2 - 0.5) * 0.03 * u, 0.012, u * 0.16, WATER.lerp(Color.WHITE, u * 0.5), MB.GLAZE, Vector3(1.6, 0.5, 1.4), 6, 4)
		"squirt":   # a bamboo squirt: plunger handle at the origin, barrel and nozzle along +y
			b.cyl(0.006, 0.006, 0.1, 0, -0.01, 0, WOOD, MB.WOOD, 5)
			b.cyl(0.016, 0.016, 0.014, 0, -0.02, 0, WOOD.darkened(0.2), MB.WOOD, 7)
			b.cyl(0.021, 0.019, 0.27, 0, 0.08, 0, CANE, MB.WOOD, 8)
			for y: float in [0.08, 0.17, 0.26, 0.345]:
				b.torus(0.021, 0.003, 0, y, 0, CANE.darkened(0.25), MB.ROPE, 8, 3)
			b.cyl(0.011, 0.006, 0.05, 0, 0.35, 0, iron, MB.IRON, 6)
		"water_jet":   # the squirt's stream: leaves the origin along +z, rises and falls
			var pts := PackedVector3Array()
			for k in 9:
				var u := k / 8.0
				pts.append(Vector3(0, u * 0.36 - u * u * 0.3, u * 0.5))
			b.tube(pts, 0.008, WATER, MB.GLAZE, 5, 0.02)
			for k in 4:
				b.sph(0.016, (k % 2 - 0.5) * 0.04, 0.05 - k * 0.012, 0.5 + k * 0.03, Color(0.86, 0.94, 0.98), MB.GLAZE, Vector3(1, 0.8, 1), 5, 3)
		"tub":   # a wooden tub of water on the ground
			b.lathe(PackedVector2Array([Vector2(0.07, 0), Vector2(0.086, 0.085), Vector2(0.078, 0.085), Vector2(0.066, 0.02)]), 0, 0, 0, WOOD, MB.WOOD, 12)
			b.torus(0.08, 0.005, 0, 0.03, 0, iron, MB.IRON, 12, 3)
			b.torus(0.086, 0.005, 0, 0.07, 0, iron, MB.IRON, 12, 3)
			b.cyl(0.078, 0.078, 0.002, 0, 0.07, 0, WATER, MB.GLAZE, 12)
		"thatch_hook":   # a long pole with an iron hook, to pull burning thatch off a roof
			b.cyl(0.0085, 0.007, 0.86, 0, -0.16, 0, CANE.darkened(0.1), MB.WOOD, 6)
			b.tube(PackedVector3Array([Vector3(0, 0.69, 0), Vector3(0, 0.73, 0.012), Vector3(0, 0.735, 0.045), Vector3(0, 0.7, 0.06), Vector3(0, 0.665, 0.052)]), 0.006, iron, MB.IRON, 5)
		"wet_sack":   # a soaked sack held by one end, hanging along +y when swung
			b.box(0.085, 0.24, 0.014, 0, 0.02, 0, SACK.darkened(0.35), MB.WEAVE)
			b.box(0.07, 0.03, 0.02, 0, 0.0, 0, SACK.darkened(0.45), MB.WEAVE)
		"boat_pole":   # the punt pole: held a third of the way down
			b.cyl(0.0095, 0.008, 1.15, 0, -0.78, 0, CANE.darkened(0.12), MB.WOOD, 6)
		"sack":
			b.sph(0.06, 0, 0, 0, SACK, MB.WEAVE, Vector3(1.25, 0.62, 0.85), 8, 5)
			b.sph(0.016, 0.07, 0.012, 0, SACK.darkened(0.15), MB.WEAVE, Vector3(1, 1, 1), 5, 3)
		"sack_pile":   # a low wall of sacks across a doorway, seen from its long side
			for row in 2:
				for k in 3 - row:
					b.sph(0.058, (k - (2 - row) * 0.5) * 0.118, 0.03 + row * 0.058, 0, SACK.darkened(0.06 * ((k + row) % 2)), MB.WEAVE, Vector3(1.2, 0.6, 0.9), 8, 5)
		"kentung":   # the slit drum on its post: a hollowed log hung by a cord, the slit towards -z
			b.cyl(0.014, 0.012, 0.47, 0, 0, 0.07, WOOD.darkened(0.25), MB.WOOD, 6)
			b.box(0.02, 0.02, 0.12, 0, 0.46, 0.02, WOOD.darkened(0.25), MB.WOOD)
			b.box(0.004, 0.06, 0.004, 0, 0.4, -0.03, CANE, MB.BAMBOO)
			b.cyl(0.04, 0.034, 0.2, 0, 0.2, -0.03, WOOD, MB.WOOD, 9)
			b.box(0.008, 0.14, 0.012, 0, 0.23, -0.068, Color(0.1, 0.07, 0.05))
		"drum_stick":
			b.cyl(0.006, 0.008, 0.15, 0, -0.02, 0, WOOD.lightened(0.1), MB.WOOD, 5)
		"bundle":   # what was saved from the house, tied up in a cloth and carried on the head
			b.sph(0.062, 0, 0.03, 0, Color(0.72, 0.3, 0.26), MB.WEAVE, Vector3(1.15, 0.72, 1.0), 8, 5)
			b.sph(0.02, 0, 0.078, 0, Color(0.6, 0.24, 0.2), MB.WEAVE, Vector3(1, 0.8, 1), 5, 3)
			Heft.ends(b, Color(0.72, 0.3, 0.26), MB.WEAVE)
	b.pattern(0, 2.0)   # (small in the hand: the grain is as fine)
	return b.build()

static func _mix(a: Vector3, b: Vector3, w: float) -> Vector3:
	return Quaternion.from_euler(a).slerp(Quaternion.from_euler(b), clampf(w, 0.0, 1.0)).get_euler()

static func _stance(p: PackedVector3Array, r: Anim.Rig, wide: float, ahead: float) -> void:
	var s := 0.7 if r.skirt else 1.0
	p[J.FOOT_L] = Vector3(wide * s, 0, ahead * s)
	p[J.FOOT_R] = Vector3(-wide * s, 0, -ahead * s)
	p[J.LEG_L] = Vector3(0, 0.22, 0.12 * s)
	p[J.LEG_R] = Vector3(0, 0.3, 0.12 * s)

# ---------- the neighbours ----------

## A pailful at the roof: dipped in the tub at the right foot, swung back, heaved up and forward with the whole body.
static func _pail_throw(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var q := r.ph
	var dip := Anim.hill(q, 0.0, 0.1, 0.16, 0.26)        # down into the tub
	var back := Anim.hill(q, 0.24, 0.36, 0.4, 0.47)      # swung back past the hip
	var heave := Anim.seg(q, 0.4, 0.5)
	var hold := Anim.hill(q, 0.4, 0.5, 0.66, 0.82)       # arms out after it
	var fly := Anim.seg(q, 0.45, 0.7)                    # the water on its way
	_stance(p, r, 0.03, 0.035)
	p[J.FOOT_L].z += hold * 0.02
	p[J.HIPS] = Vector3(-dip * 0.012 - back * 0.01, -0.01 - dip * 0.05 - back * 0.012 + hold * 0.004, -back * 0.02 + hold * 0.03)
	p[J.HIPR] = Vector3(0.05 + dip * 0.25, -back * 0.3 + hold * 0.18, 0)
	p[J.CHEST] = Vector3(0.08 + dip * 0.5 + back * 0.12 - hold * 0.3, -dip * 0.3 - back * 0.55 + hold * 0.25, 0)
	p[J.HEAD] = Vector3(0.05 + dip * 0.1 - hold * 0.32, dip * 0.2 + back * 0.4 - hold * 0.1, 0)
	var at := Vector3(-0.1, 0.17, 0.08)
	at = at.lerp(Vector3(-0.13, 0.085, 0.13), dip).lerp(Vector3(-0.15, 0.15, -0.07), back).lerp(Vector3(-0.04, 0.47, 0.27), hold)
	Anim.hand(p, R, at, ROOT, 0.35)
	Anim.hand(p, L, at + Vector3(0.075, -0.045 - hold * 0.02, 0.02), ROOT, 0.35)
	# mouth up in the tub and on the way back, thrown forward at the roof
	p[J.ITEM_R] = _mix(_mix(Vector3(0.15, 0, 0), Vector3(-0.5, 0, 0), back), Vector3(1.9, 0, 0), hold)
	p[J.PROP2_P] = Vector3(-0.15, 0, 0.14)
	if fly > 0.0 and fly < 1.0:
		p[J.PROP_P] = Vector3(-0.04, 0.5 + fly * 0.22 - fly * fly * 0.1, 0.34 + fly * 0.42)
		p[J.PROP_R] = Vector3(-0.75 + fly * 0.9, 0, 0)
		p[J.PROP_S] = Vector3.ONE * (0.7 + fly * 1.3) * minf(1.0, (1.0 - fly) * 4.0)
	else:
		p[J.PROP_S] = NONE
	p[J.FACE] = Vector3(0, heave * (1.0 - fly) * 0.7, 0.3)

## One of a chain: a full pail taken from the neighbour on the left, swung across and handed on to the right.
static func _pail_pass(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var q := r.ph
	var take := Anim.hill(q, 0.0, 0.14, 0.2, 0.42)       # arms out to the left
	var give := Anim.hill(q, 0.36, 0.58, 0.66, 0.84)     # arms out to the right
	var has := q > 0.15 and q < 0.68
	r.show("r", "pail" if has else "")
	_stance(p, r, 0.045, 0.0)
	var lean := take - give
	p[J.HIPS] = Vector3(lean * 0.022, -0.012 - (take + give) * 0.006, 0)
	p[J.HIPR] = Vector3(0.04, lean * 0.25, 0)
	p[J.CHEST] = Vector3(0.1, lean * 0.55, lean * -0.08)
	p[J.HEAD] = Vector3(0.03, lean * 0.5, 0)
	var mid := Vector3(0.0, 0.2, 0.15)
	var at := mid.lerp(Vector3(0.2, 0.2, 0.06), take).lerp(Vector3(-0.2, 0.2, 0.06), give)
	at.y -= 0.02 if has else 0.0   # the weight of it
	Anim.hand(p, R, at + Vector3(-0.02, 0, 0), ROOT, 0.5)
	Anim.hand(p, L, at + Vector3(0.03, 0.0, 0), ROOT, 0.5)
	p[J.ITEM_R] = Vector3(0, 0, lean * 0.3)

## Running with a pail in each hand: short quick steps, stiff arms, the pails swinging and slopping.
static func _pail_run(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var s := 0.075 * (0.84 if r.skirt else 1.0)
	var duty := 0.42
	r.stride = 2.0 * s / duty
	var a := r.ph * TAU
	AnimsCore._gait(p, a, 0.011, 0.007, 0.07, 0.2)
	AnimsCore._step(p, L, r.ph, s, 0.04, duty, 0.006)
	AnimsCore._step(p, R, fposmod(r.ph + 0.5, 1.0), s, 0.04, duty, 0.006)
	var b := cos(a * 2.0 - 0.9) * 0.008
	Anim.hand(p, L, Vector3(0.135, 0.17 + b, 0.03 + sin(a) * 0.012), CHEST, 0.1)
	Anim.hand(p, R, Vector3(-0.135, 0.17 + b, 0.03 - sin(a) * 0.012), CHEST, 0.1)
	p[J.ITEM_L] = Vector3(sin(a + 0.6) * 0.16, 0, 0.1)
	p[J.ITEM_R] = Vector3(-sin(a + 0.6) * 0.16, 0, -0.1)
	p[J.HEAD].x -= 0.12

## Beating out sparks with a soaked sack: up over the shoulder, down hard, again.
static func _beat_fire(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var q := r.ph
	var up := Anim.hill(q, 0.0, 0.36, 0.44, 0.58)
	var hit := Anim.hill(q, 0.5, 0.6, 0.7, 0.95)
	_stance(p, r, 0.03, 0.03)
	p[J.HIPS] = Vector3(0, -0.012 - hit * 0.03 + up * 0.006, hit * 0.012)
	p[J.CHEST] = Vector3(0.12 - up * 0.3 + hit * 0.42, -up * 0.2, 0)
	p[J.HEAD] = Vector3(0.1 - hit * 0.15, 0, 0)
	var grip := Vector3(-0.03, 0.26, 0.12).lerp(Vector3(-0.07, 0.47, 0.0), up).lerp(Vector3(-0.01, 0.15, 0.2), hit)
	var turn := _mix(_mix(Vector3(0.6, 0, 0), Vector3(-0.7, 0, 0.2), up), Vector3(2.2, 0, 0), hit)
	Anim.tool(p, grip, turn, 0.035, ROOT, 0.35)
	p[J.FACE] = Vector3(hit * 0.3, 0.1, -0.2)

## Bailing: a pail scooped through the water at the feet and flung out to the right.
static func _bail(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var q := r.ph
	var scoop := Anim.hill(q, 0.0, 0.22, 0.3, 0.46)
	var fling := Anim.hill(q, 0.4, 0.54, 0.62, 0.9)
	var fly := Anim.seg(q, 0.5, 0.74)
	_stance(p, r, 0.045, 0.01)
	p[J.HIPS] = Vector3(scoop * 0.012 - fling * 0.012, -0.025 - scoop * 0.04 + fling * 0.012, 0)
	p[J.HIPR] = Vector3(0.08 + scoop * 0.16, scoop * 0.25 - fling * 0.3, 0)
	p[J.CHEST] = Vector3(0.16 + scoop * 0.26 - fling * 0.16, scoop * 0.35 - fling * 0.6, 0)
	p[J.HEAD] = Vector3(0.1 - fling * 0.1, scoop * 0.2 - fling * 0.3, 0)
	var at := Vector3(-0.02, 0.17, 0.16).lerp(Vector3(0.07, 0.075, 0.185), scoop).lerp(Vector3(-0.19, 0.27, 0.07), fling)
	Anim.hand(p, R, at, ROOT, 0.4)
	Anim.hand(p, L, at + Vector3(0.07, -0.04, 0.0), ROOT, 0.4)
	p[J.ITEM_R] = _mix(_mix(Vector3(0.2, 0, 0), Vector3(0.9, 0, 0.9), scoop), Vector3(0.3, 0, 2.0), fling)
	if fly > 0.0 and fly < 1.0:
		p[J.PROP_P] = Vector3(-0.24 - fly * 0.3, 0.27 + fly * 0.06 - fly * fly * 0.22, 0.07)
		p[J.PROP_R] = Vector3(0, -PI * 0.5, 0)
		p[J.PROP_S] = Vector3.ONE * (0.8 + fly) * minf(1.0, (1.0 - fly) * 4.0)
	else:
		p[J.PROP_S] = NONE

## On the doorstep with the water all round: both arms waved high for the boat.
static func _wave_help(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var a := r.ph * TAU
	var s := sin(a)
	var hop := maxf(0.0, sin(a * 2.0)) * 0.012
	p[J.FOOT_L] = Vector3(0.012, hop * 0.5, 0)
	p[J.FOOT_R] = Vector3(-0.012, hop * 0.5, 0)
	p[J.HIPS] = Vector3(s * 0.008, hop - 0.004, 0)
	p[J.CHEST] = Vector3(-0.1, 0, s * 0.12)
	p[J.HEAD] = Vector3(-0.2, sin(t * 0.7) * 0.25, s * 0.06)
	Anim.hand(p, L, Vector3(0.12 + s * 0.09, 0.6, 0.03), CHEST, 0.6)
	Anim.hand(p, R, Vector3(-0.12 + s * 0.09, 0.6, 0.03), CHEST, 0.6)
	p[J.HND_L].x = s * 0.5
	p[J.HND_R].x = s * 0.5
	p[J.FACE] = Vector3(0, 0.45 + 0.3 * maxf(0.0, s), 0.7)
	p[J.EXPR].x = 5.0

static func _wade_legs(p: PackedVector3Array, r: Anim.Rig) -> float:
	var s := 0.04 * (0.85 if r.skirt else 1.0)
	var duty := 0.6
	r.stride = 2.0 * s / duty
	var a := r.ph * TAU
	AnimsCore._gait(p, a, 0.006, 0.014, 0.1, 0.1)
	AnimsCore._step(p, L, r.ph, s, 0.075, duty, 0.012)   # each foot pulled high out of the water
	AnimsCore._step(p, R, fposmod(r.ph + 0.5, 1.0), s, 0.075, duty, 0.012)
	return a

## Through knee-deep water: slow, high steps, the arms out for balance, one hand holding the sarong up.
static func _wade(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var a := _wade_legs(p, r)
	var s := sin(a)
	Anim.hand(p, R, Vector3(-0.19, 0.22 + s * 0.02, 0.05), CHEST, 0.7)
	if r.skirt:
		Anim.hand(p, L, Vector3(0.1, 0.165, 0.075), CHEST, 0.5)
	else:
		Anim.hand(p, L, Vector3(0.19, 0.22 - s * 0.02, 0.05), CHEST, 0.7)
	p[J.HEAD].x += 0.16

## The same with the family's bundle on the head and a hand up to steady it.
static func _wade_load(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var a := _wade_legs(p, r)
	p[J.CHEST].z *= 0.4
	p[J.HEAD] = Vector3(0.02, 0, 0)
	Heft.at_cloth(p, r, R)
	Anim.hand(p, L, Vector3(0.17, 0.2 + sin(a) * 0.02, 0.05), CHEST, 0.6)
	p[J.LOAD_P] = Vector3(0, cos(a * 2.0) * 0.003, 0)

# ---------- the fire watch ----------

## The bamboo squirt: nozzle into the tub, the plunger drawn, up at the roof and pushed home.
static func _squirt(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var q := r.ph
	var dip := Anim.hill(q, 0.0, 0.1, 0.3, 0.4)
	var draw := Anim.hill(q, 0.1, 0.28, 0.52, 0.8)       # plunger out
	var aim := Anim.hill(q, 0.36, 0.48, 0.84, 0.96)
	var push := Anim.seg(q, 0.52, 0.8)
	_stance(p, r, 0.04, 0.035)
	p[J.HIPS] = Vector3(0, -0.012 - dip * 0.045 + aim * 0.004, -aim * 0.012 + push * aim * 0.012)
	p[J.HIPR] = Vector3(0.05 + dip * 0.2, 0, 0)
	p[J.CHEST] = Vector3(0.1 + dip * 0.5 - aim * 0.28, -0.12, 0)
	p[J.HEAD] = Vector3(0.05 + dip * 0.15 - aim * 0.3, 0.1, 0)
	# the right hand has the plunger, the left one the barrel
	var grip := Vector3(-0.05, 0.2, 0.06).lerp(Vector3(-0.04, 0.2 + draw * 0.03, 0.07 - draw * 0.03), dip).lerp(Vector3(-0.045, 0.25 - draw * 0.04, 0.03 - draw * 0.05), aim)
	var turn := _mix(_mix(Vector3(1.2, 0, 0), Vector3(2.5, 0, 0), dip), Vector3(0.82, 0, 0), aim)
	Anim.tool(p, grip, turn, 0.13 + draw * 0.07, ROOT, 0.4)
	p[J.PROP2_P] = Vector3(-0.04, 0, 0.27)
	if aim > 0.9 and push > 0.02 and push < 0.98:
		var tip := grip + Quaternion.from_euler(turn) * Vector3(0, 0.4, 0)
		p[J.PROP_P] = tip
		p[J.PROP_R] = Vector3(-0.3, 0, 0)
		p[J.PROP_S] = Vector3(1.0, 1.0, 0.6 + push * 0.9)
	else:
		p[J.PROP_S] = NONE
	p[J.FACE] = Vector3(0.2 * aim, 0, -0.3)

## The thatch hook: up into the burning eaves, caught, and hauled down with the whole weight, twice.
static func _hook_pull(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var q := r.ph
	var up := Anim.hill(q, 0.0, 0.22, 0.86, 1.0)
	var pull := Anim.bump(q, 0.3, 0.55) + Anim.bump(q, 0.58, 0.86)
	_stance(p, r, 0.035, 0.045)
	p[J.HIPS] = Vector3(0, -0.012 - pull * 0.055, -pull * 0.045)
	p[J.HIPR] = Vector3(0.02 - pull * 0.1, 0, 0)
	p[J.CHEST] = Vector3(0.1 - up * 0.3 + pull * 0.3, 0, 0)
	p[J.HEAD] = Vector3(-up * 0.4 + pull * 0.12, 0, 0)
	var grip := Vector3(-0.03, 0.2, 0.1).lerp(Vector3(-0.025, 0.34, 0.15), up) + Vector3(0, -0.15, -0.1) * pull
	var turn := _mix(Vector3(0.9, 0, 0), Vector3(0.45 + pull * 0.35, 0, 0), up)
	Anim.tool(p, grip, turn, 0.13, ROOT, 0.4)
	p[J.FACE] = Vector3(pull * 0.5, pull * 0.25, -0.4)

## The alarm: the slit drum beaten fast, the other hand at the mouth to shout between the beats.
static func _drum_alarm(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var q := r.ph
	var beat := absf(sin(q * TAU * 2.0))
	var call := Anim.hill(fposmod(t * 0.25, 1.0), 0.5, 0.58, 0.9, 0.98)
	_stance(p, r, 0.025, 0.02)
	p[J.HIPS] = Vector3(0, -0.008 - (1.0 - beat) * 0.006, 0)
	p[J.CHEST] = Vector3(0.06 - call * 0.14, -0.1 + call * 0.3, 0)
	p[J.HEAD] = Vector3(-call * 0.2, call * 0.5, 0)
	Anim.hand(p, R, Vector3(-0.05, 0.24 + beat * 0.07, 0.11 - beat * 0.03), ROOT, 0.5)
	p[J.ITEM_R] = Vector3(1.75 - beat * 1.0, 0, 0.25)
	Anim.reach(p, L, Vector3(0.06, 0.375, 0.15), call, HEAD, 0.5)
	p[J.PROP_P] = Vector3(-0.02, 0, 0.26)
	p[J.FACE] = Vector3(0, call * 0.8, 0.5)
	p[J.EXPR].x = 5.0 if call > 0.5 else 0.0

## The captain of the fire watch: there with one arm, come on with the other, and a shout through both hands.
static func _command(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var q := r.ph
	var there := Anim.hill(q, 0.02, 0.12, 0.3, 0.4)
	var come := Anim.hill(q, 0.36, 0.44, 0.62, 0.7)
	var shout := Anim.hill(q, 0.68, 0.76, 0.92, 1.0)
	_stance(p, r, 0.04, 0.02)
	p[J.HIPS] = Vector3(0, -0.006, there * 0.01)
	p[J.CHEST] = Vector3(-0.05 - there * 0.12 + shout * 0.1, there * -0.25 + come * 0.45, 0)
	p[J.HEAD] = Vector3(-there * 0.3 - 0.05, there * -0.1 + come * 0.55, 0)
	Anim.reach(p, R, Vector3(-0.1, 0.5, 0.2), there, CHEST, 0.2)
	var beck := sin(q * TAU * 5.0) * come
	Anim.reach(p, L, Vector3(0.2 - beck * 0.05, 0.3 + beck * 0.04, 0.1 + beck * 0.05), come, CHEST, 0.5)
	if shout > 0.0:
		Anim.reach(p, BOTH, Vector3(0.05, 0.375, 0.165), shout, HEAD, 0.55)
	if there + come + shout < 0.05:   # fists on the hips in between
		Anim.hand(p, BOTH, Vector3(0.1, 0.2, 0.02), CHEST, 0.9)
	p[J.FACE] = Vector3(0, 0.25 + shout * 0.6 + 0.2 * sin(t * 9.0) * (there + come), 0.4)
	p[J.EXPR].x = 5.0 if shout > 0.5 else 0.0

## Banking a doorway: a sack up from the heap on the left, carried across, set on the wall in front and trodden down.
static func _sandbag(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var q := r.ph
	var pick := Anim.hill(q, 0.0, 0.12, 0.18, 0.3)       # down to the heap
	var carry := Anim.hill(q, 0.14, 0.3, 0.52, 0.6)
	var set := Anim.hill(q, 0.46, 0.58, 0.66, 0.78)      # down onto the wall
	var pat := Anim.bump(q, 0.7, 0.8) + Anim.bump(q, 0.8, 0.9)
	r.show("both", "sack" if q > 0.14 and q < 0.62 else "")
	_stance(p, r, 0.04, 0.01)
	var low := maxf(pick, set * 0.7)
	p[J.HIPS] = Vector3(pick * 0.02, -0.012 - low * 0.06, set * 0.012)
	p[J.HIPR] = Vector3(0.05 + low * 0.14, pick * 0.35, 0)
	p[J.CHEST] = Vector3(0.1 + low * 0.3 + pat * 0.12, pick * 0.5, 0)
	p[J.HEAD] = Vector3(0.1 + low * 0.1, pick * 0.3, 0)
	var at := Vector3(0.0, 0.2, 0.13).lerp(Vector3(0.14, 0.09, 0.11), pick).lerp(Vector3(0.0, 0.14 - pat * 0.03, 0.2), maxf(set, minf(1.0, pat)))
	Anim.hand(p, L, at + Vector3(0.07, 0, 0), ROOT, 0.5)
	Anim.hand(p, R, at + Vector3(-0.07, 0, 0.012), ROOT, 0.5)
	p[J.LOAD_P] = Vector3(0, -0.006, 0.01)
	p[J.PROP_P] = Vector3(0, 0, 0.3)
	p[J.PROP_S] = Vector3.ONE

## Punting the sampan: the pole set ahead on the right, leaned on and walked back past the hip, lifted and swung forward.
static func _pole_boat(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var q := r.ph
	var push := Anim.seg(q, 0.12, 0.62)                  # the pole going back
	var lift := Anim.hill(q, 0.62, 0.76, 0.9, 1.0)       # out of the water and forward again
	var u := push * (1.0 - Anim.seg(q, 0.7, 0.98))
	_stance(p, r, 0.045, 0.035)
	p[J.HIPS] = Vector3(-0.012, -0.014 - u * 0.02, 0.02 - u * 0.045)
	p[J.HIPR] = Vector3(0.06, -0.2 - u * 0.2, 0)
	p[J.CHEST] = Vector3(0.16 + u * 0.22, -0.25 - u * 0.25, 0)
	p[J.HEAD] = Vector3(-0.1 - u * 0.1, 0.3 + u * 0.2, 0)
	var grip := Vector3(-0.13, 0.27, 0.17).lerp(Vector3(-0.14, 0.24, -0.06), u) + Vector3(0, 0.07, 0) * lift
	var turn := _mix(Vector3(0.36, 0, -0.1), Vector3(-0.5, 0, -0.1), u)
	turn = _mix(turn, Vector3(0.9, 0, -0.1), lift * 0.6)
	Anim.tool(p, grip, turn, 0.15, ROOT, 0.5)

## On the boat: bent down over the side with both hands out, a grip, and somebody is pulled aboard.
static func _help_aboard(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var q := r.ph
	var down := Anim.hill(q, 0.05, 0.3, 0.5, 0.75)
	var pull := Anim.hill(q, 0.5, 0.7, 0.8, 0.95)
	_stance(p, r, 0.045, 0.02)
	p[J.HIPS] = Vector3(0, -0.012 - down * 0.055 + pull * 0.01, down * 0.02 - pull * 0.035)
	p[J.HIPR] = Vector3(0.05 + down * 0.14, 0, 0)
	p[J.CHEST] = Vector3(0.1 + down * 0.32 - pull * 0.25, 0, 0)
	p[J.HEAD] = Vector3(-down * 0.1, sin(q * TAU) * 0.1, 0)
	var at := Vector3(0.07, 0.21, 0.12).lerp(Vector3(0.06, 0.12, 0.24), down).lerp(Vector3(0.07, 0.25, 0.1), pull)
	Anim.hand(p, BOTH, at, ROOT, 0.5)
	p[J.FACE] = Vector3(0, 0.15, 0.5)
	p[J.EXPR] = Vector3(1, 0, 0)
