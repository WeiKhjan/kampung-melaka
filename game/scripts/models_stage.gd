class_name ModelsStage
extends RefCounted
## Props for the festival stage that the festival kit (models_fest.gd) does not have: the dragon boat, the Ponggal
## hearth, rice dumplings, mooncakes, the Hungry Ghost table and puppet booth, the kampung's own bunting, litters for
## communities that do not use the Malay bier, new grave markers. Metres = tiles; y = 0 is the ground, front +z.
## Nothing here shows a deity, scripture or readable writing.

const RED := Color(0.84, 0.13, 0.1)
const GOLD := Color(0.95, 0.75, 0.22)
const TIMBER := Color(0.46, 0.31, 0.19)
const LEAF := Color(0.3, 0.55, 0.22)
const WHITE := Color(0.96, 0.94, 0.88)
const CLAY := Color(0.7, 0.38, 0.24)
const BAMBOO := Color(0.74, 0.68, 0.36)
const FIVE := [Color(0.98, 0.8, 0.18), Color(0.84, 0.13, 0.1), Color(0.99, 0.55, 0.1), Color(0.14, 0.13, 0.16), Color(0.55, 0.16, 0.12)]   # one colour for each community

static var _cache := {}

static func mesh(id: String) -> ArrayMesh:
	if not _cache.has(id):
		var b := MB.new()
		var p := id.split(":")
		if p.size() > 1:
			Callable(ModelsStage, p[0]).call(b, int(p[1]))
		else:
			Callable(ModelsStage, id).call(b)
		_cache[id] = b.build()
	return _cache[id]

## Decorations by festival key: the kit's six, and the two made here ("founding", "lantern").
static func decor_mesh(kind: String, w: float, d: float) -> ArrayMesh:
	if kind in ModelsFest.FESTS:
		return ModelsFest.decor_mesh(kind, w, d)
	var key := "decor:%s:%s:%s" % [kind, w, d]
	if not _cache.has(key):
		var b := MB.new()
		if kind == "founding":
			_d_founding(b, w, d)
		else:
			_d_lantern(b, w, d)
		_cache[key] = b.build()
	return _cache[key]

static func _v(a: Array) -> PackedVector3Array:
	return PackedVector3Array(a)

static func _rod(b: MB, a: Vector3, c: Vector3, r: float, col: Color, mat := MB.COL, seg := 5, r1 := -1.0) -> void:
	b.tube(_v([a, c]), r, col, mat, seg, r1)

## Bunting in the colours of the five communities between two poles, with a pennant at each corner.
static func _d_founding(b: MB, w: float, d: float) -> void:
	var z := d + 0.02
	var p0 := Vector3(0.05, 1.02, z)
	var p1 := Vector3(w - 0.05, 1.02, z)
	for p: Vector3 in [p0, p1]:
		ModelsFest._pole(b, p.x, p.z, 1.28, 0.016)
	b.sway = 0.3
	var ln := ModelsFest._swag(p0, p1, 0.13, 6)
	b.tube(ln, 0.006, WHITE, MB.COL, 3, -1.0, 0.2, false)
	var n := int(round(w / 0.17))
	for k in n:
		var t := (k + 0.5) / n
		var q := p0.lerp(p1, t) - Vector3(0, 0.52 * t * (1.0 - t), 0)
		Models._w_poly(b, _v([q + Vector3(-0.08, 0, 0), q + Vector3(0.08, 0, 0), q + Vector3(0, -0.19, 0)]), FIVE[k % 5], MB.LEAF, Vector3(0, 0, 1))
	b.sway = 0.6
	for k in 2:
		var p := p0 if k == 0 else p1
		Models._w_poly(b, _v([p + Vector3(0, 0.26, 0), p + Vector3(0, 0.02, 0), p + Vector3(0.32, 0.1, -0.2)]), GOLD if k == 0 else RED, MB.LEAF, Vector3(1, 0.2, 1))
	b.sway = 0.0
	for x: float in [0.18, 0.42, w - 0.42, w - 0.18]:
		ModelsFest._stake_lamp(b, x, z + 0.06, 0.26)

## Paper lanterns of many colours on a line, for Mid-Autumn and Chap Goh Mei.
static func _d_lantern(b: MB, w: float, d: float) -> void:
	var z := d + 0.03
	var p0 := Vector3(0.05, 1.04, z)
	var p1 := Vector3(w - 0.05, 1.04, z)
	for p: Vector3 in [p0, p1]:
		ModelsFest._pole(b, p.x, p.z, 1.07, 0.016, RED.darkened(0.25))
	b.sway = 0.2
	b.tube(ModelsFest._swag(p0, p1, 0.1, 6), 0.006, WHITE, MB.COL, 3, -1.0, 0.2, false)
	var n := maxi(4, int(round(w / 0.42)))
	for k in n:
		var t := (k + 0.5) / n
		var q := p0.lerp(p1, t) - Vector3(0, 0.4 * t * (1.0 - t), 0)
		ModelsFest._lantern(b, q.x, q.y, q.z, 0.95, [Color(0.66, 0.07, 0.03), Color(0.7, 0.4, 0.06), Color(0.12, 0.42, 0.2), Color(0.55, 0.1, 0.3)][k % 4], 6)
	b.sway = 0.0

