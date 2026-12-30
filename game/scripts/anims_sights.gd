class_name AnimsSights
extends RefCounted
## What visitors do at the sights of a place (scripts/tours.gd), and what the guide of the Visitors' Lodge does.
## Same rules as the other anims_*.gd files (see anim.gd).
##   at a sight       sketch, look_far, mist_wipe, sniff_recoil, lay_flowers, hug_trunk, hush, toss_up, coconut_sip
##   high up          ladder_climb, rope_walk
##   the guide        guide_tell, guide_walk
##   resting          picnic, fire_story, firefly_catch

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const ROOT := Anim.ROOT
const HEAD := Anim.HEAD
const HIPS := Anim.HIPS
const CHEST := Anim.CHEST

static func install() -> void:
	Anim.register_item("easel", _item.bind("easel"), "prop")
	Anim.register_item("posy", _item.bind("posy"), "r")
	Anim.register_item("guide_flag", _item.bind("guide_flag"), "l")
	Anim.register_item("tour_raft", _item.bind("tour_raft"), "prop")
	Anim.register_item("picnic_mat", _item.bind("picnic_mat"), "prop")
	Anim.register_item("camp_fire", _item.bind("camp_fire"), "prop")
	Anim.register("sketch", {"fn": _sketch, "len": 9.0, "items": {"prop": "easel"}, "face": "focus"})
	Anim.register("look_far", {"fn": _look_far, "len": 7.0, "face": "happy"})
	Anim.register("mist_wipe", {"fn": _mist_wipe, "len": 6.0, "face": "happy"})
	Anim.register("sniff_recoil", {"fn": _sniff_recoil, "len": 7.0, "seated": true, "face": "focus"})
	Anim.register("lay_flowers", {"fn": _lay_flowers, "len": 8.0, "seated": true, "items": {"r": "posy"}, "face": "calm"})
	Anim.register("hug_trunk", {"fn": _hug_trunk, "len": 6.0, "face": "happy"})
	Anim.register("hush", {"fn": _hush, "len": 7.0, "face": "focus"})
	Anim.register("coconut_sip", {"fn": _coconut_sip, "len": 6.0, "items": {"both": "coconut"}, "face": "happy"})
	Anim.register("toss_up", {"fn": _toss_up, "len": 4.0, "face": "happy"})
	Anim.register("ladder_climb", {"fn": _ladder_climb, "len": 1.3, "face": "focus", "blend": 0.3})
	Anim.register("rope_walk", {"fn": _rope_walk, "len": 1.5, "stride": 0.16, "rate_max": 1.4, "pace": 0.3, "face": "focus", "blend": 0.3})
	Anim.register("guide_tell", {"fn": _guide_tell, "len": 9.0, "items": {"l": "guide_flag"}, "face": "talk"})
	Anim.register("guide_walk", {"fn": _guide_walk, "len": 1.1, "stride": 0.24, "rate_max": 1.8, "pace": 0.4, "items": {"l": "guide_flag"}, "face": "happy"})
	Anim.register("picnic", {"fn": _picnic, "len": 6.0, "seated": true, "items": {"prop": "picnic_mat"}, "face": "happy"})
	Anim.register("fire_story", {"fn": _fire_story, "len": 8.0, "seated": true, "items": {"prop": "camp_fire"}, "face": "talk"})
	Anim.register("firefly_catch", {"fn": _firefly_catch, "len": 7.0, "face": "happy"})

