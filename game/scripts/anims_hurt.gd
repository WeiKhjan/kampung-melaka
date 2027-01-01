class_name AnimsHurt
extends RefCounted
## What a wounded warrior has on and how he bears himself while he waits for a bed (see Wounded).
##
## The sign of the wound is a thing in a slot of the figure, not part of its dress, so it sits on any warrior whatever
## he wears: the arm in a cloth sling ("sling", on the chest; Anim.pose lays the left arm into it in every animation,
## see wear) or a white band wound aslant round the head, with a pad over the ear ("head_wrap"). A plain walking
## staff ("tongkat") for the way, a water gourd ("gourd") for a drink on the mat, and over the knees of who sits and
## waits the same cloth the sick have over them in the Infirmary ("lap_cloth", "lap_cloth_edge").
##
## Nobody here is in pain: the faces are calm, the movements those of somebody resting and being looked after.
##   hurt_sit    on the mat or on the edge of the verandah: watching the ring, shifting the weight, a look round
##   hurt_drink  a long drink from the gourd
##   hurt_hail   a hand lifted to whoever passes
##   hurt_doze   the head sinking, at night where there is no room to lie
##   hurt_lie    on the back on the mat, asleep
##   hurt_walk   the slow way to the mat or to the bed, on the staff
##   hurt_well   the bandage is off: both arms up and a stretch

const J := Anim.J
const L := Anim.L
const R := Anim.R
const CHEST := Anim.CHEST
const ROOT := Anim.ROOT
const HIPS := Anim.HIPS
const HEAD := Anim.HEAD

const LINEN := Color(0.97, 0.95, 0.89)
const LINEN_D := Color(0.86, 0.83, 0.74)
const GOURD := Color(0.84, 0.66, 0.34)
const DRINK := 5.0   # seconds a drink takes

## The signs a wounded warrior may wear (Unit.hurt, Rig.hurt): a sum of these.
const SLING := 1
const WRAP := 2

static func install() -> void:
	Anim.register_item("sling", _sling, "back")
	Anim.register_item("head_wrap", _head_wrap, "head")
	Anim.register_item("tongkat", _tongkat, "r")
	Anim.register_item("gourd", _labu, "r")
	Anim.register_item("lap_cloth", _lap_cloth.bind(false), "prop")
	Anim.register_item("lap_cloth_edge", _lap_cloth.bind(true), "prop")
	Anim.register("hurt_sit", {"fn": _sit, "len": 30.0, "seated": true, "face": "calm", "blend": 0.5})
	Anim.register("hurt_drink", {"fn": _drink, "len": DRINK, "seated": true, "loop": false, "face": "calm", "items": {"r": "gourd"}, "blend": 0.4})
	Anim.register("hurt_hail", {"fn": _hail, "len": 2.6, "seated": true, "face": "happy", "blend": 0.3})
	Anim.register("hurt_doze", {"fn": _doze, "len": 9.0, "seated": true, "face": "sleep", "blend": 0.6})
	Anim.register("hurt_lie", {"fn": _lie, "len": 6.0, "lying": true, "face": "sleep", "items": {"prop2": "blanket"}, "blend": 0.6})
	Anim.register("hurt_walk", {"fn": _walk, "len": 0.9, "stride": 0.2, "rate_max": 1.8, "pace": 0.4, "items": {"r": "tongkat"}, "face": "calm", "blend": 0.35})
	Anim.register("hurt_well", {"fn": _well, "len": 1.8, "loop": false, "face": "cheer", "blend": 0.3})

# ---------- what is worn and carried ----------

