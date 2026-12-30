class_name ModelsRite
extends RefCounted
## Things for a funeral and for a visit to the graves: what is carried, lit, burnt and laid down, community by
## community (events.gd, fest_acts.gd). A villager is about 0.4 high, a tile is 1; x is to the right, z toward whoever
## looks at the thing from the front.

const RED := Color(0.82, 0.1, 0.08)
const GILT := Color(0.95, 0.75, 0.22)
const PAPER := Color(0.96, 0.89, 0.62)
const CLAY := Color(0.62, 0.36, 0.24)
const BAMBOO := Color(0.78, 0.68, 0.36)
const LEAF := Color(0.3, 0.52, 0.22)
const WHITE := Color(0.98, 0.97, 0.92)

static var _cache := {}

static func mesh(id: String) -> ArrayMesh:
	if not _cache.has(id):
		MB.init_materials()
		var b := MB.new()
		match id:
			"candles": _candles(b)
			"offer_india": _offer_india(b)
			"offer_kadazan": _offer_kadazan(b)
			"baya": _baya(b)
			"paper_pinch": _paper_pinch(b)
			"bunga_basket": _basket(b, Color(1.0, 0.62, 0.06))
			"payung_putih": _payung(b)
			"bunga_pinch": _pinch(b, [Color(1.0, 0.62, 0.06), WHITE], 0.008)
		_cache[id] = b.build()
	return _cache[id]

static func _v(a: Array) -> PackedVector3Array:
	return PackedVector3Array(a)

static func _flame(b: MB, x: float, y: float, z: float, s := 1.0) -> void:
	b.lathe(PackedVector2Array([Vector2(0.0015, 0) * s, Vector2(0.0065, 0.008) * s, Vector2(0.004, 0.02) * s, Vector2(0.0005, 0.032) * s]), x, y, z, Color(1.0, 0.72, 0.25), MB.FIRE, 6)
	b.sph(0.0035 * s, x, y + 0.008 * s, z, Color(1.0, 0.95, 0.7), MB.GLOW, Vector3.ONE, 5, 3)

## A pair of red candles on their bamboo spikes, stuck in the earth before a tomb, and a pot of joss sticks between.
static func _candles(b: MB) -> void:
	for s: float in [-1.0, 1.0]:
		var x := s * 0.075
		b.cyl(0.003, 0.003, 0.05, x, 0.0, 0, BAMBOO, MB.BAMBOO, 4)
		b.cyl(0.0085, 0.011, 0.085, x, 0.05, 0, RED, MB.GLAZE, 7)
		b.cyl(0.012, 0.012, 0.004, x, 0.05, 0, GILT, MB.GOLD, 7)
		b.cyl(0.0012, 0.0012, 0.008, x, 0.135, 0, Color(0.15, 0.12, 0.1), MB.COL, 3)
		_flame(b, x, 0.14, 0, 1.25)
		b.sph(0.006, x + 0.006, 0.118, 0.005, RED.lightened(0.1), MB.GLAZE, Vector3(1, 1.8, 1), 5, 3)   # a run of wax
	b.lathe(PackedVector2Array([Vector2(0.02, 0), Vector2(0.03, 0.026), Vector2(0.028, 0.042)]), 0, 0, 0, CLAY, MB.CLAY, 8)
	b.cyl(0.026, 0.026, 0.003, 0, 0.04, 0, Color(0.72, 0.68, 0.6), MB.COL, 7)
	for k in 3:
		var tip := Vector3((k - 1) * 0.02, 0.15, 0.004 * (k % 2))
		b.tube(_v([Vector3((k - 1) * 0.007, 0.04, 0), tip]), 0.0028, Color(0.62, 0.16, 0.1), MB.COL, 3)
		b.sph(0.0042, tip.x, tip.y, tip.z, Color(1.0, 0.5, 0.2), MB.GLOW, Vector3.ONE, 4, 3)
	b.smoke(0, 0.15, 0.002, Smoke.INCENSE, 0.42, 0.8)