## Dragon boat, 2.7 long on z, bow at +z; the thwarts are at y 0.1. The waterline is y = 0.
static func dragon_boat(b: MB, v := 0) -> void:
	var hull: Color = [Color(0.82, 0.14, 0.1), Color(0.14, 0.42, 0.62), Color(0.16, 0.5, 0.26)][v % 3]
	var rows := []
	for k in 13:
		var t := k / 12.0
		var z := lerpf(-1.25, 1.25, t)
		var w := 0.23 * pow(maxf(0.0, 1.0 - pow(absf(t * 2.0 - 1.0), 3.2)), 0.75) + 0.02
		var up := 0.1 * pow(absf(t * 2.0 - 1.0), 3.0)
		rows.append(_v([Vector3(-w, 0.13 + up, z), Vector3(-w * 0.8, 0.0 + up, z), Vector3(0, -0.08 + up * 1.2, z), Vector3(w * 0.8, 0.0 + up, z), Vector3(w, 0.13 + up, z)]))
	Models._w_skin(b, rows, [hull], MB.GLAZE, Vector3(0, 0.5, -1.0), Vector3(0, 0.5, 1.0))
	for s: float in [-1.0, 1.0]:   # gunwale and a row of scales
		var rail := PackedVector3Array()
		for r: PackedVector3Array in rows:
			rail.append(r[4 if s > 0.0 else 0])
		b.tube(rail, 0.013, GOLD, MB.GOLD, 5)
		for k in 15:
			var r: PackedVector3Array = rows[1 + int(k * 10 / 14.0)]
			var z := lerpf(-1.0, 1.0, k / 14.0)
			b.sph(0.034, s * absf(r[4].x) * 0.96, 0.065, z, [GOLD, WHITE][k % 2], MB.LIMEWASH, Vector3(0.35, 1, 1), 6, 4)
	b.box(0.4, 0.012, 1.9, 0, 0.0, 0, Color(0.55, 0.38, 0.22), MB.WOOD)
	for k in 5:
		b.box(0.4, 0.02, 0.075, 0, 0.085, -0.62 + k * 0.31, Color(0.62, 0.44, 0.26), MB.WOOD)
	# head
	b.tube(_v([Vector3(0, 0.12, 1.16), Vector3(0, 0.26, 1.32), Vector3(0, 0.42, 1.36)]), 0.05, hull, MB.GLAZE, 8, 0.06)
	b.sph(0.1, 0, 0.47, 1.42, hull, MB.GLAZE, Vector3(0.85, 0.75, 1.25), 9, 6)
	b.box(0.1, 0.02, 0.12, 0, 0.395, 1.5, Color(0.98, 0.55, 0.4), MB.COL)
	for s: float in [-1.0, 1.0]:
		b.sph(0.03, s * 0.055, 0.53, 1.44, Color.WHITE, MB.GLAZE, Vector3.ONE, 7, 5)
		b.sph(0.014, s * 0.066, 0.535, 1.465, Color(0.08, 0.06, 0.08), MB.GLAZE, Vector3.ONE, 5, 4)
		b.tube(_v([Vector3(s * 0.04, 0.54, 1.36), Vector3(s * 0.07, 0.64, 1.3), Vector3(s * 0.05, 0.7, 1.22)]), 0.014, GOLD, MB.GOLD, 5, 0.004)
		b.tube(_v([Vector3(s * 0.05, 0.45, 1.53), Vector3(s * 0.12, 0.42, 1.6), Vector3(s * 0.14, 0.34, 1.62)]), 0.006, GOLD, MB.GOLD, 4, 0.002)
		for k in 3:
			b.sph(0.035, s * 0.07, 0.38 + k * 0.06, 1.3 - k * 0.02, WHITE if k % 2 else GOLD, MB.CLOTH, Vector3(0.5, 1, 1), 6, 4)
	# tail
	b.tube(_v([Vector3(0, 0.12, -1.16), Vector3(0, 0.27, -1.3), Vector3(0, 0.46, -1.3), Vector3(0, 0.56, -1.2)]), 0.045, hull, MB.GLAZE, 7, 0.014)
	b.sph(0.05, 0, 0.57, -1.18, GOLD, MB.CLOTH, Vector3(0.5, 1.2, 1), 6, 4)
	# drum in the bow
	b.cyl(0.075, 0.06, 0.1, 0, 0.1, 0.86, RED, MB.WOOD, 11)
	b.cyl(0.073, 0.073, 0.006, 0, 0.2, 0.86, Color(0.95, 0.88, 0.72), MB.LEATHER, 11)

## Short paddle: grip at the origin, blade below.
static func boat_paddle(b: MB) -> void:
	_rod(b, Vector3(0, 0.16, 0), Vector3(0, -0.16, 0), 0.009, Color(0.72, 0.52, 0.3), MB.WOOD, 6)
	b.box(0.06, 0.13, 0.012, 0, -0.29, 0, Color(0.8, 0.6, 0.34), MB.WOOD, Vector3.ZERO, 0.1)

## Ponggal: a clay pot boiling over on three bricks between sugar cane, on a kolam. 0.9 across.
static func ponggal(b: MB) -> void:
	ModelsFest.kolam_at(b, 0, 0.012, 0, 0.44)
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		b.box(0.08, 0.075, 0.06, cos(a) * 0.1, 0.0, sin(a) * 0.1, Color(0.72, 0.32, 0.2), MB.BRICK, Vector3(0, -a, 0))
		_rod(b, Vector3(cos(a) * 0.17, 0.012, sin(a) * 0.17), Vector3(cos(a) * 0.03, 0.03, sin(a) * 0.03), 0.013, TIMBER, MB.WOOD, 5)
		_rod(b, Vector3(cos(a + 1.0) * 0.4, 0, sin(a + 1.0) * 0.4), Vector3(0.02, 1.05, 0), 0.018, Color(0.5, 0.35, 0.42) if k % 2 else Color(0.55, 0.6, 0.3), MB.BAMBOO, 6, 0.012)
	Models._w_flame(b, 0, 0.02, 0, 0.9)
	b.smoke(0, 0.29, 0, Smoke.STEAM, 1.1)
	b.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.115, 0.045), Vector2(0.122, 0.1), Vector2(0.075, 0.155), Vector2(0.09, 0.18)]), 0, 0.075, 0, CLAY, MB.CLAY, 13)
	b.torus(0.08, 0.012, 0, 0.225, 0, Color(0.96, 0.75, 0.12), MB.COL, 12, 4)   # turmeric tied round its neck
	b.sph(0.092, 0, 0.255, 0, Color(1.0, 0.98, 0.92), MB.COL, Vector3(1, 0.6, 1), 11, 6, 0.18, 4)   # the milk rises...
	for k in 6:   # ...and runs down the sides
		var a := k * 1.1
		b.tube(_v([Vector3(cos(a) * 0.08, 0.262, sin(a) * 0.08), Vector3(cos(a) * 0.112, 0.21, sin(a) * 0.112), Vector3(cos(a) * 0.125, 0.14 + 0.02 * (k % 3), sin(a) * 0.125)]), 0.013, Color(1.0, 0.98, 0.93), MB.COL, 5, 0.016)
	for k in 5:
		b.frond(0.3, 0.05, 0.5, 0.02, 1.02, 0, TAU * k / 5.0, 0.7, LEAF, Color(0.6, 0.74, 0.3), true, 0.3)
	ModelsFest._diya(b, 0.3, 0.014, 0.26, 1.2)
	ModelsFest._diya(b, -0.3, 0.014, 0.26, 1.2)

