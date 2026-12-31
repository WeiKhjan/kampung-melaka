class_name ModelsHands
extends RefCounted
## Things of the weddings and of a child's first days (weddings.gd, first_days.gd): what passes from hand to hand there.
## All in tiles; y = 0 is the ground, front +z; what is held has its grip at the origin. What is worn round the neck or
## over the shoulders hangs in the slot "shoulder" and is built where it lies on the resting figure (worn()).

const BRASS := Color(0.93, 0.7, 0.28)
const LEAFC := Color(0.27, 0.52, 0.2)
const YOUNG := Color(0.55, 0.72, 0.28)
const HENNA := Color(0.2, 0.34, 0.1)
const TURMERIC := Color(0.98, 0.76, 0.12)
const RICE := Color(0.98, 0.96, 0.9)
const TIMBER := Color(0.46, 0.31, 0.19)
const RED := Color(0.74, 0.13, 0.16)
const WHITE := Color(0.99, 0.97, 0.93)
const PINK := Color(0.98, 0.5, 0.6)
const MARIGOLD := Color(1.0, 0.58, 0.05)
const GLASS_GREEN := Color(0.16, 0.62, 0.34)
const GLASS_RED := Color(0.84, 0.14, 0.2)
const SHOULDER := Vector3(-0.118, 0.326, 0.0)   # where the slot of that name sits on the resting figure

static var _cache := {}

static func mesh(id: String) -> ArrayMesh:
	if not _cache.has(id):
		var b := MB.new()
		var p := id.split(":")
		if p.size() > 1:
			Callable(ModelsHands, p[0]).call(b, int(p[1]))
		else:
			Callable(ModelsHands, id).call(b)
		_cache[id] = b.build()
	return _cache[id]

static func _v(a: Array) -> PackedVector3Array:
	return PackedVector3Array(a)

static func _rod(b: MB, a: Vector3, c: Vector3, r: float, col: Color, mat := MB.WOOD, seg := 6, r1 := -1.0) -> void:
	b.tube(_v([a, c]), r, col, mat, seg, r1)

## Everything after this is built where it lies on the body and hangs from the slot "shoulder".
static func _worn(b: MB) -> void:
	b.base = Transform3D(Basis.IDENTITY, -SHOULDER)

static func _bowl(b: MB, x: float, y: float, z: float, r: float, col: Color, mat: float, fill: Color, fill_mat := MB.EARTH, heap := 0.3) -> void:
	b.lathe(PackedVector2Array([Vector2(r * 0.4, 0), Vector2(r * 0.8, r * 0.22), Vector2(r, r * 0.6), Vector2(r * 0.92, r * 0.6), Vector2(r * 0.6, r * 0.3)]), x, y, z, col, mat, 12)
	b.sph(r * 0.88, x, y + r * 0.46, z, fill, fill_mat, Vector3(1, heap, 1), 10, 4)

# ---------- gifts to carry home ----------

## Bunga telur: an egg in a twist of bright paper on a gilt stem, with paper flowers.
static func egg_flower(b: MB) -> void:
	_rod(b, Vector3(0, -0.05, 0), Vector3(0, 0.11, 0), 0.0045, BRASS, MB.GOLD, 5)
	b.sph(0.021, 0, 0.125, 0, WHITE, MB.PEEL, Vector3(1, 1.3, 1), 9, 6)
	b.cyl(0.026, 0.008, 0.024, 0, 0.094, 0, PINK, MB.SILK, 9)
	for k in 5:
		var a := TAU * k / 5.0
		b.sph(0.0115, cos(a) * 0.026, 0.099 + 0.005 * (k % 2), sin(a) * 0.026, [Color(0.98, 0.42, 0.56), TURMERIC, WHITE][k % 3], MB.PEEL, Vector3(1, 0.7, 1), 6, 4)
	for s: float in [-1.0, 1.0]:
		ModelsFest._blade(b, Vector3(0, 0.05, 0), Vector3(s * 0.045, 0.035, 0.0), Vector3(0, 0.6, 1), 0.016, LEAFC.lightened(0.1))

## An egg dyed red, as a Chinese family gives them when a child is a month old.
static func red_egg(b: MB) -> void:
	b.sph(0.02, 0, 0.012, 0.006, Color(0.86, 0.1, 0.12), MB.PEEL, Vector3(1, 1.3, 1), 10, 7)

## Food folded in a leaf and tied.
static func leaf_parcel(b: MB) -> void:
	b.box(0.05, 0.026, 0.036, 0, 0.0, 0.01, LEAFC.lightened(0.06), MB.PEEL)
	b.torus(0.022, 0.0028, 0, 0.013, 0.01, Color(0.82, 0.72, 0.42), MB.ROPE, 10, 4, Vector3(PI * 0.5, 0, 0))
	ModelsFest._blade(b, Vector3(0.0, 0.026, 0.01), Vector3(0.02, 0.022, 0.0), Vector3(0, 0, 1), 0.014, YOUNG)

