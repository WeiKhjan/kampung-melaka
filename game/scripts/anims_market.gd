class_name AnimsMarket
extends RefCounted
## At the counter (see Market): a look over what is laid out, a fruit picked up and smelled, the coins counted into a
## hand, something held out over the counter and something taken. The customer has the basket in the left hand and does
## everything else with the right; what is held out or taken is put into both hands from outside (a beat's `both`).
## Everybody stands in ROOT space and faces +z, like all the rest of the figures.

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const CHEST := Anim.CHEST

const FILL := {   # what a basket is full of: [the colour below, two colours on top]
	"fruit": [Color(0.86, 0.5, 0.16), Color(0.95, 0.72, 0.2), Color(0.8, 0.24, 0.16)],
	"greens": [Color(0.24, 0.46, 0.18), Color(0.38, 0.62, 0.24), Color(0.62, 0.76, 0.34)],
	"fish": [Color(0.56, 0.64, 0.7), Color(0.74, 0.82, 0.88), Color(0.62, 0.7, 0.78)],
	"spice": [Color(0.6, 0.3, 0.1), Color(0.82, 0.52, 0.14), Color(0.72, 0.2, 0.12)],
	"sweets": [Color(0.42, 0.62, 0.32), Color(0.93, 0.9, 0.82), Color(0.9, 0.58, 0.66)],
}

static func install() -> void:
	Anim.register_item("mk_empty", _basket.bind(""), "l")
	for k: String in FILL:
		Anim.register_item("mk_" + k, _basket.bind(k), "l")
	Anim.register_item("mk_mango", _mango, "r")
	Anim.register_item("mk_coins", _coins, "r")
	Anim.register_item("mk_cloth", _cloth, "both")
	Anim.register_item("mk_pot", _pot, "both")
	Anim.register_item("mk_leaf", _leaf, "both")
	Anim.register_item("mk_bowl", _bowl, "l")
	Anim.register_item("mk_scoop", _scoop, "r")
	Anim.register("mk_weigh", {"fn": _weigh, "len": 8.0, "items": {"l": "mk_bowl", "r": "mk_scoop"}, "face": "focus"})
	Anim.register("mk_tally", {"fn": _tally, "len": 6.0, "items": {"prop": "count_top", "prop2": "coin"}, "face": "focus"})
	Anim.register("mk_browse", {"fn": _browse, "len": 7.0, "face": "focus"})
	Anim.register("mk_pick", {"fn": _pick, "len": 5.4, "loop": false, "face": "focus"})
	Anim.register("mk_pay", {"fn": _pay, "len": 3.4, "loop": false, "face": "happy"})
	Anim.register("mk_give", {"fn": _give, "len": 3.4, "loop": false, "face": "happy"})
	Anim.register("mk_take", {"fn": _take, "len": 3.4, "loop": false, "face": "happy"})

# ---------- what is carried ----------

## A handled basket hanging from the hand (the hand is at the origin).
static func _basket(kind: String) -> ArrayMesh:
	var b := MB.new()
	var cane := Color(0.78, 0.62, 0.36)
	var y := -0.125
	var arch := PackedVector3Array()
	for k in 9:
		var a := PI * k / 8.0
		arch.append(Vector3(0, y + 0.05 + sin(a) * 0.078, cos(a) * 0.056))
	b.tube(arch, 0.0055, cane.darkened(0.3), MB.ROPE, 5)
	b.lathe(PackedVector2Array([Vector2(0.036, 0), Vector2(0.05, 0.012), Vector2(0.06, 0.056), Vector2(0.053, 0.056), Vector2(0.043, 0.016)]), 0, y, 0, cane, MB.WEAVE, 11, Vector3.ZERO, 0.25, false)
	b.torus(0.058, 0.006, 0, y + 0.056, 0, cane.darkened(0.25), MB.ROPE, 11, 4)
	if kind != "":
		_heap(b, kind, 0, y + 0.042, 0, 0.05)
	return b.build()

## A loose heap of one sort of goods, on a disc of radius r.
static func _heap(b: MB, kind: String, x: float, y: float, z: float, r: float) -> void:
	var c: Array = FILL[kind]
	b.cyl(r * 0.94, r * 0.9, 0.01, x, y, z, (c[0] as Color).darkened(0.25), MB.COL, 9)
	if kind == "fish":
		for k in 3:
			Models._w_fish(b, x + (k - 1) * r * 0.55, y + 0.012 + 0.006 * (k % 2), z - r * 0.85, r * 1.9, c[1 + k % 2], true)
		return
	for k in 7:
		var a := k * TAU / 6.0
		var q := r * 0.6 if k < 6 else 0.0
		var up := y + (0.016 if k < 6 else 0.034)
		b.sph(r * 0.38, x + cos(a) * q, up, z + sin(a) * q, c[k % 3], MB.PEEL, Vector3(1, 0.9, 1.15), 6, 4, 0.05 if kind != "greens" else 0.35, k)

