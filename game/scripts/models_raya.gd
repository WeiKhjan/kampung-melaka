class_name ModelsRaya
extends RefCounted
## Things of the last nights of Ramadan, of Hari Raya and of Hari Raya Haji (raya_nights.gd, raya_day.gd): the great pan
## and its long paddle, ketupat from the leaf to the bunch on the pole, lamps on bamboo stakes, the bamboo gateway, the
## thin moon, parcels in banana leaf. All in tiles; y = 0 is the ground, front +z; what is held has its grip at the
## origin. No writing, no sign of any kind on the gateway: only bamboo, palm leaf and oil lamps.

const GREENB := Color(0.5, 0.62, 0.26)
const DRYB := Color(0.72, 0.6, 0.34)
const YOUNG := Color(0.72, 0.8, 0.34)
const YOUNG2 := Color(0.6, 0.74, 0.28)
const LEAFC := Color(0.27, 0.52, 0.2)
const CLAY := Color(0.7, 0.38, 0.24)
const TIMBER := Color(0.46, 0.31, 0.19)
const IRONC := Color(0.24, 0.23, 0.24)
const BRASS := Color(0.93, 0.7, 0.28)
const STRAW := Color(0.8, 0.68, 0.4)
const RICE := Color(0.98, 0.96, 0.89)
const DODOL := Color(0.24, 0.1, 0.045)

const RIM := 0.15            # the edge of the great pan
const WIDE := 0.235          # its radius there
const LONG := 0.56           # the paddle, from the tip of its blade to the end of the shaft
const STAKE := 0.35          # the flame of a stake lamp
const RACK := 0.66           # the pole on which the bunches hang

static var _cache := {}

static func mesh(id: String) -> ArrayMesh:
	if not _cache.has(id):
		var b := MB.new()
		var p := id.split(":")
		if p.size() > 1:
			Callable(ModelsRaya, p[0]).call(b, int(p[1]))
		else:
			Callable(ModelsRaya, id).call(b)
		_cache[id] = b.build()
	return _cache[id]

static func _v(a: Array) -> PackedVector3Array:
	return PackedVector3Array(a)

static func _rod(b: MB, a: Vector3, c: Vector3, r: float, col: Color, mat := MB.WOOD, seg := 6, r1 := -1.0) -> void:
	b.tube(_v([a, c]), r, col, mat, seg, r1)

# ---------- the great pan ----------

static func kawah(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.002, 0.052), Vector2(0.09, 0.06), Vector2(0.17, 0.092), Vector2(WIDE - 0.008, RIM - 0.01), Vector2(WIDE + 0.008, RIM), Vector2(WIDE - 0.006, RIM - 0.002),
		Vector2(0.165, 0.1), Vector2(0.09, 0.07), Vector2(0.002, 0.063)]), 0, 0, 0, IRONC, MB.IRON, 26)
	for s: float in [-1.0, 1.0]:
		b.torus(0.03, 0.007, s * (WIDE + 0.012), RIM - 0.004, 0, IRONC.darkened(0.15), MB.IRON, 10, 5, Vector3(0.5, PI * 0.5, 0))

static func stones(b: MB) -> void:   # three for the pan to stand on
	for k in 3:
		var a := TAU * k / 3.0 + 0.9
		b.sph(0.058, cos(a) * 0.165, 0.032, sin(a) * 0.165, Color(0.5, 0.47, 0.45), MB.STONE, Vector3(1, 0.95, 1), 9, 6, 0.25, k)

static func kawah_wood(b: MB) -> void:
	for k in 6:
		var a := TAU * k / 6.0 + 0.2
		_rod(b, Vector3(cos(a) * 0.24, 0.02, sin(a) * 0.24), Vector3(cos(a) * 0.03, 0.03 + 0.006 * (k % 2), sin(a) * 0.03), 0.017, TIMBER.darkened(0.12 * (k % 3)), MB.BARK, 7)

## What is in the pan, of radius 1: flat with a slow whorl the paddle has left. Its colour is given to the instance.
static func fill(b: MB, thick: int) -> void:
	var stuff: float = MB.GLAZE if thick == 1 else MB.LIMEWASH
	b.cyl(1.0, 1.0, 0.012, 0, -0.012, 0, Color.WHITE, stuff, 28, Vector3.ZERO, 0.0)
	for arm in 3:
		var pts := PackedVector3Array()
		for k in 15:
			var u := k / 14.0
			var a := TAU * (arm / 3.0 + 0.62 * u)
			var r := 0.12 + 0.8 * u
			pts.append(Vector3(cos(a) * r, -0.004, sin(a) * r))
		b.tube(pts, 0.05, Color(0.93, 0.93, 0.93), stuff, 5, 0.012, 0.0, false)

