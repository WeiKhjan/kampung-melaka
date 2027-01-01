class_name AnimsOuting
extends RefCounted
## How the court moves on a feast day (Outing): the four who bear the litter, all on the same foot, crouching under the
## poles and rising together; the bearer of the white umbrella, who walks beside it and keeps its shade on the ruler; the
## yellow umbrella of the family; the one who guides the elephant, astride its neck with the knees behind the ears; the
## keeper on foot with the steps on the shoulder.
##
## The bearers are led from outside (Chars.set_cue): x = 0 crouching under the poles on the ground .. 1 standing with
## them; z > 0: y is the round of their legs, the same for all four, whatever way each of them has gone in a bend.

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const CHEST := Anim.CHEST
const TREAD := 0.056       # half a step of a bearer, and the part of the round a foot is on the ground
const GROUND := 0.62
const STEP := 2.0 * TREAD / GROUND * 1.05   # tiles the litter goes in one round of two steps of theirs (a bentara is 1.05)
const POLE := 0.338        # the pole over the ground, on the shoulder of a bearer who stands (their own measure)
const LOW := 0.215         # ... and while they crouch under it

static func install() -> void:
	Anim.register_item("payung_putih", RoyalThings.white_umbrella, "r")
	Anim.register_item("payung_kerabat", RoyalThings.yellow_umbrella, "r")
	Anim.register_item("kusa", RoyalThings.stick, "r")
	Anim.register_item("tangga_gajah", RoyalThings.steps_carried, "shoulder")
	Anim.register("ut_bear", {"fn": _bear, "len": 1.35, "stride": 0.17, "rate_max": 1.5, "pace": 0.26, "face": "calm"})
	Anim.register("ut_bear_l", {"fn": _bear_l, "len": 1.35, "stride": 0.17, "rate_max": 1.5, "pace": 0.26, "face": "calm"})
	Anim.register("ut_putih", {"fn": _putih, "len": 1.3, "stride": 0.18, "rate_max": 1.6, "pace": 0.28, "items": {"r": "payung_putih"}, "face": "calm"})
	Anim.register("ut_kerabat", {"fn": AnimsCourt._payung, "len": 1.25, "stride": 0.2, "rate_max": 1.9, "pace": 0.3, "items": {"r": "payung_kerabat"}, "face": "calm"})
	Anim.register("ut_neck", {"fn": _neck, "len": 6.0, "seated": true, "items": {"r": "kusa"}, "face": "calm"})
	Anim.register("ut_climb", {"fn": _climb, "len": 1.5, "items": {}, "face": "focus"})
	Anim.register("ut_keeper", {"fn": _keeper, "len": 1.2, "stride": 0.2, "rate_max": 1.9, "pace": 0.3, "items": {"shoulder": "tangga_gajah"}, "face": "calm"})
	Anim.register("ut_steady", {"fn": _steady, "len": 5.0, "face": "calm"})

## How high the pole of a litter is over the ground for bearers of this size, crouched (0) to standing (1), and how it
## dips on every step (ph: rounds of their legs).
static func pole(up: float, ph := 0.0, go := 0.0) -> float:
	return lerpf(LOW, POLE, up) - 0.0028 * cos(ph * TAU * 2.0) * go

## The pole on the right shoulder: small gliding steps, the back straight, a hand laid on the pole.
static func _bear(p: PackedVector3Array, r: Anim.Rig, _t: float, k: float) -> void:
	if r.cue.z > 0.0:
		r.ph = r.cue.y
	else:
		AnimsFest._same_foot(r, k)
	var a := AnimsFest._tread(p, r, TREAD, 0.016, GROUND)
	var q := clampf(r.vel / 0.1, 0.0, 1.0)
	var s := sin(a)
	var low := 1.0 - clampf(r.cue.x, 0.0, 1.0)
	p[J.HIPS] = Vector3(s * 0.004 * q, -0.008 - 0.0028 * cos(a * 2.0) * q - 0.074 * low, -0.022 * low)
	p[J.HIPR] = Vector3(0.05 * low, -cos(a) * 0.045 * q, s * 0.012 * q)
	p[J.CHEST] = Vector3(0.03 + 0.34 * low, cos(a) * 0.035 * q, 0.03 - s * 0.012 * q)
	p[J.HEAD] = Vector3(-0.02 - 0.2 * low, 0.04, -0.1)
	if low > 0.0:   # one foot a little before the other, the knees out
		p[J.FOOT_L] += Vector3(0.012, 0, 0.03) * low
		p[J.FOOT_R] += Vector3(-0.012, 0, -0.035) * low
		p[J.LEG_L] += Vector3(0, 0.2, 0.55) * low
		p[J.LEG_R] += Vector3(0.75, 0.2, 0.5) * low
	Anim.hand(p, R, Vector3(-0.1, 0.342, 0.085), CHEST, 0.3)
	Anim.reach(p, L, Vector3(0.05, 0.2, 0.14), low, CHEST, 0.4)
	if low < 0.5:
		Anim.arm(p, L, 0.05 - cos(a) * 0.14 * q, 0.13, 0.1, 0.22)