## A small purse of cloth, tied at the neck: the packet for those who bar the way.
static func purse(b: MB) -> void:
	b.sph(0.021, 0, 0.0, 0.004, Color(0.2, 0.5, 0.42), MB.SONGKET, Vector3(1, 0.95, 0.8), 9, 6)
	b.cyl(0.013, 0.006, 0.014, 0, 0.018, 0.004, Color(0.24, 0.56, 0.46), MB.SONGKET, 8)
	b.torus(0.0075, 0.0025, 0, 0.018, 0.004, BRASS, MB.ROPE, 8, 4)

# ---------- the Malay wedding ----------

## A round fan stiff with gold thread: held before the face of a bride.
static func bride_fan(b: MB) -> void:
	_rod(b, Vector3(0, -0.05, 0), Vector3(0, 0.05, 0), 0.0065, TIMBER, MB.WOOD, 6)
	b.cyl(0.086, 0.086, 0.007, 0, 0.128, -0.0035, Color(0.7, 0.12, 0.3), MB.SONGKET, 18, Vector3(PI * 0.5, 0, 0))
	b.torus(0.086, 0.006, 0, 0.128, 0, BRASS, MB.GOLD, 20, 5, Vector3(PI * 0.5, 0, 0))
	for s: float in [-1.0, 1.0]:
		b.cyl(0.028, 0.028, 0.003, 0, 0.128, s * 0.005 - 0.0015, BRASS, MB.GOLD, 10, Vector3(PI * 0.5, 0, 0))
		for k in 8:
			var a := TAU * k / 8.0
			Models._w_disc(b, Vector3(cos(a) * 0.055, 0.128 + sin(a) * 0.055, s * 0.0045), Vector3(0, 0, s), 0.011, TURMERIC, MB.SONGKET, 7)

## A low stand of brass with what the guests bless the couple with: young leaves and flowers, white rice, yellow rice.
static func bless_stand(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.06, 0), Vector2(0.03, 0.02), Vector2(0.022, 0.13), Vector2(0.1, 0.165), Vector2(0.108, 0.176), Vector2(0.001, 0.176)]), 0, 0, 0, BRASS, MB.GOLD, 16)
	_bowl(b, -0.045, 0.176, 0.026, 0.038, BRASS.lightened(0.1), MB.GOLD, RICE)
	_bowl(b, 0.045, 0.176, 0.026, 0.038, BRASS.lightened(0.1), MB.GOLD, TURMERIC)
	_bowl(b, 0.0, 0.176, -0.044, 0.038, BRASS.lightened(0.1), MB.GOLD, LEAFC, MB.LEAFAGE, 0.5)
	for k in 5:
		b.sph(0.009, cos(k * 1.26) * 0.02, 0.206, -0.044 + sin(k * 1.26) * 0.02, [WHITE, PINK][k % 2], MB.PEEL, Vector3(1, 0.7, 1), 6, 4)

## A bank of cut plantain stem stuck with egg flowers, for the one who hands them out.
static func egg_bank(b: MB) -> void:
	b.cyl(0.075, 0.085, 0.06, 0, 0.0, 0, BRASS, MB.GOLD, 14)
	b.sph(0.07, 0, 0.06, 0, YOUNG, MB.PEEL, Vector3(1, 0.4, 1), 12, 5)
	var was := b.base
	for k in 7:
		var a := TAU * k / 6.0
		var r := 0.0 if k == 6 else 0.05
		b.base = was * Transform3D(Basis(Vector3(sin(a), 0, -cos(a)).normalized(), -0.5 if k < 6 else 0.0), Vector3(cos(a) * r, 0.1, sin(a) * r))
		egg_flower(b)
	b.base = was

## The mat of the evening before: a cushion for the bride, a second for those who kneel to her, the dish of green paste.
static func henna_mat(b: MB) -> void:
	b.box(1.5, 0.01, 0.92, 0, 0.0, 0.06, Color(0.62, 0.16, 0.2), MB.PANDAN)
	b.box(1.4, 0.008, 0.82, 0, 0.005, 0.06, Color(0.86, 0.72, 0.44), MB.PANDAN)
	b.box(0.36, 0.03, 0.3, 0, 0.012, -0.12, Color(0.2, 0.44, 0.4), MB.SONGKET)
	b.box(0.33, 0.012, 0.27, 0, 0.034, -0.12, TURMERIC, MB.SONGKET)
	b.box(0.6, 0.5, 0.02, 0, 0.0, -0.4, Color(0.56, 0.12, 0.2), MB.SONGKET)
	for s: float in [-1.0, 1.0]:
		b.cyl(0.014, 0.016, 0.56, s * 0.32, 0.0, -0.4, BRASS, MB.GOLD, 8)
		b.sph(0.022, s * 0.32, 0.575, -0.4, BRASS, MB.GOLD, Vector3(1, 1.4, 1), 8, 6)

## The pillow her two hands lie on (its top at 0.105).
static func henna_pillow(b: MB) -> void:
	b.sph(0.1, 0, 0.055, 0, Color(0.72, 0.14, 0.3), MB.SONGKET, Vector3(1.15, 0.42, 0.6), 14, 7)
	for s: float in [-1.0, 1.0]:
		b.sph(0.012, s * 0.115, 0.055, 0, TURMERIC, MB.HAIR, Vector3.ONE, 6, 4)