static func bubble(b: MB) -> void:
	b.sph(1.0, 0, 0, 0, Color(1.0, 1.0, 1.0), MB.GLAZE, Vector3(1, 0.62, 1), 8, 5, 0.0, 0, 0.1)

## The paddle, the tip of its blade at the origin, the shaft up.
static func paddle(b: MB) -> void:
	_rod(b, Vector3(0, 0.1, 0), Vector3(0, LONG, 0), 0.0105, TIMBER.lightened(0.25), MB.WOOD, 7, 0.0095)
	b.lathe(PackedVector2Array([Vector2(0.001, 0.0), Vector2(0.024, 0.012), Vector2(0.027, 0.07), Vector2(0.018, 0.1), Vector2(0.0105, 0.115)]), 0, 0, 0, TIMBER.lightened(0.12), MB.WOOD, 8)

static func sugar(b: MB) -> void:   # rounds of palm sugar on half a leaf, across both hands
	b.box(0.13, 0.004, 0.09, 0, 0.0, 0, LEAFC, MB.PEEL)
	for k in 5:
		b.cyl(0.024, 0.027, 0.024, (k % 3 - 1) * 0.042 + (0.02 if k > 2 else 0.0), 0.004 + (0.024 if k > 2 else 0.0), 0.012 * (k % 2), Color(0.5, 0.27, 0.1), MB.EARTH, 9)

static func _leaf(b: MB, x: float, y: float, z: float, long: float, wide: float, turn: float, col := LEAFC) -> void:
	ModelsTamil._leaf(b, x, y, z, long, wide, turn, col)

## Dodol poured out on its leaf.
static func slab(b: MB) -> void:
	_leaf(b, 0, 0.006, 0, 0.21, 0.17, PI * 0.5)
	b.box(0.082, 0.026, 0.12, 0, 0.012, 0, DODOL.lightened(0.05), MB.GLAZE, Vector3(0, 0.05, 0), 0.05)
	for k in 3:
		b.box(0.083, 0.004, 0.003, 0, 0.036, -0.03 + 0.03 * k, DODOL.darkened(0.4), MB.GLAZE, Vector3(0, 0.05, 0), 0.0)

## A parcel in banana leaf, tied crosswise: dodol for a neighbour, a share on the day of Haji.
static func parcel(b: MB) -> void:
	b.box(0.1, 0.046, 0.08, 0, 0.0, 0, Color(0.36, 0.56, 0.24), MB.PEEL, Vector3.ZERO, 0.2)
	b.box(0.03, 0.006, 0.084, 0.02, 0.045, 0, Color(0.28, 0.47, 0.18), MB.PEEL)
	b.box(0.104, 0.05, 0.008, 0, -0.001, 0, Color(0.82, 0.72, 0.45), MB.ROPE)
	b.box(0.008, 0.05, 0.084, 0, -0.001, 0, Color(0.82, 0.72, 0.45), MB.ROPE)
	b.sph(0.008, 0, 0.052, 0, Color(0.86, 0.76, 0.5), MB.ROPE, Vector3.ONE, 6, 4)

static func parcels_held(b: MB) -> void:   # two of them one on the other, on both hands
	for k in 2:
		var was := b.base
		b.base = was * Transform3D(Basis(Vector3.UP, 0.2 * k), Vector3(0, 0.0 + 0.05 * k, 0))
		parcel(b)
		b.base = was

static func bit(b: MB) -> void:   # the first taste on a scrap of leaf, in the right hand
	b.box(0.05, 0.003, 0.04, 0, 0.0, 0.012, LEAFC.lightened(0.1), MB.PEEL)
	b.box(0.02, 0.014, 0.018, 0, 0.003, 0.012, DODOL.lightened(0.08), MB.GLAZE)

static func dip(b: MB) -> void:   # half a coconut on a stick, full
	_rod(b, Vector3(0, 0.02, -0.02), Vector3(0, -0.13, 0.03), 0.006, TIMBER.lightened(0.2), MB.WOOD, 5)
	b.lathe(PackedVector2Array([Vector2(0.002, -0.034), Vector2(0.026, -0.024), Vector2(0.034, 0.0), Vector2(0.03, 0.0), Vector2(0.002, -0.004)]), 0, -0.13, 0.05, Color(0.34, 0.2, 0.12), MB.WOOD, 11)
	b.sph(0.03, 0, -0.131, 0.05, DODOL.lightened(0.05), MB.GLAZE, Vector3(1, 0.4, 1), 9, 5)

