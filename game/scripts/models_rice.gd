class_name ModelsRice
extends RefCounted
## Things of the evening on which the rice comes home, and of the day after it (rice_home.gd, rice_feast.gd): the corner
## of the field with its seven stalks, the ears, the hand knife, the basket for the back, the bin of bark with its lid,
## the six hanging gongs, the one big jar with its straws. All in tiles; y = 0 is the ground, front +z; what is held has
## its grip at the origin.

const STRAW := Color(0.8, 0.68, 0.36)
const GOLDEN := Color(0.96, 0.78, 0.28)
const SOIL := Color(0.36, 0.26, 0.18)
const CANE := Color(0.78, 0.6, 0.34)
const DARK := Color(0.2, 0.14, 0.11)
const BARK := Color(0.5, 0.34, 0.21)
const RED := Color(0.78, 0.14, 0.12)
const BAMBOO := Color(0.74, 0.7, 0.38)

const CUT := 0.2               # how high a stalk is cut: what stands below stays in the field
const BIN_R := 0.215
const BIN_H := 0.3
const LID_Y := 0.302
## Where the seven stand in the corner of the field (x to the side, z towards the front).
const SEVEN: Array[Vector2] = [Vector2(-0.165, 0.02), Vector2(-0.11, -0.03), Vector2(-0.055, 0.03), Vector2(0.0, -0.02), Vector2(0.055, 0.035), Vector2(0.11, -0.025), Vector2(0.165, 0.025)]
const GONGS := 6
const GONG_GAP := 0.34
const GONG_BAR := 0.42

static var _cache := {}

static func mesh(id: String) -> ArrayMesh:
	if not _cache.has(id):
		var b := MB.new()
		var p := id.split(":")
		if p.size() > 1:
			Callable(ModelsRice, p[0]).call(b, int(p[1]))
		else:
			Callable(ModelsRice, id).call(b)
		_cache[id] = b.build()
	return _cache[id]

static func _v(a: Array) -> PackedVector3Array:
	return PackedVector3Array(a)

static func _h(k: int, s: int) -> float:
	return Models._w_h(k, s)

# ---------- in the field ----------

## A corner of the field after the harvest: dark ground, stubble in rows, and seven stubs a hand higher, from which the
## last stalks are cut. A low bund on the side away from the player.
static func corner(b: MB) -> void:
	ModelsBorneo._ground(b, -0.56, -0.36, 0.56, 0.4, SOIL)
	for j in 5:
		for i in 10:
			var k := j * 10 + i
			var x := -0.48 + 0.106 * i + 0.02 * _h(k, 3)
			var z := -0.27 + 0.145 * j + 0.02 * _h(k, 4)
			if absf(x) < 0.22 and absf(z) < 0.1 or z < -0.12 and absf(x) < 0.16:   # (where the seven stand, and she before them)
				continue
			for q in 3:
				var a := q * 2.1 + _h(k, 5) * 3.0
				b.tube(_v([Vector3(x + cos(a) * 0.008, 0.014, z + sin(a) * 0.008), Vector3(x + cos(a) * 0.02, 0.05 + 0.02 * _h(k * 3 + q, 6), z + sin(a) * 0.02)]), 0.0055, STRAW.darkened(0.12 * _h(k + q, 7)), MB.THATCH, 3, 0.004)
	for s in SEVEN:
		b.tube(_v([Vector3(s.x, 0.014, s.y), Vector3(s.x, CUT, s.y)]), 0.0065, STRAW.lerp(Color(0.6, 0.66, 0.26), 0.35), MB.THATCH, 4, 0.0055)
		b.tube(_v([Vector3(s.x, 0.09, s.y), Vector3(s.x + 0.03, 0.15, s.y + 0.02), Vector3(s.x + 0.055, 0.125, s.y + 0.035)]), 0.006, Color(0.72, 0.68, 0.3), MB.THATCH, 3, 0.002)