static func henna_dish(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.024, 0.016), Vector2(0.024, 0.05), Vector2(0.075, 0.066), Vector2(0.08, 0.076), Vector2(0.001, 0.07)]), 0, 0, 0, BRASS, MB.GOLD, 14)
	b.sph(0.042, -0.016, 0.07, 0, HENNA, MB.EARTH, Vector3(1, 0.5, 1), 10, 5)
	b.sph(0.02, 0.046, 0.073, 0.012, RICE, MB.EARTH, Vector3(1, 0.5, 1), 8, 4)
	b.sph(0.02, 0.036, 0.073, -0.034, TURMERIC, MB.EARTH, Vector3(1, 0.5, 1), 8, 4)

## What is pressed on the palm: a thumb of green, a grain of rice on it.
static func henna_dab(b: MB) -> void:
	b.sph(0.0115, 0, 0.0, 0, HENNA, MB.EARTH, Vector3(1.1, 0.42, 1), 8, 4)
	b.sph(0.0038, 0.002, 0.005, 0.001, RICE, MB.PEEL, Vector3(1.5, 0.8, 0.8), 5, 3)

## A candle in a small dish, for the palm of a dancer.
static func palm_candle(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.016, 0), Vector2(0.03, 0.008), Vector2(0.028, 0.012), Vector2(0.001, 0.006)]), 0, 0.012, 0, BRASS, MB.GOLD, 10)
	b.cyl(0.0075, 0.0085, 0.036, 0, 0.018, 0, WHITE, MB.LIMEWASH, 8)
	b.sph(0.0085, 0, 0.066, 0, Color(1.0, 0.7, 0.24), MB.FIRE, Vector3(0.9, 1.9, 0.9), 7, 5)

## A low screen of split bamboo beside the yard.
static func screen(b: MB) -> void:
	b.box(0.66, 0.27, 0.014, 0, 0.02, 0, Color(0.76, 0.62, 0.36), MB.WEAVE)
	for s: float in [-0.33, 0.0, 0.33]:
		b.cyl(0.013, 0.014, 0.33, s, 0.0, 0.0, Color(0.66, 0.6, 0.32), MB.BAMBOO, 7)
	_rod(b, Vector3(-0.36, 0.295, 0), Vector3(0.36, 0.295, 0), 0.011, Color(0.7, 0.64, 0.36), MB.BAMBOO)

# ---------- the Tamil wedding ----------

## The wedding garland as it is held up in both hands: an open loop, hanging down between them.
static func garland_loop(b: MB) -> void:
	var pts := PackedVector3Array()
	for k in 15:
		var a := PI * k / 14.0
		pts.append(Vector3(-cos(a) * 0.075, -sin(a) * 0.17, 0.015 * sin(a)))
	_blossoms(b, pts, 0.0165)
	_tassel(b, Vector3(0, -0.185, 0.015))

## ...and as it is worn: from both shoulders down to the waist.
static func garland_worn(b: MB) -> void:
	_worn(b)
	var pts := PackedVector3Array()
	for p: Vector3 in [Vector3(0.028, 0.325, -0.056), Vector3(0.062, 0.33, -0.024), Vector3(0.074, 0.316, 0.024), Vector3(0.07, 0.29, 0.062), Vector3(0.062, 0.255, 0.088), Vector3(0.052, 0.22, 0.104), Vector3(0.036, 0.188, 0.114), Vector3(0.016, 0.168, 0.12)]:
		pts.append(p)
	for k in range(pts.size() - 1, -1, -1):
		pts.append(Vector3(-pts[k].x, pts[k].y, pts[k].z))
	_blossoms(b, pts, 0.0155)
	_tassel(b, Vector3(0, 0.15, 0.122))

static func _blossoms(b: MB, pts: PackedVector3Array, r: float) -> void:
	b.tube(pts, r * 0.72, WHITE, MB.PEEL, 5)
	var n := 0
	for k in pts.size() - 1:
		for q in 2:
			var p := pts[k].lerp(pts[k + 1], q * 0.5)
			b.sph(r, p.x, p.y, p.z, [WHITE, WHITE, MARIGOLD, Color(0.86, 0.12, 0.2)][n % 4], MB.PEEL, Vector3(1, 0.8, 1), 6, 4)
			n += 1

static func _tassel(b: MB, at: Vector3) -> void:
	b.sph(0.017, at.x, at.y, at.z, Color(0.86, 0.12, 0.2), MB.PEEL, Vector3.ONE, 7, 5)
	for k in 5:
		_rod(b, at, at + Vector3(0.012 * (k - 2), -0.034, 0.004), 0.004, WHITE, MB.PEEL, 4, 0.002)

## Two low painted boards to sit on before the fire.
static func boards(b: MB) -> void:
	for s: float in [-1.0, 1.0]:
		b.box(0.27, 0.026, 0.24, s * 0.155, 0.012, 0, Color(0.7, 0.24, 0.16), MB.WOOD)
		b.box(0.21, 0.004, 0.18, s * 0.155, 0.038, 0, TURMERIC, MB.PANDAN)
		for q: float in [-1.0, 1.0]:
			b.box(0.22, 0.014, 0.03, s * 0.155, 0.0, q * 0.085, TIMBER, MB.WOOD)

