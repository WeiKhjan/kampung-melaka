class_name ModelsTamil
extends RefCounted
## Things of the Tamil mornings (tamil_mornings.gd): the hearth and pot of Ponggal, the heap of the Bhogi fire, the
## brush and paint for a buffalo's horns, the leaves for the birds, the oil bowl of Deepavali, clay lamps. All in
## tiles; y = 0 is the ground, front +z; what is held has its grip at the origin. Nothing shows a deity or writing.

const CLAY := Color(0.7, 0.38, 0.24)
const TURMERIC := Color(0.96, 0.72, 0.1)
const LEAFC := Color(0.27, 0.52, 0.2)
const YOUNG := Color(0.55, 0.72, 0.28)
const BRASS := Color(0.93, 0.7, 0.28)
const TIMBER := Color(0.46, 0.31, 0.19)
const WHITE := Color(0.98, 0.96, 0.9)
const STRAW := Color(0.78, 0.66, 0.4)
const CANE_A := Color(0.52, 0.3, 0.4)
const CANE_B := Color(0.6, 0.58, 0.32)

const POT_FOOT := 0.075        # the pot stands so high on its bricks
const POT_RIM := 0.255         # and its edge is here
const POT_MOUTH := 0.088

static var _cache := {}

static func mesh(id: String) -> ArrayMesh:
	if not _cache.has(id):
		var b := MB.new()
		var p := id.split(":")
		if p.size() > 1:
			Callable(ModelsTamil, p[0]).call(b, int(p[1]))
		else:
			Callable(ModelsTamil, id).call(b)
		_cache[id] = b.build()
	return _cache[id]

static func _v(a: Array) -> PackedVector3Array:
	return PackedVector3Array(a)

static func _rod(b: MB, a: Vector3, c: Vector3, r: float, col: Color, mat := MB.WOOD, seg := 6, r1 := -1.0) -> void:
	b.tube(_v([a, c]), r, col, mat, seg, r1)

## A flat leaf laid along x, its rib raised.
static func _leaf(b: MB, x: float, y: float, z: float, long: float, wide: float, turn: float, col := LEAFC) -> void:
	var was := b.base
	b.base = was * Transform3D(Basis(Vector3.UP, turn), Vector3(x, y, z))
	var n := 7
	var rows: Array = []
	for k in n:
		var t := k / (n - 1.0)
		var w := wide * 0.5 * pow(sin(PI * clampf(t * 0.92 + 0.04, 0.0, 1.0)), 0.55)
		var px := (t - 0.5) * long
		var up := 0.004 * sin(t * 9.0)
		rows.append(_v([Vector3(px, 0.012 + up, -w), Vector3(px, 0.005 + up, 0), Vector3(px, 0.011 - up, w)]))
	for k in n - 1:
		for s in 2:
			var q: PackedVector3Array = rows[k]
			var r: PackedVector3Array = rows[k + 1]
			Models._w_poly(b, _v([q[s], q[s + 1], r[s + 1], r[s]]), col if s == 0 else col.lightened(0.07), MB.LEAF, Vector3.UP)
	_rod(b, Vector3(-long * 0.5, 0.008, 0), Vector3(long * 0.48, 0.008, 0), 0.0035, YOUNG, MB.PEEL, 4, 0.0015)
	b.base = was

# ---------- Ponggal: the pot ----------

## Three bricks on swept earth.
static func hearth(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.3, 0.001), Vector2(0.22, 0.007), Vector2(0.001, 0.008)]), 0, 0, 0, Color(0.44, 0.33, 0.23), MB.EARTH, 18)
	for k in 3:
		var a := TAU * k / 3.0 + 0.35
		b.box(0.085, POT_FOOT, 0.06, cos(a) * 0.105, 0.0, sin(a) * 0.105, Color(0.72, 0.32, 0.2).darkened(0.07 * k), MB.BRICK, Vector3(0, -a, 0))
	for k in 5:   # what is still to be put in
		_rod(b, Vector3(-0.36 - 0.012 * k, 0.012 + 0.016 * (k % 2), 0.02 + 0.026 * k), Vector3(-0.5 - 0.01 * k, 0.012 + 0.016 * (k % 2), -0.13 + 0.03 * k), 0.011, TIMBER.darkened(0.05 * (k % 3)))

