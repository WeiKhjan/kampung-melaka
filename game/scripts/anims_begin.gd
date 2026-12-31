class_name AnimsBegin
extends RefCounted
## The movements of the small beginnings (beginnings.gd, hill_days.gd). Led from outside, as in anims_rice.gd: cue2 is a
## point in the figure's own space; what cue.x, y and z mean is said at each. See anim.gd.

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const CHEST := Anim.CHEST
const ROOT := Anim.ROOT
const HELD := Vector3(0.0, 0.232, 0.128)       # the child in her arms...
const LOWERED := Vector3(0.0, 0.186, 0.182)    # ...and held down for its bath (Beginnings.Bath puts it there)
const SIDE_BY_SIDE := 0.27                     # how far apart those stand who tread the yarn

static func install() -> void:
	for id: String in ["shell", "flag", "dibble", "twig", "gourd"]:
		Anim.register_item("bb_" + id, ModelsBegin.mesh.bind(id), "r")
	Anim.register_item("bb_seeds", ModelsBegin.mesh.bind("seeds"), "l")
	Anim.register_item("bb_skein", ModelsBegin.mesh.bind("skein:5"), "both")
	var walk := {"len": 1.0, "stride": 0.19, "rate_max": 2.2, "pace": 0.27, "face": "calm"}
	Anim.register("bb_touch", {"fn": AnimsHands._act, "len": 4.0, "face": "happy"})      # (hd_act, for the hand laid on the child's cloth)
	Anim.register("bb_flag", walk.merged({"fn": _flag, "items": {"r": "bb_flag"}, "face": "happy"}, true))
	Anim.register("bb_child", walk.merged({"fn": _child}))
	Anim.register("bb_reap", walk.merged({"fn": _reap, "items": {"r": "rice_knife", "l": "padi_cut"}, "face": "focus"}, true))
	Anim.register("bb_halt", {"fn": _halt, "len": 4.0, "face": "calm"})
	Anim.register("bb_snap", {"fn": _snap, "len": 4.0, "items": {"r": "bb_twig"}, "face": "focus"})
	Anim.register("bb_dibble", walk.merged({"fn": _dibble, "items": {"r": "bb_dibble"}, "face": "focus"}, true))
	Anim.register("bb_drop", walk.merged({"fn": _drop, "items": {"l": "bb_seeds"}}))
	Anim.register("bb_tread", {"fn": _tread, "len": 1.4, "face": "laugh"})