static func water_bowl(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.002, 0.0), Vector2(0.04, 0.002), Vector2(0.075, 0.04), Vector2(0.069, 0.04), Vector2(0.04, 0.012)]), 0, 0, 0, CLAY, MB.CLAY, 14)
	b.cyl(0.064, 0.064, 0.002, 0, 0.032, 0, Color(0.45, 0.62, 0.66), MB.GLAZE, 14)

static func leaf_fan(b: MB) -> void:   # plaited, heart-shaped, on a short stick
	_rod(b, Vector3(0, -0.03, 0), Vector3(0, 0.05, 0), 0.006, TIMBER, MB.WOOD, 5)
	b.box(0.1, 0.1, 0.005, 0, 0.045, 0, Color(0.84, 0.74, 0.44), MB.WEAVE, Vector3(0, 0, 0.1), 0.3)

static func mat(b: MB) -> void:
	ModelsBorneo._mat(b, 0, 0.002, 0, 0.94, 0.56, Color(0.82, 0.68, 0.42), Color(0.24, 0.46, 0.34))

static func mat_long(b: MB) -> void:
	ModelsBorneo._mat(b, 0, 0.002, 0, 1.66, 0.5, Color(0.82, 0.68, 0.42), Color(0.62, 0.24, 0.18))

static func mat_big(b: MB) -> void:
	ModelsBorneo._mat(b, 0, 0.002, 0, 1.02, 0.98, Color(0.84, 0.7, 0.42), Color(0.2, 0.46, 0.34))

# ---------- ketupat ----------

## One parcel of plaited leaf in the hand, a corner up. how: 0 the bare case, open on top; 1 with rice in it; 2 tied.
static func _case(b: MB, how: int, tilt := 0.0) -> void:
	b.box(0.052, 0.052, 0.034, 0, -0.026, 0.016, YOUNG if how != 1 else YOUNG2, MB.PANDAN, Vector3(tilt * 0.4, tilt, PI * 0.25 + tilt), 0.1)
	if how == 1:
		b.sph(0.016, 0, 0.03, 0.016, RICE, MB.EARTH, Vector3(1.1, 0.7, 0.9), 7, 4, 0.2, 3)
	for s: float in [-1.0, 1.0]:
		if how == 2:
			b.tube(_v([Vector3(s * 0.006, 0.035, 0.016), Vector3(s * 0.012, 0.07, 0.016), Vector3(0, 0.1, 0.016)]), 0.0034, YOUNG2, MB.PEEL, 4)
		else:
			b.tube(_v([Vector3(s * 0.02, 0.028, 0.016), Vector3(s * 0.045, 0.062, 0.02), Vector3(s * 0.085, 0.066, 0.028)]), 0.0042, YOUNG2, MB.PEEL, 4, 0.002)

static func kp_leaf(b: MB) -> void:   # two long strips of young coconut leaf, hanging from the hand
	for s: float in [-1.0, 1.0]:
		b.tube(_v([Vector3(s * 0.006, 0.05, 0), Vector3(s * 0.01, 0.0, 0.004), Vector3(s * 0.02, -0.07, 0.012), Vector3(s * 0.03, -0.12, 0.004)]), 0.0055, YOUNG if s < 0.0 else YOUNG2, MB.PEEL, 4, 0.002)

static func kp_case(b: MB) -> void:
	_case(b, 0)

static func kp_full(b: MB) -> void:
	_case(b, 1)

static func kp_tied(b: MB) -> void:
	_case(b, 2)

static func kp_crooked(b: MB) -> void:   # a child's first: two corners out of true and the ends all ways
	b.box(0.046, 0.056, 0.03, -0.006, -0.026, 0.016, YOUNG, MB.PANDAN, Vector3(0.2, 0.3, 1.15), 0.1)
	b.box(0.03, 0.036, 0.028, 0.022, 0.0, 0.018, YOUNG2, MB.PANDAN, Vector3(-0.2, 0.2, 0.35), 0.1)
	for k in 4:
		var a := 0.5 + k * 1.3
		b.tube(_v([Vector3(cos(a) * 0.02, sin(a) * 0.02 + 0.004, 0.016), Vector3(cos(a) * 0.055, sin(a) * 0.055 + 0.01, 0.03), Vector3(cos(a + 0.5) * 0.08, sin(a + 0.5) * 0.06, 0.02)]), 0.0042, YOUNG2, MB.PEEL, 4, 0.002)

static func kp_cup(b: MB) -> void:   # half a coconut shell with washed rice
	b.lathe(PackedVector2Array([Vector2(0.002, -0.03), Vector2(0.022, -0.022), Vector2(0.03, 0.0), Vector2(0.027, 0.0), Vector2(0.02, -0.016)]), 0, 0, 0.014, Color(0.34, 0.2, 0.12), MB.WOOD, 11)
	b.sph(0.024, 0, -0.003, 0.014, RICE, MB.EARTH, Vector3(1, 0.4, 1), 8, 4)