static func hearth_wood(b: MB) -> void:
	for k in 6:
		var a := TAU * k / 6.0 + 0.87
		_rod(b, Vector3(cos(a) * (0.2 + 0.03 * (k % 2)), 0.014, sin(a) * (0.2 + 0.03 * (k % 2))), Vector3(cos(a) * 0.02, 0.034 + 0.006 * (k % 3), sin(a) * 0.02), 0.0125, TIMBER.darkened(0.06 * (k % 3)), MB.WOOD, 6, 0.01)

## The new pot of clay, round, with a wide mouth: its foot is at the origin.
static func pot(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.09, 0.018), Vector2(0.128, 0.062), Vector2(0.126, 0.1), Vector2(0.092, 0.14), Vector2(0.078, 0.152), Vector2(0.09, 0.172), Vector2(0.1, 0.18), Vector2(0.092, 0.182), Vector2(0.076, 0.16), Vector2(0.07, 0.1), Vector2(0.001, 0.05)]), 0, 0, 0, CLAY, MB.CLAY, 18)
	for k in 12:   # three strokes of rice paste and dots round its shoulder
		var a := TAU * k / 12.0
		Models._w_disc(b, Vector3(cos(a) * 0.1255, 0.104, sin(a) * 0.1255), Vector3(cos(a), 0.35, sin(a)), 0.0085, WHITE, MB.EARTH, 6)

## The turmeric plant tied round its neck: a ring of leaves, the yellow root hanging in front.
static func turmeric_ring(b: MB) -> void:
	b.torus(0.084, 0.009, 0, 0.152, 0, YOUNG, MB.ROPE, 16, 5)
	for s: float in [-1.0, 1.0]:
		for k in 2:
			var a := PI * 0.25 + s * (0.35 + 0.5 * k)
			ModelsFest._blade(b, Vector3(cos(a) * 0.09, 0.152, sin(a) * 0.09), Vector3(cos(a) * 0.05, -0.1 + 0.02 * k, sin(a) * 0.05), Vector3(-sin(a), 0, cos(a)), 0.034, LEAFC.lightened(0.08 * k))
	var c := Vector3(cos(PI * 0.25), 0, sin(PI * 0.25))
	for k in 3:
		b.sph(0.017 - 0.002 * k, c.x * (0.1 + 0.012 * k) - c.z * (k - 1) * 0.022, 0.138 - 0.014 * (k % 2), c.z * (0.1 + 0.012 * k) + c.x * (k - 1) * 0.022, TURMERIC, MB.PEEL, Vector3(1.0, 1.5, 1.0), 7, 5)

## Two long canes with their leaves, bound together at the top over two posts of the yard; a string of mango leaves
## between them.
static func cane(b: MB, side := 0) -> void:
	var s := 1.0 if side == 0 else -1.0
	var pts := _v([Vector3(0, 0, 0), Vector3(s * 0.05, 0.42, 0), Vector3(s * 0.2, 0.82, 0), Vector3(s * 0.55, 1.12, 0)])
	b.tube(pts, 0.019, CANE_A, MB.BAMBOO, 7, 0.013)
	b.tube(_v([Vector3(s * 0.04, 0, 0.035), Vector3(s * 0.08, 0.45, 0.035), Vector3(s * 0.24, 0.86, 0.03), Vector3(s * 0.58, 1.16, 0.02)]), 0.016, CANE_B, MB.BAMBOO, 7, 0.012)
	b.sway = 0.35
	for k in 6:
		b.frond(0.36, 0.034, 0.75, s * (0.5 + 0.03 * (k % 3)), 1.1 + 0.015 * k, 0.02, k * 1.05 + 0.3, 0.75, LEAFC, YOUNG, true, 0.25)
	b.sway = 0.0

## The string of mango leaves: from (-w/2, 0.. ) to (w/2, ..), hanging at its own height 0.
static func leaf_string(b: MB) -> void:
	mango_string(b, Vector3(-0.72, 0, 0), Vector3(0.72, 0, 0), 11)

static func mango_string(b: MB, p0: Vector3, p1: Vector3, n: int) -> void:
	b.sway = 0.2
	b.tube(ModelsFest._swag(p0, p1, 0.07, 6), 0.0055, STRAW, MB.ROPE, 4, -1.0, 0.2, false)
	for k in n:
		var t := (k + 0.5) / n
		var p := p0.lerp(p1, t) - Vector3(0, 0.28 * t * (1.0 - t) + 0.004, 0)
		ModelsFest._blade(b, p, Vector3(0.012 * sin(k * 2.0), -0.15, 0.012), Vector3(1, 0, 0), 0.042, LEAFC.lightened(0.06 * (k % 3)))
		if k % 4 == 2:
			b.sph(0.022, p.x, p.y - 0.004, p.z + 0.01, Color(1.0, 0.62, 0.08), MB.FEATHER, Vector3.ONE, 6, 4, 0.2, k)
	b.sway = 0.0