## Four plantain stems and a red cloth hung with flowers: the canopy of a Tamil wedding.
static func mandap(b: MB) -> void:
	for x: float in [-0.68, 0.68]:
		for z: float in [-0.5, 0.42]:
			_rod(b, Vector3(x, 0, z), Vector3(x, 1.12, z), 0.026, Color(0.55, 0.68, 0.34), MB.BAMBOO, 7)
			for k in 3:
				b.frond(0.26, 0.07, 0.6, x, 1.1, z, TAU * k / 3.0 + x, 0.6, LEAFC, Color(0.6, 0.74, 0.3), true, 0.3)
	b.box(1.44, 0.03, 1.0, 0, 1.1, -0.04, Color(0.86, 0.16, 0.2), MB.SONGKET)
	for z: float in [0.45, -0.53]:
		for k in 16:
			var x := -0.68 + k * 0.0907
			for q in 3 + (k % 3):
				b.sph(0.022, x, 1.09 - q * 0.04, z, [MARIGOLD, Color(1.0, 0.85, 0.15), WHITE][q % 3], MB.PEEL, Vector3.ONE, 5, 3)
	b.box(0.9, 0.012, 0.5, 0, 0, 0.2, Color(0.72, 0.2, 0.24), MB.SONGKET)

## A pattern of coloured powder with the small square hearth in the middle of it.
static func fire_place(b: MB) -> void:
	ModelsFest.kolam_at(b, 0, 0.012, 0, 0.29)
	fire_square(b)

## The small square hearth of the wedding fire.
static func fire_square(b: MB) -> void:
	for k in 4:
		var a := PI * 0.5 * k
		b.box(0.27, 0.045, 0.045, sin(a) * 0.112, 0, cos(a) * 0.112, Color(0.74, 0.34, 0.2), MB.BRICK, Vector3(0, a, 0))
	b.box(0.19, 0.012, 0.19, 0, 0, 0, Color(0.3, 0.26, 0.23), MB.EARTH)

static func fire_wood(b: MB) -> void:
	for k in 5:
		var a := PI * k / 5.0 + 0.3
		_rod(b, Vector3(cos(a) * 0.07, 0.016 + 0.007 * k, sin(a) * 0.07), Vector3(-cos(a) * 0.07, 0.016 + 0.007 * k, -sin(a) * 0.07), 0.009, TIMBER, MB.WOOD, 6)

## A round tray heaped with yellow rice.
static func rice_tray(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.1, 0.008), Vector2(0.108, 0.02), Vector2(0.1, 0.018), Vector2(0.001, 0.01)]), 0, -0.012, 0, BRASS, MB.GOLD, 16)
	b.sph(0.08, 0, 0.0, 0, TURMERIC, MB.EARTH, Vector3(1, 0.4, 1), 12, 5)
	for k in 6:
		b.sph(0.008, cos(k * 1.05) * 0.09, 0.012, sin(k * 1.05) * 0.09, [WHITE, Color(0.86, 0.12, 0.2)][k % 2], MB.PEEL, Vector3(1, 0.7, 1), 5, 3)

## A handful of it, in a half closed hand.
static func handful(b: MB) -> void:
	for k in 7:
		b.sph(0.0062, cos(k * 2.4) * 0.0045 * sqrt(float(k)), 0.004 + 0.002 * (k % 3), 0.012 + sin(k * 2.4) * 0.0045 * sqrt(float(k)), TURMERIC.lightened(0.1 * (k % 2)), MB.PEEL, Vector3(1.4, 0.8, 0.9), 5, 3)

## The yellow cord with its small gold piece, between two hands.
static func thali(b: MB) -> void:
	b.tube(_v([Vector3(-0.045, 0, 0), Vector3(-0.024, -0.012, 0.008), Vector3(0, -0.017, 0.012), Vector3(0.024, -0.012, 0.008), Vector3(0.045, 0, 0)]), 0.0036, TURMERIC, MB.ROPE, 5)
	b.sph(0.0095, 0, -0.026, 0.012, BRASS, MB.GOLD, Vector3(1, 1.2, 0.5), 7, 5)

## One grain of the yellow rain (it is large for a grain: it has to be seen).
static func grain(b: MB) -> void:
	b.sph(0.0085, 0, 0.004, 0, Color.WHITE, MB.PEEL, Vector3(1.5, 0.55, 0.85), 6, 3)

# ---------- in the longhouse, and at the foot of the mountain ----------

## A woven cloth folded in four, a block of hard wood on it.
static func nut_block(b: MB) -> void:
	b.box(0.5, 0.012, 0.34, 0, 0.0, 0, Color(0.4, 0.09, 0.08), MB.CLOTH)
	b.box(0.44, 0.012, 0.28, 0, 0.011, 0, Color(0.5, 0.13, 0.09), MB.CLOTH)
	for s: float in [-1.0, 1.0]:
		b.box(0.018, 0.0135, 0.285, s * 0.19, 0.0112, 0, Color(0.93, 0.82, 0.55), MB.COTTON)
		b.box(0.007, 0.014, 0.286, s * 0.165, 0.0112, 0, Color(0.13, 0.09, 0.08), MB.COTTON)
	b.cyl(0.075, 0.08, 0.05, 0, 0.024, 0, TIMBER.lightened(0.1), MB.BARK, 14)

