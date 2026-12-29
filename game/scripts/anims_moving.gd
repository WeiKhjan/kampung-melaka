class_name AnimsMoving
extends RefCounted
## What people do when goods are moved (Moving): two taking up one pole and setting it down, the driver of the buffalo
## sledge, the raftsman of the log raft.
##   the sling     sling_up, sling_down (the walk between is carry_pair, of AnimsLife)
##
## Look at one:  --sheet="s:petani:0:sling_up:6"

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const ROOT := Anim.ROOT
const HEAD := Anim.HEAD
const CHEST := Anim.CHEST
const HIPS := Anim.HIPS

static func install() -> void:
	Anim.register("sling_up", {"fn": _sling_up, "len": 0.6, "loop": false, "face": "focus", "blend": 0.15})
	Anim.register("sling_down", {"fn": _sling_down, "len": 0.5, "loop": false, "face": "focus", "blend": 0.12})

# ---------- the sling ----------

## Under the pole: knees bent and the right shoulder down to it, the hand on it, and up together (e: 1 = the load stands).
static func _under(p: PackedVector3Array, r: Anim.Rig, e: float) -> void:
	var s := 0.8 if r.skirt else 1.0
	p[J.FOOT_L] = Vector3(0.018, 0, 0.024 * s)
	p[J.FOOT_R] = Vector3(-0.018, 0, -0.02 * s)
	p[J.LEG_L] = Vector3(0, 0.25, 0.3 * e)
	p[J.LEG_R] = Vector3(0, 0.25, 0.3 * e)
	p[J.HIPS] = Vector3(0, -0.07 * e, -0.01 * e)
	p[J.HIPR] = Vector3(0.1 * e, 0, 0)
	p[J.CHEST] = Vector3(0.16 * e, 0, 0.1 * e + 0.07 * (1.0 - e))
	p[J.HEAD] = Vector3(-0.1 * e + 0.03 * (1.0 - e), 0.06, -0.14 * (1.0 - e) - 0.2 * e)
	Anim.hand(p, R, Vector3(-0.115, 0.335, 0.125), CHEST, 0.2)
	Anim.reach(p, L, Vector3(-0.02, 0.33, 0.13), e, CHEST, 0.3)
	p[J.EXPR] = Vector3(4.0 if e > 0.3 and e < 0.9 else 0.0, 0, 0)

static func _sling_up(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_under(p, r, 1.0 - smoothstep(0.15, 0.95, r.ph))

static func _sling_down(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	_under(p, r, smoothstep(0.0, 0.8, r.ph))