## Neem with its small flowers, tied over a door on the eve.
static func neem(b: MB) -> void:
	b.sway = 0.2
	for k in 9:
		var a := (k - 4) * 0.21
		ModelsFest._blade(b, Vector3(0.008 * (k - 4), 0, 0.006 * (k % 2)), Vector3(sin(a) * 0.17, -0.17 + 0.05 * absf(a), 0.02 * (k % 3)), Vector3(1, 0, 0), 0.026, LEAFC.lightened(0.05 * (k % 4)))
	for k in 5:
		b.sph(0.014, (k - 2) * 0.03, -0.055 - 0.02 * (k % 2), 0.025, Color(0.98, 0.93, 0.62), MB.FEATHER, Vector3.ONE, 5, 3, 0.2, k)
	b.sway = 0.0
	b.torus(0.02, 0.006, 0, 0.0, 0, STRAW, MB.ROPE, 8, 4, Vector3(PI * 0.5, 0, 0))

static func yard_gate(b: MB) -> void:   # two posts and a bar at the way into a yard
	for x: float in [-0.76, 0.76]:
		b.cyl(0.017, 0.02, 0.72, x, 0, 0, Color(0.6, 0.55, 0.32), MB.BAMBOO, 7)
	_rod(b, Vector3(-0.84, 0.685, 0), Vector3(0.84, 0.685, 0), 0.015, Color(0.66, 0.6, 0.36), MB.BAMBOO, 7)
	for x: float in [-0.76, 0.76]:
		b.torus(0.022, 0.006, x, 0.685, 0, STRAW.darkened(0.3), MB.ROPE, 8, 4)

static func turmeric_plant(b: MB) -> void:
	for k in 8:
		var a := k * 2.4
		b.frond(0.36 + 0.05 * (k % 3), 0.1, 0.55, cos(a) * 0.02, 0.03, sin(a) * 0.02, a, 1.05 + 0.08 * (k % 2), LEAFC.lightened(0.05 * (k % 3)), YOUNG, true, 0.35)
	for k in 5:
		b.sph(0.024, cos(k * 1.3) * 0.045, 0.016, sin(k * 1.3) * 0.045, TURMERIC, MB.PEEL, Vector3(1.4, 0.8, 0.9), 7, 5, 0.1, k)
	b.sph(0.06, 0, 0.0, 0, Color(0.36, 0.26, 0.18), MB.EARTH, Vector3(1.2, 0.35, 1.2), 9, 4, 0.2, 2)

## What is held: the brass pot of milk (both hands under its belly, the mouth toward +z when it is tipped).
static func brass(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.03, -0.055), Vector2(0.062, -0.04), Vector2(0.075, -0.005), Vector2(0.05, 0.032), Vector2(0.042, 0.042), Vector2(0.056, 0.058), Vector2(0.05, 0.057), Vector2(0.036, 0.04), Vector2(0.001, 0.03)]), 0, 0, 0, BRASS, MB.GOLD, 14)
	b.cyl(0.04, 0.04, 0.003, 0, 0.043, 0, WHITE, MB.LIMEWASH, 10)

static func ladle(b: MB) -> void:   # half a coconut on a long stick; the grip is near the upper end
	_rod(b, Vector3(0, 0.07, 0), Vector3(0, -0.2, 0), 0.0068, Color(0.66, 0.5, 0.3), MB.BAMBOO, 6)
	b.lathe(PackedVector2Array([Vector2(0.004, -0.026), Vector2(0.026, -0.014), Vector2(0.034, 0.008), Vector2(0.029, 0.008), Vector2(0.001, -0.006)]), 0, -0.2, 0.012, Color(0.34, 0.22, 0.15), MB.WOOD, 10)

static func ladle_full(b: MB) -> void:
	ladle(b)
	b.sph(0.028, 0, -0.193, 0.012, Color(0.98, 0.88, 0.6), MB.EARTH, Vector3(1, 0.6, 1), 8, 4, 0.15, 3)

static func rice_bowl(b: MB) -> void:   # on the palm of the left hand
	b.lathe(PackedVector2Array([Vector2(0.022, 0.0), Vector2(0.046, 0.014), Vector2(0.056, 0.036), Vector2(0.05, 0.036), Vector2(0.001, 0.022)]), 0, 0, 0.02, BRASS, MB.GOLD, 12)
	b.sph(0.048, 0, 0.032, 0.02, WHITE, MB.EARTH, Vector3(1, 0.3, 1), 9, 4, 0.08, 2)