static func _mango() -> ArrayMesh:
	var b := MB.new()
	b.sph(0.021, 0, 0.004, 0.012, Color(0.95, 0.7, 0.2), MB.PEEL, Vector3(0.9, 1.0, 1.25), 7, 5)
	return b.build()

static func _coins() -> ArrayMesh:
	var b := MB.new()
	for k in 3:
		b.cyl(0.013, 0.013, 0.005, 0.004 * (k % 2), 0.004 + k * 0.006, 0.014, Color(0.95, 0.78, 0.28), MB.GOLD, 8)
	return b.build()

static func _cloth() -> ArrayMesh:   # three lengths of cloth, folded
	var b := MB.new()
	for k in 3:
		b.box(0.115 - k * 0.006, 0.016, 0.078, 0, -0.018 + k * 0.017, 0, [Color(0.62, 0.13, 0.2), Color(0.16, 0.36, 0.5), Color(0.86, 0.62, 0.2)][k], [MB.SONGKET, MB.COTTON, MB.COTTON][k])
	return b.build()

static func _pot() -> ArrayMesh:   # a cooking pot of red clay, its lid on
	var b := MB.new()
	b.lathe(PackedVector2Array([Vector2(0.024, 0), Vector2(0.05, 0.02), Vector2(0.056, 0.042), Vector2(0.044, 0.064), Vector2(0.05, 0.072), Vector2(0.03, 0.082), Vector2(0.01, 0.088), Vector2(0.011, 0.098)]), 0, -0.03, 0, Color(0.72, 0.4, 0.25), MB.CLAY, 12, Vector3.ZERO, 0.3)
	return b.build()

static func _leaf() -> ArrayMesh:   # rice and something with it, wrapped in a banana leaf and tied
	var b := MB.new()
	b.box(0.092, 0.034, 0.066, 0, -0.018, 0, Color(0.27, 0.5, 0.2), MB.PEEL, Vector3(0, 0.1, 0))
	b.box(0.012, 0.037, 0.069, 0, -0.019, 0, Color(0.82, 0.72, 0.46), MB.ROPE, Vector3(0, 0.1, 0))
	return b.build()

static func _bowl() -> ArrayMesh:   # half a coconut shell of rice, held under
	var b := MB.new()
	b.lathe(PackedVector2Array([Vector2(0.012, -0.012), Vector2(0.034, 0.002), Vector2(0.041, 0.024), Vector2(0.036, 0.024)]), 0, 0, 0.012, Color(0.38, 0.25, 0.16), MB.WOOD, 10)
	b.sph(0.036, 0, 0.022, 0.012, Color(0.95, 0.92, 0.82), MB.EARTH, Vector3(1, 0.4, 1), 8, 4)
	return b.build()

static func _scoop() -> ArrayMesh:   # a small ladle of shell on a stick
	var b := MB.new()
	b.tube(PackedVector3Array([Vector3(0, 0, -0.03), Vector3(0, 0.004, 0.05)]), 0.0045, Color(0.72, 0.56, 0.34), MB.BAMBOO, 5)
	b.lathe(PackedVector2Array([Vector2(0.006, -0.012), Vector2(0.018, -0.002), Vector2(0.02, 0.008), Vector2(0.016, 0.008)]), 0, 0.004, 0.066, Color(0.42, 0.28, 0.18), MB.WOOD, 8)
	return b.build()

# ---------- how it is done ----------