## The same with the pole on the left shoulder; the feet keep step with the others.
static func _bear_l(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	_bear(p, r, t, k)
	var fl := p[J.FOOT_L]
	var ll := p[J.LEG_L]
	var fr := p[J.FOOT_R]
	var lr := p[J.LEG_R]
	var hy := p[J.HIPR].y
	Anim.mirror(p)
	p[J.HIPR].y = hy
	p[J.FOOT_L] = fl
	p[J.LEG_L] = ll
	p[J.FOOT_R] = fr
	p[J.LEG_R] = lr

## The white umbrella, borne beside the litter: the staff leans over the ruler (cue.x: to the bearer's left; cue.y:
## forward) and is turned slowly, so that the shade stays where he sits.
static func _putih(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	AnimsFest._same_foot(r, k)
	var a := AnimsFest._tread(p, r, 0.054, 0.018, 0.64)
	var s := sin(a)
	var q := clampf(r.vel / 0.12, 0.0, 1.0)
	p[J.HIPS] = Vector3(s * 0.005 * q, -0.004 - 0.003 * cos(a * 2.0) * q, 0)
	p[J.HIPR] = Vector3(0, -cos(a) * 0.04 * q, s * 0.016 * q)
	p[J.CHEST] = Vector3(-0.03, 0.1 * signf(r.cue.x), 0)
	var up := Anim.hill(fposmod(t + r.seed % 5, 7.0), 2.4, 3.2, 4.0, 4.9)   # now and then an eye on the canopy
	p[J.HEAD] = Vector3(0.02 - 0.26 * up, signf(r.cue.x) * (0.12 + 0.16 * up), 0)
	var side := signf(r.cue.x)
	Anim.hand(p, R, Vector3(-0.02 + 0.03 * side, 0.236, 0.128), CHEST, 0.4)
	Anim.hand(p, L, Vector3(0.012 + 0.03 * side, 0.318, 0.13), CHEST, 0.45)
	p[J.ITEM_R] = Vector3(r.cue.y + 0.012 * sin(a * 2.0 - 0.8) * q, 0.3 * sin(t * 0.5), -r.cue.x)

## Astride the neck, upright, the knees drawn up behind the ears; the stick rests on the thigh, now and then a pat.
static func _neck(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var br := sin(t * 1.3)
	p[J.HIPS] = Vector3(0, -0.09, 0)
	for side: int in [L, R]:
		var s := 1.0 if side == L else -1.0
		Anim.foot(p, side, Vector3(s * 0.075, -0.075, 0.052 + 0.004 * sin(t * 2.0 + s)), 0.1, 0.35, 0.7)
	p[J.CHEST] = Vector3(-0.03 + 0.01 * br, 0, 0)
	var c := fposmod(t + r.seed % 5, 11.0)
	var pat := Anim.hill(c, 6.0, 6.5, 7.6, 8.2)
	var look := Anim.hill(c, 1.0, 1.8, 2.9, 3.7) - Anim.hill(c, 3.9, 4.6, 5.4, 6.0)
	p[J.CHEST].x += 0.24 * pat
	p[J.HEAD] = Vector3(0.05 + 0.1 * pat, 0.4 * look, 0)
	Anim.hand(p, R, Vector3(-0.1, 0.2, 0.1), CHEST, 0.5)
	p[J.ITEM_R] = Vector3(0.9, 0, 0.25)
	Anim.hand(p, L, Vector3(0.09, 0.185, 0.1).lerp(Vector3(0.05, 0.17 + 0.012 * sin(t * 9.0), 0.19), pat), CHEST, 0.4)

## Climbing up over the brow, hand over hand, the body close to it.
static func _climb(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var a := r.ph * TAU
	var s := sin(a)
	p[J.HIPS] = Vector3(0.01 * s, 0.01, 0.01)
	p[J.HIPR] = Vector3(0.12, 0.08 * s, 0.05 * s)
	p[J.CHEST] = Vector3(0.24, -0.1 * s, 0)
	p[J.HEAD] = Vector3(-0.3, 0, 0)
	Anim.hand(p, L, Vector3(0.08, 0.36 + 0.055 * s, 0.13), CHEST, 0.6)
	Anim.hand(p, R, Vector3(-0.08, 0.36 - 0.055 * s, 0.13), CHEST, 0.6)
	Anim.foot(p, L, Vector3(0.012, 0.045 - 0.045 * s, 0.05), 0.4, 0.2, 0.5)
	Anim.foot(p, R, Vector3(-0.012, 0.045 + 0.045 * s, 0.05), 0.4, 0.2, 0.5)

## The keeper on foot, the steps lying on the right shoulder.
static func _keeper(p: PackedVector3Array, r: Anim.Rig, _t: float, k: float) -> void:
	AnimsFest._same_foot(r, k)
	var a := AnimsFest._tread(p, r, 0.056, 0.02, 0.62)
	var s := sin(a)
	var q := clampf(r.vel / 0.12, 0.0, 1.0)
	p[J.HIPS] = Vector3(s * 0.006 * q, -0.005 - 0.003 * cos(a * 2.0) * q, 0)
	p[J.HIPR] = Vector3(0.02, -cos(a) * 0.05 * q, s * 0.02 * q)
	p[J.CHEST] = Vector3(0.04, cos(a) * 0.04 * q, 0.05)
	p[J.HEAD] = Vector3(0.0, 0.1, -0.12)
	Anim.hand(p, R, Vector3(-0.15, 0.345, 0.11), CHEST, 0.25)
	Anim.arm(p, L, 0.05 - cos(a) * 0.2 * q, 0.12, 0.05, 0.2)

## Standing by with a hand on the steps, or on the elephant, so that nothing moves while somebody climbs.
static func _steady(p: PackedVector3Array, _r: Anim.Rig, t: float, _k: float) -> void:
	p[J.FOOT_L] = Vector3(0.01, 0, 0.02)
	p[J.FOOT_R] = Vector3(-0.01, 0, -0.02)
	p[J.HIPS] = Vector3(0, -0.012, 0.004)
	p[J.CHEST] = Vector3(0.12 + 0.01 * sin(t * 1.3), 0, 0)
	p[J.HEAD] = Vector3(-0.1, 0, 0)
	Anim.hand(p, BOTH, Vector3(0.05, 0.26, 0.16), CHEST, 0.4)