static func powder_bowl(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.02, 0.0), Vector2(0.04, 0.012), Vector2(0.046, 0.034), Vector2(0.041, 0.034), Vector2(0.001, 0.02)]), 0, 0, 0.02, Color(0.36, 0.24, 0.16), MB.WOOD, 11)
	b.sph(0.04, 0, 0.03, 0.02, WHITE, MB.EARTH, Vector3(1, 0.25, 1), 8, 4)

static func conch(b: MB) -> void:   # the mouthpiece at the origin, the wide end forward (+z)
	b.lathe(PackedVector2Array([Vector2(0.006, -0.01), Vector2(0.016, 0.022), Vector2(0.034, 0.05), Vector2(0.043, 0.078), Vector2(0.036, 0.1), Vector2(0.02, 0.118), Vector2(0.001, 0.126)]), 0, 0, 0, Color(0.97, 0.93, 0.86), MB.PEEL, 12, Vector3(PI * 0.5, 0, 0))
	for k in 4:
		b.torus(0.022 + 0.006 * k, 0.004, 0, 0, 0.034 + 0.016 * k, Color(0.9, 0.8, 0.68), MB.PEEL, 10, 4, Vector3(PI * 0.5, 0, 0))
	b.sph(0.03, 0.026, -0.006, 0.076, Color(0.96, 0.72, 0.64), MB.PEEL, Vector3(0.7, 0.9, 1.35), 8, 5)

static func stream(b: MB) -> void:   # milk falling: one long, from y 0 down
	b.cyl(0.0085, 0.006, 1.0, 0, -1.0, 0, WHITE, MB.LIMEWASH, 6)

static func grains(b: MB) -> void:   # a pinch of rice in the air
	for k in 12:
		b.sph(0.0045, 0.016 * sin(k * 2.4) * (0.4 + 0.05 * k), 0.008 * k - 0.04, 0.016 * cos(k * 2.4) * (0.4 + 0.05 * k), WHITE, MB.EARTH, Vector3(1, 1.6, 1), 4, 3)

## A cut of banana leaf on the ground; food on it as one mesh, so that it can be filled later.
static func leaf_plate(b: MB) -> void:
	_leaf(b, 0, 0.004, 0, 0.27, 0.14, 0.0)

static func ponggal_food(b: MB) -> void:
	b.sph(0.036, -0.02, 0.018, 0, Color(0.93, 0.72, 0.36), MB.EARTH, Vector3(1.2, 0.62, 1), 9, 5, 0.12, 3)
	for k in 4:
		b.sph(0.0075, -0.02 + 0.02 * cos(k * 1.7), 0.038, 0.016 * sin(k * 1.7), [Color(0.6, 0.3, 0.14), Color(0.93, 0.87, 0.7)][k % 2], MB.PEEL, Vector3.ONE, 5, 3)
	b.tube(_v([Vector3(0.05, 0.018, -0.03), Vector3(0.066, 0.02, 0.0), Vector3(0.054, 0.018, 0.034)]), 0.0125, Color(0.98, 0.84, 0.25), MB.PEEL, 7, 0.009)

static func cut_canes(b: MB) -> void:   # a few short lengths laid down on a leaf, no two the same way
	leaf_plate(b)
	for k in 5:
		var a := [0.1, -0.22, 0.38, -0.05, 0.55][k] as float
		var y: float = [0.014, 0.014, 0.014, 0.036, 0.037][k]
		var at := Vector3([-0.01, 0.01, 0.0, 0.0, 0.01][k], y, [-0.035, 0.0, 0.035, -0.016, 0.02][k])
		var way: Vector3 = Vector3(cos(a), 0, sin(a)) * [0.085, 0.075, 0.08, 0.07, 0.078][k]
		_rod(b, at - way, at + way, 0.0115, [CANE_A, CANE_B][k % 2], MB.BAMBOO, 7)
		b.torus(0.0118, 0.0022, at.x + way.x * 0.2, at.y, at.z + way.z * 0.2, CANE_B.darkened(0.3), MB.BAMBOO, 7, 3, Vector3(0, -a, PI * 0.5))
		for e: float in [-1.0, 1.0]:   # the cut is pale and wet
			_rod(b, at + way * e, at + way * (e * 1.01), 0.0095, Color(0.93, 0.9, 0.7), MB.PEEL, 6)