## Five tied together, hanging from a loop at the origin. raw: 1 fresh from the hands, 0 boiled (yellower, darker).
static func bunch(b: MB, raw := 0) -> void:
	for k in 5:
		var a := TAU * k / 5.0
		var p := Vector3(cos(a) * 0.036, -0.1 - 0.05 * (k % 2), sin(a) * 0.036)
		_rod(b, Vector3(0, 0, 0), p + Vector3(0, 0.035, 0), 0.0028, YOUNG2.darkened(0.15), MB.PEEL, 3)
		b.box(0.05, 0.05, 0.032, p.x, p.y - 0.025, p.z, (YOUNG if raw == 1 else Color(0.74, 0.7, 0.3)).darkened(0.05 * (k % 3)), MB.PANDAN, Vector3(0, a, PI * 0.25), 0.1)
	b.torus(0.01, 0.003, 0, 0.004, 0, YOUNG2.darkened(0.2), MB.PEEL, 8, 4, Vector3(PI * 0.5, 0, 0))

static func one(b: MB) -> void:   # a tied one lying in the basket
	b.box(0.056, 0.03, 0.056, 0, 0.0, 0, YOUNG, MB.PANDAN, Vector3(0, 0.4, 0), 0.2)

static func rack(b: MB) -> void:   # two forked stakes and a pole of bamboo, 1.6 long
	for s: float in [-1.0, 1.0]:
		_rod(b, Vector3(s * 0.76, 0, 0), Vector3(s * 0.76, RACK, 0), 0.015, TIMBER, MB.BARK, 7, 0.012)
		for q: float in [-1.0, 1.0]:
			_rod(b, Vector3(s * 0.76, RACK - 0.03, 0), Vector3(s * 0.76, RACK + 0.045, q * 0.03), 0.008, TIMBER, MB.BARK, 5)
	_rod(b, Vector3(-0.83, RACK + 0.006, 0), Vector3(0.83, RACK + 0.006, 0), 0.0125, GREENB, MB.BAMBOO, 8)

static func boiler(b: MB) -> void:   # the pot of water over its fire
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		b.sph(0.045, cos(a) * 0.115, 0.03, sin(a) * 0.115, Color(0.5, 0.47, 0.45), MB.STONE, Vector3(1, 1.1, 1), 8, 5, 0.25, k)
	b.lathe(PackedVector2Array([Vector2(0.002, 0.07), Vector2(0.1, 0.08), Vector2(0.142, 0.14), Vector2(0.135, 0.21), Vector2(0.118, 0.236), Vector2(0.136, 0.25), Vector2(0.124, 0.248), Vector2(0.108, 0.232), Vector2(0.115, 0.2)]), 0, 0, 0, CLAY.darkened(0.18), MB.CLAY, 18)
	b.cyl(0.112, 0.112, 0.004, 0, 0.21, 0, Color(0.62, 0.66, 0.46), MB.GLAZE, 16)
	for k in 5:
		var a := k * 2.4
		b.box(0.044, 0.024, 0.044, cos(a) * 0.055, 0.205, sin(a) * 0.055, Color(0.74, 0.74, 0.32), MB.PANDAN, Vector3(0.2, a, 0.15))

static func boiler_wood(b: MB) -> void:
	for k in 5:
		var a := TAU * k / 5.0 + 0.6
		_rod(b, Vector3(cos(a) * 0.19, 0.016, sin(a) * 0.19), Vector3(cos(a) * 0.02, 0.026, sin(a) * 0.02), 0.013, TIMBER.darkened(0.1 * (k % 3)), MB.BARK, 6)

static func tray(b: MB) -> void:   # a flat winnowing tray, for what is finished
	b.lathe(PackedVector2Array([Vector2(0.002, 0.0), Vector2(0.11, 0.003), Vector2(0.13, 0.024), Vector2(0.122, 0.026), Vector2(0.104, 0.011), Vector2(0.002, 0.008)]), 0, 0, 0, DRYB, MB.WEAVE, 18)

static func rice_tub(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.002, 0.0), Vector2(0.06, 0.002), Vector2(0.09, 0.05), Vector2(0.084, 0.05), Vector2(0.06, 0.016)]), 0, 0, 0, STRAW, MB.WEAVE, 14)
	b.sph(0.076, 0, 0.034, 0, RICE, MB.EARTH, Vector3(1, 0.36, 1), 11, 5)