## The slot "back" lies on the shoulder blades (0, 0.23, -0.085 of the chest): the sling is built round the chest from there.
static func _sling() -> ArrayMesh:
	var b := MB.new()
	var o := Vector3(0, -0.23, 0.085)
	var elbow := Vector3(0.108, 0.2, 0.035) + o
	var wrist := Vector3(0.012, 0.212, 0.104) + o
	# the cradle: a broad fold of cloth under the forearm, from the elbow to the knuckles
	b.tube(PackedVector3Array([elbow + Vector3(0.012, -0.004, -0.012), elbow.lerp(wrist, 0.35) + Vector3(0, -0.008, 0.004), elbow.lerp(wrist, 0.75) + Vector3(0, -0.006, 0.004), wrist + Vector3(-0.012, 0, 0.006)]), 0.046, LINEN, MB.COTTON, 7, 0.04)
	# the two ends go up over the far shoulder and round the neck, where they are knotted
	var neck_r := Vector3(-0.05, 0.305, 0.02) + o
	var nape := Vector3(0.0, 0.318, -0.05) + o
	var neck_l := Vector3(0.062, 0.305, 0.0) + o
	b.tube(PackedVector3Array([wrist + Vector3(-0.012, 0.02, 0.004), Vector3(-0.03, 0.262, 0.085) + o, neck_r, nape]), 0.027, LINEN, MB.COTTON, 5, 0.017)
	b.tube(PackedVector3Array([elbow + Vector3(0.0, 0.026, -0.004), Vector3(0.092, 0.262, 0.03) + o, neck_l, nape]), 0.023, LINEN_D, MB.COTTON, 5, 0.017)
	# a fold along the cloth, so that it is a cloth and not a white sleeve
	b.tube(PackedVector3Array([elbow + Vector3(0.016, 0.022, 0.03), elbow.lerp(wrist, 0.5) + Vector3(0.022, 0.024, 0.036), wrist + Vector3(-0.004, 0.028, 0.036)]), 0.0085, LINEN_D.darkened(0.12), MB.COTTON, 4, 0.006)
	b.sph(0.02, nape.x + 0.012, nape.y + 0.004, nape.z - 0.004, LINEN, MB.COTTON, Vector3(1.2, 0.9, 0.9), 6, 4)
	return b.build()

## The slot "head" is given to this one at the neck (see Anim._solve): linen wound aslant round the head, low over
## the right ear and high on the left, over whatever is worn on the head; a pad under it at the ear, and the knot
## with its two ends at the back.
static func _head_wrap() -> ArrayMesh:
	var b := MB.new()
	# two turns of a flat band, close to the head: where a hat is worn they run under it and show below its rim
	for q: Array in [[0.153, 0.156, 0.052, -0.25, LINEN], [0.157, 0.16, 0.036, -0.12, LINEN_D]]:
		var r0: float = q[0]
		var hh: float = q[2] * 0.5
		b.lathe(PackedVector2Array([Vector2(r0, -hh), Vector2(r0 + 0.011, -hh * 0.6), Vector2(r0 + 0.011, hh * 0.6), Vector2(r0, hh)]), 0, q[1], -0.004, q[4], MB.COTTON, 16, Vector3(0, 0, q[3]))
	b.sph(0.058, -0.151, 0.104, 0.004, LINEN, MB.COTTON, Vector3(0.42, 1.0, 1.0), 7, 4)   # the pad over the right ear
	b.sph(0.027, -0.06, 0.13, -0.15, LINEN, MB.COTTON, Vector3.ONE, 6, 4)              # the knot behind it, and its two ends
	b.tube(PackedVector3Array([Vector3(-0.06, 0.13, -0.15), Vector3(-0.085, 0.085, -0.165), Vector3(-0.08, 0.04, -0.165)]), 0.016, LINEN, MB.COTTON, 4, 0.008)
	b.tube(PackedVector3Array([Vector3(-0.06, 0.13, -0.15), Vector3(-0.045, 0.08, -0.175), Vector3(-0.03, 0.05, -0.178)]), 0.014, LINEN_D, MB.COTTON, 4, 0.007)
	return b.build()