## Garland and a blanket for the buffalo at Ponggal; laid over Chars' "kerbau" (its own origin).
static func cattle_dress(b: MB) -> void:
	b.box(0.26, 0.02, 0.22, 0, 0.4, -0.02, Color(0.9, 0.2, 0.36), MB.SONGKET)
	for s: float in [-1.0, 1.0]:
		b.box(0.02, 0.13, 0.22, s * 0.13, 0.285, -0.02, Color(0.98, 0.76, 0.12), MB.SONGKET)
	var pts := []
	for k in 15:
		var a := TAU * k / 14.0
		pts.append(Vector3(cos(a) * 0.115, 0.28 + sin(a) * 0.13, 0.17))
	ModelsFest._beads(b, _v(pts), 0.026, [Color(1.0, 0.6, 0.05), Color(1.0, 0.85, 0.15), WHITE])

static func _table(b: MB, w: float, d: float, h: float, cloth: Color) -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.box(0.028, h, 0.028, sx * (w * 0.5 - 0.03), 0, sz * (d * 0.5 - 0.03), Color(0.4, 0.14, 0.09), MB.WOOD)
	b.box(w, 0.024, d, 0, h, 0, Color(0.48, 0.17, 0.1), MB.WOOD)
	b.box(w * 0.94, 0.008, d * 0.9, 0, h + 0.022, 0, cloth, MB.CLOTH)

## Rice dumplings for Duanwu: leaf-wrapped pyramids heaped on a low table, some hanging from a rack.
static func bakchang(b: MB) -> void:
	_table(b, 0.72, 0.42, 0.13, Color(0.86, 0.74, 0.46))
	for k in 9:
		var x := -0.2 + (k % 3) * 0.1 + (0.05 if k > 5 else 0.0)
		var z := -0.09 + (k / 3 % 2) * 0.1 + (0.05 if k > 5 else 0.0)
		_dumpling(b, x, 0.158 + (0.055 if k > 5 else 0.0), z, k)
	_rod(b, Vector3(0.12, 0.15, -0.12), Vector3(0.12, 0.62, -0.12), 0.012, BAMBOO, MB.BAMBOO)
	_rod(b, Vector3(0.36, 0.15, -0.12), Vector3(0.36, 0.62, -0.12), 0.012, BAMBOO, MB.BAMBOO)
	_rod(b, Vector3(0.09, 0.6, -0.12), Vector3(0.39, 0.6, -0.12), 0.012, BAMBOO, MB.BAMBOO)
	for k in 6:
		var x := 0.14 + (k % 3) * 0.1
		var y := 0.42 - (k / 3) * 0.12
		_rod(b, Vector3(x, 0.6, -0.12), Vector3(x, y + 0.06, -0.12), 0.003, WHITE, MB.COL, 3)
		_dumpling(b, x, y, -0.12, k)
	ModelsFest._bowl(b, 0.2, 0.158, 0.06, 0.045, Color(0.3, 0.45, 0.72), MB.GLAZE, Color(0.62, 0.3, 0.1))

static func _dumpling(b: MB, x: float, y: float, z: float, k: int) -> void:
	b.cyl(0.0, 0.05, 0.07, x, y, z, Color(0.42, 0.52, 0.2).lerp(Color(0.6, 0.6, 0.28), (k % 3) * 0.4), MB.LEAF, 4, Vector3(0, k * 0.9, 0))
	b.box(0.066, 0.006, 0.066, x, y + 0.02, z, Color(0.95, 0.9, 0.75), MB.COL, Vector3(0, k * 0.9 + PI * 0.25, 0))

## Mid-Autumn table: moon cakes, a pomelo, tea, a rabbit lantern.
static func mooncake(b: MB) -> void:
	_table(b, 0.72, 0.42, 0.13, Color(0.72, 0.16, 0.14))
	for k in 7:
		var a := TAU * k / 6.0
		var p := Vector3(-0.16 + (cos(a) * 0.058 if k < 6 else 0.0), 0.165 + (0.028 if k == 6 else 0.0), sin(a) * 0.058 if k < 6 else 0.0)
		b.cyl(0.03, 0.03, 0.028, p.x, p.y, p.z, Color(0.82, 0.5, 0.2), MB.GLAZE, 10)
		b.cyl(0.018, 0.02, 0.006, p.x, p.y + 0.027, p.z, Color(0.68, 0.36, 0.12), MB.COL, 8)
	ModelsFest._dish(b, -0.16, 0.154, 0, 0.1, Color(0.94, 0.95, 0.96), MB.GLAZE)
	b.sph(0.062, 0.05, 0.215, -0.07, Color(0.72, 0.78, 0.3), MB.PEEL, Vector3(1, 1.08, 1), 11, 7)
	b.sph(0.014, 0.05, 0.285, -0.07, LEAF, MB.LEAF, Vector3(1.6, 0.4, 1), 5, 3)
	b.lathe(PackedVector2Array([Vector2(0.03, 0), Vector2(0.048, 0.02), Vector2(0.044, 0.05), Vector2(0.018, 0.062)]), 0.14, 0.156, 0.08, Color(0.5, 0.26, 0.16), MB.GLAZE, 9)
	for k in 3:
		ModelsFest._cup(b, 0.22 + (k % 2) * 0.05, 0.156, 0.02 + k * 0.05, 0.019, Color(0.94, 0.95, 0.96), MB.GLAZE, Color(0.7, 0.48, 0.18))
	b.sph(0.055, 0.25, 0.225, -0.1, Color(0.78, 0.6, 0.36), MB.GLOW, Vector3(1.25, 1, 1), 9, 6)   # the rabbit
	b.sph(0.034, 0.31, 0.265, -0.1, Color(0.78, 0.62, 0.4), MB.GLOW, Vector3.ONE, 7, 5)
	for s: float in [-1.0, 1.0]:
		b.sph(0.012, 0.305, 0.315, -0.1 + s * 0.016, Color(0.9, 0.55, 0.5), MB.PEEL, Vector3(0.7, 2.6, 0.6), 5, 4)