static func leaf_heap(b: MB) -> void:   # fronds of young coconut leaf, cut this morning
	for k in 9:
		var a := -0.35 + 0.09 * k
		_rod(b, Vector3(-0.13, 0.006 + 0.004 * k, 0.03 - 0.008 * k), Vector3(-0.13 + cos(a) * 0.27, 0.01 + 0.003 * k, 0.03 - 0.008 * k + sin(a) * 0.2), 0.007, YOUNG if k % 2 == 0 else YOUNG2, MB.PEEL, 4, 0.002)

static func lemang_poker(b: MB) -> void:   # a stick for the embers
	_rod(b, Vector3(0, -0.02, 0), Vector3(0, 0.26, 0), 0.007, TIMBER, MB.BARK, 5)

# ---------- lamps ----------

## A lamp on a bamboo stake: half a coconut shell with oil and a wick. Not lit: the flame is drawn by RayaLamps.
static func stake(b: MB) -> void:
	_rod(b, Vector3(0, 0, 0), Vector3(0, 0.3, 0), 0.0105, GREENB, MB.BAMBOO, 6)
	b.lathe(PackedVector2Array([Vector2(0.002, 0.292), Vector2(0.024, 0.298), Vector2(0.036, 0.328), Vector2(0.032, 0.328), Vector2(0.022, 0.312)]), 0, 0, 0, Color(0.4, 0.25, 0.14), MB.WOOD, 9)
	b.cyl(0.029, 0.029, 0.002, 0, 0.32, 0, Color(0.86, 0.66, 0.24), MB.GLAZE, 9)
	_rod(b, Vector3(0, 0.318, 0), Vector3(0, 0.338, 0), 0.003, Color(0.2, 0.16, 0.13), MB.COTTON, 4)

static func cup(b: MB) -> void:   # the same without a stake, set on the gateway; its foot at the origin
	b.lathe(PackedVector2Array([Vector2(0.002, 0.0), Vector2(0.017, 0.004), Vector2(0.026, 0.024), Vector2(0.023, 0.024), Vector2(0.015, 0.012)]), 0, 0, 0, Color(0.42, 0.27, 0.15), MB.WOOD, 8)
	b.cyl(0.021, 0.021, 0.002, 0, 0.019, 0, Color(0.86, 0.66, 0.24), MB.GLAZE, 8)

const POST_X := 0.6
const POST_H := 0.78
const APEX := 1.28
const LAMPS := 21           # that many burn on it

## The outer line of the gateway's arch, u 0 (left shoulder) .. 1 (right): two curves that meet in a point.
static func arch_at(u: float, inset := 0.0) -> Vector2:
	var s := -1.0 if u < 0.5 else 1.0
	var w := 1.0 - absf(u - 0.5) * 2.0        # 0 at the shoulder, 1 at the point
	var x := (POST_X - inset) * (1.0 - w) * (1.0 + 0.55 * w)
	var y := POST_H + (APEX - POST_H - inset * 1.3) * (0.25 * sin(w * PI * 0.5) + 0.75 * w * w * (1.6 - 0.6 * w))
	return Vector2(s * x, y)

## Where its lamps stand, in the order a boy walks past them: up the left post, over, down the right one.
static func arch_lamps() -> Array:
	var out: Array = []
	for y: float in [0.2, 0.39, 0.58]:
		out.append(Vector3(-POST_X, y, 0.022))
	for k in 15:
		var q := arch_at(k / 14.0)
		out.append(Vector3(q.x, q.y + 0.012, 0.022))
	for y: float in [0.58, 0.39, 0.2]:
		out.append(Vector3(POST_X, y, 0.022))
	return out