## What a Hindu family sets down for its dead: a banana leaf with balls of rice, flowers and a coconut, a little lamp.
static func _offer_india(b: MB) -> void:
	b.sph(0.17, 0, 0.003, 0, LEAF, MB.LEAF, Vector3(1.0, 0.012, 0.56), 10, 3)
	b.box(0.3, 0.0025, 0.006, 0, 0.006, 0, LEAF.lightened(0.25))
	for k in 3:
		b.sph(0.02, -0.085 + k * 0.045, 0.02, 0.03, WHITE, MB.COL, Vector3(1, 0.85, 1), 7, 4, 0.1, k)
		b.sph(0.004, -0.085 + k * 0.045, 0.039, 0.03, Color(0.15, 0.13, 0.1), MB.COL, Vector3(1.2, 0.5, 1.2), 4, 3)   # sesame
	for s: float in [-1.0, 1.0]:   # a coconut broken in two
		b.sph(0.03, 0.085, 0.02, -0.035 + s * 0.035, Color(0.45, 0.3, 0.18), MB.PEEL, Vector3(1, 0.7, 1), 8, 4)
		b.cyl(0.027, 0.027, 0.004, 0.085, 0.036, -0.035 + s * 0.035, WHITE, MB.COL, 8)
	for k in 9:
		var a := k * 0.7
		b.sph(0.011, -0.06 + cos(a) * 0.035, 0.012, -0.045 + sin(a) * 0.022, [Color(1.0, 0.62, 0.06), WHITE, Color(0.99, 0.8, 0.12)][k % 3], MB.COL, Vector3(1, 0.6, 1), 5, 3)
	ModelsFest._diya(b, 0.02, 0.006, 0.075, 1.0)
	for k in 2:   # bananas
		b.tube(_v([Vector3(0.11, 0.012, 0.03 + k * 0.016), Vector3(0.135, 0.02, 0.04 + k * 0.016), Vector3(0.155, 0.014, 0.06 + k * 0.016)]), 0.008, Color(0.96, 0.82, 0.25), MB.COL, 5, 0.004)

## What is laid down at a Kadazan grave: a small jar of rice wine, cooked rice on a leaf, betel, a bamboo cup.
static func _offer_kadazan(b: MB) -> void:
	ModelsBorneo._mat(b, 0, 0.002, 0, 0.42, 0.3, Color(0.8, 0.66, 0.4), Color(0.2, 0.18, 0.16))
	b.lathe(PackedVector2Array([Vector2(0.022, 0), Vector2(0.046, 0.03), Vector2(0.05, 0.065), Vector2(0.03, 0.1), Vector2(0.022, 0.108), Vector2(0.028, 0.118), Vector2(0.022, 0.118)]), -0.11, 0.01, -0.02, Color(0.36, 0.24, 0.16), MB.GLAZE, 10)
	b.cyl(0.004, 0.004, 0.11, -0.1, 0.1, -0.02, BAMBOO, MB.BAMBOO, 4, Vector3(0.25, 0, 0.2))   # the reed it is drunk through
	b.sph(0.07, 0.03, 0.012, 0.03, LEAF, MB.LEAF, Vector3(1.2, 0.03, 0.9), 8, 3)
	b.sph(0.04, 0.03, 0.022, 0.03, WHITE, MB.COL, Vector3(1.1, 0.5, 1.0), 8, 4, 0.2, 2)
	b.cyl(0.016, 0.014, 0.05, 0.13, 0.01, -0.04, BAMBOO, MB.BAMBOO, 7)
	b.box(0.06, 0.022, 0.04, 0.13, 0.021, 0.07, Color(0.72, 0.52, 0.2), MB.GOLD)   # betel box
	for k in 3:
		b.sph(0.012, -0.03 + k * 0.022, 0.016, 0.1, Color(0.34, 0.56, 0.24), MB.COL, Vector3(1.3, 0.3, 0.9), 5, 3)