## The split bamboo in the middle of the field, to which the seven were tied when they were chosen.
static func split(b: MB) -> void:
	b.tube(_v([Vector3(0, 0, 0), Vector3(0, 0.36, 0)]), 0.013, BAMBOO, MB.BAMBOO, 6, 0.012)
	for y: float in [0.1, 0.22, 0.34]:
		b.torus(0.0135, 0.003, 0, y, 0, BAMBOO.darkened(0.35), MB.BAMBOO, 7, 3)
	for k in 5:   # split at the top and spread like a cup
		var a := TAU * k / 5.0 + 0.3
		var o := Vector3(cos(a), 0, sin(a))
		b.tube(_v([Vector3(0, 0.35, 0) + o * 0.009, Vector3(0, 0.43, 0) + o * 0.022, Vector3(0, 0.5, 0) + o * 0.05]), 0.0055, BAMBOO.lightened(0.12), MB.BAMBOO, 4, 0.003)
	b.torus(0.019, 0.0035, 0, 0.415, 0, RED, MB.ROPE, 9, 3)

## The upper part of a ripe stalk, from where it is cut: straw, and an ear that hangs over to +z.
static func ear(b: MB) -> void:
	b.tube(_v([Vector3(0, -0.012, 0), Vector3(0, 0.06, 0.002), Vector3(0, 0.115, 0.012)]), 0.0068, STRAW, MB.THATCH, 4, 0.005)
	b.tube(_v([Vector3(0, 0.108, 0.01), Vector3(0, 0.148, 0.034), Vector3(0, 0.153, 0.066), Vector3(0, 0.122, 0.096), Vector3(0, 0.074, 0.106)]), 0.0165, GOLDEN, MB.THATCH, 5, 0.005)
	for k in 7:   # grains that stand off it
		var t := k / 6.0
		var c := Vector3(0, 0.151 - 0.066 * t * t, 0.036 + 0.066 * t)
		var s := 1.0 if k % 2 == 0 else -1.0
		b.sph(0.0115, c.x + s * 0.0135, c.y - 0.004, c.z, GOLDEN.lightened(0.1 * (k % 3)), MB.THATCH, Vector3(0.75, 1.3, 0.8), 5, 3)

## The knife that lies in the palm (linggaman): a short bar of wood across the hand, a small blade set in its edge.
static func knife(b: MB) -> void:
	b.cyl(0.0065, 0.0065, 0.062, -0.031, 0.0, 0.012, ModelsBorneo.BELIAN, MB.WOOD, 6, Vector3(0, 0, -PI * 0.5))
	b.box(0.03, 0.004, 0.02, 0, -0.002, 0.026, Color(0.8, 0.83, 0.86), MB.GOLD)

## A red thread round the seven.
static func thread(b: MB) -> void:
	for k in 3:
		b.torus(0.0165, 0.0032, 0, 0.0055 * (k - 1), 0, RED, MB.ROPE, 9, 3, Vector3(0.12 * (k - 1), 0, 0))

# ---------- on the way ----------

## The basket for the back, empty; its middle where the back slot is. full: the fallen ears that were picked up.
static func basket(b: MB) -> void:
	Cargo._on_back(b, "", 1, false)
	b.cyl(0.06, 0.05, 0.004, 0, 0.0, -0.068, DARK, MB.WEAVE, 9)

static func basket_full(b: MB) -> void:
	Cargo._on_back(b, "", 1, false)
	b.sph(0.078, 0, 0.07, -0.068, GOLDEN.darkened(0.08), MB.THATCH, Vector3(1, 0.4, 1), 9, 4)
	for k in 6:
		var a := TAU * k / 6.0 + 0.4
		var o := Vector3(cos(a), 0, sin(a))
		b.tube(_v([Vector3(0, 0.09, -0.068) + o * 0.02, Vector3(0, 0.13, -0.068) + o * 0.05, Vector3(0, 0.112, -0.068) + o * 0.098]), 0.01, GOLDEN.lightened(0.08 * (k % 2)), MB.THATCH, 4, 0.004)

## A small light of resin on a stick, for the child at the end of the file.
static func light(b: MB) -> void:
	b.cyl(0.007, 0.0075, 0.15, 0, -0.05, 0, Color(0.5, 0.36, 0.2), MB.WOOD, 6)
	b.cyl(0.015, 0.009, 0.034, 0, 0.09, 0, Color(0.42, 0.28, 0.14), MB.BARK, 7)
	b.cyl(0.0, 0.017, 0.062, 0, 0.121, 0, Color(1.0, 0.62, 0.22), MB.FIRE, 7)
	b.cyl(0.0, 0.009, 0.042, 0, 0.125, 0, Color(1.0, 0.92, 0.55), MB.GLOW, 6)