static func gateway(b: MB) -> void:
	for s: float in [-1.0, 1.0]:
		_rod(b, Vector3(s * POST_X, 0, 0), Vector3(s * POST_X, POST_H + 0.02, 0), 0.019, GREENB, MB.BAMBOO, 8)
		_rod(b, Vector3(s * (POST_X - 0.13), 0, 0), Vector3(s * (POST_X - 0.13), POST_H + 0.04, 0), 0.015, GREENB.darkened(0.12), MB.BAMBOO, 7)
		for k in 3:   # split bamboo crossed between the two
			var y := 0.12 + 0.2 * k
			_rod(b, Vector3(s * POST_X, y, 0.006), Vector3(s * (POST_X - 0.13), y + 0.17, 0.006), 0.006, DRYB, MB.BAMBOO, 4)
			_rod(b, Vector3(s * (POST_X - 0.13), y, -0.006), Vector3(s * POST_X, y + 0.17, -0.006), 0.006, DRYB, MB.BAMBOO, 4)
		_frond(b, Vector3(s * (POST_X + 0.01), POST_H - 0.02, 0.01), s)
	for inset: float in [0.0, 0.11]:
		var pts := PackedVector3Array()
		for k in 25:
			var q := arch_at(k / 24.0, inset)
			pts.append(Vector3(q.x, q.y, 0))
		b.tube(pts, 0.0125 if inset == 0.0 else 0.009, GREENB if inset == 0.0 else GREENB.darkened(0.12), MB.BAMBOO, 6)
	for k in 9:   # short stays from one line to the other
		var u := (k + 0.5) / 9.0
		var p := arch_at(u)
		var q := arch_at(u, 0.11)
		_rod(b, Vector3(p.x, p.y, 0), Vector3(q.x, q.y, 0), 0.005, DRYB, MB.BAMBOO, 4)
	b.sway = 0.2
	for k in 13:   # a fringe of young coconut leaf under the arch
		var q := arch_at((k + 0.5) / 13.0, 0.115)
		var long := 0.1 + 0.025 * sin(k * 2.2)
		Models._w_poly(b, _v([Vector3(q.x - 0.011, q.y, 0.004), Vector3(q.x + 0.011, q.y, 0.004), Vector3(q.x + 0.004 * sin(k * 1.7), q.y - long, 0.012)]), YOUNG if k % 2 == 0 else YOUNG2, MB.LEAF, Vector3(0, 0, 1))
	b.sway = 0.0

static func _frond(b: MB, p: Vector3, s: float) -> void:   # a palm leaf tied to the shoulder, drooping outward
	b.sway = 0.25
	var tip := p + Vector3(s * 0.2, 0.16, 0.03)
	b.tube(_v([p, p + Vector3(s * 0.09, 0.15, 0.01), tip, p + Vector3(s * 0.29, 0.06, 0.05)]), 0.006, YOUNG2.darkened(0.2), MB.PEEL, 4, 0.002)
	for k in 9:
		var u := 0.2 + 0.09 * k
		var q := p + Vector3(s * 0.29 * u, 0.42 * u * (1.13 - u), 0.05 * u)
		Models._w_poly(b, _v([q, q + Vector3(s * 0.022, 0.0, 0.0), q + Vector3(s * 0.035, -0.1 - 0.02 * (k % 2), 0.02)]), LEAFC if k % 2 == 0 else LEAFC.lightened(0.14), MB.LEAF, Vector3(0, 0, 1))
	b.sway = 0.0

const TAPER := 1.12
static func taper(b: MB) -> void:   # a long split bamboo, a burning wick at its end; the grip at the origin, up +y
	_rod(b, Vector3(0, -0.12, 0), Vector3(0, TAPER - 0.03, 0), 0.0075, DRYB, MB.BAMBOO, 6, 0.005)
	_rod(b, Vector3(0, TAPER - 0.045, 0), Vector3(0, TAPER, 0), 0.0085, Color(0.24, 0.18, 0.13), MB.COTTON, 6, 0.004)

static func cord(b: MB) -> void:   # one long, along +y; the story stretches it from hand to frame
	_rod(b, Vector3.ZERO, Vector3(0, 1, 0), 0.0055, Color(0.78, 0.64, 0.4), MB.ROPE, 5)