## The cloth over the knees of who sits on a mat (or, `edge`, on the edge of a verandah: over the thighs and down in
## front), in the root's frame. The blue batik with its pale turn-down that the sick have over them (the item "blanket").
static func _lap_cloth(edge: bool) -> ArrayMesh:
	var b := MB.new()
	var blue := Color(0.3, 0.42, 0.62)
	var pale := Color(0.93, 0.88, 0.76)
	if edge:
		b.sph(0.09, 0, 0.142, 0.07, blue, MB.CLOTH, Vector3(1.4, 0.42, 0.95), 9, 5)
		b.box(0.236, 0.1, 0.014, 0, 0.05, 0.142, blue, MB.CLOTH, Vector3(-0.1, 0, 0))
		b.box(0.24, 0.022, 0.018, 0, 0.048, 0.146, pale, MB.CLOTH, Vector3(-0.1, 0, 0))
		b.box(0.2, 0.016, 0.06, 0, 0.166, 0.02, pale, MB.CLOTH)
	else:
		b.sph(0.1, 0, 0.008, 0.075, blue, MB.CLOTH, Vector3(1.18, 0.6, 1.0), 9, 5)   # (the feet look out in front)
		b.box(0.2, 0.014, 0.04, 0, 0.058, 0.055, pale, MB.CLOTH, Vector3(0.2, 0, 0))
	return b.build()

## A plain staff cut for the way to the healer: the grip at the origin, a wad of cloth bound on its top.
static func _tongkat() -> ArrayMesh:
	var b := MB.new()
	b.tube(PackedVector3Array([Vector3(0, -0.168, 0), Vector3(0.002, -0.04, 0.001), Vector3(0, 0.09, 0), Vector3(0, 0.2, 0)]), 0.0095, Color(0.52, 0.36, 0.2), MB.WOOD, 5, 0.0085)
	b.sph(0.02, 0, 0.205, 0, LINEN_D, MB.CLOTH, Vector3(1.0, 0.8, 1.0), 6, 4)
	b.torus(0.011, 0.005, 0, 0.18, 0, Color(0.72, 0.24, 0.16), MB.ROPE, 6, 3)
	return b.build()

## A bottle gourd of water, held by the waist.
static func _labu() -> ArrayMesh:
	var b := MB.new()
	_gourd(b, Vector3(0, -0.036, 0), 0.75)
	return b.build()

## The gourd standing on a point (also beside the mat: Wounded._prop).
static func _gourd(b: MB, at: Vector3, s: float) -> void:
	var prof := PackedVector2Array()
	for q: Vector2 in [Vector2(0.004, 0), Vector2(0.026, 0.006), Vector2(0.033, 0.026), Vector2(0.027, 0.046), Vector2(0.014, 0.056), Vector2(0.019, 0.07), Vector2(0.016, 0.084), Vector2(0.008, 0.092), Vector2(0.008, 0.104)]:
		prof.append(q * s)
	b.lathe(prof, at.x, at.y, at.z, GOURD, MB.PEEL, 8)
	b.cyl(0.0085 * s, 0.007 * s, 0.012 * s, at.x, at.y + 0.102 * s, at.z, Color(0.42, 0.28, 0.16), MB.WOOD, 5)
	b.torus(0.016 * s, 0.004 * s, at.x, at.y + 0.058 * s, at.z, Color(0.72, 0.24, 0.16), MB.ROPE, 7, 3)

# ---------- how the wound is borne ----------

## Called by Anim.pose for a figure with a sling, after its animation: whatever the rest of him does, the left arm
## lies across the body in its cloth.
static func wear(p: PackedVector3Array) -> void:
	p[J.TGT_L] = Vector3(0.016, 0.214, 0.098)
	p[J.IK_L] = Vector3(1.0, CHEST, 0.15)
	p[J.HND_L] = Vector3.ZERO
	p[J.ITEM_L] = Vector3.ZERO

## How somebody sits here: on the edge of something (the seat Chars.set_seat gave) or on the mat, legs out or crossed.
static func _seat(p: PackedVector3Array, r: Anim.Rig) -> bool:
	if r.sit == Anim.STOOL:
		Anim.seat(p, Anim.STOOL)
		return true
	Anim.seat(p, Anim.CROSSED if r.seed % 2 == 1 else Anim.LEGS_OUT)
	return false