static func _item(id: String) -> ArrayMesh:
	var b := MB.new()
	var wood := Color(0.5, 0.33, 0.19)
	var cane := Color(0.82, 0.68, 0.4)
	match id:
		"easel":   # three legs and a board with a half-done picture on it, in front of whoever stands at it
			for e: Array in [[-0.07, 0.24, 0.0], [0.07, 0.24, 0.0], [0.0, 0.34, -0.3]]:
				b.tube(PackedVector3Array([Vector3(e[0], 0.0, e[1]), Vector3(e[0] * 0.25, 0.36, 0.2)]), 0.006, wood, MB.WOOD, 4, -1.0, 0.3, false)
			b.box(0.17, 0.008, 0.012, 0, 0.2, 0.205, wood.darkened(0.2), MB.WOOD, Vector3(-0.22, 0, 0))
			b.box(0.16, 0.13, 0.006, 0, 0.27, 0.2, Color(0.95, 0.92, 0.84), MB.COTTON, Vector3(-0.22, 0, 0))
			# what is on the paper so far: a wash of green, a streak of blue, a dab of ochre
			b.box(0.1, 0.035, 0.002, -0.015, 0.245, 0.195, Color(0.4, 0.6, 0.36), MB.COTTON, Vector3(-0.22, 0, 0))
			b.box(0.07, 0.03, 0.002, 0.03, 0.29, 0.186, Color(0.5, 0.7, 0.82), MB.COTTON, Vector3(-0.22, 0, 0))
			b.box(0.03, 0.02, 0.002, -0.04, 0.3, 0.184, Color(0.8, 0.62, 0.3), MB.COTTON, Vector3(-0.22, 0, 0))
		"posy":   # a handful of flowers, heads up
			for k in 5:
				var a := TAU * k / 5.0
				b.cyl(0.002, 0.002, 0.07, cos(a) * 0.006, 0.0, sin(a) * 0.006, Color(0.34, 0.56, 0.28), MB.COL, 3)
				b.sph(0.012, cos(a) * 0.016, 0.075, sin(a) * 0.016, [Color(0.95, 0.9, 0.86), Color(0.92, 0.5, 0.56), Color(0.96, 0.8, 0.32)][k % 3], MB.COL, Vector3(1, 0.7, 1), 6, 3)
		"guide_flag":   # the guide's staff: a little pennant of the lodge's colours and a tassel
			b.cyl(0.004, 0.005, 0.34, 0, -0.04, 0, wood, MB.WOOD, 5)
			b.box(0.11, 0.06, 0.004, 0.058, 0.26, 0, Color(0.82, 0.65, 0.16), MB.COTTON)
			b.box(0.11, 0.02, 0.005, 0.058, 0.28, 0, Color(0.72, 0.25, 0.17), MB.COTTON)
			b.sph(0.009, 0, 0.305, 0, Color(0.72, 0.25, 0.17), MB.WOOD, Vector3.ONE, 6, 3)
		"tour_raft":   # a raft of lashed bamboo under whoever poles it
			for k in 9:
				b.cyl(0.026, 0.03, 0.92, -0.2 + k * 0.05, -0.03, -0.46, cane.darkened(0.07 * (k % 3)), MB.BAMBOO, 6, Vector3(PI * 0.5, 0, 0))
			for sz: float in [-0.32, 0.0, 0.32]:
				b.cyl(0.014, 0.014, 0.5, 0.25, 0.0, sz, cane.darkened(0.25), MB.BAMBOO, 5, Vector3(0, 0, PI * 0.5))
			b.box(0.22, 0.012, 0.2, 0, 0.012, -0.24, Color(0.8, 0.7, 0.42), MB.WEAVE)
		"picnic_mat":   # a mat with the meal on it: banana leaves, a fish, rice in a basket, cups
			b.box(0.36, 0.006, 0.34, 0, 0, 0.21, Color(0.8, 0.7, 0.42), MB.WEAVE)
			b.box(0.36, 0.007, 0.03, 0, 0, 0.07, Color(0.72, 0.3, 0.24), MB.WEAVE)
			b.box(0.36, 0.007, 0.03, 0, 0, 0.35, Color(0.72, 0.3, 0.24), MB.WEAVE)
			b.box(0.12, 0.004, 0.08, -0.05, 0.008, 0.2, Color(0.3, 0.55, 0.26), MB.COL, Vector3(0, 0.3, 0))
			b.sph(0.03, -0.05, 0.016, 0.2, Color(0.78, 0.5, 0.26), MB.COL, Vector3(1.5, 0.35, 0.6), 7, 3)
			b.lathe(PackedVector2Array([Vector2(0.022, 0), Vector2(0.034, 0.03), Vector2(0.0, 0.03)]), 0.08, 0.006, 0.26, cane, MB.WEAVE, 8)
			b.sph(0.028, 0.08, 0.034, 0.26, Color(0.97, 0.96, 0.9), MB.COL, Vector3(1, 0.45, 1), 7, 3)
			for sx: float in [-0.11, 0.02]:
				b.cyl(0.011, 0.009, 0.022, sx, 0.006, 0.3, Color(0.86, 0.82, 0.72), MB.CLAY, 6)
		"camp_fire":   # a small fire of driftwood in a ring of stones, in front of whoever sits at it
			for k in 6:
				var a := TAU * k / 6.0
				b.sph(0.022, cos(a) * 0.07, 0.008, 0.3 + sin(a) * 0.07, Color(0.5, 0.48, 0.44).darkened(0.1 * (k % 2)), MB.STONE, Vector3(1, 0.7, 1), 6, 3)
			for k in 3:
				b.cyl(0.008, 0.01, 0.12, 0, 0.012, 0.3, wood.darkened(0.3), MB.WOOD, 4, Vector3(PI * 0.5 - 0.2, k * 2.1, 0))
			b.cyl(0.0, 0.03, 0.09, 0, 0.02, 0.3, Color(1.0, 0.62, 0.2), MB.GLOW, 6)
			b.cyl(0.0, 0.016, 0.06, 0.012, 0.02, 0.292, Color(1.0, 0.86, 0.5), MB.GLOW, 5)
	b.pattern(0, 2.0)   # (small in the hand: the grain is as fine)
	return b.build()