# ---------- at the store ----------

## The rice bin (tangkob): a wide round tub of bark, hooped with rattan, on three billets.
static func bin(b: MB) -> void:
	for k in 3:
		b.cyl(0.018, 0.018, 0.4, -0.2, 0.018, -0.12 + 0.12 * k, ModelsBorneo.BELIAN, MB.WOOD, 6, Vector3(0, 0, -PI * 0.5))
	var r := BIN_R
	b.lathe(PackedVector2Array([Vector2(r * 0.97, 0.036), Vector2(r, 0.1), Vector2(r * 1.005, 0.2), Vector2(r, BIN_H), Vector2(r - 0.014, BIN_H), Vector2(r - 0.016, 0.06)]), 0, 0, 0, BARK, MB.BARK, 20)
	b.cyl(r - 0.016, r - 0.016, 0.004, 0, 0.056, 0, DARK, MB.BARK, 18)
	for y: float in [0.066, 0.17, BIN_H - 0.014]:
		b.torus(r + 0.003, 0.0085, 0, y, 0, CANE.darkened(0.1), MB.ROPE, 22, 4)
	b.box(0.012, BIN_H - 0.05, 0.05, r * 0.72, 0.04, r * 0.72, BARK.darkened(0.25), MB.BARK, Vector3(0, -PI * 0.25, 0))   # where the bark is sewn together
	for k in 6:
		b.box(0.016, 0.007, 0.034, r * 0.725, 0.075 + 0.038 * k, r * 0.725, CANE, MB.ROPE, Vector3(0, -PI * 0.25, 0.25 * (1 if k % 2 == 0 else -1)))

static func bin_lid(b: MB) -> void:   # lies with its rim at y = 0
	var r := BIN_R + 0.014
	b.lathe(PackedVector2Array([Vector2(r, -0.026), Vector2(r, 0.006), Vector2(r * 0.6, 0.03), Vector2(0.001, 0.042)]), 0, 0, 0, CANE, MB.WEAVE, 20)
	b.torus(r, 0.0085, 0, -0.018, 0, CANE.darkened(0.35), MB.ROPE, 22, 4)
	b.torus(r * 0.6, 0.005, 0, 0.031, 0, RED.darkened(0.15), MB.ROPE, 18, 3)
	b.torus(0.024, 0.0065, 0, 0.054, 0, DARK.lightened(0.15), MB.ROPE, 9, 4, Vector3(PI * 0.5, 0, 0))

## What lies in the bin: of radius 1, to be scaled; a low heap of grain.
static func grain(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(1.0, 0.0), Vector2(0.8, 0.09), Vector2(0.4, 0.2), Vector2(0.001, 0.24)]), 0, 0, 0, Color(0.93, 0.77, 0.36), MB.EARTH, 18)

## An oil lamp of clay on a stand of three bamboos; its flame is put on by whoever lights it, at LAMP.
const LAMP := Vector3(0.026, 0.372, 0.0)
static func lamp_stand(b: MB) -> void:
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		b.tube(_v([Vector3(cos(a) * 0.075, 0, sin(a) * 0.075), Vector3(cos(a) * 0.012, 0.25, sin(a) * 0.012), Vector3(-cos(a) * 0.032, 0.335, -sin(a) * 0.032)]), 0.0085, BAMBOO.darkened(0.1), MB.BAMBOO, 5, 0.0065)
	b.torus(0.017, 0.005, 0, 0.255, 0, CANE.darkened(0.3), MB.ROPE, 8, 3)
	b.lathe(PackedVector2Array([Vector2(0.001, 0.332), Vector2(0.03, 0.336), Vector2(0.044, 0.358), Vector2(0.04, 0.36), Vector2(0.001, 0.35)]), 0, 0, 0, Color(0.66, 0.38, 0.24), MB.CLAY, 11)

# ---------- the six gongs ----------