## The hands at rest: the right one on the thigh, the left propped behind (on a mat) or in the lap.
static func _hands(p: PackedVector3Array, edge: bool) -> void:
	if edge:
		Anim.hand(p, R, Vector3(-0.058, 0.158, 0.105), HIPS, 0.35)
		Anim.hand(p, L, Vector3(0.05, 0.155, 0.11), HIPS, 0.4)
	else:
		Anim.hand(p, R, Vector3(-0.07, 0.092, 0.105), ROOT, 0.4)
		Anim.hand(p, L, Vector3(0.14, 0.022, -0.07), ROOT, 0.2)
	p[J.ITEM_R] = Vector3(0.0, 0, 0.12)

## Thirty seconds of a quiet wait: looking on at the ring, the weight shifted from one side to the other, a nod at a
## good stroke, a look round at who is coming.
static func _sit(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var edge := _seat(p, r)
	var c := r.ph * 30.0
	var b := sin(t * 1.7)
	var shift := Anim.hill(c, 8.4, 9.4, 15.6, 16.8)     # the weight goes over to the other side for a while
	var round_ := Anim.hill(c, 25.0, 25.8, 27.4, 28.2)  # a look round
	var nod := Anim.bump(c, 4.2, 5.4)                   # a nod at a good stroke in the ring
	p[J.HIPS] += Vector3(-0.012 * shift, 0, 0)
	p[J.HIPR] += Vector3(0, 0, 0.07 * shift)
	p[J.CHEST] += Vector3(-0.04 + b * 0.015, 0.1 * shift, 0.03 - 0.1 * shift)
	p[J.HEAD] = Vector3(0.06 + nod * 0.16, sin(t * 0.33 + r.rnd(41) * 6.0) * 0.22 + round_ * (0.75 if r.seed % 2 == 0 else -0.75), 0.03 * shift)
	_hands(p, edge)

## The gourd is taken up from beside the mat, goes to the mouth and tips; and that was good.
static func _drink(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var edge := _seat(p, r)
	var c := r.ph * DRINK
	var drink := Anim.hill(c, 0.5, 1.5, 3.4, 4.4)
	p[J.CHEST] += Vector3(-0.04 + sin(t * 1.7) * 0.015 - drink * 0.1, 0, 0.03)
	p[J.HEAD] = Vector3(0.06 - drink * 0.3, 0, 0)
	_hands(p, edge)
	p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.02, 0.322, 0.168), drink)
	p[J.IK_R] = Vector3(1.0, HEAD if drink > 0.5 else (HIPS if edge else ROOT), 0.45)
	p[J.ITEM_R] = Vector3(-1.25 * smoothstep(0.55, 1.0, drink), 0, 0.12 * (1.0 - drink))
	p[J.FACE].x = maxf(p[J.FACE].x, smoothstep(0.6, 1.0, drink))
	p[J.EXPR].x = 3.0 if drink > 0.6 else 1.0
	if c > 4.4:
		p[J.FACE].z = 0.4 * Anim.bump(c, 4.4, DRINK)

## A hand lifted to a passer-by, and a smile.
static func _hail(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var edge := _seat(p, r)
	var c := r.ph
	var up := Anim.hill(c, 0.05, 0.25, 0.7, 0.95)
	p[J.CHEST] += Vector3(-0.06 * up, -0.12 * up, 0)
	p[J.HEAD] = Vector3(-0.1 * up, -0.2 * up, 0)
	_hands(p, edge)
	p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.15, 0.34 + sin(t * 7.0) * 0.012, 0.1), up)
	p[J.IK_R] = Vector3(1.0, CHEST if up > 0.4 else (HIPS if edge else ROOT), 0.5)
	p[J.ITEM_R] = Vector3(0, 0, 0.12 + 0.3 * up * sin(t * 7.0))
	p[J.FACE].z = 0.5 * up