## Winter solstice: a big bowl of coloured rice balls in ginger syrup, small bowls, a tray of dough.
static func tangyuan(b: MB) -> void:
	_table(b, 0.72, 0.42, 0.13, Color(0.86, 0.3, 0.2))
	b.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.105, 0.045), Vector2(0.12, 0.085)]), -0.1, 0.156, 0, Color(0.3, 0.45, 0.72), MB.GLAZE, 13)
	ModelsFest._disc(b, -0.1, 0.232, 0, 0.105, Color(0.9, 0.66, 0.3), MB.GLAZE, 12)
	for k in 14:
		var a := k * 2.4
		var r := 0.024 * sqrt(float(k))
		b.sph(0.019, -0.1 + cos(a) * r, 0.236, sin(a) * r, [Color(1.0, 0.98, 0.95), Color(0.98, 0.5, 0.56)][k % 2], MB.GLAZE, Vector3.ONE, 7, 5)
	for k in 4:
		var q := Vector2(0.1 + (k % 2) * 0.13, -0.1 + (k / 2) * 0.19)
		ModelsFest._bowl(b, q.x, 0.156, q.y, 0.045, Color(0.94, 0.95, 0.96), MB.GLAZE, Color(0.92, 0.7, 0.36))
		for n in 3:
			b.sph(0.014, q.x + cos(n * 2.1) * 0.018, 0.194, q.y + sin(n * 2.1) * 0.018, [Color(1.0, 0.98, 0.95), Color(0.98, 0.5, 0.56)][n % 2], MB.GLAZE, Vector3.ONE, 6, 4)

## Hungry Ghost offerings by the roadside: food in rows, joss sticks, candles, folded paper. No tablet, no figure.
static func ghost_table(b: MB) -> void:
	_table(b, 0.86, 0.4, 0.2, Color(0.95, 0.72, 0.2))
	b.box(0.82, 0.13, 0.008, 0, 0.085, 0.2, Color(0.86, 0.16, 0.12), MB.SONGKET)
	for k in 5:
		var x := -0.32 + k * 0.16
		ModelsFest._bowl(b, x, 0.226, 0.08, 0.045, Color(0.94, 0.95, 0.96), MB.GLAZE, [Color(0.98, 0.96, 0.9), Color(0.5, 0.7, 0.25), Color(0.9, 0.5, 0.2), Color(0.98, 0.96, 0.9), Color(0.7, 0.35, 0.2)][k], 0.5)
	for s: float in [-1.0, 1.0]:
		ModelsFest._pyramid(b, s * 0.26, 0.226, -0.06, 0.03, Color(1.0, 0.55, 0.1))
		b.cyl(0.016, 0.018, 0.13, s * 0.13, 0.226, -0.08, RED, MB.COL, 7)
		ModelsFest._flame(b, s * 0.13, 0.356, -0.08, 0.9)
	b.lathe(PackedVector2Array([Vector2(0.04, 0), Vector2(0.06, 0.03), Vector2(0.052, 0.055)]), 0, 0.226, -0.08, Color(0.62, 0.46, 0.22), MB.GOLD, 10)
	for k in 5:
		var tip := Vector3((k - 2) * 0.018, 0.42, -0.08)
		_rod(b, Vector3((k - 2) * 0.008, 0.27, -0.08), tip, 0.0036, Color(0.6, 0.16, 0.1), MB.COL, 3)
		b.sph(0.0055, tip.x, tip.y, tip.z, Color(1.0, 0.35, 0.08), MB.FIRE, Vector3.ONE, 4, 2)
	b.smoke(0, 0.42, -0.08, Smoke.INCENSE, 0.55, 0.85)
	for k in 6:
		b.box(0.09, 0.012, 0.06, 0.5 + 0.01 * (k % 2), k * 0.012, 0.12, [Color(0.95, 0.86, 0.6), Color(0.9, 0.72, 0.3)][k % 2], MB.COL, Vector3(0, 0.15 * k, 0))