## The red cloth on its pole, upright before the breast.
static func _flag(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsRice._tread(p, r, t)
	p[J.CHEST].x = 0.0
	Anim.tool(p, Vector3(-0.03, 0.2, 0.125), Vector3(0.04, 0, 0.03 * sin(t * 1.3)), 0.085)

## A small child on both forearms, its head on the left. cue.z 0..1: held down for its bath; cue.y 0..1: how far the
## right hand has left it to go to cue2.
static func _child(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsRice._tread(p, r, t)
	var low := clampf(r.cue.z, 0.0, 1.0)
	var w := clampf(r.cue.y, 0.0, 1.0)
	p[J.CHEST].x = 0.03 + 0.16 * low
	p[J.HIPR].x += 0.1 * low
	p[J.HIPS] += Vector3(0, -0.018 * low, -0.032 * low)
	p[J.HEAD] = Vector3(0.12 - 0.1 * low, 0.1 + 0.12 * low, 0)
	var q := HELD.lerp(LOWERED, low)
	Anim.hand(p, L, q + Vector3(0.052, -0.012, 0.012), ROOT, 0.5)
	Anim.hand(p, R, (q + Vector3(-0.05, -0.014, 0.014)).lerp(r.cue2, w), ROOT, 0.5)
	p[J.HND_L] = Vector3(-0.7, 0, 0)
	p[J.HND_R] = Vector3(-0.7 * (1.0 - w) + 0.2 * w, 0, 0)
	p[J.ITEM_R] = Vector3(0, 0, r.cue.x * w)      # (cue.x: how far the shell is tipped)

## Cutting ear by ear on the way, step after step: the right hand goes to cue2, cue.y 0..1, the left holds what is cut.
static func _reap(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsRice._tread(p, r, t)
	var w := clampf(r.cue.y, 0.0, 1.0)
	p[J.CHEST] += Vector3(0.14 + 0.16 * w, clampf(r.cue2.x, -0.2, 0.2) * w, 0)
	p[J.HIPR].x += 0.08 * w
	p[J.HEAD] = Vector3(0.1, 0, 0)
	Anim.hand(p, L, Vector3(0.06, 0.2, 0.12), ROOT, 0.4)
	Anim.hand(p, R, Vector3(-0.03, 0.215, 0.135).lerp(r.cue2, w), ROOT, 0.4)
	p[J.ITEM_L] = Vector3(0.15, 0, -0.15)
	p[J.HND_R] = Vector3(0.35, 0, -0.2 * w)

## "Stop. Listen." The flat hand is raised beside the head; cue.y 0..1: how far.
static func _halt(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t * 0.4)
	var w := clampf(r.cue.y, 0.0, 1.0)
	Anim.hand(p, R, Vector3(-0.115, 0.19, 0.05).lerp(Vector3(-0.155, 0.42, 0.12), w), CHEST, 0.45)
	p[J.HND_R] = Vector3(-1.1 * w, 0, 0)
	p[J.HEAD] = Vector3(-0.04 * w, 0, 0.06 * w)

## A twig is broken before the breast and looked at. cue.x: seconds.
const SNAP := 1.1
static func _snap(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t * 0.5)
	var c := r.cue.x
	var up := smoothstep(0.0, 0.7, c)
	var broke := smoothstep(SNAP - 0.06, SNAP + 0.06, c)
	var bend := smoothstep(0.6, SNAP, c) * (1.0 - broke)
	p[J.CHEST].x = 0.06
	p[J.HEAD] = Vector3(0.16, 0, 0)
	Anim.hand(p, R, Vector3(-0.026 - 0.014 * broke, 0.18 + 0.055 * up, 0.12 + 0.012 * bend), CHEST, 0.4)
	Anim.hand(p, L, Vector3(0.03 + 0.024 * broke, 0.18 + 0.055 * up - 0.05 * smoothstep(1.6, 2.2, c), 0.12 + 0.012 * bend), CHEST, 0.4)
	p[J.ITEM_R] = Vector3(0.2, 0, -1.2 + 0.9 * broke)

## Making holes, step by step, in a row with others. cue2: where the foot of the stick goes (y: how high it is above the
## ground); cue.y 0..1: how hard it comes down just now.
static func _dibble(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsRice._tread(p, r, t)
	var q := r.cue2
	var hit := clampf(r.cue.y, 0.0, 1.0)
	p[J.CHEST] = Vector3(0.1 + 0.14 * hit, clampf(q.x * 0.9, -0.12, 0.12), 0)
	p[J.HIPS].y -= 0.008 * hit
	p[J.HEAD] = Vector3(0.12, 0, 0)
	var foot := Vector3(q.x, q.y, q.z)
	var grip := Vector3(q.x * 0.55 - 0.012, q.y + 0.235, 0.15)     # (the stick is 0.24 long below the hand)
	var d := (grip - foot).normalized()
	Anim.hand(p, R, grip, ROOT, 0.4)
	Anim.hand(p, L, grip + d * 0.085, ROOT, 0.4)
	p[J.ITEM_R] = Vector3(atan2(d.z, d.y), 0, -atan2(d.x, d.y))

## Behind him with the seed: from the basket on the left forearm (cue.z 0..1: the hand is in it) to the hole (cue2).
static func _drop(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsRice._tread(p, r, t)
	var w := clampf(r.cue.y, 0.0, 1.0)
	p[J.CHEST] += Vector3(0.12 + 0.3 * w, clampf(r.cue2.x, -0.15, 0.15) * w, 0)
	p[J.HIPR].x += 0.14 * w
	p[J.HIPS].z -= 0.02 * w
	p[J.HEAD] = Vector3(0.12 - 0.06 * w, 0, 0)
	Anim.hand(p, L, Vector3(0.075, 0.2, 0.095), ROOT, 0.45)
	p[J.HND_L] = Vector3(-0.6, 0, 0)
	p[J.ITEM_L] = Vector3(0, 0, 0)
	Anim.hand(p, R, Vector3(0.045, 0.222, 0.12).lerp(r.cue2, w), ROOT, 0.4)
	p[J.HND_R] = Vector3(0.5, 0, 0.35 * sin(t * 15.0) * smoothstep(0.85, 1.0, w))

## Treading, arm in arm: cue.x seconds of the common step, cue.y / cue.z 1: somebody stands at her left / right.
static func _tread(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var a := r.cue.x * TAU / 1.4
	var l := maxf(0.0, sin(a))
	var o := maxf(0.0, -sin(a))
	var slip := Anim.bump(fposmod(r.cue.x, 25.2), 13.0, 14.6)     # now and then a foot slides and they hold on
	p[J.HIPS] = Vector3(-0.014 * sin(a), -0.012 - 0.008 * cos(a * 2.0) - 0.012 * slip, 0)
	p[J.HIPR] = Vector3(0.03, 0, 0.05 * sin(a))
	p[J.CHEST] = Vector3(0.05 + 0.1 * slip, 0, -0.06 * sin(a) + 0.12 * slip)
	p[J.HEAD] = Vector3(0.08 - 0.12 * slip, 0.12 * sin(t * 0.6 + r.rnd(3) * 6.0), 0.05 * sin(a))
	Anim.foot(p, L, Vector3(0, 0.05 * l, 0.022 * l), 0.25 * l, 0.1, 0.12)
	Anim.foot(p, R, Vector3(0, 0.05 * o, 0.022 * o), 0.25 * o, 0.1, 0.12)
	var reach := SIDE_BY_SIDE - 0.066
	Anim.hand(p, L, Vector3(0.078, 0.185, 0.07).lerp(Vector3(reach, 0.312, 0.05), r.cue.y), ROOT, 0.35)
	Anim.hand(p, R, Vector3(-0.078, 0.185, 0.07).lerp(Vector3(-reach, 0.312, 0.05), r.cue.z), ROOT, 0.35)
	p[J.HND_L] = Vector3(0.3 * r.cue.y, 0, 0)
	p[J.HND_R] = Vector3(0.3 * r.cue.z, 0, 0)
	if slip > 0.3:
		p[J.FACE] = Vector3(0.0, 0.9, 0.8)
