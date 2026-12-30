class_name AnimsMoving
extends RefCounted
## What people do when goods are moved (Moving): two taking up one pole and setting it down, the driver of the buffalo
## sledge, the raftsman of the log raft.
##   the sling     sling_up, sling_down (the walk between is carry_pair, of AnimsLife)
##   the sledge    sledge_lead (at the buffalo's shoulder, on its right, a hand on the yoke, the switch in the other),
##                 sledge_stand, sledge_ride (sitting on the empty sledge), sledge_pat, sledge_harness (putting it to
##                 and taking it off), sledge_take (the sledge taken down from the fence, stood up again), sledge_drag
##   the raft      raft_lash (kneeling at the water, tying the logs; cutting them loose again), raft_push (off from
##                 the bank), raft_fend (the pole out against the bank at a bend), raft_duck (down under a bridge),
##                 raft_wait (holding it back on the pole); under way the raftsman poles as in a sampan (pole_boat)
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
	Anim.register_item("sledge_switch", _switch, "r")
	Anim.register("sledge_lead", {"fn": _lead, "len": 0.8, "stride": 0.2, "rate_max": 2.6, "pace": 0.42, "items": {"r": "sledge_switch"}, "face": "calm"})
	Anim.register("sledge_stand", {"fn": _stand, "len": 5.0, "items": {"r": "sledge_switch"}, "face": "calm"})
	Anim.register("sledge_ride", {"fn": _ride, "len": 4.0, "items": {"r": "sledge_switch"}, "seated": true, "face": "happy"})
	Anim.register("sledge_pat", {"fn": _pat, "len": 1.7, "items": {"r": "sledge_switch"}, "face": "happy"})
	Anim.register("sledge_harness", {"fn": _harness, "len": 2.4, "face": "focus"})
	Anim.register("sledge_take", {"fn": _take, "len": 1.0, "loop": false, "face": "focus", "blend": 0.15})
	Anim.register("sledge_drag", {"fn": _drag, "len": 0.7, "stride": 0.22, "rate_max": 3.0, "pace": 0.5, "face": "focus"})
	Anim.register_item("raft_pole", _raft_pole, "r")
	Anim.register("raft_lash", {"fn": _lash, "len": 2.2, "face": "focus"})
	Anim.register("raft_push", {"fn": _push, "len": 1.5, "loop": false, "items": {"r": "raft_pole"}, "face": "focus"})
	Anim.register("raft_fend", {"fn": _fend, "len": 1.8, "items": {"r": "raft_pole"}, "face": "focus"})
	Anim.register("raft_duck", {"fn": _duck, "len": 2.0, "items": {"r": "raft_pole"}, "face": "focus"})
	Anim.register("raft_wait", {"fn": _wait, "len": 3.0, "items": {"r": "raft_pole"}, "face": "calm"})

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

# ---------- the sledge ----------

## A light switch of rattan: held at its thick end, the thin end up.
static func _switch() -> ArrayMesh:
	var b := MB.new()
	b.tube(PackedVector3Array([Vector3(0, -0.03, 0), Vector3(0, 0.1, 0), Vector3(0.004, 0.22, 0), Vector3(0.016, 0.31, 0)]), 0.0048, Color(0.74, 0.6, 0.36), MB.BAMBOO, 4, 0.0018)
	return b.build()

## The animal goes on the driver's left (they walk at its right shoulder).
const YOKE_END := Vector3(0.155, 0.31, 0.08)

static func _walk_low(p: PackedVector3Array, r: Anim.Rig, lean: float) -> float:
	var q := AnimsCore._haste(r)
	var s := lerpf(0.05, 0.082, q) * (lerpf(0.82, 0.88, q) if r.skirt else 1.0)
	var duty := lerpf(0.56, 0.42, q)
	r.stride = 2.0 * s / duty
	var a := r.ph * TAU
	AnimsCore._gait(p, a, 0.007, 0.006, 0.07, lean)
	AnimsCore._step(p, L, r.ph, s, 0.026 + q * 0.008, duty)
	AnimsCore._step(p, R, fposmod(r.ph + 0.5, 1.0), s, 0.026 + q * 0.008, duty)
	return a