## Glove-puppet booth (po te hi) for the Hungry Ghost nights: a gilt frame on trestles with a curtain. 1.5 x 0.8.
static func puppet_booth(b: MB) -> void:
	for x: float in [-0.66, 0.66]:
		for z: float in [-0.32, 0.32]:
			b.box(0.045, 1.46, 0.045, x, 0, z, Color(0.5, 0.12, 0.08), MB.WOOD)
	b.box(1.4, 0.05, 0.72, 0, 0.5, 0, Color(0.55, 0.36, 0.2), MB.WOOD)
	b.box(1.36, 0.46, 0.02, 0, 0.03, 0.33, RED, MB.SONGKET)
	for k in 7:
		Models._w_poly(b, _v([Vector3(-0.6 + k * 0.2 - 0.1, 0.5, 0.345), Vector3(-0.6 + k * 0.2 + 0.1, 0.5, 0.345), Vector3(-0.6 + k * 0.2, 0.38, 0.345)]), [GOLD, Color(0.16, 0.5, 0.4)][k % 2], MB.CLOTH, Vector3(0, 0, 1))
	b.box(1.36, 0.8, 0.02, 0, 0.55, -0.32, Color(0.2, 0.32, 0.52), MB.SONGKET)
	for s: float in [-1.0, 1.0]:   # carved wings and the drawn curtain
		b.box(0.26, 0.62, 0.035, s * 0.52, 0.55, 0.3, GOLD, MB.CARVE)
		b.box(0.2, 0.54, 0.02, s * 0.36, 0.6, 0.24, Color(0.72, 0.1, 0.16), MB.SONGKET)
		ModelsFest._lantern(b, s * 0.74, 1.3, 0.36, 1.1, Color(0.66, 0.07, 0.03), 7)
	b.box(1.36, 0.15, 0.04, 0, 1.17, 0.3, GOLD, MB.CARVE)
	b.box(0.5, 0.02, 0.4, 0, 1.12, 0.0, Color(0.8, 0.45, 0.14), MB.GLOW)   # the lamp that lights the stage
	b.roof(1.62, 0.3, 0.98, 0, 1.44, 0, Color(0.24, 0.48, 0.38), false, 0.35, 0.1, 0.05, 0.04, MB.TILE)
	for k in 3:   # three little actors, held from below
		var x := -0.22 + k * 0.22
		var c: Color = [Color(0.9, 0.3, 0.5), Color(0.2, 0.5, 0.78), Color(0.95, 0.75, 0.2)][k]
		b.cyl(0.02, 0.06, 0.15, x, 0.55, 0.14, c, MB.SONGKET, 7)
		b.sph(0.032, x, 0.725, 0.14, Color(0.98, 0.84, 0.7), MB.COL, Vector3.ONE, 8, 6)
		b.sph(0.03, x, 0.752, 0.135, Color(0.12, 0.1, 0.12), MB.COL, Vector3(1.1, 0.7, 1.1), 7, 4)
		_rod(b, Vector3(x - 0.075, 0.655, 0.16), Vector3(x + 0.075, 0.665, 0.16), 0.014, c, MB.CLOTH, 5)

## Parcels of meat in leaf for Hari Raya Haji, on a mat with a balance basket: already shared out, nothing of the slaughter.
static func meat_share(b: MB) -> void:
	ModelsBorneo._mat(b, 0, 0.002, 0, 1.0, 0.6, Color(0.82, 0.68, 0.42), Color(0.2, 0.46, 0.34))
	for k in 12:
		var x := -0.36 + (k % 4) * 0.16
		var z := -0.16 + (k / 4) * 0.16
		b.box(0.11, 0.05, 0.09, x, 0.012, z, Color(0.36, 0.56, 0.24), MB.LEAF, Vector3(0, 0.2 * (k % 3 - 1), 0), 0.2)
		b.box(0.115, 0.007, 0.016, x, 0.046, z, Color(0.86, 0.76, 0.5), MB.COL, Vector3(0, 0.2 * (k % 3 - 1), 0))
	b.lathe(PackedVector2Array([Vector2(0.09, 0), Vector2(0.13, 0.07), Vector2(0.135, 0.1)]), 0.36, 0.012, 0.0, Color(0.78, 0.62, 0.38), MB.WEAVE, 11)
	for k in 5:
		b.box(0.08, 0.04, 0.06, 0.36 + cos(k * 1.3) * 0.05, 0.1, sin(k * 1.3) * 0.05, Color(0.36, 0.56, 0.24), MB.LEAF, Vector3(0, k, 0.2), 0.2)

## Lemang: bamboo tubes of glutinous rice leaning over a bed of embers. 1.0 x 0.5.
static func lemang(b: MB) -> void:
	b.box(0.9, 0.02, 0.16, 0, 0, -0.02, Color(0.28, 0.2, 0.17), MB.COL)
	for k in 9:
		b.sph(0.03, -0.38 + k * 0.095, 0.02, -0.02 + 0.03 * sin(k * 2.0), Color(1.0, 0.36, 0.08), MB.FIRE, Vector3(1.2, 0.6, 1), 5, 3)
	for k in 3:
		Models._w_flame(b, -0.28 + k * 0.28, 0.015, -0.02, 0.6)
	for x: float in [-0.2, 0.18]:
		b.smoke(x, 0.06, -0.02, Smoke.HEARTH, 0.45, 0.7)
	for x: float in [-0.46, 0.46]:
		_rod(b, Vector3(x, 0, 0.1), Vector3(x, 0.34, 0.1), 0.014, TIMBER, MB.WOOD)
	_rod(b, Vector3(-0.5, 0.33, 0.1), Vector3(0.5, 0.33, 0.1), 0.014, TIMBER, MB.WOOD)
	for k in 7:
		var x := -0.36 + k * 0.12
		_rod(b, Vector3(x, 0.02, -0.1), Vector3(x + 0.01, 0.44, 0.15), 0.026, Color(0.5, 0.62, 0.26).lerp(Color(0.5, 0.36, 0.2), 0.25 * (k % 3)), MB.BAMBOO, 8)
		b.box(0.03, 0.05, 0.03, x + 0.01, 0.42, 0.14, Color(0.36, 0.56, 0.24), MB.LEAF)

## The long table of Founding Day: one mat, five communities' dishes side by side. 2.3 x 0.62.
static func long_feast(b: MB) -> void:
	ModelsBorneo._mat(b, 0, 0.002, 0, 2.3, 0.6, Color(0.86, 0.74, 0.48), Color(0.72, 0.18, 0.14))
	b.box(2.1, 0.006, 0.2, 0, 0.014, 0, Color(0.98, 0.8, 0.2), MB.SONGKET)
	for k in 5:
		var x := -0.88 + k * 0.44
		var c: Color = FIVE[k]
		b.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.03, 0.05), Vector2(0.12, 0.075), Vector2(0.13, 0.09)]), x, 0.016, 0, GOLD, MB.GOLD, 13)
		b.cyl(0.0, 0.1, 0.13, x, 0.095, 0, [Color(1.0, 0.85, 0.3), Color(0.98, 0.95, 0.88), Color(1.0, 0.7, 0.2), Color(0.98, 0.95, 0.88), Color(0.85, 0.55, 0.3)][k], MB.EARTH, 12)
		_rod(b, Vector3(x, 0.2, 0), Vector3(x, 0.33, 0), 0.004, BAMBOO, MB.BAMBOO, 3)
		Models._w_poly(b, _v([Vector3(x, 0.33, 0), Vector3(x, 0.26, 0), Vector3(x + 0.09, 0.3, -0.04)]), c, MB.LEAF, Vector3(1, 0, 1))
		for s: float in [-1.0, 1.0]:
			ModelsFest._leaf_plate(b, x - 0.09, 0.012, s * 0.2, 0.17, 0.075, 0.0)
			b.sph(0.03, x - 0.11, 0.024, s * 0.2, Color(1.0, 0.98, 0.92), MB.COL, Vector3(1.1, 0.6, 1), 7, 4)
			b.sph(0.016, x - 0.06, 0.024, s * 0.2, [Color(0.6, 0.26, 0.12), Color(0.86, 0.5, 0.16)][k % 2], MB.COL, Vector3.ONE, 5, 4)
			ModelsFest._bowl(b, x + 0.1, 0.012, s * 0.2, 0.036, [Color(0.94, 0.95, 0.96), CLAY][k % 2], MB.GLAZE, Color(0.86, 0.4, 0.14))

