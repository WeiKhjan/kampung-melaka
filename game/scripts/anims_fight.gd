class_name AnimsFight
extends RefCounted
## A fight seen close: the guard between blows, the heavy blow with the whole weight behind it, the parry, and
## what a blow does to whoever takes it. The ordinary blow ("attack") and the spear throw are in AnimsCore; when
## each of them lands is in Fight.CONTACT, which these poses are timed to. How animations are written: see anim.gd.

const J := Anim.J
const L := Anim.L
const R := Anim.R
const HIPS := Anim.HIPS
const CHEST := Anim.CHEST

static func install() -> void:
	Anim.register("guard", {"fn": _guard, "len": 2.0, "items": {"r": "@weapon"}, "face": "focus", "blend": 0.14})
	Anim.register("attack_heavy", {"fn": _heavy, "len": 0.86, "items": {"r": "@weapon"}, "face": "angry", "blend": 0.1})
	Anim.register("parry", {"fn": _parry, "len": 0.4, "items": {"r": "@weapon"}, "face": "focus", "blend": 0.04})
	Anim.register("dodge", {"fn": _dodge, "len": 0.6, "items": {"r": "@weapon"}, "face": "focus", "blend": 0.07})
	Anim.register("flinch", {"fn": _flinch, "len": 0.6, "items": {"r": "@weapon"}, "face": "pain", "blend": 0.04})