# ---------- Bhogi: the heap on the eve ----------

static func mat_roll(b: MB) -> void:   # across both hands
	b.cyl(0.042, 0.042, 0.34, 0.17, 0, 0, STRAW.darkened(0.12), MB.PANDAN, 11, Vector3(0, 0, PI * 0.5))
	for s: float in [-1.0, 1.0]:
		b.torus(0.0435, 0.004, s * 0.09, 0, 0, Color(0.45, 0.33, 0.2), MB.ROPE, 10, 4, Vector3(0, 0, PI * 0.5))
		for k in 5:   # its ends are worn to a fringe
			_rod(b, Vector3(s * 0.165, 0.03 * cos(k * 1.3), 0.03 * sin(k * 1.3)), Vector3(s * (0.19 + 0.008 * (k % 3)), 0.034 * cos(k * 1.3), 0.034 * sin(k * 1.3)), 0.0035, STRAW.darkened(0.2), MB.PANDAN, 3)

static func old_broom(b: MB) -> void:
	_rod(b, Vector3(-0.19, 0, 0), Vector3(0.06, 0, 0), 0.009, TIMBER, MB.WOOD)
	for k in 8:
		_rod(b, Vector3(0.05, 0, 0), Vector3(0.17 + 0.01 * (k % 3), 0.022 * sin(k * 0.8), 0.035 * cos(k * 0.8)), 0.0045, STRAW.darkened(0.25), MB.PANDAN, 3, 0.002)

static func split_basket(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.045, 0), Vector2(0.075, 0.03), Vector2(0.088, 0.085), Vector2(0.08, 0.085), Vector2(0.06, 0.03), Vector2(0.001, 0.012)]), 0, 0, 0, Color(0.68, 0.52, 0.32), MB.WEAVE, 13)
	for k in 6:
		_rod(b, Vector3(cos(k * 0.5) * 0.085, 0.08, sin(k * 0.5) * 0.085), Vector3(cos(k * 0.5) * 0.1, 0.115 + 0.012 * (k % 2), sin(k * 0.5) * 0.1), 0.0035, Color(0.6, 0.45, 0.28), MB.BAMBOO, 3)

static func dry_leaves(b: MB) -> void:   # what was swept together, under the heap
	for k in 26:
		var a := k * 2.4
		var r := 0.038 * sqrt(float(k))
		b.box(0.05, 0.004, 0.026, cos(a) * r, 0.01 + 0.03 * (1.0 - r / 0.2), sin(a) * r, [Color(0.55, 0.38, 0.2), Color(0.42, 0.29, 0.17), Color(0.66, 0.5, 0.26)][k % 3], MB.PANDAN, Vector3(0.5 * sin(k * 1.3), a, 0.5 * cos(k * 1.9)))

static func charred(b: MB) -> void:   # the wood of the Bhogi fire: a few sticks laid like a tent
	for k in 7:
		var a := TAU * k / 7.0
		_rod(b, Vector3(cos(a) * 0.15, 0.0, sin(a) * 0.15), Vector3(-cos(a) * 0.015, 0.15, -sin(a) * 0.015), 0.0115, TIMBER.darkened(0.08 * (k % 3)), MB.WOOD, 6, 0.008)

static func torch(b: MB) -> void:   # a bundle of dry palm leaf, its head alight
	_rod(b, Vector3(0, -0.06, 0), Vector3(0, 0.15, 0), 0.0125, STRAW.darkened(0.15), MB.PANDAN, 7, 0.016)
	for k in 3:
		b.torus(0.0145 + 0.001 * k, 0.003, 0, 0.0 + 0.045 * k, 0, Color(0.5, 0.36, 0.2), MB.ROPE, 8, 3)
	b.sph(0.02, 0, 0.152, 0, Color(1.0, 0.45, 0.08), MB.GLOW, Vector3(1, 0.8, 1), 7, 4)
	b.cyl(0.0, 0.022, 0.085, 0, 0.15, 0, Later.of("staged").FLAME, MB.FIRE, 6)

static func hand_drum(b: MB) -> void:   # the flat drum of Bhogi, held upright by its rim; the skin faces +z
	b.cyl(0.072, 0.072, 0.03, 0, 0, 0.0, TIMBER, MB.WOOD, 16, Vector3(PI * 0.5, 0, 0))
	b.cyl(0.069, 0.069, 0.004, 0, 0.0, 0.0305, Color(0.93, 0.85, 0.7), MB.LEATHER, 16, Vector3(PI * 0.5, 0, 0))
	b.torus(0.072, 0.0045, 0, 0, 0.028, Color(0.75, 0.2, 0.14), MB.ROPE, 16, 4, Vector3(PI * 0.5, 0, 0))