## Heaped stall for the harvest fair: a barrow of rice sheaves, fruit and gourds under a cloth awning. 1.0 x 0.7. v picks the goods.
static func stall(b: MB, v := 0) -> void:
	for x: float in [-0.46, 0.46]:
		for z: float in [-0.26, 0.26]:
			_rod(b, Vector3(x, 0, z), Vector3(x, 0.94 + (0.1 if z < 0.0 else 0.0), z), 0.015, BAMBOO, MB.BAMBOO)
	var c: Color = FIVE[v % 5]
	for k in 6:
		var x := -0.5 + (k + 0.5) / 6.0
		Models._w_poly(b, _v([Vector3(x - 0.084, 1.05, -0.34), Vector3(x + 0.084, 1.05, -0.34), Vector3(x + 0.084, 0.9, 0.4), Vector3(x - 0.084, 0.9, 0.4)]), c if k % 2 else WHITE, MB.CLOTH, Vector3.UP)
	b.box(0.96, 0.035, 0.54, 0, 0.24, 0, Color(0.6, 0.42, 0.25), MB.WOOD)
	for x: float in [-0.42, 0.42]:
		for z: float in [-0.22, 0.22]:
			b.box(0.035, 0.24, 0.035, x, 0, z, TIMBER, MB.WOOD)
	for k in 4:
		var x := -0.34 + k * 0.225
		b.lathe(PackedVector2Array([Vector2(0.06, 0), Vector2(0.09, 0.05), Vector2(0.095, 0.06)]), x, 0.275, 0.08, Color(0.8, 0.64, 0.4), MB.WEAVE, 10)
		var f: Color = [Color(0.9, 0.7, 0.24), Color(0.95, 0.45, 0.12), Color(0.55, 0.7, 0.22), Color(0.84, 0.16, 0.12), Color(0.55, 0.2, 0.4), Color(0.98, 0.84, 0.3)][(k + v) % 6]
		ModelsFest._pyramid(b, x, 0.325, 0.08, 0.028, f)
	ModelsFest._sheaf(b, -0.3, 0.48, -0.14, 0.9)
	ModelsFest._sheaf(b, 0.3, 0.48, -0.14, 0.9)
	b.sph(0.06, 0.0, 0.33, -0.12, Color(0.86, 0.6, 0.2), MB.PEEL, Vector3(1, 0.8, 1), 9, 5)
	b.sph(0.045, 0.1, 0.32, -0.14, Color(0.4, 0.58, 0.24), MB.PEEL, Vector3(1, 1.4, 1), 8, 5)

## Litters for the last journey. Origin as in ModelsFest.bier: the poles, at the bearers' shoulders; 1.5 long on z.
## 0 Chinese: a plain round-topped coffin under a white and blue pall. 1 Indian: an open bier deep in marigolds.
## 2 Borneo: a boat-shaped coffin under a woven cloth.
static func litter(b: MB, v := 0) -> void:
	for s: float in [-1.0, 1.0]:
		_rod(b, Vector3(s * 0.17, 0, -0.75), Vector3(s * 0.17, 0, 0.75), 0.017, TIMBER, MB.WOOD, 6)
	b.box(0.36, 0.03, 0.86, 0, 0.012, 0, Models.WM, MB.WOOD)
	match v:
		0:
			b.box(0.27, 0.13, 0.84, 0, 0.042, 0, Color(0.42, 0.22, 0.14), MB.WOOD)
			b.cyl(0.135, 0.135, 0.84, 0, 0.16, 0, Color(0.46, 0.25, 0.16), MB.WOOD, 14, Vector3(PI * 0.5, 0, 0))
			b.box(0.29, 0.14, 0.5, 0, 0.155, 0, Color(0.95, 0.94, 0.9), MB.CLOTH, Vector3.ZERO, 0.1)
			b.box(0.12, 0.012, 0.86, 0, 0.292, 0, Color(0.3, 0.42, 0.62), MB.CLOTH)
			for k in 5:
				Props._flower(b, Vector3(0, 0.31, -0.3 + k * 0.15), Vector3.UP, 0.04, WHITE if k % 2 else Color(0.98, 0.86, 0.3))
		1:
			b.box(0.34, 0.1, 0.86, 0, 0.04, 0, Color(0.98, 0.93, 0.82), MB.CLOTH, Vector3.ZERO, 0.1)
			for s: float in [-1.0, 1.0]:
				for k in 12:
					b.sph(0.036, s * 0.16, 0.14, -0.42 + k * 0.076, [Color(1.0, 0.58, 0.05), Color(1.0, 0.84, 0.15)][k % 2], MB.COL, Vector3.ONE, 5, 3)
			for k in 34:
				b.sph(0.034, cos(k * 2.4) * 0.11, 0.165 + 0.02 * (k % 3), -0.36 + k * 0.022, [Color(1.0, 0.58, 0.05), Color(0.99, 0.97, 0.92), Color(0.9, 0.2, 0.3)][k % 3], MB.COL, Vector3(1, 0.7, 1), 5, 3)
		_:
			var rows := []
			for k in 7:
				var z := lerpf(-0.48, 0.48, k / 6.0)
				var w := 0.17 * sqrt(maxf(0.02, 1.0 - pow(absf(k / 3.0 - 1.0), 3.0)))
				rows.append(_v([Vector3(-w, 0.16, z), Vector3(-w * 0.7, 0.05, z), Vector3(0, 0.03, z), Vector3(w * 0.7, 0.05, z), Vector3(w, 0.16, z), Vector3(0, 0.25, z), Vector3(-w, 0.16, z)]))
			Models._w_skin(b, rows, [Color(0.4, 0.25, 0.15)], MB.WOOD, Vector3(0, 0.12, -1), Vector3(0, 0.12, 1))
			b.box(0.31, 0.09, 0.44, 0, 0.17, 0, Color(0.55, 0.14, 0.1), MB.SONGKET, Vector3.ZERO, 0.1)
			for e: float in [-1.0, 1.0]:
				b.tube(_v([Vector3(0, 0.14, e * 0.46), Vector3(0, 0.22, e * 0.56), Vector3(0, 0.31, e * 0.53), Vector3(0, 0.3, e * 0.47)]), 0.022, Color(0.4, 0.25, 0.15), MB.WOOD, 6, 0.01)