## Between blows: knees bent, on the balls of the feet, the weapon before him and the free hand up, never quite still.
static func _guard(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var b := sin(t * 5.2 + r.rnd(2) * TAU)
	var sway := sin(t * 1.7 + r.rnd(4) * TAU)
	p[J.HIPS] = Vector3(sway * 0.009, -0.027 + b * 0.004, -0.006)
	p[J.HIPR] = Vector3(0.03, -0.22 + sway * 0.04, 0)
	p[J.CHEST] = Vector3(0.09, -0.16 + sway * 0.05, 0)
	p[J.HEAD] = Vector3(-0.03, 0.36 - sway * 0.08, 0)
	p[J.FOOT_L] = Vector3(0.013, 0, -0.045)
	p[J.LEG_L] = Vector3(0.25, 0.5, 0.3)
	p[J.FOOT_R] = Vector3(-0.011, maxf(0.0, b) * 0.004, 0.034)
	p[J.LEG_R] = Vector3(0.15, 0.1, 0.3)
	Anim.arm(p, L, 1.0 + sway * 0.06, 0.38, 0.12, 0.95)
	Anim.hand(p, R, Vector3(-0.125, 0.245 + b * 0.004, 0.1), CHEST, 0.32)
	if r.own == "keris" or r.own == "spear" or r.own == "sumpit":
		p[J.ITEM_R] = Vector3(1.2 + sway * 0.05, 0.12, 0)
	else:
		p[J.ITEM_R] = Vector3(0.62 + sway * 0.06, 0, 0.12)

## The heavy blow: he rises and stretches as he gathers, both hands high, then comes down on the foe with all his
## weight, the front knee giving, and stays down a moment before he is back on guard. Lands 0.43 s in.
static func _heavy(p: PackedVector3Array, r: Anim.Rig, _t: float, k: float) -> void:
	var c := minf(k, 0.86)
	var up := Anim.hill(c, 0.0, 0.26, 0.31, 0.43)
	var down := smoothstep(0.33, 0.43, c) - smoothstep(0.6, 0.86, c)
	p[J.HIPS] = Vector3(0, -0.022 + up * 0.03 - down * 0.042, -up * 0.03 + down * 0.07)
	p[J.HIPR] = Vector3(-up * 0.12 + down * 0.2, -up * 0.3 + down * 0.25, 0)
	p[J.CHEST] = Vector3(0.05 - up * 0.3 + down * 0.42, -up * 0.3 + down * 0.3, 0)
	p[J.HEAD] = Vector3(up * 0.2 - down * 0.22, up * 0.4 - down * 0.4, 0)
	p[J.FOOT_L] = Vector3(0.014, 0, -0.05)
	p[J.LEG_L] = Vector3(down * 0.8, 0.5, 0.3)
	p[J.FOOT_R] = Vector3(-0.01, Anim.bump(c, 0.2, 0.43) * 0.045, 0.03 + down * 0.08)
	p[J.LEG_R] = Vector3(0, 0.1, 0.3)
	var h := Vector3(-0.13, 0.25, 0.09).lerp(Vector3(-0.07, 0.46, 0.0) if r.hangs[0] == 0 else Vector3(-0.2, 0.44, 0.04), up).lerp(Vector3(-0.03, 0.18, 0.23), down)   # (a basket: past the head, not through it)
	Anim.hand(p, R, h, CHEST, 0.3)
	Anim.hand(p, L, Vector3(0.11, 0.24, 0.1).lerp(Vector3(0.02, 0.44, 0.02), up).lerp(Vector3(0.05, 0.17, 0.2), down), CHEST, 0.3)
	p[J.ITEM_R] = Vector3(0.6, 0, 0.1).lerp(Vector3(-0.85, 0, 0.2), up).lerp(Vector3(1.5, 0.25, 0), down)
	p[J.FACE].y = 0.3 + down * 0.7
	p[J.EXPR].x = 2.0 if down > 0.2 else 0.0

## A blow met with the blade: it jumps up across him, he gives a little, and it is over.
static func _parry(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	_guard(p, r, t, k)
	var a := smoothstep(0.0, 0.05, k) * (1.0 - smoothstep(0.2, 0.38, k))
	p[J.HIPS] += Vector3(0, -a * 0.008, -a * 0.022)
	p[J.CHEST] += Vector3(-a * 0.2, -a * 0.25, 0)
	p[J.HEAD] += Vector3(-a * 0.1, 0.1 * a, 0)
	Anim.hand(p, R, Vector3(-0.125, 0.245, 0.1).lerp(Vector3(-0.02, 0.37, 0.17), a), CHEST, 0.3)
	p[J.ITEM_R] = p[J.ITEM_R].lerp(Vector3(-0.15, 0, 1.25), a)
	Anim.arm(p, L, 1.0 + a * 0.45, 0.38 + a * 0.2, 0.12, 0.95 - a * 0.3)

## Out of the way of a blow that is coming: low, the weight thrown to one side (cue.x), the trunk drawn back from it, the free
## hand before the chest, the weapon held clear for the answer. From a beast lower and farther (cue.y).
static func _dodge(p: PackedVector3Array, r: Anim.Rig, _t: float, k: float) -> void:
	var a := smoothstep(0.0, 0.12, k) * r.cue.y
	var s := -r.cue.x
	p[J.HIPS] = Vector3(s * 0.02 * a, -0.024 - a * 0.022, -a * 0.022)
	p[J.HIPR] = Vector3(-0.05 * a, -0.22 - s * 0.15 * a, -s * 0.06 * a)
	p[J.CHEST] = Vector3(0.05 - a * 0.28, -0.16 - s * 0.2 * a, -s * 0.24 * a)
	p[J.HEAD] = Vector3(0.1 * a, 0.3 + s * 0.15 * a, s * 0.12 * a)
	var lift := Anim.bump(k, 0.0, 0.2) * 0.026
	p[J.FOOT_L] = Vector3(0.016 + maxf(s, 0.0) * 0.03 * a, lift if s > 0.0 else 0.0, -0.03)
	p[J.FOOT_R] = Vector3(-0.016 + minf(s, 0.0) * 0.03 * a, lift if s < 0.0 else 0.0, 0.03)
	p[J.LEG_L] = Vector3(0.1, 0.4, 0.35)
	p[J.LEG_R] = Vector3(0.1, 0.3, 0.35)
	Anim.hand(p, L, Vector3(0.05, 0.27 + a * 0.02, 0.15), CHEST, 0.45)
	Anim.hand(p, R, Vector3(-0.15, 0.25 + a * 0.03, 0.02 - a * 0.03), CHEST, 0.5)
	p[J.ITEM_R] = Vector3(0.75, 0.2, 0.3)

## Struck: thrown back from the hips, the trunk wrung to one side (not always the same), the head snapping after,
## the arms flying out, a short step back to stay on his feet. Then he gathers himself.
static func _flinch(p: PackedVector3Array, r: Anim.Rig, _t: float, k: float) -> void:
	var a := smoothstep(0.0, 0.045, k) * (1.0 - smoothstep(0.17, 0.52, k))
	var side := 1.0 if fposmod(r.rnd(7) + floorf(r.t0 * 3.1) * 0.37, 1.0) > 0.5 else -1.0
	p[J.HIPS] = Vector3(0, -0.014 - a * 0.014, -a * 0.03)
	p[J.HIPR] = Vector3(-a * 0.12, side * a * 0.2, 0)
	p[J.CHEST] = Vector3(0.04 - a * 0.46, side * a * 0.48, side * a * 0.1)
	p[J.HEAD] = Vector3(-a * 0.42, -side * a * 0.2, side * a * 0.1)
	p[J.FOOT_L] = Vector3(0.012, 0, 0.02 - a * 0.03)
	p[J.LEG_L] = Vector3(0, 0.3, 0.2)
	p[J.FOOT_R] = Vector3(-0.012, Anim.bump(k, 0.0, 0.2) * 0.026, -0.02 - a * 0.045)
	p[J.LEG_R] = Vector3(0, 0.3, 0.2)
	Anim.arm(p, L, 0.35 + a * 0.75, 0.3 + a * 0.6, 0.0, 0.5 - a * 0.2)
	Anim.arm(p, R, 0.4 + a * 0.6, 0.3 + a * 0.5, 0.0, 0.6 - a * 0.2)
	p[J.ITEM_R] = Vector3(0.9 - a * 0.4, 0, 0.2 + a * 0.3)
	# ...knees deep, the arms out for balance, until he stands again
	var g := Anim.hill(k, 0.16, 0.3, 0.38, 0.6)
	p[J.HIPS].y -= g * 0.022
	p[J.CHEST].x += g * 0.26
	p[J.HEAD] += Vector3(-g * 0.2, sin(k * 22.0) * 0.07 * g, 0)
	p[J.ARM_L].z += g * 0.45
	p[J.ARM_R].z += g * 0.3
	if a < 0.15:
		Anim.mood(p, "focus")