static func _breathe(p: PackedVector3Array, t: float) -> void:
	var sh := sin(t * 0.8)
	p[J.HIPS] = Vector3(sh * 0.006, -0.004, 0)
	p[J.HIPR] = Vector3(0, 0, sh * 0.03)
	p[J.CHEST] = Vector3(0, 0, -sh * 0.045)
	p[J.LEG_L] = Vector3(0, 0.2, 0.1)
	p[J.LEG_R] = Vector3(0, 0.2, 0.1)

## At an easel: a look over it at the view, a run of short strokes, the brush held out at arm's length to take a
## measure, a step back with the head on one side.
static func _sketch(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_breathe(p, t)
	var c := r.ph * 9.0
	var look := Anim.hill(c, 0.0, 0.5, 1.4, 1.9)
	var paint := Anim.hill(c, 1.8, 2.3, 4.8, 5.2)
	var measure := Anim.hill(c, 5.2, 5.7, 6.6, 7.0)
	var back := Anim.hill(c, 7.0, 7.5, 8.5, 9.0)
	var dab := sin(t * 8.0) * 0.012 * paint
	p[J.HIPS].z = -0.02 * back
	p[J.CHEST] = Vector3(0.14 * paint - 0.1 * back, 0.06 * paint, 0.06 * back)
	p[J.HEAD] = Vector3(-0.22 * look + 0.16 * paint - 0.2 * measure, 0.18 * sin(t * 0.7) * paint, 0.22 * back)
	Anim.hand(p, R, Vector3(-0.03 + dab, 0.26 + 0.03 * sin(t * 1.3), 0.15), CHEST, 0.3)
	Anim.reach(p, R, Vector3(-0.07, 0.36, 0.2), measure, CHEST, 0.2)
	Anim.reach(p, R, Vector3(-0.1, 0.2, 0.08), maxf(look, back), CHEST, 0.3)
	Anim.hand(p, L, Vector3(0.09, 0.2, 0.07), CHEST, 0.4)
	p[J.FACE].x = 0.45 * measure   # one eye shut

## A hand over the eyes against the light, the gaze going slowly along the far shore, then an arm out: there.
static func _look_far(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_breathe(p, t)
	var c := r.ph * 7.0
	var shade := Anim.hill(c, 0.2, 0.8, 4.4, 5.0)
	var there := Anim.hill(c, 4.8, 5.3, 6.3, 6.8)
	var pan := sin(c * 0.9) * 0.45
	p[J.CHEST] = Vector3(-0.05, pan * 0.4, 0)
	p[J.HEAD] = Vector3(-0.12, pan * 0.6, 0)
	Anim.reach(p, R, Vector3(-0.035, 0.47, 0.085), shade, HEAD, 0.6)
	Anim.reach(p, R, Vector3(-0.19, 0.33, 0.15), there, CHEST, 0.15)
	Anim.arm(p, L, 0.1, 0.2, 0.0, 0.3)
	p[J.HIPS].y = 0.012 * there
	Anim.foot(p, BOTH, Vector3(0, 0, 0), 0.35 * there)
	Anim.talk(p, t, 1.0 - there)

## Under a waterfall: head back, the spray in the face, a blink and a wipe with the forearm, a shake of the hand, a laugh.
static func _mist_wipe(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_breathe(p, t)
	var c := r.ph * 6.0
	var up := Anim.hill(c, 0.0, 0.5, 2.2, 2.6)
	var wipe := Anim.hill(c, 2.4, 2.8, 3.8, 4.2)
	var shake := Anim.hill(c, 4.1, 4.3, 4.9, 5.2)
	p[J.CHEST] = Vector3(-0.14 * up + 0.1 * wipe, 0, 0)
	p[J.HEAD] = Vector3(-0.5 * up + 0.15 * wipe, 0.1 * sin(t * 0.9), 0)
	Anim.reach(p, R, Vector3(-0.02 + 0.05 * sin(c * 5.0), 0.43, 0.09), wipe, HEAD, 0.7)
	Anim.reach(p, R, Vector3(-0.16, 0.16 + 0.02 * sin(t * 22.0), 0.1), shake, CHEST, 0.3)
	Anim.arm(p, L, 0.15, 0.25 + 0.2 * up, 0.0, 0.3)
	p[J.FACE] = Vector3(maxf(wipe, 0.7 * Anim.bump(c, 1.6, 2.4)), 0.5 * shake + 0.4 * up, 0.5)
	p[J.EXPR].x = 5.0 if shake > 0.3 else 1.0

## Squatting at the great flower: lean in, a long sniff, back at once with the nose held and a hand fanning.
static func _sniff_recoil(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.SQUAT)
	var c := r.ph * 7.0
	var lean := Anim.hill(c, 0.3, 1.2, 2.6, 2.9)
	var back := Anim.hill(c, 2.7, 3.0, 5.6, 6.4)
	var sniff := sin(t * 7.0) * 0.03 * lean
	p[J.HIPS].z = -0.03 - 0.03 * back
	p[J.CHEST] = Vector3(0.2 + 0.5 * lean - 0.45 * back, 0.1 * back, 0)
	p[J.HEAD] = Vector3(0.2 * lean + sniff - 0.25 * back, 0.5 * back * sin(t * 2.0), 0)
	Anim.hand(p, L, Vector3(0.07, 0.07, 0.14), ROOT, 0.3)
	Anim.hand(p, R, Vector3(-0.07, 0.07, 0.14), ROOT, 0.3)
	Anim.reach(p, R, Vector3(-0.004, 0.41, 0.085), back, HEAD, 0.5)
	Anim.reach(p, L, Vector3(0.06 + 0.05 * sin(t * 11.0), 0.3, 0.16), back, CHEST, 0.3)
	p[J.FACE] = Vector3(0.8 * back, 0.0, -0.6 * back)
	p[J.EXPR] = Vector3(4.0 if back > 0.3 else 0.0, 0, back)

## Kneeling at the old stone: the flowers held up in both hands, laid down in front, the palms together, a bow.
static func _lay_flowers(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	Anim.seat(p, Anim.KNEEL)
	var c := r.ph * 8.0
	var lift := Anim.hill(c, 0.3, 1.0, 1.8, 2.4)
	var lay := Anim.hill(c, 2.2, 3.0, 3.4, 4.0)
	var pray := Anim.hill(c, 4.0, 4.6, 7.2, 7.8)
	var bow := Anim.hill(c, 5.0, 5.8, 6.6, 7.2)
	p[J.CHEST] = Vector3(0.08 + 0.55 * lay + 0.5 * bow, 0, 0)
	p[J.HEAD] = Vector3(-0.15 * lift + 0.2 * lay + 0.35 * bow, 0, 0)
	Anim.hand(p, BOTH, Vector3(0.02, 0.2 + 0.1 * lift, 0.11), CHEST, 0.4)
	Anim.reach(p, BOTH, Vector3(0.02, 0.03, 0.17), lay, ROOT, 0.3)
	Anim.reach(p, BOTH, Vector3(0.008, 0.25, 0.1), pray, CHEST, 0.6)
	if c > 3.1:
		r.show("r", "")
	else:
		r.show("r", "posy")
	p[J.FACE].x = 0.9 * bow

## Up against the trunk of a giant: both arms spread on the bark, the cheek to it, then a look up the whole height of it.
static func _hug_trunk(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_breathe(p, t)
	var c := r.ph * 6.0
	var up := Anim.hill(c, 3.0, 3.8, 5.2, 5.8)
	p[J.HIPS].z = 0.012
	p[J.CHEST] = Vector3(0.1 - 0.2 * up, 0, 0)
	p[J.HEAD] = Vector3(-0.75 * up, 0.75 * (1.0 - up), 0)
	Anim.hand(p, L, Vector3(0.17, 0.3 + 0.01 * sin(t * 1.1), 0.11), CHEST, 0.9)
	Anim.hand(p, R, Vector3(-0.17, 0.3 - 0.01 * sin(t * 1.1), 0.11), CHEST, 0.9)
	p[J.FACE].x = 0.8 * (1.0 - up)
	p[J.FACE].y = 0.6 * up

## A finger to the lips and a half crouch, a look round at the others, then the arm goes slowly up: there, in the crown.
static func _hush(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_breathe(p, t)
	var c := r.ph * 7.0
	var sh := Anim.hill(c, 0.2, 0.7, 2.6, 3.1)
	var up := Anim.hill(c, 3.0, 4.2, 6.2, 6.8)
	p[J.HIPS].y = -0.016 * (sh + up)
	p[J.CHEST] = Vector3(0.12 * sh - 0.12 * up, 0.25 * sh * sin(c * 1.6), 0)
	p[J.HEAD] = Vector3(-0.45 * up, 0.5 * sh * sin(c * 1.6), 0)
	Anim.reach(p, R, Vector3(-0.004, 0.385, 0.088), sh, HEAD, 0.4)
	Anim.reach(p, L, Vector3(0.1, 0.42, 0.12), up, CHEST, 0.15)
	Anim.reach(p, R, Vector3(-0.09, 0.2, 0.1), up, CHEST, 0.3)
	p[J.FACE].y = 0.3 * up

## A scrap swung up underarm as high as it will go, the eyes following it, a clap when a bird takes it.
static func _toss_up(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_breathe(p, t)
	var c := r.ph * 4.0
	var wind := Anim.hill(c, 0.1, 0.5, 0.8, 1.0)
	var fling := Anim.hill(c, 0.9, 1.1, 1.6, 2.0)
	var clap := Anim.hill(c, 2.4, 2.6, 3.4, 3.7)
	p[J.HIPS].y = -0.02 * wind + 0.012 * fling
	p[J.CHEST] = Vector3(0.2 * wind - 0.2 * fling, -0.2 * wind, 0)
	p[J.HEAD] = Vector3(-0.5 * maxf(fling, clap) - 0.25 * Anim.hill(c, 1.6, 1.9, 2.5, 2.7), 0, 0)
	Anim.arm(p, R, -0.5 * wind + 2.7 * fling, 0.15, 0.0, 0.2)
	Anim.arm(p, L, 0.2, 0.2, 0.0, 0.3)
	var pat := absf(sin(t * 10.0)) * 0.02
	Anim.reach(p, BOTH, Vector3(0.012 + pat, 0.3, 0.12), clap, CHEST, 0.5)
	p[J.FACE].y = 0.5 * maxf(fling, clap)
	p[J.EXPR].x = 5.0 if clap > 0.3 else 1.0

## A young coconut in both hands: a long pull at it with the head back, down again, a contented breath.
static func _coconut_sip(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_breathe(p, t)
	var c := r.ph * 6.0
	var sip := Anim.hill(c, 0.6, 1.3, 3.0, 3.6)
	var ah := Anim.hill(c, 3.6, 3.9, 4.6, 5.2)
	p[J.CHEST].x = -0.1 * sip
	p[J.HEAD] = Vector3(-0.35 * sip + 0.05 * ah, 0.3 * sin(c * 0.9) * (1.0 - sip), 0)
	Anim.hand(p, BOTH, Vector3(0.045, 0.21, 0.12).lerp(Vector3(0.04, 0.34, 0.1), sip), CHEST, 0.3)
	p[J.FACE] = Vector3(0.7 * sip, 0.5 * ah, 0.4)

## Up a ladder: hand over hand, a knee up with each, close to the rungs.
static func _ladder_climb(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var a := r.ph * TAU
	var s := sin(a)
	p[J.HIPS] = Vector3(s * 0.006, 0.006 * cos(a * 2.0), 0.02)
	p[J.CHEST] = Vector3(0.12, s * 0.08, 0)
	p[J.HEAD] = Vector3(-0.3, 0, 0)
	Anim.hand(p, L, Vector3(0.06, 0.36 + 0.06 * s, 0.13), CHEST, 0.3)
	Anim.hand(p, R, Vector3(-0.06, 0.36 - 0.06 * s, 0.13), CHEST, 0.3)
	Anim.foot(p, L, Vector3(0, 0.03 + 0.03 * maxf(0.0, -s), 0.035), 0.3, 0.0, 0.2)
	Anim.foot(p, R, Vector3(0, 0.03 + 0.03 * maxf(0.0, s), 0.035), 0.3, 0.0, 0.2)

## Along a rope bridge: a hand on each side rope, short flat steps, the whole body going with the sway of the deck,
## a look down between the planks.
static func _rope_walk(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var a := AnimsFest._tread(p, r, 0.03, 0.012, 0.7, 0.01)
	var sway := sin(t * 1.7) * 0.6 + sin(t * 2.9 + 1.0) * 0.4
	var down := smoothstep(0.2, 0.8, sin(t * 0.55))
	p[J.HIPS] = Vector3(sway * 0.008, -0.012, 0)
	p[J.HIPR] = Vector3(0, 0, sway * 0.05)
	p[J.CHEST] = Vector3(0.1, cos(a) * 0.05, -sway * 0.08)
	p[J.HEAD] = Vector3(0.35 * down - 0.05, 0.3 * down * sin(t * 0.8), sway * 0.04)
	Anim.hand(p, L, Vector3(0.115, 0.215 + sway * 0.01, 0.05 + 0.03 * sin(a)), ROOT, 0.2)
	Anim.hand(p, R, Vector3(-0.115, 0.215 - sway * 0.01, 0.05 - 0.03 * sin(a)), ROOT, 0.2)
	p[J.FACE].y = 0.3 * down

## The guide before a sight: the flag held up, an open hand swept towards what there is to see, a turn to the
## listeners, a finger raised for the best part of the story.
static func _guide_tell(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_breathe(p, t)
	var c := r.ph * 9.0
	var sweep := Anim.hill(c, 0.4, 1.2, 3.0, 3.6)
	var turn := Anim.hill(c, 3.4, 4.2, 8.2, 8.8)
	var point := Anim.hill(c, 5.4, 5.8, 6.8, 7.2)
	p[J.CHEST] = Vector3(0.03, 0.2 * sweep - 0.9 * turn, 0)
	p[J.HEAD] = Vector3(-0.1 * sweep, 0.25 * sweep - 0.5 * turn, 0)
	Anim.hand(p, L, Vector3(0.1, 0.37 + 0.012 * sin(t * 2.2), 0.07), CHEST, 0.3)
	p[J.ITEM_L] = Vector3(0.1 * sin(t * 2.2), 0, -0.15)
	Anim.arm(p, R, 0.2, 0.2, 0.0, 0.3)
	Anim.reach(p, R, Vector3(-0.17 + 0.08 * sin(c * 1.4), 0.3, 0.14), sweep, CHEST, 0.15)
	Anim.reach(p, R, Vector3(-0.06, 0.4, 0.1), point, CHEST, 0.3)
	Anim.reach(p, R, Vector3(-0.1, 0.24 + 0.02 * sin(t * 4.0), 0.12), turn * (1.0 - point), CHEST, 0.3)
	Anim.talk(p, t)

## The guide on the way: the flag up where those behind can see it, a look back over the shoulder now and then.
static func _guide_walk(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var a := AnimsFest._tread(p, r, 0.058, 0.03, 0.56)
	var s := sin(a)
	var back := smoothstep(0.55, 0.9, sin(t * 0.6))
	p[J.HIPS] = Vector3(s * 0.007, absf(sin(a - 0.5)) * 0.012 - 0.006, 0)
	p[J.HIPR] = Vector3(0, -cos(a) * 0.1, s * 0.03)
	p[J.CHEST] = Vector3(0.0, cos(a) * 0.08 + 0.3 * back, -s * 0.05)
	p[J.HEAD] = Vector3(-0.04, 0.7 * back, 0)
	Anim.hand(p, L, Vector3(0.1, 0.39 + absf(s) * 0.008, 0.06), CHEST, 0.3)
	p[J.ITEM_L] = Vector3(0.06 * s, 0, -0.12)
	Anim.arm(p, R, cos(a) * 0.5, 0.12, 0.0, 0.25)
	Anim.reach(p, R, Vector3(-0.12, 0.3, 0.02), back, CHEST, 0.3)   # come along

## Cross-legged at a mat with the meal on it: a reach for a piece, to the mouth, a word to the neighbour.
static func _picnic(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.CROSSED)
	var c := r.ph * 6.0
	var take := Anim.hill(c, 0.3, 0.9, 1.3, 1.8)
	var bite := Anim.hill(c, 1.7, 2.2, 2.9, 3.3)
	var chat := Anim.hill(c, 3.4, 3.9, 5.4, 5.9)
	p[J.CHEST] = Vector3(0.1 + 0.35 * take, 0.35 * chat * sin(c * 1.2), 0)
	p[J.HEAD] = Vector3(0.15 * take - 0.05 * bite, 0.4 * chat * sin(c * 1.2), 0)
	Anim.hand(p, L, Vector3(0.09, 0.1, 0.08), CHEST, 0.4)
	Anim.hand(p, R, Vector3(-0.09, 0.1, 0.08), CHEST, 0.4)
	Anim.reach(p, R, Vector3(-0.04, 0.03, 0.2), take, ROOT, 0.3)
	Anim.reach(p, R, Vector3(-0.012, 0.38, 0.085), bite, HEAD, 0.5)
	p[J.FACE].y = 0.35 * absf(sin(t * 6.0)) * Anim.hill(c, 2.6, 2.9, 3.6, 4.0)
	Anim.talk(p, t, 1.0 - chat)

## By a fire after dark: the hands held out to it, then a story told with them, wide and high, and a look up at the stars.
static func _fire_story(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.CROSSED)
	var c := r.ph * 8.0
	var warm := Anim.hill(c, 0.0, 0.6, 2.4, 3.0)
	var tell := Anim.hill(c, 2.8, 3.4, 5.8, 6.3)
	var stars := Anim.hill(c, 6.2, 6.8, 7.5, 8.0)
	p[J.CHEST] = Vector3(0.18 * warm - 0.12 * stars, 0.3 * tell * sin(c * 1.5), 0)
	p[J.HEAD] = Vector3(0.1 * warm - 0.55 * stars, 0.45 * tell * sin(c * 1.5), 0)
	Anim.hand(p, L, Vector3(0.09, 0.1, 0.08), CHEST, 0.4)
	Anim.hand(p, R, Vector3(-0.09, 0.1, 0.08), CHEST, 0.4)
	Anim.reach(p, BOTH, Vector3(0.05, 0.17 + 0.01 * sin(t * 2.0), 0.2), warm, CHEST, 0.3)
	Anim.reach(p, L, Vector3(0.16 + 0.05 * sin(t * 2.4), 0.3 + 0.06 * sin(t * 1.7), 0.1), tell, CHEST, 0.3)
	Anim.reach(p, R, Vector3(-0.16 - 0.05 * sin(t * 2.4 + 1.0), 0.28 + 0.06 * cos(t * 1.9), 0.1), tell, CHEST, 0.3)
	Anim.talk(p, t, 1.0 - tell)

## Fireflies: the eyes going after one, a slow hand up to it, both hands closed round it, a peep between the thumbs,
## and it is let go again.
static func _firefly_catch(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_breathe(p, t)
	var c := r.ph * 7.0
	var follow := Anim.hill(c, 0.0, 0.6, 2.0, 2.4)
	var up := Anim.hill(c, 1.4, 2.4, 2.8, 3.2)
	var cup := Anim.hill(c, 3.0, 3.3, 5.4, 5.9)
	var peep := Anim.hill(c, 3.8, 4.3, 5.2, 5.6)
	var free := Anim.hill(c, 5.8, 6.1, 6.6, 7.0)
	p[J.CHEST] = Vector3(-0.08 * up + 0.15 * peep, 0.3 * follow * sin(c * 1.3), 0)
	p[J.HEAD] = Vector3(-0.3 * follow - 0.2 * up + 0.4 * peep - 0.4 * free, 0.5 * follow * sin(c * 1.3), 0)
	Anim.arm(p, L, 0.15, 0.2, 0.0, 0.3)
	Anim.arm(p, R, 0.15, 0.2, 0.0, 0.3)
	Anim.reach(p, R, Vector3(-0.08, 0.42, 0.14), up, CHEST, 0.2)
	Anim.reach(p, BOTH, Vector3(0.012, 0.27, 0.12), cup, CHEST, 0.5)
	Anim.reach(p, BOTH, Vector3(0.07, 0.36, 0.12), free, CHEST, 0.3)
	p[J.FACE].y = 0.5 * free