## At the scales on the counter: the near pan hangs before the right hand (ModelsMarket.PAN over the keeper's boards). A
## scoop of rice out of the bowl, tipped into the pan, a look along the beam, a little more, and exactly right.
static func _weigh(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 8.0
	_stand(p, r, t)
	var bowl := Vector3(0.05, 0.235, 0.135)
	var pan := Vector3(-0.085, ModelsMarket.PAN - ModelsMarket.KEEP_Y + 0.06, 0.185)
	var dip := maxf(Anim.hill(c, 0.2, 0.7, 0.9, 1.4), Anim.hill(c, 3.4, 3.8, 4.0, 4.5))
	var pour := maxf(Anim.hill(c, 1.0, 1.6, 2.2, 2.7), Anim.hill(c, 4.2, 4.8, 5.3, 5.8))
	var eye := maxf(Anim.hill(c, 2.4, 2.8, 3.2, 3.6), Anim.hill(c, 5.4, 5.9, 7.2, 7.7))
	p[J.CHEST] = Vector3(0.06 + pour * 0.1, -pour * 0.12, 0)
	p[J.HEAD] = Vector3(0.12 + dip * 0.12 - eye * 0.08, dip * 0.14 - pour * 0.16 - eye * 0.1, eye * 0.12)
	Anim.hand(p, L, bowl, CHEST, 0.4)
	Anim.hand(p, R, Vector3(-0.09, 0.24, 0.13).lerp(bowl + Vector3(-0.035, 0.055, -0.03), dip).lerp(pan, pour), CHEST, 0.4)
	p[J.ITEM_R] = Vector3(0.35 * dip, 0.5 * dip, -1.1 * pour)
	p[J.FACE] = Vector3(0.15, 0, -0.2 + eye * 0.4)
	if c > 6.0 and c < 7.4:   # exactly right
		p[J.HEAD].x += absf(sin((c - 6.0) * 6.0)) * 0.08
		p[J.EXPR].x = 5.0

## The day's takings, at the counter: the abacus and the book lie on it, and coins go from one pile to the other.
static func _tally(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	AnimsWork._count(p, r, t, k)
	var up := Vector3(0, ModelsMarket.TOP - ModelsMarket.KEEP_Y - 0.16, 0.02)
	for j: int in [J.TGT_L, J.TGT_R, J.PROP_P, J.PROP2_P]:
		p[j] += up
	p[J.CHEST].x -= 0.08

static func _stand(p: PackedVector3Array, r: Anim.Rig, t: float) -> void:
	var s := 0.8 if r.skirt else 1.0
	p[J.FOOT_L] = Vector3(0.012, 0, 0.012 * s)
	p[J.FOOT_R] = Vector3(-0.012, 0, -0.01 * s)
	p[J.HIPS] = Vector3(sin(t * 0.8) * 0.004, -0.003, 0)
	Anim.hand(p, L, Vector3(0.128, 0.176, 0.045), CHEST, 0.3)   # the basket at the side

## Leaning over what is laid out, the eyes going along it, a hand to the chin; now and then a finger says "that one".
static func _browse(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_stand(p, r, t)
	var c := r.ph * 7.0
	var that := Anim.hill(c, 4.2, 4.7, 5.8, 6.3)
	var look := sin(t * 0.9 + r.rnd(3) * 6.0)
	p[J.HIPR] = Vector3(0.06, 0, 0)
	p[J.CHEST] = Vector3(0.17 + 0.03 * sin(t * 0.6), look * 0.12, 0)
	p[J.HEAD] = Vector3(0.14 - that * 0.1, look * 0.42 * (1.0 - that), 0.05)
	Anim.hand(p, R, Vector3(-0.036, 0.318, 0.128).lerp(Vector3(-0.05, 0.225, 0.225), that), CHEST, 0.45)
	if that > 0.4:
		Anim.talk(p, t)

## Takes one up, turns it, smells it, is pleased and puts it in the basket.
static func _pick(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_stand(p, r, t)
	var c := r.ph * 5.4
	var down := Anim.hill(c, 0.2, 0.9, 1.1, 1.8)
	var nose := Anim.hill(c, 1.5, 2.2, 3.2, 3.8)
	var into := Anim.hill(c, 3.7, 4.3, 4.6, 5.2)
	r.show("r", "mk_mango" if c > 1.0 and c < 4.5 else "")
	p[J.CHEST] = Vector3(0.05 + down * 0.24 - nose * 0.03 + into * 0.08, into * 0.25, 0)
	p[J.HEAD] = Vector3(0.08 + down * 0.1 + nose * 0.06 + into * 0.12, into * 0.3, nose * 0.08)
	var at := Vector3(-0.09, 0.2, 0.12)
	at = at.lerp(Vector3(-0.05, 0.19, 0.225), down).lerp(Vector3(-0.012, 0.352, 0.168), nose).lerp(Vector3(0.075, 0.2, 0.12), into)
	Anim.hand(p, R, at, CHEST, 0.4)
	if nose > 0.6:
		p[J.EXPR].x = 5.0
		p[J.FACE] = Vector3(0.7, 0.0, 0.5)

## Coins out of the fold at the waist, counted over into the other's hand.
static func _pay(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_stand(p, r, t)
	var c := r.ph * 3.4
	var out := Anim.hill(c, 0.7, 1.2, 2.2, 2.9)
	r.show("r", "mk_coins" if c > 0.5 and c < 2.0 else "")
	p[J.CHEST] = Vector3(0.04 + out * 0.16, 0, 0)
	p[J.HEAD] = Vector3(0.1 - out * 0.05, 0, 0.04)
	Anim.hand(p, R, Vector3(-0.045, 0.17, 0.1).lerp(Vector3(-0.02, 0.255 + 0.008 * sin(c * 9.0) * out, 0.23), out), CHEST, 0.35)
	if c > 2.2:
		p[J.FACE] = Vector3(0.4, 0.2, 0.9)

## Holds out with both hands what is in them, with a small bow.
static func _give(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_stand(p, r, t)
	_hold(p, Anim.hill(r.ph * 3.4, 0.3, 1.0, 2.0, 2.8))

## Both hands out for it, and in to the chest with it.
static func _take(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_stand(p, r, t)
	_hold(p, Anim.hill(r.ph * 3.4, 0.1, 0.7, 1.2, 2.2))

static func _hold(p: PackedVector3Array, out: float) -> void:
	p[J.CHEST] = Vector3(0.03 + out * 0.17, 0, 0)
	p[J.HEAD] = Vector3(0.05 + out * 0.05, 0, 0)
	Anim.hand(p, BOTH, Vector3(0.062, 0.205, 0.125).lerp(Vector3(0.05, 0.25, 0.215), out), CHEST, 0.45)
	p[J.FACE] = Vector3(0.4, 0.0, 0.8)