## Baya: what an Iban is given to take along. A jar, a folded pua cloth, a basket, a plate and the knife in its sheath.
static func _baya(b: MB) -> void:
	ModelsBorneo._mat(b, 0, 0.002, 0, 0.46, 0.3, Color(0.78, 0.62, 0.36), Color(0.5, 0.16, 0.12))
	b.lathe(PackedVector2Array([Vector2(0.028, 0), Vector2(0.06, 0.04), Vector2(0.064, 0.09), Vector2(0.04, 0.135), Vector2(0.03, 0.145), Vector2(0.036, 0.158), Vector2(0.03, 0.158)]), -0.13, 0.01, -0.02, Color(0.3, 0.2, 0.13), MB.GLAZE, 10)
	b.box(0.11, 0.022, 0.08, 0.02, 0.021, -0.03, Color(0.52, 0.13, 0.1), MB.SONGKET)
	b.box(0.11, 0.012, 0.08, 0.02, 0.038, -0.03, Color(0.86, 0.8, 0.66), MB.CLOTH)
	b.lathe(PackedVector2Array([Vector2(0.03, 0), Vector2(0.045, 0.05), Vector2(0.04, 0.085), Vector2(0.036, 0.085)]), 0.15, 0.01, -0.03, BAMBOO.darkened(0.1), MB.WEAVE, 9)
	b.cyl(0.045, 0.03, 0.01, 0.0, 0.012, 0.085, WHITE, MB.GLAZE, 9)
	b.sph(0.026, 0.0, 0.022, 0.085, WHITE, MB.COL, Vector3(1.1, 0.45, 1.1), 7, 3, 0.2, 1)
	b.box(0.13, 0.012, 0.022, 0.12, 0.016, 0.09, Color(0.4, 0.27, 0.16), MB.WOOD, Vector3(0, 0.3, 0))
	b.box(0.04, 0.014, 0.02, 0.185, 0.017, 0.07, Color(0.82, 0.76, 0.6), MB.COL, Vector3(0, 0.3, 0))

## A few sheets of paper money between the fingers.
static func _paper_pinch(b: MB) -> void:
	for k in 3:
		b.box(0.036, 0.002, 0.027, 0.004 * (k - 1), -0.014 - 0.003 * k, 0.018, PAPER, MB.COL, Vector3(0.5, 0.5 * (k - 1), 0))
	b.box(0.017, 0.002, 0.013, 0.0, -0.0125, 0.0185, GILT, MB.GOLD, Vector3(0.5, 0, 0))

## A small basket held in the left hand, heaped with flowers.
static func _basket(b: MB, fill: Color) -> void:
	b.lathe(PackedVector2Array([Vector2(0.018, -0.014), Vector2(0.04, 0.0), Vector2(0.047, 0.022), Vector2(0.042, 0.022)]), -0.03, 0.0, 0.024, Color(0.8, 0.6, 0.3), MB.WEAVE, 10)
	b.sph(0.04, -0.03, 0.02, 0.024, fill, MB.COL, Vector3(1, 0.4, 1), 8, 4, 0.25, 1)
	for k in 7:
		var a := k * 2.4
		b.sph(0.011, -0.03 + cos(a) * 0.011 * sqrt(float(k)), 0.036 - k * 0.001, 0.024 + sin(a) * 0.011 * sqrt(float(k)), [fill, WHITE, Color(0.99, 0.8, 0.12)][k % 3], MB.COL, Vector3(1, 0.6, 1), 5, 3)

static func _pinch(b: MB, cols: Array, r: float) -> void:
	for k in 6:
		var a := TAU * k / 6.0
		b.sph(r, cos(a) * 0.01, -0.012 - 0.005 * (k % 2), 0.013 + sin(a) * 0.01, cols[k % cols.size()], MB.COL, Vector3(1.2, 0.6, 0.9), 5, 3)

## The plain white parasol that shades the head of a Malay bier on its way (yellow is for the palace alone).
static func _payung(b: MB) -> void:
	b.cyl(0.008, 0.009, 0.77, 0, -0.15, 0, Color(0.5, 0.36, 0.2), MB.WOOD, 6)
	b.lathe(PackedVector2Array([Vector2(0.225, 0.0), Vector2(0.21, 0.03), Vector2(0.13, 0.085), Vector2(0.04, 0.115), Vector2(0.004, 0.125)]), 0, 0.5, 0, WHITE, MB.CLOTH, 16)
	b.lathe(PackedVector2Array([Vector2(0.004, 0.11), Vector2(0.04, 0.1), Vector2(0.13, 0.07), Vector2(0.21, 0.018), Vector2(0.225, 0.0)]), 0, 0.5, 0, Color(0.8, 0.78, 0.72), MB.COL, 16)
	b.sph(0.012, 0, 0.628, 0, Color(0.5, 0.36, 0.2), MB.WOOD, Vector3.ONE, 6, 4)
