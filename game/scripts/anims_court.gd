class_name AnimsCourt
extends RefCounted
## How the Sultan and his retinue move, and how the kampung pays its respect as he passes (Court).
##
## The Sultan: a stately walk, standing and sitting in state, alms held out, a hand raised over a place of work.
## His people: the state umbrella borne a step behind and tilted over him, the spear of state, the betel box.
## The kampung: each bows in the manner of their own people (docs/CUSTOMS.md, "Before the ruler"):
##   ry_sembah    Malay: palms together raised to the brow, the head bowed, the knees bent; ry_sembah_k: kneeling
##   ry_gong      Chinese: the hands clasped before the breast and a deep bow from the waist
##   ry_vanakkam  Tamil: palms together at the breast and the head bowed
##   ry_dada      Kadazan-Dusun and Iban: the right hand on the breast and a bow
##   ry_stick     an elder of theirs who walks with a stick: both hands on it, and a bow over it
##   ry_guard     warriors, guards and hunters: the weapon grounded, the head bowed
## A bow is LED from outside (Chars.set_cue): x = how far down (0 upright .. 1 bowed), y = how wide the eyes are
## (a child who has just seen him), z = 1 to say that it is led. Without a cue it plays by itself, down and up
## again, for the review sheets. An elder bows more slowly and not so low; a child quickly and a little too low.

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const CHEST := Anim.CHEST
const ROOT := Anim.ROOT
const HEAD := Anim.HEAD
const HEART := Vector3(0.012, 0.248, 0.1)   # the right hand on the breast (CHEST space)
const TILT := 0.36                           # how far forward the bearer leans the umbrella's staff (radians)
const GRIP := Vector3(-0.03, 0.2, 0.13)      # where his right hand holds it (CHEST space)
const BOWS := ["ry_sembah", "ry_sembah_k", "ry_gong", "ry_vanakkam", "ry_dada", "ry_stick", "ry_guard"]

static func install() -> void:
	Anim.register_item("ry_payung", CourtFigs.umbrella, "r")
	Anim.register_item("ry_tombak", CourtFigs.spear, "r")
	Anim.register_item("ry_coins", CourtFigs.coins, "r")
	Anim.register("ry_walk", {"fn": _walk, "len": 1.25, "stride": 0.2, "rate_max": 1.7, "pace": 0.3, "face": "calm"})
	Anim.register("ry_stand", {"fn": _stand, "len": 9.0, "face": "calm"})
	Anim.register("ry_seat", {"fn": _seat, "len": 8.0, "seated": true, "face": "calm"})
	Anim.register("ry_give", {"fn": _give, "len": 3.0, "loop": false, "face": "happy"})   # (the coins: Court puts them in his hand and takes them out)
	Anim.register("ry_bless", {"fn": _bless, "len": 3.2, "loop": false, "face": "happy"})
	Anim.register("ry_payung", {"fn": _payung, "len": 1.25, "stride": 0.2, "rate_max": 1.9, "pace": 0.3, "items": {"r": "ry_payung"}, "face": "calm"})
	Anim.register("ry_herald", {"fn": _herald, "len": 1.25, "stride": 0.2, "rate_max": 1.9, "pace": 0.3, "items": {"r": "ry_tombak"}, "face": "calm"})
	Anim.register("ry_tepak", {"fn": _tepak, "len": 1.25, "stride": 0.2, "rate_max": 1.9, "pace": 0.3, "items": {"both": "cs_tepak"}, "face": "calm"})
	Anim.register("ry_take", {"fn": _take, "len": 3.6, "loop": false, "face": "happy"})
	Anim.register("ry_sembah", {"fn": _sembah.bind(false), "len": 4.2, "face": "calm"})
	Anim.register("ry_sembah_k", {"fn": _sembah.bind(true), "len": 4.2, "face": "calm"})
	Anim.register("ry_gong", {"fn": _gong, "len": 4.2, "face": "calm"})
	Anim.register("ry_vanakkam", {"fn": _vanakkam, "len": 4.2, "face": "calm"})
	Anim.register("ry_dada", {"fn": _dada, "len": 4.2, "face": "calm"})
	Anim.register("ry_stick", {"fn": _stick, "len": 4.2, "items": {"r": "@stick"}, "face": "calm"})
	Anim.register("ry_guard", {"fn": _guard, "len": 4.2, "items": {"r": "@weapon"}, "face": "calm"})