## The frame they hang from: its middle at the origin, the bar GONG_BAR up; the players stand behind it.
static func gong_frame(b: MB) -> void:
	var h := (GONGS * GONG_GAP + 0.1) * 0.5
	for x: float in [-h, 0.0, h]:
		b.cyl(0.016, 0.02, GONG_BAR + 0.03, x, 0, 0, ModelsBorneo.BELIAN, MB.WOOD, 7)
		b.box(0.04, 0.026, 0.24, x, 0, 0, ModelsBorneo.BELIAN.darkened(0.15), MB.WOOD)
		b.torus(0.021, 0.006, x, GONG_BAR - 0.006, 0, RED, MB.ROPE, 9, 3)
	_rod(b, Vector3(-h - 0.07, GONG_BAR + 0.012, 0), Vector3(h + 0.07, GONG_BAR + 0.012, 0), 0.017, BAMBOO, MB.BAMBOO, 8)
	for s: float in [-1.0, 1.0]:   # the ends of the bar bound with cloth in three colours
		for k in 3:
			b.cyl(0.0185, 0.0185, 0.018, s * (h + 0.022 + 0.018 * k), GONG_BAR + 0.012, 0, [RED, ModelsBorneo.GOLD, DARK][k], MB.COTTON, 8, Vector3(0, 0, -PI * 0.5))

static func _rod(b: MB, a: Vector3, c: Vector3, r: float, col: Color, mat := MB.WOOD, seg := 6) -> void:
	b.tube(_v([a, c]), r, col, mat, seg)

## One of them, of full size, hung from the origin: its boss to -z, where the player stands, its hollow side to +z.
const GONG_R := 0.135
const GONG_C := -0.19         # the middle of it, below the bar
static func gong(b: MB) -> void:
	var bronze := ModelsMat.BRONZE
	for s: float in [-1.0, 1.0]:
		_rod(b, Vector3(s * 0.05, 0.01, 0), Vector3(s * 0.066, GONG_C + GONG_R * 0.86, 0), 0.005, RED, MB.ROPE, 5)
	# the face with its boss, towards the player
	b.lathe(PackedVector2Array([Vector2(GONG_R * 0.94, -0.034), Vector2(GONG_R, 0.0), Vector2(GONG_R * 0.94, 0.014), Vector2(GONG_R * 0.36, 0.018), Vector2(GONG_R * 0.28, 0.042), Vector2(0.002, 0.05)]), 0, GONG_C, 0, bronze, MB.GOLD, 20, Vector3(-PI * 0.5, 0, 0), 0.05)
	# from behind: the rim, the inside of it, and the hollow of the boss
	b.torus(GONG_R * 0.95, 0.009, 0, GONG_C, 0.033, bronze.lightened(0.12), MB.GOLD, 20, 4, Vector3(PI * 0.5, 0, 0))
	Models._w_disc(b, Vector3(0, GONG_C, 0.012), Vector3(0, 0, 1), GONG_R * 0.93, bronze.darkened(0.16), MB.GOLD, 20)
	b.torus(GONG_R * 0.62, 0.0035, 0, GONG_C, 0.013, bronze.darkened(0.35), MB.GOLD, 18, 3, Vector3(PI * 0.5, 0, 0))
	Models._w_disc(b, Vector3(0, GONG_C, 0.0145), Vector3(0, 0, 1), GONG_R * 0.32, bronze.darkened(0.5), MB.GOLD, 14)
	b.torus(GONG_R * 0.32, 0.006, 0, GONG_C, 0.014, bronze.lightened(0.05), MB.GOLD, 14, 4, Vector3(PI * 0.5, 0, 0))

## How large gong k is (0 the smallest), and where it hangs along the bar: the deepest at the left hand of the row.
static func gong_size(k: int) -> float:
	return lerpf(0.72, 1.12, k / 5.0)
static func gong_x(k: int) -> float:
	return (2.5 - k) * GONG_GAP

# ---------- the one jar ----------

const JAR := 1.04
const JAR_TOP := 0.292 * JAR
const STRAW_R := 0.235        # how far from the middle of the jar the mouth end of a straw is...
const STRAW_Y := 0.332        # ... and how high
const SEATS: Array[float] = [-2.62, -1.57, -0.34]     # where the three sit round it: angle from +x towards +z

