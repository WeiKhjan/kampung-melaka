class_name ModelsBegin
extends RefCounted
## Things of the small beginnings (beginnings.gd, hill_days.gd): a child in a woven cloth and at its bath, the red cloth
## on a pole that goes before it, a patch of hill rice with the tuft that is cut last, a patch made ready for sowing, the
## planting stick and the seed basket, the bird on its bough, the trough in which yarn is trodden. All in tiles; y = 0 is
## the ground, front +z; what is held has its grip at the origin.

const PUA := Color(0.52, 0.12, 0.09)
const CREAM := Color(0.95, 0.87, 0.67)
const YELLOW := Color(0.93, 0.7, 0.25)
const BLACK := Color(0.14, 0.1, 0.09)
const RED := Color(0.78, 0.14, 0.12)
const FLESH := Color(0.86, 0.62, 0.43)
const TIMBER := Color(0.5, 0.35, 0.21)
const ASH := Color(0.27, 0.22, 0.18)
const STEM := Color(0.72, 0.66, 0.32)
const GREEN := Color(0.3, 0.5, 0.2)

const PATCH := 1.3             # half the width of a patch
const STEMS: Array[Vector2] = [Vector2(0, 0), Vector2(0.036, 0.01), Vector2(-0.034, 0.014), Vector2(0.014, -0.034), Vector2(-0.018, -0.03), Vector2(0.02, 0.036)]
const RAW := Color(0.94, 0.9, 0.8)       # the yarn before it is trodden, and after
const TRODDEN := Color(0.8, 0.38, 0.14)
const PERCH := Vector3(0.155, 0.692, 0.062)   # where the bird sits in its young tree

static var _cache := {}

static func mesh(id: String) -> ArrayMesh:
	if not _cache.has(id):
		var b := MB.new()
		var p := id.split(":")
		if p.size() > 1:
			Callable(ModelsBegin, p[0]).call(b, int(p[1]))
		else:
			Callable(ModelsBegin, id).call(b)
		_cache[id] = b.build()
	return _cache[id]

static func _v(a: Array) -> PackedVector3Array:
	return PackedVector3Array(a)

static func _h(k: int, s: int) -> float:
	return Models._w_h(k, s)

# ---------- the child ----------

## Wrapped to the chin in a woven cloth, the head at +x (it lies on her left arm).
static func babe_pua(b: MB) -> void:
	b.sph(0.05, -0.012, 0.012, 0.0, PUA, MB.CLOTH, Vector3(1.65, 0.78, 0.88), 16, 9)
	for e: Array in [[-0.058, 0.0325, CREAM], [-0.036, 0.0385, BLACK], [-0.012, 0.0405, YELLOW], [0.012, 0.0385, BLACK], [0.034, 0.0325, CREAM]]:
		b.torus(e[1], 0.0045, e[0], 0.012, 0, e[2], MB.COTTON, 16, 4, Vector3(0, 0, PI * 0.5))
	b.torus(0.03, 0.009, 0.045, 0.024, 0, PUA.lightened(0.08), MB.CLOTH, 14, 5, Vector3(0, 0, PI * 0.5 - 0.2))
	_turned_head(b)

static func _turned_head(b: MB) -> void:
	b.sph(0.036, 0.074, 0.03, 0.0, FLESH, MB.SKIN, Vector3(1, 0.95, 1), 12, 8)
	b.sph(0.0372, 0.081, 0.033, 0.001, Later.of("chars").HAIR, MB.HAIR, Vector3(0.95, 0.88, 0.98), 10, 6)
	for s: float in [-1.0, 1.0]:
		b.box(0.002, 0.0022, 0.009, 0.048, 0.044, s * 0.0135, Color(0.3, 0.18, 0.12), MB.HAIR)
	b.sph(0.0045, 0.041, 0.035, 0, FLESH.darkened(0.05), MB.SKIN, Vector3.ONE, 5, 4)