static func nut(b: MB) -> void:   # the fruit of the areca palm, whole
	b.sph(0.03, 0, 0.026, 0, Color(0.93, 0.55, 0.14), MB.PEEL, Vector3(0.85, 1.05, 0.85), 12, 8)
	b.cyl(0.012, 0.009, 0.01, 0, 0.054, 0, Color(0.5, 0.42, 0.24), MB.PEEL, 7)

static func nut_piece(b: MB) -> void:   # a fifth of it, the pale cut side up
	b.sph(0.02, 0, 0.006, 0, Color(0.93, 0.55, 0.14), MB.PEEL, Vector3(1.25, 0.5, 0.7), 8, 5)
	b.sph(0.0165, 0, 0.0105, 0, Color(0.98, 0.93, 0.82), MB.PEEL, Vector3(1.2, 0.42, 0.66), 8, 4)
	b.sph(0.0065, 0, 0.0165, 0, Color(0.6, 0.3, 0.18), MB.PEEL, Vector3(1.4, 0.4, 0.9), 6, 3)

static func knife(b: MB) -> void:
	_rod(b, Vector3(0, -0.03, 0), Vector3(0, 0.028, 0), 0.0085, TIMBER, MB.WOOD, 7)
	b.extrude(PackedVector2Array([Vector2(-0.008, 0), Vector2(0.014, 0), Vector2(0.02, 0.06), Vector2(0.004, 0.098), Vector2(-0.008, 0.06)]), 0.004, 0, 0.026, -0.002, Color(0.82, 0.83, 0.86), MB.GOLD, Vector3(0, -PI * 0.5, 0))

## A woven cloth laid round the shoulders of somebody who sits.
static func pua_worn(b: MB) -> void:   # over both shoulders and the upper arms, the two ends meeting nearly in front
	_worn(b)
	var deep := Color(0.55, 0.11, 0.08)
	const ROUND := 1.08   # how far each end comes forward
	const FOLD: Array = [[0.338, 0.062, 0.058], [0.327, 0.112, 0.078], [0.3, 0.147, 0.096], [0.262, 0.163, 0.112], [0.218, 0.168, 0.12], [0.182, 0.166, 0.122]]
	var rows: Array = []
	for e: Array in FOLD:
		var row := PackedVector3Array()
		for k in 15:
			var a := lerpf(-ROUND, PI + ROUND, k / 14.0)
			row.append(Vector3(cos(a) * float(e[1]), float(e[0]), -sin(a) * float(e[2])))
		rows.append(row)
	Models._w_skin(b, rows, [deep, Color(0.62, 0.18, 0.1), deep, Color(0.62, 0.18, 0.1), Color(0.36, 0.07, 0.08)], MB.CLOTH, Vector3(0, 0.0, 0.0), Vector3(0, 0.4, 0.0))
	for e: Array in [[0.19, 0.168, 0.1235, Color(0.95, 0.88, 0.68)], [0.262, 0.1645, 0.1135, Color(0.95, 0.74, 0.3)], [0.302, 0.148, 0.097, Color(0.95, 0.88, 0.68)]]:
		var line := PackedVector3Array()
		for k in 15:
			var a := lerpf(-ROUND, PI + ROUND, k / 14.0)
			line.append(Vector3(cos(a) * float(e[1]), float(e[0]), -sin(a) * float(e[2])))
		b.tube(line, 0.0045, e[3], MB.COTTON, 4)

static func pua_folded(b: MB) -> void:   # the same over two forearms, before it is laid round
	b.box(0.19, 0.014, 0.1, 0, 0.0, 0, Color(0.5, 0.12, 0.09), MB.CLOTH)
	b.box(0.19, 0.012, 0.09, 0, 0.012, 0.002, Color(0.58, 0.17, 0.1), MB.CLOTH)
	for s: float in [-1.0, 1.0]:
		b.box(0.012, 0.028, 0.102, s * 0.075, 0.0, 0.0, Color(0.93, 0.82, 0.55), MB.COTTON)

## A folded leaf of betel between two fingers.
static func betel(b: MB) -> void:
	b.box(0.026, 0.009, 0.02, 0, 0.0, 0.012, LEAFC, MB.PEEL)
	b.box(0.018, 0.005, 0.014, 0.002, 0.009, 0.013, YOUNG, MB.PEEL)

static func betel_box(b: MB) -> void:   # chased brass, its lid set back, leaves and lime in it
	b.box(0.16, 0.05, 0.1, 0, 0, 0, BRASS, MB.GOLD)
	b.box(0.168, 0.008, 0.108, 0, 0.046, 0, BRASS.darkened(0.16), MB.GOLD)
	for k in 3:
		b.cyl(0.014, 0.015, 0.016, -0.046 + k * 0.046, 0.052, -0.022, BRASS.lightened(0.14), MB.GOLD, 9)
	for k in 5:
		b.box(0.03, 0.004, 0.036, -0.04 + k * 0.02, 0.054 + 0.003 * k, 0.022, Color(0.18, 0.5, 0.2).lightened(0.06 * k), MB.PEEL, Vector3(0, 0.25 * k, 0.1))

