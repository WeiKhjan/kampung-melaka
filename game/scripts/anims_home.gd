class_name AnimsHome
extends RefCounted
## Coming home and going out: the door of the house.
##
##   door_open    both leaves taken by their edges and drawn open toward oneself, half a step back
##   door_close   turned back to the door on the verandah, the two leaves pushed shut with flat hands
##
## Look at one:  --sheet="s:petani:0:door_open:8"

const J := Anim.J
const L := Anim.L
const R := Anim.R
const ROOT := Anim.ROOT

static func install() -> void:
	Anim.register("door_open", {"fn": _door_open, "len": 0.9, "face": "calm"})
	Anim.register("door_close", {"fn": _door_close, "len": 0.9, "face": "calm"})

static func _feet(p: PackedVector3Array, r: Anim.Rig, back: float) -> void:
	var s := 0.7 if r.skirt else 1.0
	p[J.FOOT_L] = Vector3(0.03 * s, 0, 0.02 * s)
	p[J.FOOT_R] = Vector3(-0.03 * s, 0, (-0.02 - back) * s)
	p[J.LEG_L] = Vector3(0, 0.22, 0.12 * s)
	p[J.LEG_R] = Vector3(0, 0.3, 0.12 * s)

## Hands out to the middle of the door, then apart and back as the leaves come open; the body gives way with them.
static func _door_open(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var q := r.ph
	var out := Anim.hill(q, 0.0, 0.22, 0.34, 0.5)      # reaching for the leaves
	var draw := Anim.seg(q, 0.34, 0.8)                 # drawing them open
	_feet(p, r, draw * 0.03)
	p[J.HIPS] = Vector3(0, -0.006 - out * 0.008, -draw * 0.014)
	p[J.CHEST] = Vector3(0.2 * out - 0.08 * draw, 0, 0)
	p[J.HEAD] = Vector3(0.12 * out, 0, 0)
	for side: int in [L, R]:
		var s := 1.0 if side == L else -1.0
		var at := Vector3(s * 0.06, 0.2, 0.06).lerp(Vector3(s * 0.035, 0.25, 0.2), maxf(out, 1.0 - Anim.seg(q, 0.5, 0.62)) if q < 0.62 else 0.0)
		at = at.lerp(Vector3(s * 0.15, 0.24, 0.1), draw)
		Anim.hand(p, side, at, ROOT, 0.3)
	p[J.FACE] = Vector3(0, 0.1, 0)

## Both palms on the leaves and a push from the shoulders; a look at the latch, and done.
static func _door_close(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var q := r.ph
	var push := Anim.hill(q, 0.08, 0.42, 0.62, 0.9)
	_feet(p, r, 0.02 - push * 0.02)
	p[J.HIPS] = Vector3(0, -0.006, push * 0.014)
	p[J.CHEST] = Vector3(0.06 + 0.2 * push, 0, 0)
	p[J.HEAD] = Vector3(0.1 + 0.08 * push, 0, 0)
	for side: int in [L, R]:
		var s := 1.0 if side == L else -1.0
		var at := Vector3(s * 0.12, 0.22, 0.08).lerp(Vector3(s * 0.045, 0.26, 0.21), push)
		Anim.hand(p, side, at, ROOT, 0.3)
	p[J.FACE] = Vector3(0, 0.05, 0)