static func jar(b: MB) -> void:
	ModelsBorneo._tajau(b, 0, 0.012, 0, JAR, Color(0.42, 0.25, 0.14), 0, true)
	for a: float in SEATS:   # straws of thin bamboo, bent over the rim to each of them
		var o := Vector3(cos(a), 0, sin(a))
		b.tube(_v([Vector3(0, 0.16, 0) - o * 0.02, Vector3(0, JAR_TOP + 0.02, 0) + o * 0.035, Vector3(0, STRAW_Y + 0.05, 0) + o * 0.1, Vector3(0, STRAW_Y + 0.035, 0) + o * 0.18, Vector3(0, STRAW_Y, 0) + o * STRAW_R]), 0.0062, BAMBOO.lightened(0.1), MB.BAMBOO, 5, 0.0052)

## The mat the guests sit on, a half round behind the jar.
static func jar_mat(b: MB) -> void:
	ModelsBorneo._mat(b, 0, 0.004, -0.26, 1.36, 0.86, Color(0.84, 0.69, 0.44), RED.darkened(0.1))
	for k in 5:
		ModelsMat._gem(b, -0.46 + 0.23 * k, -0.26, 0.07, 0.11, 0.0212, RED.darkened(0.2))

static func gourd(b: MB) -> void:   # a bottle gourd of water, lying in two hands; its neck to +z
	b.lathe(PackedVector2Array([Vector2(0.001, -0.066), Vector2(0.036, -0.056), Vector2(0.052, -0.02), Vector2(0.04, 0.014), Vector2(0.02, 0.036), Vector2(0.024, 0.058), Vector2(0.014, 0.082), Vector2(0.011, 0.082), Vector2(0.001, 0.07)]), 0, 0, 0, Color(0.8, 0.56, 0.24), MB.PEEL, 12, Vector3(PI * 0.5, 0, 0))
	b.torus(0.0205, 0.004, 0, 0, 0.036, DARK.lightened(0.1), MB.ROPE, 9, 3, Vector3(PI * 0.5, 0, 0))

static func stream(b: MB) -> void:   # water that falls, 1 long down from the origin
	b.cyl(0.005, 0.0075, 1.0, 0, -1.0, 0, Color(0.72, 0.86, 0.92), MB.GLAZE, 6)

static func leaf(b: MB) -> void:   # laid over the rim
	for s: float in [-1.0, 1.0]:
		Models._w_poly(b, _v([Vector3(0, 0.004, -0.055), Vector3(s * 0.022, 0.0, -0.01), Vector3(s * 0.012, 0.002, 0.045), Vector3(0, 0.0, 0.075)]), Color(0.34, 0.6, 0.24).darkened(0.08 if s > 0.0 else 0.0), MB.PEEL, Vector3.UP)

static func fruit(b: MB) -> void:   # a plate of bananas and rambutans, for whoever does not drink of the jar
	b.lathe(PackedVector2Array([Vector2(0.001, 0.006), Vector2(0.07, 0.006), Vector2(0.092, 0.024), Vector2(0.086, 0.024), Vector2(0.001, 0.012)]), 0, 0, 0, CANE, MB.WEAVE, 14)
	for k in 4:
		var x := -0.045 + 0.022 * k
		b.tube(_v([Vector3(x, 0.024, -0.045), Vector3(x + 0.004, 0.036, -0.01), Vector3(x, 0.03, 0.032)]), 0.011, Color(0.95, 0.78, 0.2), MB.PEEL, 6, 0.006)
	for k in 5:
		b.sph(0.016, 0.038 + 0.02 * (k % 2), 0.03 + 0.018 * float(k > 3), -0.036 + 0.021 * k, Color(0.82, 0.18, 0.14), MB.PEEL, Vector3.ONE, 7, 5)

# ---------- arm against arm ----------

static func arm_mat(b: MB) -> void:   # long along x: two lie on it, face to face
	ModelsBorneo._mat(b, 0, 0.004, 0, 1.3, 0.42, Color(0.8, 0.64, 0.38), DARK.lightened(0.12))
	for k in 5:
		ModelsMat._gem(b, -0.4 + 0.2 * k, 0, 0.06, 0.09, 0.0212, RED.darkened(0.25))