## A wide pan of new rice on a ring of cane, on a mat for two.
static func rice_mat(b: MB) -> void:
	ModelsBorneo._mat(b, 0, 0.002, 0.0, 1.16, 0.74, Color(0.8, 0.64, 0.36), Color(0.14, 0.12, 0.12))
	b.torus(0.12, 0.02, 0, 0.02, 0.1, Color(0.7, 0.54, 0.3), MB.ROPE, 18, 6)
	b.lathe(PackedVector2Array([Vector2(0.05, 0.012), Vector2(0.13, 0.03), Vector2(0.178, 0.07), Vector2(0.19, 0.076), Vector2(0.18, 0.082), Vector2(0.12, 0.05)]), 0, 0.012, 0.1, Color(0.2, 0.19, 0.19), MB.IRON, 20)
	b.sph(0.158, 0, 0.082, 0.1, RICE, MB.EARTH, Vector3(1, 0.42, 1), 16, 7, 0.12, 4)
	for s: float in [-1.0, 1.0]:
		b.torus(0.022, 0.006, s * 0.2, 0.084, 0.1, Color(0.2, 0.19, 0.19), MB.IRON, 9, 4, Vector3(PI * 0.5, 0, 0))

## A black cloth with bright woven bands on two poles, behind the couple.
static func house_cloth(b: MB) -> void:
	for s: float in [-1.0, 1.0]:
		_rod(b, Vector3(s * 0.6, 0, 0), Vector3(s * 0.6, 1.0, 0), 0.015, Color(0.78, 0.6, 0.32), MB.BAMBOO, 7)
	_rod(b, Vector3(-0.66, 0.96, 0), Vector3(0.66, 0.96, 0), 0.014, Color(0.78, 0.6, 0.32), MB.BAMBOO, 7)
	b.box(1.1, 0.78, 0.012, 0, 0.17, 0, Color(0.11, 0.1, 0.13), MB.CLOTH)
	for q: Array in [[0.2, RED], [0.235, BRASS], [0.84, BRASS], [0.875, RED], [0.52, BRASS]]:
		b.box(1.102, 0.024, 0.016, 0, q[0], 0, q[1], MB.SONGKET)
	for k in 7:
		b.box(0.05, 0.05, 0.015, -0.45 + 0.15 * k, 0.345, 0, [BRASS, RED, WHITE][k % 3], MB.SONGKET, Vector3(0, 0, PI * 0.25))
		b.box(0.05, 0.05, 0.015, -0.45 + 0.15 * k, 0.66, 0, [RED, BRASS, WHITE][k % 3], MB.SONGKET, Vector3(0, 0, PI * 0.25))

static func rice_ball(b: MB) -> void:
	b.sph(0.0175, 0, 0.006, 0.012, RICE, MB.EARTH, Vector3.ONE, 9, 6, 0.12, 2)

# ---------- a child ----------

## A decorated seat under a bow of leaves and flowers.
static func flower_seat(b: MB) -> void:
	b.box(1.1, 0.012, 0.74, 0, 0, 0.1, Color(0.84, 0.68, 0.36), MB.PANDAN)
	b.box(0.38, 0.1, 0.28, 0, 0.01, 0, Color(0.72, 0.2, 0.14), MB.CARVE)
	b.box(0.36, 0.026, 0.27, 0, 0.106, 0, Color(0.2, 0.5, 0.36), MB.SONGKET)
	for s: float in [-1.0, 1.0]:
		b.cyl(0.022, 0.026, 0.72, s * 0.34, 0, -0.2, Color(0.55, 0.68, 0.34), MB.PEEL, 9)
		for k in 3:
			b.frond(0.22, 0.06, 0.6, s * 0.34, 0.7, -0.2, TAU * k / 3.0 + s, 0.5, LEAFC, Color(0.6, 0.74, 0.3), true, 0.3)
	var pts := PackedVector3Array()
	for k in 15:
		var u := k / 14.0
		pts.append(Vector3(lerpf(-0.34, 0.34, u), 0.6 + 0.13 * sin(PI * u), -0.2 + 0.03))
	_blossoms(b, pts, 0.019)
	for s: float in [-1.0, 1.0]:
		var down := PackedVector3Array()
		for k in 8:
			down.append(Vector3(s * (0.33 - 0.012 * sin(k * 0.9)), 0.6 - 0.05 * k, -0.17))
		_blossoms(b, down, 0.015)

## Glass rings, green and red, on a stand with a rod.
static func bangle_stand(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.07, 0), Vector2(0.03, 0.02), Vector2(0.026, 0.1), Vector2(0.095, 0.13), Vector2(0.1, 0.14), Vector2(0.001, 0.136)]), 0, 0, 0, BRASS, MB.GOLD, 16)
	for q in 2:
		for k in 6:
			b.torus(0.027, 0.0042, -0.042 + q * 0.084, 0.146 + 0.009 * k, 0.0, [GLASS_GREEN, GLASS_RED][(k + q) % 2], MB.GLAZE, 14, 5)
	_bowl(b, 0, 0.138, 0.058, 0.024, BRASS.lightened(0.1), MB.GOLD, Color(0.86, 0.2, 0.12))