static func _lead(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var a := _walk_low(p, r, 0.06)
	Anim.hand(p, L, YOKE_END + Vector3(0, sin(a * 2.0) * 0.004, 0), ROOT, 0.3)
	p[J.HEAD] = Vector3(p[J.HEAD].x + 0.03, p[J.HEAD].y + 0.2, p[J.HEAD].z)
	# the switch is carried low; now and then it is lifted and laid lightly on the animal's back
	var c := fposmod(t + r.seed * 0.37, 8.0)
	var touch := Anim.hill(c, 6.4, 6.9, 7.2, 7.8)
	Anim.hand(p, R, Vector3(-0.112, 0.19 + sin(a) * 0.006, 0.05 - cos(a) * 0.03).lerp(Vector3(-0.02, 0.33, 0.02), touch), CHEST, 0.25)
	p[J.ITEM_R] = Vector3(1.95, 0, 0.15).lerp(Vector3(-0.9 + sin(c * 14.0) * 0.14 * touch, 0, -1.2), touch)
	p[J.CHEST].y += 0.25 * touch

static func _stand(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var b := sin(t * 1.7)
	p[J.FOOT_L] = Vector3(0.012, 0, 0.01)
	p[J.FOOT_R] = Vector3(-0.014, 0, -0.012)
	p[J.HIPS] = Vector3(-0.006, -0.004, 0)
	p[J.CHEST] = Vector3(0.03 + b * 0.012, 0.12, 0)
	p[J.HEAD] = Vector3(0.05, 0.3 + sin(t * 0.6) * 0.25, 0)
	Anim.hand(p, L, YOKE_END, ROOT, 0.3)
	Anim.hand(p, R, Vector3(-0.115, 0.185, 0.04), CHEST, 0.2)
	p[J.ITEM_R] = Vector3(2.2, 0, 0.1)

## On the empty sledge on the way home: cross-legged, swaying with it, the switch across the knees; a look round.
static func _ride(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var b := sin(t * 2.3 + r.seed)
	Anim.seat(p, Anim.CROSSED)
	p[J.HIPS] += Vector3(0, 0, -0.01)
	p[J.CHEST] = Vector3(0.1 + b * 0.02, sin(t * 0.7) * 0.1, b * 0.035)
	p[J.HEAD] = Vector3(-0.05, sin(t * 0.45 + 1.0) * 0.45, -b * 0.03)
	Anim.hand(p, L, Vector3(0.07, 0.1, 0.09), ROOT, 0.3)
	Anim.hand(p, R, Vector3(-0.07, 0.105, 0.1), ROOT, 0.3)
	p[J.ITEM_R] = Vector3(1.5, 0, -1.2)
	p[J.EXPR] = Vector3(1, 0, 0)

## A pat for the animal while it stands: the left hand on its neck, stroking; the body turned to it.
static func _pat(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var stroke := sin(t * 4.2)
	p[J.FOOT_L] = Vector3(0.016, 0, 0.012)
	p[J.FOOT_R] = Vector3(-0.012, 0, -0.01)
	p[J.HIPS] = Vector3(0.008, -0.006, 0.006)
	p[J.CHEST] = Vector3(0.12, 0.1, 0.03 * stroke)
	p[J.HEAD] = Vector3(0.12, 0.1, 0.05)
	Anim.hand(p, L, Vector3(0.05, 0.345 + 0.008 * stroke, 0.2 + 0.03 * stroke), ROOT, 0.4)
	Anim.hand(p, R, Vector3(-0.05, 0.3, 0.19), ROOT, 0.3)
	p[J.ITEM_R] = Vector3(2.4, 0, 0.5)
	p[J.HND_L] = Vector3(0.5, 0, 0)
	p[J.EXPR] = Vector3(1, 1, 0)

## Putting the buffalo to the sledge, or taking it off: bent at its shoulder, both hands at the yoke's end, then down
## along the trace, a pull to try the knot.
static func _harness(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var q := r.ph
	var low := Anim.hill(q, 0.38, 0.52, 0.8, 0.95)
	var tie := sin(t * 9.0) * (1.0 - low)
	var pull := Anim.bump(q, 0.6, 0.78)
	p[J.FOOT_L] = Vector3(0.02, 0, 0.018)
	p[J.FOOT_R] = Vector3(-0.02, 0, -0.02)
	p[J.LEG_L] = Vector3(0, 0.2, 0.2 * low)
	p[J.LEG_R] = Vector3(0, 0.25, 0.2 * low)
	p[J.HIPS] = Vector3(0, -0.012 - 0.05 * low, -0.012 * low + 0.02 * pull)
	p[J.HIPR] = Vector3(0.08 + 0.1 * low, 0, 0)
	p[J.CHEST] = Vector3(0.2 + 0.3 * low - 0.12 * pull, 0, 0)
	p[J.HEAD] = Vector3(0.05 - 0.2 * low, 0, 0)
	var at := Vector3(0.0, 0.31, 0.17).lerp(Vector3(0.0, 0.2, 0.15 - 0.04 * pull), low)
	Anim.hand(p, L, at + Vector3(0.028, 0.006 * tie, 0.0), ROOT, 0.45)
	Anim.hand(p, R, at + Vector3(-0.028, -0.006 * tie, 0.01 * tie), ROOT, 0.45)

## The sledge taken down from the fence (and, played the same, heaved up against it): both hands high on it, a step
## back as it comes over, down to the ground with it.
static func _take(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var e := smoothstep(0.15, 0.9, r.ph)
	p[J.FOOT_L] = Vector3(0.024, 0, 0.02 - 0.03 * e)
	p[J.FOOT_R] = Vector3(-0.024, 0, -0.02 - 0.02 * e)
	p[J.LEG_L] = Vector3(0, 0.25, 0.25 * e)
	p[J.LEG_R] = Vector3(0, 0.25, 0.25 * e)
	p[J.HIPS] = Vector3(0, -0.01 - 0.07 * e, -0.02 * e)
	p[J.HIPR] = Vector3(0.14 * e, 0, 0)
	p[J.CHEST] = Vector3(-0.08 + 0.48 * e, 0, 0)
	p[J.HEAD] = Vector3(-0.2 * e, 0, 0)
	Anim.hand(p, BOTH, Vector3(0.07, 0.4, 0.16).lerp(Vector3(0.07, 0.1, 0.2), e), ROOT, 0.45)

## Drawing the empty sledge by its rope: leaning into it, the right hand low behind with the rope.
static func _drag(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var a := _walk_low(p, r, 0.3)
	Anim.hand(p, R, Vector3(-0.1, 0.17 + sin(a * 2.0) * 0.004, -0.09), CHEST, 0.1)
	Anim.arm(p, L, -cos(a) * 0.5, 0.2, 0.1, 0.5)

# ---------- the raft ----------

## The raftsman's pole: longer than a sampan's, held a third of the way up.
static func _raft_pole() -> ArrayMesh:
	var b := MB.new()
	b.tube(PackedVector3Array([Vector3(0, -0.36, 0), Vector3(0, 0.0, 0), Vector3(0, 0.5, 0)]), 0.0075, Color(0.74, 0.64, 0.4), MB.BAMBOO, 5, 0.006)
	for y: float in [-0.2, 0.05, 0.3]:
		b.torus(0.0078, 0.002, 0, y, 0, Color(0.5, 0.42, 0.26), MB.BAMBOO, 5, 3)
	return b.build()

## Kneeling at the water's edge: reaching down and forward with both hands, a turn of rattan round, pulled tight.
static func _lash(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var q := r.ph
	var out := Anim.hill(q, 0.0, 0.25, 0.55, 0.7)
	var pull := Anim.bump(q, 0.6, 0.95)
	var wind := sin(t * 8.0) * out * (1.0 - pull)
	Anim.seat(p, Anim.KNEEL)
	p[J.HIPR] = Vector3(0.12 + 0.1 * out, 0, 0)
	p[J.CHEST] = Vector3(0.3 + 0.28 * out - 0.3 * pull, 0.1 * wind, 0)
	p[J.HEAD] = Vector3(-0.15 * out + 0.1 * pull, 0, 0)
	var at := Vector3(0.0, 0.06, 0.2).lerp(Vector3(0.0, 0.03, 0.27), out).lerp(Vector3(0.0, 0.17, 0.14), pull)
	Anim.hand(p, L, at + Vector3(0.035, 0.012 * wind, 0.01 * wind), ROOT, 0.5)
	Anim.hand(p, R, at + Vector3(-0.035, -0.012 * wind, -0.01 * wind), ROOT, 0.5)
	p[J.EXPR] = Vector3(4.0 if pull > 0.3 else 0.0, 0, 0)

static func _legs(p: PackedVector3Array, r: Anim.Rig, bend: float) -> void:
	var s := 0.7 if r.skirt else 1.0
	p[J.FOOT_L] = Vector3(0.04 * s, 0, 0.035 * s)
	p[J.FOOT_R] = Vector3(-0.04 * s, 0, -0.035 * s)
	p[J.LEG_L] = Vector3(0, 0.22, 0.14 * s + 0.2 * bend)
	p[J.LEG_R] = Vector3(0, 0.3, 0.14 * s + 0.2 * bend)
	p[J.HIPS] = Vector3(0, -0.012 - 0.075 * bend, 0)

## Off from the bank: the pole set against it to the left, the whole weight leaned on it, the raft swings out.
static func _push(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var e := smoothstep(0.1, 0.8, r.ph)
	_legs(p, r, 0.35 * e)
	p[J.HIPS] += Vector3(-0.02 * e, 0, 0)
	p[J.HIPR] = Vector3(0.05, 0.5, 0)
	p[J.CHEST] = Vector3(0.12 + 0.2 * e, 0.4, 0.1 * e)
	p[J.HEAD] = Vector3(0, 0.3, 0)
	Anim.tool(p, Vector3(0.04, 0.26, 0.14).lerp(Vector3(-0.03, 0.22, 0.02), e), _mix3(Vector3(0.5, 0, -1.0), Vector3(0.2, 0, -1.35), e), 0.14, ROOT, 0.5)

static func _mix3(a: Vector3, c: Vector3, k: float) -> Vector3:
	return a.lerp(c, k)

## At a bend: the pole out over the side against the bank, a push, and in again.
static func _fend(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var q := r.ph
	var out := Anim.hill(q, 0.05, 0.3, 0.6, 0.9)
	var shove := Anim.bump(q, 0.3, 0.6)
	_legs(p, r, 0.25 * out)
	p[J.HIPR] = Vector3(0.05, -0.35 * out, 0)
	p[J.CHEST] = Vector3(0.14 + 0.14 * shove, -0.4 * out, -0.08 * out)
	p[J.HEAD] = Vector3(-0.05, -0.3 * out, 0)
	Anim.tool(p, Vector3(-0.1, 0.27, 0.12).lerp(Vector3(-0.16 - 0.05 * shove, 0.24, 0.05), out), _mix3(Vector3(0.36, 0, -0.1), Vector3(0.3, 0, 1.25), out), 0.14, ROOT, 0.5)

## Under a bridge: down on the heels, the pole laid flat along the raft.
static func _duck(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.SQUAT)
	p[J.HIPR] = Vector3(0.16, 0, 0)
	p[J.CHEST] = Vector3(0.42, 0, 0)
	p[J.HEAD] = Vector3(-0.1, sin(t * 0.9) * 0.2, 0)
	Anim.hand(p, R, Vector3(-0.08, 0.1, 0.12), ROOT, 0.3)
	Anim.hand(p, L, Vector3(0.07, 0.11, 0.1), ROOT, 0.3)
	p[J.ITEM_R] = Vector3(1.5, 0, 0)

## Holding the raft back for a sampan to cross: the pole planted ahead, leaning against it.
static func _wait(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var b := sin(t * 1.6)
	_legs(p, r, 0.15)
	p[J.CHEST] = Vector3(-0.06 + b * 0.02, 0.1, 0)
	p[J.HEAD] = Vector3(0, sin(t * 0.7) * 0.3, 0)
	Anim.tool(p, Vector3(-0.09, 0.29, 0.14), Vector3(0.55, 0, -0.05), 0.12, ROOT, 0.5)
