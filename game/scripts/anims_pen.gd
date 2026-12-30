class_name AnimsPen
extends RefCounted
## What the workers of the Livestock Pen do WITH its buffalo (PenBeast): feed it cut grass from the hand, pour a bucket
## over its back and scrub it with a coir brush, stroke its neck or its brow, squat by it and have their hand nudged,
## lead it round the yard on its nose rope with a hand on its shoulder.
##   PenBeast leads these: the rig's cue is the point of the animal the hand goes to (its muzzle, brow, neck, back or
## shoulder, wherever that is just now, in the worker's own frame), and cue2 = (how much the animal is with them 0..1,
## on which side of it they stand: 1 its left, -1 its right, how fast it goes). While it is still on its way (cue2.x
## near 0) they stand and wait for it with what they have brought.

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const ROOT := Anim.ROOT
const CHEST := Anim.CHEST
const HIPS := Anim.HIPS

static func install() -> void:
	Anim.register_item("pen_grass", _grass, "r")
	Anim.register_item("pen_bucket", _bucket, "both")
	Anim.register_item("pen_brush", _brush, "r")
	Anim.register_item("pen_rope", _rope, "l")
	Anim.register("pen_feed", {"fn": _feed, "len": 3.2, "items": {"r": "pen_grass"}, "face": "happy"})
	Anim.register("pen_pat", {"fn": _pat, "len": 2.6, "face": "happy"})
	Anim.register("pen_wash", {"fn": _wash, "len": 6.0, "items": {"both": "pen_bucket", "prop2": "bits_drops"}, "face": "calm"})
	Anim.register("pen_rest", {"fn": _rest, "len": 5.0, "seated": true, "face": "happy"})
	Anim.register("pen_lead", {"fn": _lead, "len": 0.62, "stride": 0.24, "rate_max": 3.0, "pace": 0.4, "items": {"l": "pen_rope"}, "face": "calm"})

## A fistful of cut grass: gripped at the origin, the blades fanning out along +y.
static func _grass() -> ArrayMesh:
	var b := MB.new()
	var g := Color(0.52, 0.68, 0.28)
	for k in 9:
		var a := k * 2.4
		var lean := 0.035 + 0.02 * sin(k * 1.7)
		var tip := Vector3(cos(a) * lean, 0.13 + 0.03 * cos(k * 2.1), sin(a) * lean)
		Props.blade(b, Vector3(cos(a) * 0.006, -0.02, sin(a) * 0.006), tip, Vector3(-sin(a), 0, cos(a)) * 0.011, g.darkened(0.25), g.lightened(0.12 * (k % 3)), 0.6)
	b.cyl(0.012, 0.012, 0.014, 0, -0.008, 0, Color(0.74, 0.63, 0.42), MB.ROPE, 5)
	return b.build()

## A wooden bucket, carried between both hands by its rim.
static func _bucket() -> ArrayMesh:
	var b := MB.new()
	var wood := Color(0.52, 0.39, 0.26)
	b.lathe(PackedVector2Array([Vector2(0.044, 0), Vector2(0.06, 0.09), Vector2(0.052, 0.09), Vector2(0.039, 0.014)]), 0, -0.072, 0, wood, MB.WOOD, 9, Vector3.ZERO, 0.25, false)
	b.torus(0.058, 0.006, 0, 0.0, 0, wood.darkened(0.3), MB.ROPE, 9, 3)
	b.torus(0.05, 0.006, 0, -0.045, 0, wood.darkened(0.3), MB.ROPE, 9, 3)
	b.cyl(0.05, 0.05, 0.004, 0, 0.006, 0, Color(0.5, 0.66, 0.7), MB.GLAZE, 8)
	return b.build()

## The coir brush: a block of wood in the palm, the bristles toward +z.
static func _brush() -> ArrayMesh:
	var b := MB.new()
	b.box(0.05, 0.034, 0.018, 0, -0.017, 0.012, Color(0.52, 0.39, 0.26), MB.WOOD)
	b.box(0.046, 0.03, 0.016, 0, -0.015, 0.028, Color(0.56, 0.4, 0.24), MB.THATCH)
	return b.build()