static func bangle(b: MB, k := 0) -> void:
	for q in 2:
		b.torus(0.022, 0.0042, 0, 0.004 + 0.009 * q, 0.02, [GLASS_GREEN, GLASS_RED][(k + q) % 2], MB.GLAZE, 14, 5)

## n turns of glass round a wrist (the hand is at the origin, the arm comes from behind and above).
static func bangles_on(b: MB, n := 1) -> void:
	for k in n:
		b.torus(0.0215, 0.0046, 0, 0.012 + 0.003 * k, -0.018 - 0.0088 * k, [GLASS_GREEN, GLASS_RED][k % 2], MB.GLAZE, 14, 5, Vector3(PI * 0.5 - 0.35, 0, 0))

static func baby(b: MB) -> void:   # wrapped to the chin and asleep, across two forearms
	b.sph(0.05, 0.01, 0.012, 0.0, Color(0.97, 0.92, 0.8), MB.COTTON, Vector3(1.65, 0.72, 0.85), 14, 8)
	b.sph(0.043, 0.026, 0.02, 0.003, Color(0.86, 0.62, 0.24), MB.SONGKET, Vector3(1.35, 0.72, 0.9), 12, 7)
	b.sph(0.036, -0.074, 0.03, 0.0, Color(0.9, 0.66, 0.47), MB.SKIN, Vector3(1, 0.95, 1), 12, 8)
	b.sph(0.0372, -0.08, 0.034, -0.002, Chars.HAIR, MB.HAIR, Vector3(0.95, 0.9, 0.98), 10, 6)
	for s: float in [-1.0, 1.0]:   # shut eyes
		b.box(0.002, 0.0022, 0.009, -0.048, 0.044, s * 0.0135, Color(0.3, 0.18, 0.12), MB.COL)
	b.sph(0.0045, -0.041, 0.035, 0, Color(0.88, 0.6, 0.42), MB.SKIN, Vector3.ONE, 5, 4)

static func scissors(b: MB) -> void:
	for s: float in [-1.0, 1.0]:
		_rod(b, Vector3(s * 0.006, 0.0, 0), Vector3(-s * 0.004, 0.05, 0), 0.0026, Color(0.84, 0.85, 0.88), MB.GOLD, 5, 0.001)
		b.torus(0.008, 0.0024, s * 0.009, -0.008, 0, Color(0.84, 0.85, 0.88), MB.GOLD, 10, 4, Vector3(PI * 0.5, 0, 0))

## A young coconut, its top cut in points: the locks fall into it.
static func lock_bowl(b: MB) -> void:
	b.sph(0.056, 0, 0.042, 0, Color(0.5, 0.68, 0.3), MB.PEEL, Vector3(1, 0.86, 1), 14, 8)
	for k in 9:
		var a := TAU * k / 9.0
		b.sph(0.013, cos(a) * 0.038, 0.084, sin(a) * 0.038, Color(0.66, 0.78, 0.42), MB.PEEL, Vector3(0.7, 1.3, 0.7), 5, 3)
	b.cyl(0.034, 0.034, 0.003, 0, 0.082, 0, Color(0.9, 0.93, 0.92), MB.GLAZE, 12)

static func shell_bowl(b: MB) -> void:   # half of a coconut shell
	b.lathe(PackedVector2Array([Vector2(0.012, 0), Vector2(0.036, 0.012), Vector2(0.044, 0.034), Vector2(0.04, 0.034), Vector2(0.03, 0.014), Vector2(0.001, 0.008)]), 0, 0, 0, Color(0.34, 0.23, 0.15), MB.WOOD, 14)

static func hair_lock(b: MB) -> void:
	b.tube(_v([Vector3(-0.012, 0, 0), Vector3(-0.004, 0.006, 0.004), Vector3(0.008, 0.004, -0.003), Vector3(0.013, 0.0, 0.002)]), 0.0032, Chars.HAIR, MB.HAIR, 5, 0.0012)

## The mats of those who sit round a cradle.
static func ring_mat(b: MB) -> void:
	for k in 7:
		var at: Vector2 = Later.of("first_days").ring(k, Later.of("first_days").FAR) - Later.of("first_days").RING
		b.box(0.44, 0.008, 0.4, at.x, 0.0, at.y, [Color(0.86, 0.72, 0.44), Color(0.78, 0.58, 0.36)][k % 2], MB.PANDAN, Vector3(0, atan2(-at.x, -at.y), 0))
	b.cyl(0.46, 0.46, 0.006, 0, 0, 0, Color(0.6, 0.18, 0.22), MB.PANDAN, 28)
	b.cyl(0.4, 0.4, 0.004, 0, 0.005, 0, Color(0.88, 0.76, 0.5), MB.PANDAN, 28)

## Two cradles of cloth hung from a beam: plain batik, and gold-worked for the day of the feast. The sling hangs from the origin.
static func cradle_beam(b: MB) -> void:
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.1, 0.1]:
			_rod(b, Vector3(s * 0.27, 0, z), Vector3(s * 0.25, 0.575, 0), 0.0125, Color(0.7, 0.62, 0.34), MB.BAMBOO, 7)
	_rod(b, Vector3(-0.29, 0.565, 0), Vector3(0.29, 0.565, 0), 0.014, Color(0.72, 0.64, 0.36), MB.BAMBOO, 8)
	var pts := PackedVector3Array()
	for k in 13:
		var u := k / 12.0
		pts.append(Vector3(lerpf(-0.24, 0.24, u), 0.575 - 0.03 * absf(sin(TAU * u)), 0.016))
	_blossoms(b, pts, 0.0125)

