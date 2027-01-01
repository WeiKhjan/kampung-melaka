class_name AnimsStage
extends RefCounted
## The few movements the festival stage needs that anims_fest.gd does not have. See anim.gd for how these are written.
## "together" animations take the personal tempo out again, so that everybody fed the same clock is in step.

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const ROOT := Anim.ROOT
const CHEST := Anim.CHEST

static var _done := false

static func install() -> void:
	if _done:
		return
	_done = true
	Anim.ready()
	Anim.register_item("boat_paddle", ModelsStage.mesh.bind("boat_paddle"), "r")
	Anim.register_item("barrel_drum", ModelsStage.mesh.bind("barrel_drum"), "waist")
	Anim.register_item("coconut", ModelsStage.mesh.bind("coconut"), "both")
	Anim.register_item("mandarin", ModelsStage.mesh.bind("mandarin"), "prop")
	for k in 6:
		Anim.register_item("banner_%d" % k, ModelsStage.mesh.bind("banner:%d" % k), "r")
	for k in 2:
		Anim.register_item("manggar_%d" % k, ModelsStage.mesh.bind("manggar:%d" % k), "r")
	for k in 3:
		Anim.register_item("litter_%d" % k, ModelsStage.mesh.bind("litter:%d" % k), "prop")
	Anim.register("paddle_l", {"fn": _paddle.bind(false), "len": 1.1, "seated": true, "items": {"r": "boat_paddle"}, "face": "cheer"})
	Anim.register("paddle_r", {"fn": _paddle.bind(true), "len": 1.1, "seated": true, "items": {"r": "boat_paddle"}, "face": "cheer"})
	Anim.register("boat_drum", {"fn": _boat_drum, "len": 1.1, "seated": true, "items": {"r": "drumstick", "l": "drumstick"}, "face": "cheer"})
	Anim.register("steer", {"fn": _steer, "len": 4.0, "items": {"r": "boat_paddle"}, "face": "focus"})
	Anim.register("embrace", {"fn": _embrace, "len": 7.0, "face": "calm"})
	Anim.register("coconut", {"fn": _coconut, "len": 5.0, "items": {"both": "coconut"}, "face": "focus"})
	Anim.register("throw_fruit", {"fn": _throw_fruit, "len": 5.0, "items": {"prop": "mandarin"}, "face": "happy"})
	Anim.register("drum_walk", {"fn": _drum_walk, "len": 1.2, "stride": 0.2, "rate_max": 1.4, "pace": 0.18, "items": {"waist": "barrel_drum"}, "face": "happy"})
	Anim.register("drum_stand", {"fn": _drum_stand, "len": 1.2, "items": {"waist": "barrel_drum"}, "face": "happy"})
	Anim.register("knead", {"fn": _knead, "len": 2.4, "seated": true, "face": "happy"})
	Anim.register("garland_give", {"fn": _garland, "len": 8.0, "face": "happy"})
	Anim.register("bow_low", {"fn": _bow_low, "len": 6.0, "face": "calm"})

	for e: Array in [["cymbals_w", "cymbals"], ["gong_w", "gong_beat"], ["buddha_w", "buddha_tease"], ["mourn_w", "mourn"]]:
		_walking(e[0], e[1])
	Anim.register("drum_push", {"fn": _drum_push, "len": 1.1, "stride": 0.2, "rate_max": 1.6, "pace": 0.25, "face": "happy"})
	Anim.register("banner_w", {"fn": _banner_walk, "len": 1.5, "stride": 0.2, "rate_max": 1.4, "pace": 0.18, "face": "happy"})

## The hands of a standing animation on walking legs.
static func _walking(name: String, base: String) -> void:
	var s: Dictionary = Anim.ANIMS[base]
	Anim.register(name, {"fn": _over_walk.bind(s["fn"]), "len": 1.2, "stride": 0.2, "rate_max": 1.5, "pace": 0.2, "items": s.get("items", {}), "face": "sad" if base == "mourn" else "happy"})   # (nobody follows a bier with a smile)

static func _tread(p: PackedVector3Array, r: Anim.Rig) -> void:
	var a := r.ph * TAU
	for q in 2:
		Anim.foot(p, q, Vector3(0, maxf(0.0, cos(a + q * PI)) * 0.03, sin(a + q * PI) * 0.045))
	p[J.HIPS] = Vector3(sin(a) * 0.008, -0.006, 0)

static func _over_walk(p: PackedVector3Array, r: Anim.Rig, t: float, k: float, fn: Callable) -> void:
	var ph := r.ph
	fn.call(p, r, t, k)
	r.ph = ph
	_tread(p, r)