## At the bath: a small cloth round the middle, arms and legs free.
static func babe_bath(b: MB) -> void:
	b.sph(0.036, 0.022, 0.012, 0.0, FLESH, MB.SKIN, Vector3(1.15, 0.8, 0.9), 12, 8)
	b.sph(0.0385, -0.024, 0.01, 0.0, Color(0.96, 0.93, 0.85), MB.COTTON, Vector3(0.95, 0.8, 0.95), 12, 7)
	for s: float in [-1.0, 1.0]:
		b.tube(_v([Vector3(0.036, 0.024, s * 0.027), Vector3(0.024, 0.046, s * 0.044), Vector3(0.03, 0.066, s * 0.04)]), 0.0105, FLESH, MB.SKIN, 7, 0.008)
		b.sph(0.0105, 0.031, 0.071, s * 0.039, FLESH, MB.SKIN, Vector3.ONE, 7, 5)
		b.tube(_v([Vector3(-0.046, 0.016, s * 0.018), Vector3(-0.076, 0.042, s * 0.028), Vector3(-0.09, 0.022, s * 0.024)]), 0.0135, FLESH, MB.SKIN, 7, 0.01)
		b.sph(0.0125, -0.097, 0.022, s * 0.024, FLESH, MB.SKIN, Vector3(1.1, 0.9, 0.8), 7, 5)
	_turned_head(b)

## Half of a coconut shell, held by its rim; and the water that runs out of it.
static func shell(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.01, -0.034), Vector2(0.03, -0.022), Vector2(0.037, 0.0), Vector2(0.033, 0.0), Vector2(0.026, -0.018), Vector2(0.001, -0.026)]), 0, 0, 0.034, Color(0.36, 0.24, 0.15), MB.WOOD, 14)

static func pour(b: MB) -> void:
	b.tube(_v([Vector3(0, 0, 0), Vector3(0, -0.02, 0.006), Vector3(0, -0.075, 0.01)]), 0.008, Color(0.74, 0.88, 0.93), MB.GLAZE, 7, 0.005)
	for k in 4:
		b.sph(0.0055, 0.012 * cos(k * 1.9), -0.08 + 0.008 * (k % 2), 0.01 + 0.012 * sin(k * 1.9), Color(0.8, 0.92, 0.96), MB.GLAZE, Vector3.ONE, 6, 4)

## A red cloth on a pole a child can carry.
static func flag(b: MB) -> void:
	b.tube(_v([Vector3(0, -0.17, 0), Vector3(0, 0.65, 0)]), 0.0095, Color(0.76, 0.66, 0.36), MB.BAMBOO, 7, 0.007)
	b.sway = 0.3
	for s: float in [-1.0, 1.0]:
		var z := s * 0.003
		Models._w_poly(b, _v([Vector3(0.006, 0.62, z), Vector3(0.27, 0.59, z), Vector3(0.23, 0.5, z), Vector3(0.27, 0.4, z), Vector3(0.006, 0.38, z)]), RED, MB.COTTON, Vector3(0, 0, s))
		Models._w_poly(b, _v([Vector3(0.006, 0.515, z * 1.8), Vector3(0.236, 0.515, z * 1.8), Vector3(0.232, 0.487, z * 1.8), Vector3(0.006, 0.485, z * 1.8)]), YELLOW, MB.COTTON, Vector3(0, 0, s))
	b.sway = 0.0

# ---------- the rice that is cut last ----------

## A patch of hill rice when nearly all of it is in: dark ground and stubble.
static func stubble(b: MB) -> void:
	ModelsBorneo._ground(b, -PATCH, -PATCH, PATCH, PATCH, Color(0.4, 0.29, 0.19))
	for j in 10:
		for i in 10:
			var k := j * 10 + i
			var x := -1.13 + 0.25 * i + 0.09 * (_h(k, 3) - 0.5)
			var z := -1.13 + 0.25 * j + 0.09 * (_h(k, 4) - 0.5)
			if Vector2(x, z).length() < 0.2:
				continue
			for q in 3:
				var a := q * 2.1 + _h(k, 5) * 3.0
				b.tube(_v([Vector3(x + cos(a) * 0.008, 0.014, z + sin(a) * 0.008), Vector3(x + cos(a) * 0.022, 0.055 + 0.02 * _h(k * 3 + q, 6), z + sin(a) * 0.022)]), 0.0058, STEM.darkened(0.12 * _h(k + q, 7)), MB.THATCH, 3, 0.004)

## One tuft of it, ripe.
static func tuft(b: MB) -> void:
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		var o := Vector3(cos(a), 0, sin(a))
		var h := 0.2 + 0.03 * _h(k, 9)
		b.tube(_v([o * 0.012 + Vector3(0, 0.012, 0), o * 0.026 + Vector3(0, h, 0)]), 0.006, STEM, MB.THATCH, 4, 0.005)
		b.tube(_v([o * 0.026 + Vector3(0, h - 0.004, 0), o * 0.05 + Vector3(0, h + 0.03, 0), o * 0.085 + Vector3(0, h - 0.006, 0)]), 0.0125, Color(0.96, 0.78, 0.28).darkened(0.05 * (k % 2)), MB.THATCH, 5, 0.004)
	b.tube(_v([Vector3(0, 0.012, 0), Vector3(0.05, 0.12, 0.03), Vector3(0.1, 0.1, 0.06)]), 0.006, Color(0.66, 0.68, 0.3), MB.THATCH, 3, 0.002)