static func sling(b: MB, k := 0) -> void:
	var col: Color = [Color(0.86, 0.46, 0.2), Color(0.74, 0.13, 0.26), Color(0.2, 0.5, 0.42), Color(0.76, 0.16, 0.14), Color(0.5, 0.13, 0.1)][k % 5]
	var mat: float = [MB.CLOTH, MB.SONGKET, MB.SILK, MB.SILK, MB.CLOTH][k % 5]
	_rod(b, Vector3.ZERO, Vector3(0, -0.06, 0), 0.007, Color(0.9, 0.84, 0.68), MB.ROPE, 6)
	for s: float in [-1.0, 1.0]:
		var rows: Array = []
		for q in 6:
			var w := q / 5.0
			var row := PackedVector3Array()
			for j in 7:
				var u := j / 3.0 - 1.0
				var y := -0.055 - 0.235 * w - 0.03 * w * (1.0 - u * u) + 0.012 * absf(u) * w
				row.append(Vector3(u * 0.12 * pow(w, 0.8), y, s * (0.004 + 0.052 * sin(w * PI * 0.72) * (1.0 - 0.45 * u * u))))
			rows.append(row)
		Models._w_skin(b, rows, [col, col.lightened(0.08), col, col.lightened(0.08), col], mat, Vector3(0, 0, 0), Vector3(0, -0.3, 0))
		b.tube(_v([Vector3(-0.12, -0.277, s * 0.03), Vector3(0, -0.262, s * 0.046), Vector3(0.12, -0.277, s * 0.03)]), 0.0055, TURMERIC if k != 0 else col.lightened(0.2), MB.SONGKET, 5)
	b.sph(0.11, 0, -0.302, 0, col.darkened(0.08), mat, Vector3(1.08, 0.34, 0.5), 14, 7)

## The child in it, as far as it can be seen over the edge.
static func in_sling(b: MB) -> void:
	b.sph(0.05, 0.02, -0.282, 0, Color(0.98, 0.94, 0.84), MB.COTTON, Vector3(1.4, 0.55, 0.72), 10, 6)
	b.sph(0.035, -0.058, -0.262, 0.0, Color(0.9, 0.66, 0.47), MB.SKIN, Vector3(1, 0.95, 1), 12, 8)
	b.sph(0.0362, -0.065, -0.257, 0.0, Chars.HAIR, MB.HAIR, Vector3(0.95, 0.9, 0.98), 10, 6)

## A tray on a foot for what the guests bring: cloth, fruit, a pot of oil.
static func gift_tray(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.09, 0), Vector2(0.05, 0.02), Vector2(0.05, 0.05), Vector2(0.17, 0.07), Vector2(0.18, 0.085), Vector2(0.17, 0.083), Vector2(0.001, 0.076)]), 0, 0, 0, TIMBER.lightened(0.12), MB.WOOD, 18)

static func gift(b: MB, k := 0) -> void:   # one thing brought for the child
	match k % 5:
		0:   # folded cloth
			b.box(0.075, 0.014, 0.05, 0, 0, 0, Color(0.24, 0.5, 0.56), MB.CLOTH)
			b.box(0.073, 0.013, 0.048, 0, 0.0135, 0, Color(0.86, 0.46, 0.3), MB.CLOTH)
		1:   # bananas
			for q in 4:
				b.tube(_v([Vector3(-0.03, 0.012, -0.016 + 0.011 * q), Vector3(0, 0.005, -0.014 + 0.012 * q), Vector3(0.03, 0.016, -0.012 + 0.011 * q)]), 0.0085, Color(0.96, 0.8, 0.24), MB.PEEL, 6, 0.005)
		2:   # a small jar of oil
			b.lathe(PackedVector2Array([Vector2(0.016, 0), Vector2(0.03, 0.02), Vector2(0.026, 0.04), Vector2(0.013, 0.05), Vector2(0.017, 0.058), Vector2(0.001, 0.058)]), 0, 0, 0, Color(0.72, 0.42, 0.26), MB.CLAY, 12)
		3:   # eggs in a nest of straw
			b.torus(0.028, 0.009, 0, 0.008, 0, Color(0.82, 0.68, 0.36), MB.ROPE, 12, 5)
			for q in 3:
				b.sph(0.0135, cos(q * 2.1) * 0.014, 0.018, sin(q * 2.1) * 0.014, Color(0.95, 0.87, 0.76), MB.PEEL, Vector3(1, 1.15, 1), 8, 6)
		_:   # sweet potatoes in a leaf
			for q in 3:
				b.sph(0.017, -0.022 + 0.022 * q, 0.014, 0.004 * q, Color(0.62, 0.3, 0.34), MB.PEEL, Vector3(1.5, 0.8, 0.8), 7, 5)
			ModelsFest._blade(b, Vector3(0, 0.004, -0.02), Vector3(0.05, 0.0, 0.01), Vector3(0, 0, 1), 0.04, LEAFC, Vector3.UP)