static func _drum_push(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_tread(p, r)
	p[J.CHEST].x = 0.12
	Anim.hand(p, BOTH, Vector3(0.09, 0.2, 0.17), CHEST, 0.3)

## A pole held upright before the chest with both hands.
static func _banner_walk(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_tread(p, r)
	var s := sin(r.ph * TAU)
	p[J.CHEST] = Vector3(-0.03, 0, -s * 0.03)
	Anim.tool(p, Vector3(-0.03, 0.2, 0.13), Vector3(0.05, 0, -s * 0.03), 0.09)

static func _uni(r: Anim.Rig, t: float, ln: float) -> float:
	return fposmod(t / r.tempo, ln) / ln

## Sitting on a thwart, paddle over one side: reach forward, dig, pull. together.
static func _paddle(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float, right: bool) -> void:
	var c := _uni(r, t, 1.1)
	Anim.seat(p, Anim.STOOL)
	var s := cos(c * TAU)             # +1 reaching forward, -1 at the end of the pull
	var dip := Anim.hill(c, 0.0, 0.12, 0.42, 0.55)
	p[J.HIPS].y = 0.02
	p[J.CHEST] = Vector3(0.22 + s * 0.3, 0.12 * s, 0.1)
	p[J.HEAD] = Vector3(-0.2 - s * 0.16, 0, 0)
	Anim.hand(p, R, Vector3(-0.12, 0.16 - dip * 0.035, 0.12 + s * 0.05), CHEST, 0.4)
	Anim.hand(p, L, Vector3(-0.07, 0.29 - dip * 0.035, 0.115 + s * 0.01), CHEST, 0.4)
	p[J.ITEM_R] = Vector3(-0.15 + s * 0.55, 0, 0.35)
	if not right:
		Anim.mirror(p)
		p[J.ITEM_R] = p[J.ITEM_L]
	p[J.FACE].y = maxf(0.0, s) * 0.8

## The drummer in the bow, facing the crew. together.
static func _boat_drum(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _uni(r, t, 1.1)
	Anim.seat(p, Anim.STOOL)
	var a := absf(sin(c * PI))
	var b := absf(cos(c * PI))
	Anim.hand(p, L, Vector3(0.06, 0.24 + a * 0.12, 0.16), CHEST, 0.4)
	Anim.hand(p, R, Vector3(-0.06, 0.24 + b * 0.12, 0.16), CHEST, 0.4)
	p[J.ITEM_L] = Vector3(1.9 - a * 0.9, 0, 0)
	p[J.ITEM_R] = Vector3(1.9 - b * 0.9, 0, 0)
	p[J.CHEST] = Vector3(0.1, 0, sin(c * TAU) * 0.08)
	p[J.FACE].y = 0.5 + 0.5 * sin(c * TAU)

static func _steer(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var s := sin(r.ph * TAU)
	Anim.hand(p, R, Vector3(-0.1, 0.2, 0.05 + s * 0.02), CHEST, 0.4)
	Anim.hand(p, L, Vector3(-0.05, 0.28, 0.1), CHEST, 0.4)
	p[J.ITEM_R] = Vector3(-0.5 + s * 0.1, 0, 0.3)
	p[J.CHEST] = Vector3(0.05, -0.2, s * 0.05)
	Anim.foot(p, BOTH, Vector3(0.03, 0, 0), 0.0, 0.3)

## Two people embrace, cheek beside cheek, then clasp hands. Facing each other, 0.3 apart. together.
static func _embrace(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _uni(r, t, 7.0) * 7.0
	var hug := Anim.hill(c, 0.6, 1.5, 3.4, 4.2)
	var clasp := Anim.hill(c, 4.1, 4.7, 6.2, 6.9)
	p[J.CHEST] = Vector3(0.05 + hug * 0.12 + clasp * 0.1, 0, hug * 0.12)
	p[J.HEAD] = Vector3(clasp * 0.12, 0, -hug * 0.3)
	Anim.reach(p, BOTH, Vector3(0.075, 0.27, 0.24).lerp(Vector3(0.022, 0.25, 0.15), clasp), maxf(hug, clasp), CHEST, 0.5)
	p[J.FACE].x = hug * 0.9
	if clasp > 0.5:
		Anim.talk(p, t)

## Lift a coconut high with both hands and bring it down on the stone in front.
static func _coconut(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 5.0
	var up := Anim.hill(c, 0.6, 1.5, 2.1, 2.3)
	var down := Anim.hill(c, 2.15, 2.35, 3.0, 3.8)
	p[J.HIPS].y = -0.045 * down
	p[J.CHEST].x = -0.12 * up + 0.62 * down
	p[J.HEAD].x = -0.2 * up + 0.05 * down
	Anim.hand(p, BOTH, Vector3(0.045, 0.21, 0.135).lerp(Vector3(0.05, 0.47, 0.21), up).lerp(Vector3(0.05, 0.12, 0.2), down), CHEST, 0.3)
	if c > 2.32 and c < 4.6:
		r.show("both", "")
	else:
		r.show("both", "coconut")

## A fruit thrown underarm in a long arc over the water ahead, with a wish.
static func _throw_fruit(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 5.0
	var wish := Anim.hill(c, 0.3, 1.0, 1.7, 2.1)
	var swing := Anim.hill(c, 1.9, 2.3, 2.35, 2.55)
	var out := Anim.hill(c, 2.4, 2.6, 3.4, 4.2)
	p[J.CHEST] = Vector3(-0.05 * swing + 0.15 * out, -0.35 * swing + 0.25 * out, 0)
	p[J.FACE].x = wish
	var hold := Vector3(-0.02, 0.27, 0.13).lerp(Vector3(-0.15, 0.12, -0.08), swing).lerp(Vector3(-0.05, 0.38, 0.22), out)
	Anim.hand(p, R, hold, CHEST, 0.3)
	Anim.reach(p, L, Vector3(0.02, 0.26, 0.13), wish, CHEST, 0.3)
	var f := clampf((c - 2.5) / 1.0, 0.0, 1.0)
	if c < 2.5:
		p[J.PROP_P] = hold + Vector3(0, 0.02, 0.02)
	elif f < 1.0:
		p[J.PROP_P] = Vector3(-0.05, 0.42 + 2.6 * f * (1.0 - f) - f * 0.5, 0.22 + f * 1.5)
	else:
		p[J.PROP_S] = Vector3.ONE * 0.001

static func _drum_hands(p: PackedVector3Array, r: Anim.Rig, t: float) -> void:
	var c := _uni(r, t, 1.2) * 4.0
	var a := absf(sin(c * PI))
	var b := absf(sin(c * PI * 0.5 + 0.7))
	Anim.hand(p, L, Vector3(0.155 + a * 0.05, 0.155 + a * 0.03, 0.178), HIPS_SPACE, 0.6)
	Anim.hand(p, R, Vector3(-0.155 - b * 0.05, 0.155 + b * 0.04, 0.178), HIPS_SPACE, 0.6)
	p[J.HEAD].z = sin(c * PI * 0.5) * 0.1

const HIPS_SPACE := Anim.HIPS

static func _drum_walk(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var a := r.ph * TAU
	for q in 2:
		var s := sin(a + q * PI)
		Anim.foot(p, q, Vector3(0, maxf(0.0, cos(a + q * PI)) * 0.03, s * 0.045))
	p[J.HIPS] = Vector3(sin(a) * 0.008, -0.006, 0)
	p[J.CHEST] = Vector3(-0.04, cos(a) * 0.05, 0)
	_drum_hands(p, r, t)

static func _drum_stand(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var a := _uni(r, t, 1.2) * TAU
	p[J.HIPS] = Vector3(sin(a) * 0.012, -0.005 - absf(sin(a)) * 0.006, 0)
	p[J.CHEST] = Vector3(-0.03, 0, -sin(a) * 0.06)
	_drum_hands(p, r, t)

## Rolling dough between the palms, now and then patting it.
static func _knead(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.CROSSED if not r.skirt else Anim.SIDE)
	var s := sin(r.ph * TAU * 3.0)
	Anim.hand(p, L, Vector3(0.014, 0.2 + s * 0.006, 0.145 + s * 0.012), CHEST, 0.45)
	Anim.hand(p, R, Vector3(-0.014, 0.215 - s * 0.006, 0.145 - s * 0.012), CHEST, 0.45)
	p[J.HND_L] = Vector3(-0.8, 0, 0)
	p[J.HND_R] = Vector3(0.8, 0, 0)
	p[J.HEAD] = Vector3(0.2 + 0.05 * sin(t * 0.8), 0.25 * sin(t * 0.35), 0)
	p[J.CHEST].x = 0.12

## Each lays a garland over the other's head in turn (they face each other, 0.36 apart). together.
static func _garland(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _uni(r, t, 8.0) * 8.0 - (0.0 if r.female else 3.6)
	var up := Anim.hill(c, 0.4, 1.4, 2.2, 3.0)
	var bow := Anim.hill(c + (3.6 if r.female else -3.6) * -1.0, 0.9, 1.5, 2.1, 2.7)
	Anim.hand(p, BOTH, Vector3(0.06, 0.24, 0.12).lerp(Vector3(0.085, 0.47, 0.2), up), CHEST, 0.4)
	p[J.CHEST].x = 0.06 * up + 0.22 * bow
	p[J.HEAD].x = 0.25 * bow - 0.08 * up
	p[J.FACE].x = 0.7 * bow

## A slow bow with both hands together, held, and up again: before a grave or an altar, on one's feet.
static func _bow_low(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph * 6.0
	var b := Anim.hill(c, 0.8, 1.9, 3.3, 4.4)
	p[J.CHEST].x = 0.05 + 0.55 * b
	p[J.HEAD].x = 0.12 + 0.15 * b
	Anim.hand(p, BOTH, Vector3(0.012, 0.27, 0.12), CHEST, 0.35)
	p[J.FACE].x = 0.4 + 0.6 * b