static func stick(b: MB) -> void:   # firewood in the hand
	_rod(b, Vector3(0, -0.07, 0), Vector3(0.005, 0.12, 0), 0.0115, TIMBER, MB.WOOD, 6, 0.009)

static func thin_stick(b: MB) -> void:
	_rod(b, Vector3(0, -0.02, 0), Vector3(0, 0.12, 0), 0.0045, STRAW, MB.BAMBOO, 5, 0.0035)

# ---------- Mattu Ponggal ----------

static func dust(b: MB, k := 0) -> void:   # dried mud on the flank of the buffalo, scrubbed off patch by patch
	b.sph(0.05 + 0.008 * (k % 3), 0, 0, 0, Color(0.7, 0.6, 0.46), MB.EARTH, Vector3(0.2, 0.75 + 0.1 * (k % 2), 1.0), 9, 5, 0.25, k)

static func wisp(b: MB) -> void:   # a twist of wet straw
	for k in 7:
		_rod(b, Vector3(-0.035, 0.006 * sin(k * 0.9), 0.007 * cos(k * 0.9) + 0.01), Vector3(0.04 + 0.004 * (k % 3), 0.011 * sin(k * 0.9), 0.012 * cos(k * 0.9) + 0.01), 0.0045, STRAW, MB.PANDAN, 3)

static func brush(b: MB) -> void:
	_rod(b, Vector3(0, -0.03, 0), Vector3(0, 0.055, 0), 0.0045, TIMBER, MB.WOOD, 5)
	b.sph(0.0085, 0, 0.066, 0, Color(0.86, 0.16, 0.1), MB.HAIR, Vector3(1, 1.8, 1), 6, 4)

static func paint_bowl(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.018, 0.0), Vector2(0.036, 0.012), Vector2(0.041, 0.03), Vector2(0.036, 0.03), Vector2(0.001, 0.018)]), 0, 0, 0.02, CLAY, MB.CLAY, 11)
	Models._w_disc(b, Vector3(0, 0.0255, 0.02), Vector3.UP, 0.034, Color(0.86, 0.16, 0.1), MB.PEEL, 10)

## Paint on one horn of a buffalo (on its head's node): a skin a little wider than the horn, red with a yellow tip.
static func horn(b: MB, side := 0) -> void:
	var s := 1.0 if side == 0 else -1.0
	var red := Color(0.86, 0.15, 0.1)
	b.tube(_v([Vector3(s * 0.098, 0.087, 0.0), Vector3(s * 0.13, 0.1, -0.01), Vector3(s * 0.178, 0.12, -0.04), Vector3(s * 0.2, 0.166, -0.086)]), 0.0318, red, MB.PEEL, 9, 0.0185)
	b.tube(_v([Vector3(s * 0.2, 0.166, -0.086), Vector3(s * 0.19, 0.194, -0.112), Vector3(s * 0.167, 0.215, -0.13)]), 0.0185, Color(0.99, 0.79, 0.13), MB.PEEL, 8, 0.003)

static func forehead(b: MB) -> void:   # turmeric and a red dot between its eyes
	b.sph(0.03, 0, 0.083, 0.058, TURMERIC, MB.EARTH, Vector3(1.1, 0.35, 1.2), 9, 5)
	b.sph(0.011, 0, 0.096, 0.064, Color(0.82, 0.12, 0.1), MB.EARTH, Vector3(1, 0.4, 1), 7, 4)

static func beast_garland(b: MB) -> void:   # marigolds, a bell on a cord in front, a bright cloth over the back
	var pts := []
	for k in 17:
		var a := TAU * k / 16.0
		pts.append(Vector3(cos(a) * 0.128, 0.27 + sin(a) * 0.138, 0.185))
	ModelsFest._beads(b, _v(pts), 0.027, [Color(1.0, 0.6, 0.05), Color(1.0, 0.85, 0.15), WHITE])
	b.lathe(PackedVector2Array([Vector2(0.024, 0), Vector2(0.021, 0.014), Vector2(0.013, 0.03), Vector2(0.001, 0.034)]), 0, 0.075, 0.235, BRASS, MB.GOLD, 10)