## A new grave. 0 Muslim (low earth, a pair of markers, petals), 1 Chinese (small mound and plain tablet),
## 2 Indian (a little lamp niche by the river: the ashes went to the water), 3 Kadazan (jar under a small roof), 4 Iban (post hut).
static func grave(b: MB, v := 0) -> void:
	match v:
		0: ModelsTown._makam(b, 0, 0.0, 0, 0, WHITE)
		1:
			b.sph(0.2, 0, 0.0, -0.1, Color(0.46, 0.62, 0.32), MB.TURF, Vector3(1, 0.6, 1.2), 11, 6)
			b.box(0.2, 0.035, 0.1, 0, 0, 0.14, Color(0.72, 0.7, 0.66), MB.STONE)
			b.box(0.13, 0.2, 0.035, 0, 0.035, 0.13, Color(0.8, 0.78, 0.73), MB.STONE)
			b.cyl(0.065, 0.065, 0.035, 0, 0.235, 0.112, Color(0.8, 0.78, 0.73), MB.STONE, 12, Vector3(PI * 0.5, 0, 0))
			b.box(0.09, 0.13, 0.006, 0, 0.06, 0.149, RED.darkened(0.1), MB.COL)
			for s: float in [-1.0, 1.0]:
				Props._flower(b, Vector3(s * 0.12, 0.06, 0.17), Vector3(0, 1, 0.4).normalized(), 0.03, Color(0.98, 0.86, 0.3))
		2:
			b.box(0.2, 0.12, 0.2, 0, 0, 0, Color(0.8, 0.76, 0.68), MB.STONE)
			b.box(0.24, 0.025, 0.24, 0, 0.12, 0, Color(0.88, 0.84, 0.76), MB.STONE)
			ModelsFest._diya(b, 0, 0.145, 0, 1.6)
			for k in 8:
				var a := TAU * k / 8.0
				b.sph(0.02, cos(a) * 0.1, 0.152, sin(a) * 0.1, [Color(1.0, 0.58, 0.05), Color(1.0, 0.84, 0.15)][k % 2], MB.COL, Vector3(1, 0.7, 1), 5, 3)
		3:
			b.lathe(PackedVector2Array([Vector2(0.07, 0), Vector2(0.13, 0.12), Vector2(0.12, 0.22), Vector2(0.07, 0.28), Vector2(0.085, 0.3)]), 0, 0.02, 0, Color(0.42, 0.26, 0.16), MB.GLAZE, 13)
			b.cyl(0.0, 0.1, 0.05, 0, 0.31, 0, Color(0.5, 0.34, 0.2), MB.WOOD, 11)
			_hut(b)
		_:
			b.box(0.2, 0.05, 0.5, 0, 0, 0, Color(0.5, 0.38, 0.26), MB.EARTH)
			b.box(0.16, 0.02, 0.4, 0, 0.05, 0, Color(0.55, 0.14, 0.1), MB.SONGKET)
			b.lathe(PackedVector2Array([Vector2(0.03, 0), Vector2(0.055, 0.05), Vector2(0.03, 0.1)]), 0, 0.06, 0.2, Color(0.42, 0.26, 0.16), MB.GLAZE, 9)
			_hut(b)

static func _hut(b: MB) -> void:
	for x: float in [-0.18, 0.18]:
		for z: float in [-0.24, 0.24]:
			_rod(b, Vector3(x, 0, z), Vector3(x, 0.44, z), 0.014, TIMBER, MB.WOOD)
	b.roof(0.46, 0.16, 0.64, 0, 0.43, 0, Color(0.68, 0.54, 0.32), true, 0.2, 0.05, 0.02, 0.03, MB.THATCH)

## Banner carried upright in processions: grip at the origin, cloth above. v: 0..4 one of the five colours, 5 green and gold.
static func banner(b: MB, v := 5) -> void:
	var c: Color = FIVE[v] if v < 5 else Color(0.12, 0.45, 0.28)
	_rod(b, Vector3(0, -0.18, 0), Vector3(0, 0.86, 0), 0.01, BAMBOO, MB.BAMBOO)
	_rod(b, Vector3(-0.12, 0.83, 0), Vector3(0.12, 0.83, 0), 0.008, BAMBOO, MB.BAMBOO)
	b.sway = 0.25
	for s: float in [-1.0, 1.0]:
		Models._w_poly(b, _v([Vector3(-0.115, 0.83, s * 0.004), Vector3(0.115, 0.83, s * 0.004), Vector3(0.115, 0.42, s * 0.004), Vector3(0, 0.35, s * 0.004), Vector3(-0.115, 0.42, s * 0.004)]), c, MB.SONGKET, Vector3(0, 0, s))
		for k in 3:
			ModelsBorneo._dia(b, 0, 0.74 - k * 0.12, s * 0.008, 0.09, 0.09, GOLD if v != 0 else RED)
	b.sway = 0.0
	b.sph(0.022, 0, 0.88, 0, GOLD, MB.GOLD, Vector3(1, 1.4, 1), 7, 5)