## The stalks of the padi pun, which stay standing: a creeper laid round them, and a red thread.
static func pun(b: MB) -> void:
	for s in STEMS:
		b.tube(_v([Vector3(s.x * 1.25, 0.012, s.y * 1.25), Vector3(s.x * 0.62, 0.12, s.y * 0.62), Vector3(s.x, 0.225, s.y)]), 0.0085, STEM.lerp(GREEN, 0.2), MB.THATCH, 5, 0.0065)
	var twine: Array = []
	for k in 19:
		var a := k * 0.7
		twine.append(Vector3(cos(a) * 0.038, 0.05 + 0.0055 * k, sin(a) * 0.038))
	b.tube(PackedVector3Array(twine), 0.0052, GREEN, MB.ROPE, 5)
	for k in 5:
		var a := k * 2.5
		b.sph(0.016, cos(a) * 0.05, 0.06 + 0.022 * k, sin(a) * 0.05, GREEN.lightened(0.12 * (k % 2)), MB.PEEL, Vector3(1.0, 0.35, 0.7), 7, 4)
	for k in 3:
		b.torus(0.036, 0.0056, 0, 0.158 + 0.009 * k, 0, RED, MB.ROPE, 14, 4)
	b.tube(_v([Vector3(0.036, 0.166, 0.004), Vector3(0.06, 0.14, 0.012), Vector3(0.062, 0.095, 0.014)]), 0.0042, RED, MB.ROPE, 4, 0.003)

## The smallest basket of the house: where one holds it is the middle of its rim.
static func small_basket(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.034, -0.075), Vector2(0.044, -0.05), Vector2(0.055, -0.01), Vector2(0.058, 0.0), Vector2(0.052, 0.0), Vector2(0.046, -0.02), Vector2(0.03, -0.066)]), 0, 0, 0, Color(0.78, 0.6, 0.34), MB.WEAVE, 16)
	b.cyl(0.031, 0.031, 0.005, 0, -0.068, 0, Color(0.5, 0.36, 0.2), MB.WEAVE, 12)
	b.torus(0.056, 0.0055, 0, 0.0, 0, Color(0.5, 0.33, 0.17), MB.ROPE, 16, 5)
	b.torus(0.049, 0.0046, 0, -0.036, 0, RED.darkened(0.1), MB.ROPE, 16, 4)

# ---------- before the rice is sown ----------

## A patch on dry ground made ready for hill rice: dark earth, what was too big to burn lying at its edges.
static func cleared(b: MB) -> void:
	ModelsBorneo._ground(b, -PATCH, -PATCH, PATCH, PATCH, ASH)
	for k in 26:   # ash, in pale flecks
		var x := (_h(k, 41) - 0.5) * 2.2
		var z := (_h(k, 42) - 0.5) * 2.2
		b.sph(0.045 + 0.04 * _h(k, 43), x, 0.0165, z, Color(0.42, 0.38, 0.34), MB.EARTH, Vector3(1.3, 0.1, 0.8), 8, 3)
	for e: Array in [[-1.02, -1.12, 0.34, 0.1], [0.55, -1.16, 0.42, -0.08], [1.16, 0.62, 0.36, 1.45], [-1.15, 0.5, 0.28, 1.7]]:
		var d := Vector3(cos(float(e[3])), 0, -sin(float(e[3]))) * float(e[2])
		var o := Vector3(e[0], 0.045, e[1])
		b.tube(_v([o - d, o + Vector3(0, 0.006, 0), o + d]), 0.034, Color(0.2, 0.16, 0.14), MB.BARK, 8, 0.026)
	for e: Array in [[-1.08, -0.42, 0.075], [1.06, -0.72, 0.09], [0.2, 1.14, 0.07]]:   # stumps
		b.cyl(float(e[2]) * 0.85, float(e[2]) * 1.15, 0.1, e[0], 0.0, e[1], Color(0.25, 0.19, 0.15), MB.BARK, 10)
		b.cyl(float(e[2]) * 0.78, float(e[2]) * 0.78, 0.006, e[0], 0.1, e[1], Color(0.6, 0.45, 0.28), MB.BARK, 10)

