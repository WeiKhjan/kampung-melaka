class_name AnimsTavern
extends RefCounted
## An evening at the tavern: merry at the table, rosy cheeks, and the swaying way home. How animations are written: see anim.gd.

const J := Anim.J
const L := Anim.L
const R := Anim.R
const HIPS := Anim.HIPS
const CHEST := Anim.CHEST

static func install() -> void:
	Anim.register("tipsy_walk", {"fn": _tipsy_walk, "len": 1.1, "stride": 0.22, "rate_max": 2.4, "pace": 0.42, "face": "happy"})
	Anim.register("merry", {"fn": _merry, "len": 5.0, "face": "happy", "variants": 3})
	Anim.register_item("tipsy_cheeks", _cheeks, "head")

## Two round blushes and a touch of red on the nose; made on the head itself (see "tipsy_cheeks" in Anim).
static func _cheeks() -> ArrayMesh:
	var b := MB.new()
	var hl := Chars._head_loft()
	for s: float in [-1.0, 1.0]:
		hl.dot(b, hl.uy(0.08, Chars.FRONT), Chars.FRONT + s * 0.68, 0.036, 0.026, Color(0.96, 0.3, 0.27), 0.0065, 12)
	var n := hl.at(hl.uy(0.086, Chars.FRONT), Chars.FRONT)
	b.sph(0.0135, 0, n.y, n.z + 0.002, Color(0.93, 0.38, 0.3), MB.COL, Vector3(1.1, 0.85, 0.85), 7, 4)
	return b.build()

## Goyang goyang: the whole body rolls from side to side, the feet are set down wide, the arms swing loose, the head lolls after;
## every few steps a small hiccup.
static func _tipsy_walk(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var s := 0.058 * (0.85 if r.skirt else 1.0)
	var duty := 0.6
	r.stride = 2.0 * s / duty
	var a := r.ph * TAU
	var c := cos(a)
	var roll := sin(a - 0.3)                       # with each step
	var slow := sin(t * 1.35 + r.rnd(3) * TAU)     # and a long lean this way and that
	AnimsCore._step(p, L, r.ph, s, 0.034, duty, 0.022)
	AnimsCore._step(p, R, fposmod(r.ph + 0.5, 1.0), s, 0.034, duty, 0.022)
	var hic := Anim.bump(fposmod(t + r.rnd(5) * 6.0, 6.0), 0.0, 0.32)
	p[J.HIPS] = Vector3(roll * 0.02 + slow * 0.014, -0.012 - 0.006 * cos(a * 2.0) + hic * 0.012, 0)
	p[J.HIPR] = Vector3(0.02, -c * 0.1, -roll * 0.14 - slow * 0.11)
	p[J.CHEST] = Vector3(-0.03 + sin(t * 0.9) * 0.09 - hic * 0.12, c * 0.2, -roll * 0.17 - slow * 0.11)
	p[J.HEAD] = Vector3(-0.06 + sin(t * 1.1 + 1.0) * 0.12 - hic * 0.16, sin(t * 0.7) * 0.25, sin(a - 1.3) * 0.17 + slow * 0.08)
	Anim.arm(p, L, -c * 0.45 + 0.1, 0.34 + 0.16 * sin(a - 1.0) + slow * 0.12, 0.0, 0.45)
	Anim.arm(p, R, c * 0.45 + 0.1, 0.34 - 0.16 * sin(a - 1.0) - slow * 0.12, 0.0, 0.45)
	if hic > 0.05:
		p[J.EXPR].x = 3.0
		p[J.FACE] = Vector3(0.0, 0.5, 0.8 * hic)
	elif fposmod(t * 0.13 + r.rnd(7), 1.0) < 0.5:   # humming
		p[J.EXPR].x = 3.0 if sin(t * 5.0) > 0.0 else 1.0
		p[J.FACE] = Vector3(0.55, 0.3, 0.35)
	else:
		p[J.FACE] = Vector3(0.3, 0.0, 0.3)

## At the table after a cup or two: rocking to a tune, one hand beating time, the other round the cup or on the knee.
static func _merry(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var a := t * 2.5 + r.rnd(2) * 1.5
	var sway := sin(a)
	p[J.HIPR].z = -sway * 0.07
	p[J.CHEST] = Vector3(0.03 + 0.03 * cos(a * 2.0), sway * 0.12, -sway * 0.16)
	p[J.HEAD] = Vector3(-0.12, 0.1 * sin(t * 0.8), -sway * 0.14)
	var up := Anim.hill(r.ph, 0.1, 0.25, 0.7, 0.85)
	var one := L if r.seed % 2 == 0 else R
	var sd := 1.0 if one == L else -1.0
	Anim.hand(p, one, Vector3(sd * 0.12, 0.17, 0.09).lerp(Vector3(sd * 0.17, 0.36 + 0.035 * sin(a * 2.0), 0.13), up), CHEST, 0.6)
	Anim.hand(p, R if one == L else L, Vector3(-sd * 0.07, 0.2, 0.12), CHEST, 0.4)
	p[J.EXPR].x = 5.0 if sin(t * 3.1) > 0.3 else (2.0 if sin(t * 6.0) > 0.0 else 1.0)
	p[J.FACE] = Vector3(0.5, 0.5 + 0.4 * sin(t * 6.0), 0.4)