## Asleep sitting up: the head sinks, comes up a little, sinks again.
static func _doze(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var edge := _seat(p, r)
	var c := r.ph * 9.0
	var sink := smoothstep(0.0, 5.5, c) * (1.0 - Anim.seg(c, 7.0, 8.2) * 0.5)
	var b := sin(t * 1.4)
	p[J.CHEST] += Vector3(0.1 + sink * 0.12 + b * 0.02, 0, 0.05 * sink)
	p[J.HEAD] = Vector3(0.2 + sink * 0.3, 0, 0.14 * sink)
	if edge:
		Anim.hand(p, Anim.BOTH, Vector3(0.05, 0.155, 0.11), HIPS, 0.4)
	else:
		Anim.hand(p, R, Vector3(-0.045, 0.1, 0.1), ROOT, 0.4)
		Anim.hand(p, L, Vector3(0.045, 0.1, 0.1), ROOT, 0.4)

## On the back on the mat, breathing slowly, a hand on the chest.
static func _lie(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var b := sin(t * TAU / 4.5)
	Anim.lie(p, 0.0, 0.086, 0.16)   # (as the sick lie: their cloth fits)
	p[J.CHEST] = Vector3(0.06 + b * 0.03, 0, 0)
	p[J.HEAD] = Vector3(0.06, 0.3 if r.seed % 2 == 0 else -0.3, 0)
	p[J.FOOT_L] = Vector3(0.012, 0.0, 0.0)
	p[J.FOOT_R] = Vector3(-0.012, 0.012, 0.0)
	p[J.LEG_L] = Vector3(0.1, 0.5, 0.1)
	p[J.LEG_R] = Vector3(0.1, 0.4, 0.1)
	Anim.hand(p, R, Vector3(-0.04, 0.238 + b * 0.004, 0.118), CHEST, 0.5)
	Anim.hand(p, L, Vector3(0.11, 0.2, 0.06), CHEST, 0.5)

## The slow way on the staff: short steps, the staff set down with the step of the other side, the eyes on the way.
static func _walk(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var s := 0.045
	r.stride = 2.0 * s / 0.62
	var a := r.ph * TAU
	var c := cos(a - 0.09)
	var soft := maxf(0.0, sin(a))   # the step that is taken with care
	AnimsCore._gait(p, a, 0.004, 0.007, 0.07, 0.06)
	AnimsCore._step(p, L, r.ph, s, 0.018, 0.62)
	AnimsCore._step(p, R, fposmod(r.ph + 0.5, 1.0), s, 0.022, 0.62)
	p[J.HIPS] += Vector3(0.006 * soft, -0.007 * soft, 0)
	p[J.CHEST] += Vector3(0.05, 0, 0.07 * soft)
	p[J.HEAD] += Vector3(0.06, 0, -0.04 * soft)
	p[J.ARM_L] = Vector3(-c * 0.2 + 0.06, 0.12, 0.12)
	p[J.ELB_L] = Vector3(0.25, 0, 0)
	Anim.hand(p, R, Vector3(-0.15, 0.2 + maxf(0.0, c) * 0.028, 0.08 + c * 0.045), CHEST, 0.2)
	p[J.ITEM_R] = Vector3(0.08 - c * 0.2, 0, 0)

## Well again: a look at the arm, both arms up, a stretch.
static func _well(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph
	var up := Anim.hill(c, 0.12, 0.42, 0.78, 1.0)
	var look := Anim.hill(c, 0.0, 0.08, 0.2, 0.34)
	p[J.HIPS] = Vector3(0, 0.004 * up, 0)
	p[J.CHEST] = Vector3(-0.14 * up + 0.08 * look, 0, 0)
	p[J.HEAD] = Vector3(-0.2 * up + 0.25 * look, 0.25 * look, 0)
	Anim.arm(p, L, 0.5 * look + 2.7 * up, 0.25 + 0.25 * up, 0.0, 0.9 * look + 0.2)
	Anim.arm(p, R, 2.7 * up, 0.25 + 0.3 * up, 0.0, 0.2 + sin(t * 9.0) * 0.05 * up)
	p[J.FACE].z = up