# ---------- the Sultan ----------

## The left hand rests on the hilt of the keris in his sash.
static func _hilt(p: PackedVector3Array) -> void:
	Anim.hand(p, L, Vector3(0.036, 0.236, 0.118), CHEST, 0.75)

## Unhurried and upright: short even steps, the chest lifted, a hand on the keris, the other swinging a little.
static func _walk(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var a := AnimsFest._tread(p, r, 0.058, 0.02, 0.62)
	var s := sin(a)
	var q := clampf(r.vel / 0.12, 0.0, 1.0)
	p[J.HIPS] = Vector3(s * 0.007 * q, -0.003 - 0.003 * cos(a * 2.0) * q, 0)
	p[J.HIPR] = Vector3(0, -cos(a) * 0.05 * q, s * 0.025 * q)
	p[J.CHEST] = Vector3(-0.07, cos(a) * 0.045 * q, -s * 0.03 * q)
	# he looks kindly to one side and the other as he goes
	var c := fposmod(t, 11.0)
	var look := Anim.hill(c, 0.5, 1.45, 3.1, 4.4) - Anim.hill(c, 5.2, 6.3, 8.9, 10.4)
	var nod := Anim.bump(c, 1.6, 2.7) + Anim.bump(c, 7.6, 8.45)
	p[J.HEAD] = Vector3(-0.03 + nod * 0.12, 0.35 * look, -0.045 * look)
	p[J.FACE].z += nod * 0.3
	_hilt(p)
	Anim.arm(p, R, -cos(a) * 0.16 * q + 0.02, 0.1, 0.0, 0.22)
	p[J.EXPR].x = 1.0

## Standing in state: weight on both feet, a hand on the keris, now and then a slow look round and a small nod.
static func _stand(p: PackedVector3Array, _r: Anim.Rig, t: float, _k: float) -> void:
	var br := sin(t * 1.3)
	p[J.HIPS] = Vector3(0, -0.002 - br * 0.0012, 0)
	p[J.FOOT_L].x = 0.014
	p[J.FOOT_R].x = -0.014
	p[J.LEG_L] = Vector3(0, 0.24, 0.08)
	p[J.LEG_R] = Vector3(0, 0.24, 0.08)
	p[J.CHEST] = Vector3(-0.07 + br * 0.008, 0, 0)
	var c := fposmod(t, 9.0)
	var look := Anim.hill(c, 1.0, 1.9, 3.0, 3.8) - Anim.hill(c, 4.2, 5.0, 6.0, 6.8)
	var nod := Anim.bump(c, 7.2, 8.2)
	p[J.HEAD] = Vector3(-0.02 + nod * 0.16, look * 0.5, 0)
	p[J.CHEST].y = look * 0.1
	_hilt(p)
	Anim.arm(p, R, 0.03, 0.1, 0.0, 0.2)
	p[J.EXPR].x = 1.0

## Seated in state. As the visitor bows, the right hand leaves the knee in acknowledgement.
static func _seat(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.CROSSED)   # (always: an animation that is "seated" itself is not put on a seat by Anim)
	var br := sin(t * 1.2)
	var nod := clampf(r.cue.x, 0.0, 1.0)
	var lift := smoothstep(0.1, 0.92, nod)
	p[J.CHEST] = Vector3(-0.03 + br * 0.008 + nod * 0.08, 0.065 * lift, 0)
	p[J.HEAD] = Vector3(nod * 0.2, sin(t * 0.4) * 0.14 * (1.0 - nod), 0)
	Anim.hand(p, L, Vector3(0.088, 0.168, 0.1), CHEST, 0.6)
	var hand := Vector3(-0.088, 0.168, 0.1).lerp(HEART, lift)
	hand.z += 0.042 * 4.0 * lift * (1.0 - lift)
	Anim.hand(p, R, hand, CHEST, 0.6)
	p[J.HND_R] = Vector3(-0.4, 0.18, 0.65) * lift
	p[J.EXPR].x = 1.0
	p[J.FACE] = Vector3(nod * 0.32, 0, 0.18 + lift * 0.32)

## Alms: the right hand held out with the coins, palm up, and a small inclination towards the one who receives.
static func _give(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph * 3.0
	var out := Anim.hill(c, 0.15, 0.75, 2.2, 2.8)
	p[J.FOOT_L].x = 0.012
	p[J.FOOT_R].x = -0.012
	p[J.CHEST] = Vector3(-0.05 + 0.2 * out, 0.1 * out, 0)
	p[J.HEAD] = Vector3(0.08 * out, 0, 0)
	_hilt(p)
	Anim.reach(p, R, Vector3(-0.04, 0.215, 0.215), out, CHEST, 0.3)
	p[J.HND_R] = Vector3(-0.5 * out, 0, 0)
	p[J.ITEM_R] = Vector3(0, 0, 0)
	p[J.EXPR].x = 1.0

## A blessing on the work: the open right hand raised, held out over the place, and brought down again.
static func _bless(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 3.2
	var up := Anim.hill(c, 0.1, 0.8, 2.3, 3.0)
	p[J.FOOT_L].x = 0.012
	p[J.FOOT_R].x = -0.012
	p[J.CHEST] = Vector3(-0.08 - 0.04 * up, 0.08 * up, 0)
	p[J.HEAD] = Vector3(-0.08 * up, 0, 0)
	_hilt(p)
	Anim.reach(p, R, Vector3(-0.11 + sin(t * 2.4) * 0.03 * up, 0.42, 0.14), up, CHEST, 0.35)
	p[J.HND_R] = Vector3(-0.9 * up, 0, 0)
	p[J.EXPR].x = 1.0

# ---------- his people ----------

## The bearer of the state umbrella: both hands on the staff, which leans forward over the one who walks before him.
static func _payung(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	AnimsFest._same_foot(r, k)
	var a := AnimsFest._tread(p, r, 0.058, 0.02, 0.62)
	var s := sin(a)
	var q := clampf(r.vel / 0.12, 0.0, 1.0)
	p[J.HIPS] = Vector3(s * 0.006 * q, -0.004 - 0.003 * cos(a * 2.0) * q, 0)
	p[J.HIPR] = Vector3(0, -cos(a) * 0.04 * q, s * 0.02 * q)
	p[J.CHEST] = Vector3(-0.02, 0, 0)
	# Check the canopy with the eyes and head, keeping the staff steady.
	var glance := Anim.hill(fposmod(t + r.seed % 5, 8.0), 3.2, 3.95, 4.38, 5.1)
	p[J.HEAD] = Vector3(0.06 - glance * 0.25, 0.09 * glance, -s * q * 0.035)
	Anim.hand(p, R, GRIP, CHEST, 0.35)
	Anim.hand(p, L, GRIP + Vector3(0.012, 0.075, 0.03), CHEST, 0.35)
	p[J.ITEM_R] = Vector3(TILT + sin(a * 2.0 - 0.8) * 0.008 * q, 0, 0)

## A herald: the spear of state upright in the right hand, set down with every other step; the left on the hip.
static func _herald(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	AnimsFest._same_foot(r, k)
	var a := AnimsFest._tread(p, r, 0.058, 0.02, 0.62)
	var s := sin(a)
	var q := clampf(r.vel / 0.12, 0.0, 1.0)
	p[J.HIPS] = Vector3(s * 0.007 * q, -0.003 - 0.003 * cos(a * 2.0) * q, 0)
	p[J.HIPR] = Vector3(0, -cos(a) * 0.05 * q, s * 0.02 * q)
	p[J.CHEST] = Vector3(-0.06, cos(a) * 0.03 * q, 0)
	var c := fposmod(t + r.seed % 7, 9.0)
	var watch := Anim.hill(c, 0.6, 1.55, 2.85, 3.62) - Anim.hill(c, 5.1, 5.8, 7.6, 8.38)
	p[J.HEAD] = Vector3(-0.02 + 0.04 * absf(watch), watch * 0.36, 0)
	Anim.hand(p, R, Vector3(-0.118, 0.232 + absf(s) * 0.012 * q, 0.07), CHEST, 0.3)
	p[J.ITEM_R] = Vector3(0.03, 0, -0.02)
	Anim.hand(p, L, Vector3(0.112, 0.182, 0.042), CHEST, 1.05)

## A herald with the betel box: carried before him in both hands, level.
static func _tepak(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	AnimsFest._same_foot(r, k)
	var a := AnimsFest._tread(p, r, 0.058, 0.02, 0.62)
	var s := sin(a)
	var q := clampf(r.vel / 0.12, 0.0, 1.0)
	p[J.HIPS] = Vector3(s * 0.006 * q, -0.003 - 0.003 * cos(a * 2.0) * q, 0)
	p[J.HIPR] = Vector3(0, -cos(a) * 0.04 * q, s * 0.02 * q)
	p[J.CHEST] = Vector3(-0.04, 0, 0)
	# At rest, check the betel box and bring it a little higher in both hands.
	var check := Anim.hill(fposmod(t + r.seed % 4, 6.8), 1.25, 1.9, 2.48, 3.32) * (1.0 - q)
	p[J.HEAD] = Vector3(0.045 + check * 0.21, -0.12 * sin(1.04 * t) * (1.0 - check), check * 0.035)
	Anim.hand(p, BOTH, Vector3(0.056, 0.222 + check * 0.026, 0.138 + check * 0.008), CHEST, 0.5)

# ---------- the kampung ----------

## How far down somebody is: led from outside, or (review sheets) down and up again by itself.
static func _d(r: Anim.Rig) -> float:
	if r.cue.z > 0.5:
		return clampf(r.cue.x, 0.0, 1.0)
	return Anim.hill(r.ph, 0.12, 0.36, 0.66, 0.9)

## What is the same for all of them: the feet, the face, the wide eyes of a child, and how low age lets one go.
## Returns [how far down, how deep a bow of this person's age is].
static func _base(p: PackedVector3Array, r: Anim.Rig, t: float) -> Vector2:
	var d := _d(r)
	var deep := 0.78 if r.age == 2 else (1.14 if r.age == 0 else 1.0)
	if r.sit < 0:
		p[J.LEG_L] = Vector3(0, 0.15, 0.05)
		p[J.LEG_R] = Vector3(0, 0.15, 0.05)
	p[J.EXPR].x = 1.0
	p[J.FACE] = Vector3(d * 0.85, 0, 0)
	var awe := clampf(r.cue.y, 0.0, 1.0) * (1.0 - d) if r.cue.z > 0.5 else 0.0
	if awe > 0.01:   # a child who has just seen him: up on the toes, the mouth open
		p[J.FACE] = Vector3(0, 0.75 * awe, awe)
		p[J.EXPR].x = 3.0
		p[J.HEAD] = Vector3(-0.16 * awe, 0, 0)
		p[J.CHEST] = Vector3(-0.08 * awe, 0, 0)
		if r.sit < 0:
			p[J.LEG_L].x = 0.5 * awe
			p[J.LEG_R].x = 0.5 * awe
			p[J.HIPS] = Vector3(0, 0.008 * awe, 0)
	if r.age == 0 and d > 0.5:   # ...and who cannot quite hold still
		p[J.HIPS].x += sin(t * 7.0) * 0.003
	return Vector2(d, deep)

## Malay, before the ruler: the palms together, raised until the thumbs are at the brow, the head bowed over them;
## the knees bent, or (kneel) down on both knees.
static func _sembah(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float, kneel: bool) -> void:
	var v := _base(p, r, t)
	var d := v.x
	var up := smoothstep(0.0, 0.55, d)
	if kneel and r.sit < 0:
		var kn := smoothstep(0.15, 1.0, d)
		p[J.HIPS] = Vector3(0, -0.064 * kn, -0.02 * kn)
		p[J.FOOT_L] = Vector3(-0.01 * kn, -0.004 * kn, -0.052 * kn)
		p[J.FOOT_R] = Vector3(0.01 * kn, -0.004 * kn, -0.052 * kn)
		p[J.LEG_L] = Vector3(1.3 * kn, 0.15, 0.2 * kn)
		p[J.LEG_R] = Vector3(1.3 * kn, 0.15, 0.2 * kn)
		p[J.HIPR] = Vector3(0.06 * d, 0, 0)
		p[J.CHEST] = Vector3(0.13 * d * v.y, 0, 0)
		p[J.HEAD] = Vector3(0.17 * d * v.y, 0, 0)
	else:
		if r.sit < 0:
			p[J.HIPS] += Vector3(0, -0.026 * d * v.y, -0.014 * d)
		p[J.HIPR] = Vector3(0.1 * d * v.y, 0, 0)
		p[J.CHEST] += Vector3(0.21 * d * v.y, 0, 0)
		p[J.HEAD] += Vector3(0.2 * d * v.y, 0, 0)
	Anim.reach(p, BOTH, Vector3(0.0155, 0.43, 0.172), up, HEAD, 0.95)
	Anim.palm(p, BOTH, Vector3(-0.55, 0, 0) * up)

## Chinese: the hands clasped, fist in palm, before the breast, and a deep bow from the waist.
static func _gong(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var v := _base(p, r, t)
	var d := v.x
	var e := smoothstep(0.0, 0.45, d)
	Anim.reach(p, R, Vector3(-0.012, 0.272, 0.15 + 0.05 * d), e, CHEST, 0.6)
	Anim.reach(p, L, Vector3(0.016, 0.27, 0.16 + 0.05 * d), e, CHEST, 0.6)
	if r.sit < 0:
		p[J.HIPS] += Vector3(0, 0, -0.022 * d)
	p[J.HIPR] = Vector3(0.23 * d * v.y, 0, 0)
	p[J.CHEST] += Vector3(0.4 * d * v.y, 0, 0)
	p[J.HEAD] += Vector3(0.04 * d, 0, 0)

## Tamil: the palms together at the breast, and the head bowed over them.
static func _vanakkam(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var v := _base(p, r, t)
	var d := v.x
	var e := smoothstep(0.0, 0.45, d)
	Anim.reach(p, BOTH, Vector3(0.0165, 0.278, 0.132), e, CHEST, 0.95)
	Anim.palm(p, BOTH, Vector3(-0.5, 0, 0) * e)
	if r.sit < 0:
		p[J.HIPS] += Vector3(0, -0.006 * d, -0.012 * d)
	p[J.HIPR] = Vector3(0.09 * d * v.y, 0, 0)
	p[J.CHEST] += Vector3(0.2 * d * v.y, 0, 0)
	p[J.HEAD] += Vector3(0.22 * d * v.y, 0, 0)

## Kadazan-Dusun and Iban: the right hand laid on the breast, and a bow.
static func _dada(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var v := _base(p, r, t)
	var d := v.x
	var e := smoothstep(0.0, 0.45, d)
	Anim.reach(p, R, HEART, e, CHEST, 0.45)
	Anim.arm(p, L, 0.04, 0.06, 0.0, 0.12)
	if r.sit < 0:
		p[J.HIPS] += Vector3(0, -0.006 * d, -0.016 * d)
	p[J.HIPR] = Vector3(0.12 * d * v.y, 0, 0)
	p[J.CHEST] += Vector3(0.28 * d * v.y, 0, 0)
	p[J.HEAD] += Vector3(0.16 * d * v.y, 0, 0)

## The old with a walking stick: the stick is planted before them, both hands come to rest on it (AnimsCore.stick puts
## them there), and they bow over it.
static func _stick(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var v := _base(p, r, t)
	var d := v.x
	p[J.HIPS] += Vector3(0, -0.004 * d, -0.014 * d)
	p[J.HIPR] = Vector3(0.1 * d, 0, 0)
	p[J.CHEST] += Vector3(0.2 * d, 0, 0)
	p[J.HEAD] += Vector3(0.24 * d, 0, 0)

## Warriors, guards and hunters: the feet together, the weapon grounded (a spear or blowpipe set upright on the
## earth, a keris held point down before the body), the head bowed.
static func _guard(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var v := _base(p, r, t)
	var d := v.x
	var e := smoothstep(0.0, 0.4, d)
	p[J.CHEST] += Vector3(-0.05 * e + 0.08 * d, 0, 0)
	p[J.HEAD] += Vector3(0.3 * d * v.y, 0, 0)
	if r.own == "spear" or r.own == "staff" or r.own == "sumpit":
		Anim.reach(p, R, Vector3(-0.118, 0.236, 0.075), e, CHEST, 0.3)
		p[J.ITEM_R] = Vector3(0.02, 0, -0.02)
		Anim.reach(p, L, HEART * Vector3(-1, 1, 1), e, CHEST, 0.45)
	else:
		Anim.reach(p, R, Vector3(-0.01, 0.214, 0.132), e, CHEST, 0.5)
		Anim.reach(p, L, Vector3(0.014, 0.228, 0.136), e, CHEST, 0.5)
		p[J.ITEM_R] = Vector3(PI * e, 0, 0)

## Alms received: both hands held out and cupped, a bow of thanks, then the coins held up with a beaming face.
static func _take(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 3.6
	var out := Anim.hill(c, 0.0, 0.5, 1.7, 2.1)
	var bow := Anim.hill(c, 0.5, 0.95, 1.6, 2.0)
	var joy := Anim.seg(c, 2.0, 2.4)
	p[J.LEG_L] = Vector3(0, 0.15, 0.05)
	p[J.LEG_R] = Vector3(0, 0.15, 0.05)
	Anim.reach(p, BOTH, Vector3(0.022, 0.212 - 0.02 * bow, 0.2), out, CHEST, 0.3)
	Anim.palm(p, BOTH, Vector3(-0.6, 0, 0) * out)
	p[J.CHEST] = Vector3(0.34 * bow - 0.06 * joy, 0, 0)
	p[J.HEAD] = Vector3(0.24 * bow - 0.1 * joy, 0, 0)
	p[J.HIPS] = Vector3(0, -0.012 * bow + absf(sin(t * 7.5)) * 0.012 * joy, -0.012 * bow)
	if joy > 0.0:
		Anim.reach(p, R, Vector3(-0.1, 0.4 + sin(t * 7.5) * 0.012, 0.12), joy, CHEST, 0.3)
		Anim.reach(p, L, HEART * Vector3(-1, 1, 1), joy, CHEST, 0.45)
		p[J.FACE] = Vector3(0.9 * joy, 0.7 * joy, 0.6 * joy)
		p[J.EXPR] = Vector3(5, joy, 0)
	else:
		p[J.EXPR].x = 1.0
		p[J.FACE].x = bow * 0.8