static func trough(b: MB) -> void:   # a wooden tub of water
	b.lathe(PackedVector2Array([Vector2(0.1, 0), Vector2(0.12, 0.05), Vector2(0.128, 0.11), Vector2(0.116, 0.11), Vector2(0.11, 0.06), Vector2(0.001, 0.05)]), 0, 0, 0, TIMBER, MB.WOOD, 16)
	Models._w_disc(b, Vector3(0, 0.088, 0), Vector3.UP, 0.112, Color(0.42, 0.6, 0.62), MB.PEEL, 14)
	b.torus(0.124, 0.006, 0, 0.075, 0, STRAW.darkened(0.3), MB.ROPE, 16, 4)

static func grass_bundle(b: MB) -> void:
	for k in 14:
		ModelsFest._blade(b, Vector3(0.008 * sin(k * 2.0), -0.03, 0.008 * cos(k * 2.0)), Vector3(0.05 * sin(k * 1.7), 0.15 + 0.02 * (k % 3), 0.04 + 0.03 * cos(k * 1.7)), Vector3(1, 0, 0), 0.012, LEAFC.lightened(0.06 * (k % 4)))

# ---------- food for the birds ----------

static func bird_leaf(b: MB) -> void:
	_leaf(b, 0, 0.004, 0, 0.3, 0.12, 0.0, YOUNG.darkened(0.1))

const RICE := [Color(0.97, 0.76, 0.14), Color(0.86, 0.22, 0.14), Color(0.98, 0.95, 0.88), Color(0.95, 0.55, 0.12), Color(0.98, 0.95, 0.88)]
static func rice_heap(b: MB, k := 0) -> void:
	b.sph(0.021, 0, 0.012, 0, RICE[k % 5], MB.EARTH, Vector3(1, 0.72, 1), 8, 5, 0.12, k)

# ---------- Deepavali ----------

static func lamp(b: MB) -> void:   # a clay lamp with its wick, not lit
	b.lathe(PackedVector2Array([Vector2(0.024, 0.0), Vector2(0.044, 0.012), Vector2(0.056, 0.034), Vector2(0.05, 0.034), Vector2(0.036, 0.018), Vector2(0.001, 0.012)]), 0, 0, 0, CLAY, MB.CLAY, 11)
	Models._w_disc(b, Vector3(0, 0.025, 0), Vector3.UP, 0.043, Color(0.85, 0.62, 0.2), MB.PEEL, 9)
	_rod(b, Vector3(0.0, 0.022, 0.004), Vector3(0.032, 0.041, 0.032), 0.0045, WHITE, MB.ROPE, 4)

const WICK := Vector3(0.032, 0.038, 0.032)

static func lamp_hand(b: MB) -> void:   # the same in the hand, alight
	lamp(b)
	b.cyl(0.0, 0.015, 0.07, WICK.x * 0.9, WICK.y, WICK.z * 0.9, Later.of("staged").FLAME, MB.FIRE, 5)

static func lamp_cold(b: MB) -> void:
	lamp(b)

static func oil_bowl(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.018, 0.0), Vector2(0.038, 0.012), Vector2(0.045, 0.032), Vector2(0.04, 0.032), Vector2(0.001, 0.016)]), 0, 0, 0.02, BRASS, MB.GOLD, 12)
	Models._w_disc(b, Vector3(0, 0.025, 0.02), Vector3.UP, 0.037, Color(0.66, 0.48, 0.12), MB.PEEL, 11)

## The bathing place: a little house of palm leaf with its door away from the player. Nothing of the bath is seen.
static func bath_house(b: MB) -> void:
	for x: float in [-0.24, 0.24]:
		for z: float in [-0.2, 0.2]:
			b.cyl(0.012, 0.014, 0.72, x, 0, z, Color(0.6, 0.55, 0.32), MB.BAMBOO, 6)
	b.box(0.5, 0.56, 0.014, 0, 0.05, 0.2, Color(0.66, 0.58, 0.36), MB.PANDAN)
	b.box(0.014, 0.56, 0.4, 0.24, 0.05, 0, Color(0.62, 0.54, 0.34), MB.PANDAN)
	b.box(0.014, 0.56, 0.4, -0.24, 0.05, 0, Color(0.62, 0.54, 0.34), MB.PANDAN)
	b.gable(0.66, 0.17, 0.6, 0, 0.7, 0, Color(0.56, 0.47, 0.29), false, 0.0, MB.THATCH)
	b.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.1, 0.05), Vector2(0.106, 0.12), Vector2(0.075, 0.17), Vector2(0.084, 0.185), Vector2(0.07, 0.18), Vector2(0.001, 0.15)]), 0.38, 0, 0.12, CLAY.darkened(0.12), MB.CLAY, 14)