## A hole made by the stick, with the crumbs it threw up; and three grains in it.
static func hole(b: MB) -> void:
	b.torus(0.021, 0.0085, 0, 0.018, 0, ASH.lightened(0.16), MB.EARTH, 10, 4)
	b.cyl(0.019, 0.019, 0.003, 0, 0.0195, 0, Color(0.1, 0.075, 0.06), MB.EARTH, 10)

static func grains(b: MB) -> void:
	for k in 4:
		b.sph(0.0068, 0.0105 * cos(k * 1.7), 0.026, 0.0105 * sin(k * 1.7), Color(0.96, 0.82, 0.4), MB.EARTH, Vector3(1.5, 0.7, 0.8), 6, 4)

## The planting stick: hard wood, taller than the man, its foot cut to a point.
static func dibble(b: MB) -> void:
	b.tube(_v([Vector3(0, -0.19, 0), Vector3(0, 0.5, 0)]), 0.0125, TIMBER.lightened(0.12), MB.WOOD, 8, 0.0105)
	b.cyl(0.0125, 0.003, 0.05, 0, -0.24, 0, TIMBER.darkened(0.25), MB.WOOD, 8)

static func seeds(b: MB) -> void:   # a small round basket at the hip, full of seed rice
	b.lathe(PackedVector2Array([Vector2(0.028, -0.055), Vector2(0.046, -0.035), Vector2(0.054, 0.0), Vector2(0.048, 0.0), Vector2(0.03, -0.03)]), 0, 0, 0.02, Color(0.76, 0.58, 0.32), MB.WEAVE, 14)
	b.torus(0.052, 0.005, 0, 0.0, 0.02, Color(0.48, 0.32, 0.17), MB.ROPE, 14, 4)
	b.sph(0.047, 0, -0.008, 0.02, Color(0.95, 0.8, 0.4), MB.EARTH, Vector3(1, 0.34, 1), 12, 5)

# ---------- the bird ----------

## A young tree at the edge of the forest, with one bough that is bare enough to sit on.
static func young_tree(b: MB) -> void:
	var bark := Color(0.46, 0.38, 0.27)
	b.tube(_v([Vector3(0, 0, 0), Vector3(0.012, 0.35, -0.006), Vector3(-0.012, 0.72, 0.004), Vector3(0.012, 1.1, 0)]), 0.034, bark, MB.BARK, 8, 0.012)
	b.tube(_v([Vector3(-0.004, 0.58, 0), Vector3(0.09, 0.675, 0.035), Vector3(0.27, 0.7, 0.1)]), 0.013, bark, MB.BARK, 6, 0.006)
	b.tube(_v([Vector3(0.004, 0.48, 0), Vector3(-0.12, 0.62, -0.02), Vector3(-0.21, 0.76, -0.03)]), 0.013, bark, MB.BARK, 6, 0.005)
	b.sway = 0.2
	var n := 0
	for e: Array in [[0.012, 1.09, 0.0, 9], [-0.21, 0.76, -0.03, 7], [-0.012, 0.86, 0.01, 6], [0.27, 0.7, 0.1, 4], [-0.12, 0.62, -0.02, 3]]:
		for k in int(e[3]):   # broad leaves in tufts at the ends
			n += 1
			b.frond(0.15 + 0.05 * _h(n, 51), 0.075, 0.05, e[0], e[1], e[2], TAU * k / float(e[3]) + _h(n, 52), 0.15 + 0.7 * _h(n, 53), Color(0.33, 0.52, 0.2).lightened(0.14 * _h(n, 54)), Color(0.46, 0.62, 0.26), true)
	b.sway = 0.0

## A small singer of the forest edge, black above and chestnut below, with a long tail. It looks towards +x.
static func bird(b: MB) -> void:
	var ink := Color(0.12, 0.12, 0.17)
	b.sph(0.032, 0, 0.036, 0, ink, MB.FEATHER, Vector3(1.3, 0.95, 0.9), 12, 8)
	b.sph(0.0295, 0.011, 0.0275, 0, Color(0.8, 0.4, 0.14), MB.FEATHER, Vector3(1.2, 0.95, 1.0), 12, 8)
	b.sph(0.022, 0.036, 0.062, 0, ink, MB.FEATHER, Vector3.ONE, 10, 7)
	b.cyl(0.0, 0.0055, 0.02, 0.054, 0.061, 0, Color(0.16, 0.14, 0.13), MB.PEEL, 6, Vector3(0, 0, -PI * 0.5))
	b.box(0.085, 0.006, 0.018, -0.074, 0.036, 0, ink, MB.FEATHER, Vector3(0, 0, -0.32))
	b.box(0.03, 0.0075, 0.02, -0.038, 0.05, 0, Color(0.95, 0.94, 0.9), MB.FEATHER, Vector3(0, 0, -0.32))
	for s: float in [-1.0, 1.0]:
		b.sph(0.004, 0.048, 0.067, s * 0.0155, Color(0.96, 0.96, 0.92), MB.GLAZE, Vector3.ONE, 6, 4)
		b.cyl(0.0025, 0.0025, 0.016, 0.005, -0.004, s * 0.009, Color(0.75, 0.55, 0.45), MB.PEEL, 5)