## The moon of the first evening: a thread of light, its back to where the sun went down. Faces +z.
static func crescent() -> ArrayMesh:
	if not _cache.has("moon"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 28
		for k in 40:   # the dark of the moon, hardly to be made out
			for e: float in [-1.0, k, k + 1.0]:
				st.set_color(Color(1, 1, 1, 0.13))
				st.set_normal(Vector3(0, 0, 1))
				st.add_vertex(Vector3(cos(e * TAU / 40.0), sin(e * TAU / 40.0), 0) * 0.99 if e >= 0.0 else Vector3.ZERO)
		st.set_color(Color.WHITE)
		for k in n:
			var q: Array = []
			for e in 2:
				var a := lerpf(-1.36, 1.36, float(k + e) / n) - 2.25   # (the lit side down and to the left)
				var w := cos((a + 2.25) / 1.36 * PI * 0.5)
				q.append([Vector3(cos(a), sin(a), 0), Vector3(cos(a), sin(a), 0) * (1.0 - 0.2 * w)])
			for p: Vector3 in [q[0][0], q[1][0], q[1][1], q[0][0], q[1][1], q[0][1]]:
				st.set_normal(Vector3(0, 0, 1))
				st.add_vertex(p)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.disable_fog = true
		m.vertex_color_use_as_albedo = true
		m.albedo_color = Color(1.0, 0.97, 0.84, 0.0)
		st.set_material(m)
		_cache["moon"] = st.commit()
	return _cache["moon"]

# ---------- Raya morning, the calls, Haji ----------

static func coin(b: MB) -> void:   # a small tin coin between two fingers
	b.cyl(0.011, 0.011, 0.003, 0, 0.012, 0.01, Color(0.8, 0.8, 0.78), MB.GOLD, 10, Vector3(PI * 0.5, 0, 0))

static func cake(b: MB) -> void:   # a piece of green and white kuih
	b.box(0.026, 0.011, 0.022, 0, 0.0, 0.012, Color(0.98, 0.95, 0.88), MB.EARTH)
	b.box(0.026, 0.011, 0.022, 0, 0.011, 0.012, Color(0.42, 0.66, 0.3), MB.EARTH)

static func cups(b: MB) -> void:   # a round tray with cups of cut bamboo and a heap of cakes, on both hands
	b.lathe(PackedVector2Array([Vector2(0.002, 0.0), Vector2(0.095, 0.002), Vector2(0.112, 0.016), Vector2(0.105, 0.017), Vector2(0.09, 0.008), Vector2(0.002, 0.006)]), 0, 0, 0, BRASS, MB.GOLD, 18)
	for k in 5:
		var a := TAU * k / 5.0
		b.lathe(PackedVector2Array([Vector2(0.016, 0.0), Vector2(0.018, 0.036), Vector2(0.014, 0.036), Vector2(0.013, 0.026)]), cos(a) * 0.07, 0.007, sin(a) * 0.07, DRYB, MB.BAMBOO, 8)
	for k in 5:
		b.box(0.022, 0.016, 0.022, cos(k * 1.3) * 0.022 * float(k > 0), 0.007 + (0.016 if k == 0 else 0.0), sin(k * 1.3) * 0.022, [Color(0.42, 0.66, 0.3), Color(0.98, 0.95, 0.88), Color(0.9, 0.55, 0.5)][k % 3], MB.EARTH, Vector3(0, k, 0))

static func shoes(b: MB) -> void:   # what eight pairs of feet leave at the edge of a mat
	for k in 7:
		var x := -0.42 + k * 0.14
		for s: float in [-1.0, 1.0]:
			b.box(0.028, 0.007, 0.058, x + s * 0.019, 0.0, 0.012 * sin(k * 2.3 + s), Color(0.6, 0.44, 0.26).darkened(0.08 * (k % 3)), MB.LEATHER, Vector3(0, 0.12 * sin(k * 1.9), 0))

static func share(b: MB) -> void:   # an open leaf with a share on it, small cuts and no more to be seen
	_leaf(b, 0, 0.002, 0, 0.2, 0.13, 0.3)
	for k in 6:
		b.box(0.03, 0.018, 0.024, -0.035 + 0.032 * (k % 3), 0.007, -0.016 + 0.03 * (k / 3), Color(0.5, 0.25, 0.2).lightened(0.05 * (k % 2)), MB.PEEL, Vector3(0, k * 0.7, 0), 0.1)

static func basket(b: MB) -> void:   # carried in both hands, its bottom at the origin
	b.lathe(PackedVector2Array([Vector2(0.002, 0.0), Vector2(0.08, 0.003), Vector2(0.105, 0.06), Vector2(0.11, 0.08), Vector2(0.102, 0.08), Vector2(0.075, 0.014)]), 0, 0, 0, STRAW, MB.WEAVE, 14)

static func basket_full(b: MB) -> void:
	basket(b)
	for k in 3:
		var was := b.base
		b.base = was * Transform3D(Basis(Vector3.UP, k * 1.2).scaled(Vector3.ONE * 0.86), Vector3([-0.04, 0.045, 0.0][k], 0.05 + 0.03 * float(k == 2), [0.0, 0.01, -0.02][k]))
		parcel(b)
		b.base = was

static func bowl(b: MB) -> void:   # half a coconut with soup, on the right hand
	b.lathe(PackedVector2Array([Vector2(0.002, -0.012), Vector2(0.03, -0.004), Vector2(0.044, 0.026), Vector2(0.04, 0.026), Vector2(0.028, 0.004)]), 0, 0, 0.014, Color(0.34, 0.2, 0.12), MB.WOOD, 12)
	b.cyl(0.037, 0.037, 0.002, 0, 0.018, 0.014, Color(0.72, 0.42, 0.14), MB.GLAZE, 12)

static func greens(b: MB) -> void:   # a leaf of rice and vegetables, on both hands: for guests who eat no beef
	_leaf(b, 0, 0.0, 0, 0.24, 0.14, 0.0)
	b.sph(0.034, -0.05, 0.01, 0, RICE, MB.EARTH, Vector3(1, 0.55, 1), 9, 5)
	for k in 7:
		b.box(0.034, 0.008, 0.01, 0.03 + 0.012 * sin(k * 2.0), 0.008 + 0.004 * (k % 3), -0.025 + 0.009 * k, Color(0.3, 0.6, 0.22).lightened(0.08 * (k % 3)), MB.PEEL, Vector3(0, k * 0.9, 0.1))
	b.sph(0.014, 0.075, 0.012, 0.01, Color(0.93, 0.62, 0.16), MB.PEEL, Vector3(1.3, 0.8, 1), 7, 4)

static func scale_tray(b: MB) -> void:   # the tray the shares are laid out from
	tray(b)
	for k in 8:
		b.box(0.032, 0.02, 0.026, cos(k * 2.4) * 0.024 * sqrt(float(k)), 0.012, sin(k * 2.4) * 0.024 * sqrt(float(k)), Color(0.5, 0.25, 0.2).lightened(0.05 * (k % 3)), MB.PEEL, Vector3(0, k * 0.9, 0), 0.1)

static func piece(b: MB) -> void:   # one small cut, between the fingers
	b.box(0.03, 0.018, 0.024, 0, -0.004, 0.012, Color(0.5, 0.25, 0.2), MB.PEEL, Vector3(0.2, 0.4, 0), 0.1)

static func beater(b: MB) -> void:   # a short thick stick for the great drum, its end wrapped in cloth
	_rod(b, Vector3(0, -0.03, 0), Vector3(0, 0.12, 0), 0.0095, TIMBER.lightened(0.2), MB.WOOD, 6)
	b.sph(0.021, 0, 0.13, 0, Color(0.84, 0.76, 0.6), MB.COTTON, Vector3(1, 1.2, 1), 9, 6)

static func share_small(b: MB) -> void:   # the one that has come out too small
	_leaf(b, 0, 0.002, 0, 0.2, 0.13, -0.2)
	for k in 3:
		b.box(0.03, 0.018, 0.024, -0.03 + 0.03 * k, 0.007, 0.01 * (k % 2), Color(0.5, 0.25, 0.2).lightened(0.05 * (k % 2)), MB.PEEL, Vector3(0, k * 0.7, 0), 0.1)

const DRUM_Y := 0.36        # the middle of the great drum over the ground; its skin faces +z, so far from the middle:
const DRUM_Z := 0.215

static func beduk(b: MB) -> void:   # the great drum on its trestle, one hollowed trunk, the hide held by pegs
	var wood := Color(0.52, 0.27, 0.15)
	b.lathe(PackedVector2Array([Vector2(0.135, 0), Vector2(0.165, 0.12), Vector2(0.17, 0.215), Vector2(0.165, 0.31), Vector2(0.135, 0.43)]), 0, DRUM_Y, -DRUM_Z, wood, MB.WOOD, 16, Vector3(PI * 0.5, 0, 0), 0.1)
	for s: float in [-1.0, 1.0]:
		b.cyl(0.132, 0.132, 0.006, 0, DRUM_Y, s * (DRUM_Z + 0.001) - 0.003, Color(0.95, 0.88, 0.72), MB.PEEL, 18, Vector3(PI * 0.5, 0, 0))
		b.cyl(0.05, 0.05, 0.004, 0, DRUM_Y, s * (DRUM_Z + 0.005) - 0.002, Color(0.74, 0.58, 0.4), MB.PEEL, 12, Vector3(PI * 0.5, 0, 0))
		b.torus(0.142, 0.011, 0, DRUM_Y, s * (DRUM_Z - 0.03), Color(0.8, 0.66, 0.4), MB.ROPE, 18, 5, Vector3(PI * 0.5, 0, 0))
		for k in 10:
			var a := TAU * k / 10.0
			_rod(b, Vector3(cos(a) * 0.15, DRUM_Y + sin(a) * 0.15, s * (DRUM_Z - 0.075)), Vector3(cos(a) * 0.152, DRUM_Y + sin(a) * 0.152, s * (DRUM_Z - 0.02)), 0.007, TIMBER.lightened(0.15), MB.WOOD, 5)
		for x: float in [-1.0, 1.0]:   # crossed legs under each end
			_rod(b, Vector3(x * 0.2, 0, s * 0.12), Vector3(-x * 0.13, DRUM_Y - 0.04, s * 0.12), 0.016, TIMBER, MB.WOOD, 7)
	_rod(b, Vector3(0, 0.12, -0.16), Vector3(0, 0.12, 0.16), 0.012, TIMBER, MB.WOOD, 6)