static func sweets(b: MB) -> void:   # a brass tray of round sweets and curled murukku on a low stand
	b.lathe(PackedVector2Array([Vector2(0.06, 0.0), Vector2(0.045, 0.05), Vector2(0.11, 0.062), Vector2(0.125, 0.075), Vector2(0.112, 0.07), Vector2(0.001, 0.066)]), 0, 0, 0, BRASS, MB.GOLD, 16)
	for k in 7:
		var a := TAU * k / 6.0
		var r := 0.05 if k < 6 else 0.0
		b.sph(0.021, cos(a) * r, 0.085 if k < 6 else 0.108, sin(a) * r, Color(0.98, 0.72, 0.2), MB.EARTH, Vector3.ONE, 8, 5, 0.1, k)
	for k in 5:
		var a := TAU * k / 5.0 + 0.4
		b.torus(0.014, 0.0055, cos(a) * 0.088, 0.076, sin(a) * 0.088, Color(0.86, 0.58, 0.24), MB.ROPE, 9, 4)

static func sweet(b: MB) -> void:   # one of them between the fingers
	b.sph(0.017, 0, 0, 0.012, Color(0.98, 0.72, 0.2), MB.EARTH, Vector3.ONE, 7, 5, 0.1, 1)

# ---------- the dress of the houses at Ponggal ----------

## Two canes bound into a gate, a string of mango leaves, turmeric at both sides, and a kolam with the pot in it.
static func decor(b: MB, w: float, d: float) -> void:
	var z := d + 0.03
	for s: float in [0.0, 1.0]:
		var x := lerpf(0.05, w - 0.05, s)
		var i := 1.0 if s == 0.0 else -1.0
		var reach := (w * 0.5 - 0.05)
		for q in 2:
			b.tube(_v([Vector3(x + i * 0.03 * q, 0, z + 0.03 * q), Vector3(x + i * (0.04 + 0.02 * q), 0.6, z + 0.03 * q), Vector3(x + i * reach * 0.45, 1.05 + 0.02 * q, z + 0.02 * q), Vector3(x + i * (reach + 0.1), 1.24 + 0.03 * q, z)]), 0.019 - 0.002 * q, [CANE_A, CANE_B][q], MB.BAMBOO, 6, 0.012)
		b.sway = 0.3
		for k in 5:
			b.frond(0.34, 0.034, 0.7, x + i * (reach + 0.06), 1.23 + 0.02 * k, z, k * 1.25 + 0.4 + s, 0.7, LEAFC, YOUNG, true, 0.25)
		b.sway = 0.0
		for k in 5:   # a turmeric plant at its foot
			b.frond(0.27, 0.085, 0.55, x + i * 0.02, 0.02, z + 0.07, k * 1.26 + s, 1.05, LEAFC.lightened(0.05 * (k % 3)), YOUNG, true, 0.35)
		b.sph(0.026, x + i * 0.07, 0.016, z + 0.11, TURMERIC, MB.PEEL, Vector3(1.5, 0.8, 0.9), 7, 5)
	mango_string(b, Vector3(0.12, 0.93, z), Vector3(w - 0.12, 0.93, z), maxi(7, int(w * 6.0)))
	pot_kolam(b, w * 0.5, 0.034, d + 0.24, 0.25)

## The finished kolam of the feast: one looping line round its dots, and the pot in the middle.
static func pot_kolam(b: MB, x: float, y: float, z: float, r: float) -> void:
	var was := b.base
	b.base = was * Transform3D(Basis.IDENTITY, Vector3(x, y, z))
	var ln := PackedVector2Array()
	for k in 97:
		ln.append(Later.of("tamil_mornings").loop_at(k / 96.0) * r)
	ModelsFest._stroke(b, ln, r * 0.05, 0.004, WHITE)
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		ModelsFest._disc(b, cos(a) * r * 0.83, 0.003, sin(a) * r * 0.83, r * 0.05, [Color(0.95, 0.2, 0.3), TURMERIC][k % 2], MB.EARTH, 7)
	for e: Array in Later.of("tamil_mornings").POT_SIGN:
		ModelsFest._disc(b, (e[0] as Vector2).x * r, 0.005, (e[0] as Vector2).y * r, float(e[1]) * r, e[2], MB.EARTH, 9)
	b.base = was