static func twig(b: MB) -> void:
	b.tube(_v([Vector3(0, -0.075, 0), Vector3(0.004, 0.02, 0), Vector3(-0.003, 0.11, 0)]), 0.0065, Color(0.42, 0.31, 0.2), MB.BARK, 6, 0.004)
	b.tube(_v([Vector3(0.003, 0.03, 0), Vector3(0.03, 0.075, 0.006)]), 0.004, Color(0.42, 0.31, 0.2), MB.BARK, 5, 0.003)
	for e: Array in [[0.034, 0.082, 0.008], [-0.004, 0.118, 0.0], [0.012, 0.102, -0.008]]:
		b.sph(0.017, e[0], e[1], e[2], Color(0.36, 0.54, 0.22), MB.PEEL, Vector3(0.6, 1.1, 0.3), 7, 4)

# ---------- the yarn ----------

const TROUGH := Vector2(0.98, 0.3)

## A trough hewn from one log, long enough for three in a row.
static func trough(b: MB) -> void:
	var w := TROUGH.x
	var d := TROUGH.y
	b.box(w, 0.03, d, 0, 0.0, 0, TIMBER, MB.WOOD)
	for s: float in [-1.0, 1.0]:
		b.box(w, 0.1, 0.032, 0, 0.0, s * (d * 0.5 - 0.016), TIMBER.lightened(0.07), MB.WOOD)
		b.box(0.05, 0.1, d, s * (w * 0.5 - 0.025), 0.0, 0, TIMBER.lightened(0.03), MB.WOOD)
		b.box(0.09, 0.03, 0.09, s * (w * 0.5 + 0.035), 0.068, 0, TIMBER.lightened(0.1), MB.WOOD)

## What lies in it: skeins in their bath, a little further on in colour from 0 to 5.
static func yarn(b: MB, k := 0) -> void:
	var c := yarn_colour(k / 5.0)
	b.box(TROUGH.x - 0.1, 0.004, TROUGH.y - 0.064, 0, 0.04, 0, Color(0.62, 0.5, 0.34).lerp(Color(0.6, 0.26, 0.1), k / 5.0), MB.GLAZE)
	for q in 14:
		var x := -0.4 + 0.0615 * q
		var z := 0.07 * (_h(q, 61) - 0.5) + 0.05 * (1.0 if q % 2 == 0 else -1.0)
		b.torus(0.036, 0.0125, x, 0.046, z, c.darkened(0.1 * _h(q, 62)), MB.ROPE, 12, 5, Vector3(0.25 * (_h(q, 63) - 0.5), _h(q, 64) * 3.0, 0.2 * (_h(q, 65) - 0.5)))

static func yarn_colour(w: float) -> Color:
	return RAW.lerp(TRODDEN, w)

## One skein over two hands.
static func skein(b: MB, k := 0) -> void:
	var c := yarn_colour(k / 5.0)
	for s in 5:
		var z := 0.009 * (s - 2)
		b.tube(_v([Vector3(-0.07, 0.0, z), Vector3(-0.072, -0.07, z), Vector3(-0.035, -0.118 - 0.006 * (s % 2), z), Vector3(0.035, -0.118 - 0.006 * (s % 2), z), Vector3(0.072, -0.07, z), Vector3(0.07, 0.0, z), Vector3(0.0, 0.008, z), Vector3(-0.07, 0.0, z)]), 0.0078, c.darkened(0.06 * (s % 2)), MB.ROPE, 5)

## The gourd out of which the bath is topped up.
static func gourd(b: MB) -> void:
	b.sph(0.045, 0, 0.0, 0.035, Color(0.72, 0.5, 0.24), MB.PEEL, Vector3(1, 1.05, 1), 12, 8)
	b.cyl(0.013, 0.02, 0.055, 0, 0.034, 0.035, Color(0.78, 0.58, 0.3), MB.PEEL, 9)