## Bunga manggar on a carrying pole: grip at the origin.
static func manggar(b: MB, v := 0) -> void:
	var old := b.base
	b.base = Transform3D(Basis.IDENTITY, Vector3(0, -0.16, 0))
	ModelsFest._manggar(b, 0, 0, 0.95, [Color(1.0, 0.8, 0.1), Color(0.98, 0.45, 0.6)][v % 2], [RED, WHITE][v % 2], 10, 0.26)
	b.base = old

## Barrel drum slung at the waist, its axis across the body; for Indian and Kadazan bands.
static func barrel_drum(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.05, -0.13), Vector2(0.075, 0.0), Vector2(0.055, 0.13)]), 0, -0.02, 0.09, Color(0.6, 0.3, 0.16), MB.WOOD, 11, Vector3(0, 0, PI * 0.5))
	for s: float in [-1.0, 1.0]:
		b.cyl(0.054, 0.054, 0.008, s * 0.132, -0.02, 0.09, Color(0.95, 0.88, 0.72), MB.LEATHER, 11, Vector3(0, 0, PI * 0.5))
		b.torus(0.055, 0.007, s * 0.125, -0.02, 0.09, GOLD, MB.GOLD, 11, 4, Vector3(0, 0, PI * 0.5))
	b.tube(_v([Vector3(0.11, 0.02, 0.08), Vector3(0.05, 0.13, 0.03), Vector3(-0.04, 0.16, -0.02)]), 0.007, RED, MB.CLOTH, 4)

## Husked coconut for breaking on a stone. held at its centre.
static func coconut(b: MB) -> void:
	b.sph(0.045, 0, 0, 0, Color(0.45, 0.3, 0.18), MB.THATCH, Vector3(1, 1.1, 1), 9, 6)

static func coconut_stone(b: MB) -> void:
	b.sph(0.13, 0, 0.02, 0, Color(0.6, 0.58, 0.54), MB.STONE, Vector3(1.2, 0.5, 1), 9, 5, 0.2, 3)
	for k in 6:
		var a := k * 1.15
		b.sph(0.036, cos(a) * 0.2, 0.02, sin(a) * 0.17, Color(0.98, 0.97, 0.93) if k % 2 else Color(0.45, 0.3, 0.18), MB.PEEL, Vector3(1, 0.6, 1), 7, 4)

## Mandarin orange for Chap Goh Mei.
static func mandarin(b: MB) -> void:
	b.sph(0.03, 0, 0, 0, Color(1.0, 0.5, 0.06), MB.PEEL, Vector3(1, 0.85, 1), 8, 6)
	b.sph(0.01, 0, 0.026, 0, LEAF, MB.LEAF, Vector3(1.8, 0.4, 1), 5, 3)

## Leaf boat with a flower and a flame, set on the water after a cremation.
static func leaf_lamp(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.02, 0), Vector2(0.075, 0.015), Vector2(0.09, 0.035)]), 0, 0, 0, LEAF, MB.LEAF, 9)
	ModelsFest._diya(b, 0, 0.014, 0, 1.1)
	for k in 5:
		b.sph(0.017, cos(k * 1.26) * 0.055, 0.03, sin(k * 1.26) * 0.055, [Color(1.0, 0.58, 0.05), WHITE][k % 2], MB.COL, Vector3(1, 0.7, 1), 5, 3)

## Two gongs to sit on: the seat of an Iban or Kadazan couple, with a cloth behind.
static func gong_seat(b: MB) -> void:
	ModelsBorneo._mat(b, 0, 0.002, 0.05, 1.2, 0.72, Color(0.78, 0.58, 0.3), RED)
	for s: float in [-1.0, 1.0]:
		b.lathe(PackedVector2Array([Vector2(0.15, 0), Vector2(0.155, 0.08), Vector2(0.13, 0.1), Vector2(0.05, 0.1), Vector2(0.035, 0.128), Vector2(0.0, 0.13)]), s * 0.2, 0.01, 0, Color(0.86, 0.62, 0.24), MB.GOLD, 16)
	for q: float in [-0.44, 0.44]:
		ModelsFest._pole(b, q, -0.3, 1.1, 0.014)
	_rod(b, Vector3(-0.5, 1.07, -0.3), Vector3(0.5, 1.07, -0.3), 0.014, BAMBOO, MB.BAMBOO)
	ModelsBorneo._pua(b, 0.42, 0.9, -0.21, 1.06, -0.29, 0)
	ModelsBorneo._pua(b, 0.42, 0.9, 0.21, 1.06, -0.29, 1)

## Flower canopy on four plantain-stem posts for an Indian wedding, a kolam and two lamps before it. 1.5 x 1.1.
static func canopy(b: MB) -> void:
	for x: float in [-0.68, 0.68]:
		for z: float in [-0.5, 0.42]:
			_rod(b, Vector3(x, 0, z), Vector3(x, 1.12, z), 0.026, Color(0.55, 0.68, 0.34), MB.BAMBOO, 7)
			for k in 3:
				b.frond(0.26, 0.07, 0.6, x, 1.1, z, TAU * k / 3.0 + x, 0.6, LEAF, Color(0.6, 0.74, 0.3), true, 0.3)
	b.box(1.44, 0.03, 1.0, 0, 1.1, -0.04, Color(0.86, 0.16, 0.2), MB.SONGKET)
	for k in 16:
		var x := -0.68 + k * 0.0907
		var n := 3 + (k % 3)
		for q in n:
			b.sph(0.022, x, 1.09 - q * 0.04, 0.45, [Color(1.0, 0.58, 0.05), Color(1.0, 0.85, 0.15), WHITE][q % 3], MB.COL, Vector3.ONE, 5, 3)
	ModelsFest.kolam_at(b, 0, 0.012, 0.75, 0.26)
	for s: float in [-1.0, 1.0]:
		ModelsFest._diya(b, s * 0.4, 0.012, 0.72, 1.5)