## The end of the nose rope, a turn of it round the hand.
static func _rope() -> ArrayMesh:
	var b := MB.new()
	b.torus(0.022, 0.006, 0, -0.012, 0, Color(0.74, 0.63, 0.42), MB.ROPE, 8, 3, Vector3(PI * 0.5, 0, 0))
	return b.build()

## Cut grass held out to its mouth; the other hand calls it, then lies on its brow. It pulls a mouthful every 3.2 s.
static func _feed(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var here := r.cue2.x
	var has := r.cue != Vector3.ZERO
	var calls := Anim.hill(fposmod(t / 2.8, 1.0), 0.06, 0.2, 0.5, 0.66) * (1.0 - here)
	var tug := Anim.hill(r.ph, 0.08, 0.2, 0.26, 0.42) * here
	AnimsWork._feet(p, r, 0.012, 0.024)
	p[J.HIPS] = Vector3(0, -0.008, 0)
	p[J.CHEST] = Vector3(0.08 + 0.1 * here + 0.03 * tug, 0, 0)
	p[J.HEAD] = Vector3(0.1 * here - 0.06 * calls, 0, 0)
	Anim.hand(p, R, Vector3(-0.05, 0.21 + 0.012 * sin(t * 8.0) * (1.0 - here), 0.2), CHEST, 0.3)
	if has:
		AnimsWork._go(p, r, R, r.cue + Vector3(0, 0.0, 0.035 * tug), ROOT, here, 0.3)
	p[J.ITEM_R] = Vector3(1.3, 0, 0)
	Anim.reach(p, L, Vector3(0.045, 0.362, 0.145), calls, CHEST, 0.6)
	if has and here > 0.05:
		AnimsWork._go(p, r, L, r.cue + Vector3(0.05, 0.1 + 0.012 * sin(t * 2.2), -0.09 + 0.02 * sin(t * 2.2)), ROOT, here * 0.9, 0.5)
	if calls > 0.3:
		p[J.FACE].y = 0.6 * calls
	AnimsWork._smile(p, here)
	AnimsWork._fit(p, r)

## A hand stroking it where it likes it, the other laid on it; they lean to it.
static func _pat(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var here := r.cue2.x
	var has := r.cue != Vector3.ZERO
	var stroke := sin(t * 2.4)
	AnimsWork._feet(p, r, 0.014, 0.012)
	p[J.HIPS] = Vector3(0, -0.006, 0.004 * here)
	p[J.CHEST] = Vector3(0.05 + 0.1 * here, 0, 0.03 * here * stroke)
	p[J.HEAD] = Vector3(0.14 * here, 0, 0.06 * here)
	if has:
		AnimsWork._go(p, r, R, r.cue + Vector3(-0.02, 0.006, 0.03 * stroke), ROOT, here, 0.4)
		AnimsWork._go(p, r, L, r.cue + Vector3(0.075, -0.004, -0.02), ROOT, here * 0.85, 0.5)
		p[J.HND_R] = Vector3(0.5 * here, 0, 0)
		p[J.HND_L] = Vector3(0.5 * here, 0, 0)
	AnimsWork._smile(p, 0.4 + 0.6 * here)
	AnimsWork._fit(p, r)

## The bucket lifted and tipped over its back, then the brush worked over it in circles, a hand braced on it.
static func _wash(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var here := r.cue2.x
	var has := r.cue != Vector3.ZERO and here > 0.02
	var q := r.ph
	var lift := Anim.hill(q, 0.04, 0.16, 0.34, 0.43) * here
	var tip := Anim.hill(q, 0.14, 0.2, 0.32, 0.38) * here
	var scrub := smoothstep(0.44, 0.52, q) * here
	var c := r.cue if has else Vector3(0, 0.4, 0.27)
	AnimsWork._feet(p, r, 0.016, 0.018)
	p[J.HIPS] = Vector3(0, -0.008, 0)
	p[J.CHEST] = Vector3(0.06 + 0.14 * scrub + 0.03 * scrub * sin(t * 7.0), 0, 0)
	p[J.HEAD] = Vector3(0.1 * here, 0, 0)
	if scrub < 0.5:   # the bucket: at the waist, then up over the back and over
		r.show("both", "pen_bucket")
		r.show("r", "")
		Anim.hand(p, BOTH, Vector3(0.055, 0.19, 0.13), CHEST, 0.5)
		AnimsWork._go(p, r, L, c + Vector3(0.055, 0.1, -0.03), ROOT, lift, 0.6)
		AnimsWork._go(p, r, R, c + Vector3(-0.055, 0.1, -0.03), ROOT, lift, 0.6)
		p[J.LOAD_R] = Vector3(1.9 * tip, 0, 0)
		AnimsWork._burst(p, J.PROP2_P, c + Vector3(0, 0.09, 0.0), c + Vector3(0.0, -0.04, 0.05), 0.01, fposmod((q - 0.16) / 0.11, 1.0) if here > 0.5 and q > 0.16 and q < 0.38 else -1.0, 0.2)
	else:   # the brush
		r.show("both", "")
		r.show("r", "pen_brush")
		p[J.PROP2_S] = AnimsWork.NONE
		AnimsWork._go(p, r, R, c + Vector3(0.035 * cos(t * 7.0) - 0.03, 0.004, 0.045 * sin(t * 7.0)), ROOT, scrub, 0.4)
		AnimsWork._go(p, r, L, c + Vector3(0.085, 0.0, -0.02), ROOT, scrub * 0.9, 0.5)
		p[J.ITEM_R] = Vector3(1.57, 0, 0)
		p[J.HND_L] = Vector3(0.5, 0, 0)
	AnimsWork._smile(p, 0.5 * here)
	AnimsWork._fit(p, r)

## Down on the haunches beside it; it brings its head down, and a hand goes up to its muzzle.
static func _rest(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var here := r.cue2.x
	var has := r.cue != Vector3.ZERO
	var b := sin(t * 1.9)
	Anim.seat(p, Anim.SQUAT)
	p[J.HIPR] = Vector3(0.12, 0, 0)
	p[J.CHEST] = Vector3(0.24 + b * 0.015 - 0.08 * here, 0, sin(t * 0.5) * 0.04 * (1.0 - here))
	p[J.HEAD] = Vector3(-0.24 - 0.1 * here, sin(t * 0.52) * 0.4 * (1.0 - here), 0)
	Anim.hand(p, L, Vector3(0.03, 0.16, 0.15), HIPS, 0.35)
	Anim.hand(p, R, Vector3(-0.028, 0.15, 0.155), HIPS, 0.35)
	if has:
		AnimsWork._go(p, r, R, r.cue + Vector3(-0.01, 0.045 + 0.012 * sin(t * 2.6), -0.04 + 0.02 * sin(t * 2.6)), ROOT, here, 0.4)
		p[J.HND_R] = Vector3(0.4 * here, 0, 0)
	AnimsWork._smile(p, 0.3 + 0.7 * here)

## Beside its shoulder, a hand on it, the rope's end in the other; walking when it walks.
static func _lead(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	var here := r.cue2.x
	var mine := R if r.cue2.y >= 0.0 else L   # the hand on its side
	var w := smoothstep(0.03, 0.12, r.vel)
	AnimsCore._walk(p, r, t, k)
	if w < 1.0:   # it stands: so do they
		p[J.HIPS] *= w
		p[J.HIPR] *= w
		p[J.CHEST] *= w
		p[J.FOOT_L] *= w
		p[J.FOOT_R] *= w
		p[J.LEG_L] *= w
		p[J.LEG_R] *= w
	r.show("l", "pen_rope" if mine == R else "")
	r.show("r", "" if mine == R else "pen_rope")
	p[J.HEAD] = Vector3(0.04, (-0.35 if mine == R else 0.35) * here * (1.0 - 0.6 * w), 0)
	var s := -1.0 if mine == R else 1.0
	Anim.reach(p, L if mine == R else R, Vector3(-s * 0.1, 0.2, 0.1), 1.0, CHEST, 0.4)
	if r.cue != Vector3.ZERO:
		Anim.reach(p, mine, r.cue, here, ROOT, 0.5)
	AnimsWork._smile(p, 0.4)
