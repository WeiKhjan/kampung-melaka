class_name ModelsTale
extends RefCounted
## Things for the kampung's own stories and its evenings of the arts (threads.gd). A villager is about 0.4 high, a
## tile is 1; x is to the right, z toward whoever looks at the thing from the front.

const DARK := Color(0.1, 0.075, 0.06)
const HUSK := Color(0.56, 0.58, 0.24)
const FLESH := Color(0.97, 0.84, 0.38)
const BAMBOO := Color(0.78, 0.68, 0.36)
const TEAK := Color(0.46, 0.3, 0.17)
const BRASS := Color(0.9, 0.66, 0.26)

static var _cache := {}

static func mesh(id: String) -> ArrayMesh:
	if not _cache.has(id):
		var b := MB.new()
		var p := id.split(":")
		match p[0]:
			"durian_heap": _durian_heap(b.at(0, 0, 0, 0, 1.45))
			"durian_open": _half(b, Vector3.ZERO, 0.05, 0.3)
			"durian_hold": ModelsDecor._durian(b, Vector3(0, 0.0, 0), 0.058, 10)
			"kelir": _kelir(b)
			"puppet": _puppet(b, int(p[1]))
			"teller": _teller(b)
			"ring": _ring(b)
			"chest": _chest(b)
			"pelita": _pelita(b.at(0, 0, 0, 0, 1.5))
			"tikar": _tikar(b, float(p[1]) if p.size() > 1 else 1.3, float(p[2]) if p.size() > 2 else 0.9)
			"suluh": _suluh(b.at(0, 0, 0, 0, 1.35))
			"bakul": _bakul(b)
			"api": _api(b)
		_cache[id] = b.build()
	return _cache[id]

static func _v(a: Array) -> PackedVector3Array:
	return PackedVector3Array(a)

## Half a durian lying open: the husk, its pale lining and the pods of flesh.
static func _half(b: MB, p: Vector3, r: float, turn: float) -> void:
	b.sph(r, p.x, p.y + r * 0.1, p.z, HUSK.darkened(0.1), MB.PEEL, Vector3(1.25, 0.5, 0.9), 7, 3)
	for k in 9:
		var a := k * 0.7 + turn
		b.cyl(0.0, r * 0.26, r * 0.36, p.x + cos(a) * r * 1.12, p.y + r * 0.12, p.z + sin(a) * r * 0.8, HUSK.lightened(0.1), MB.PEEL, 3, Vector3(0.5 * sin(a), 0, -0.5 * cos(a)), 0.4)
	b.sph(r * 0.9, p.x, p.y + r * 0.36, p.z, Color(0.95, 0.91, 0.76), MB.COL, Vector3(1.2, 0.3, 0.84), 7, 3)
	for k in 3:
		b.sph(r * 0.36, p.x + (k - 1) * r * 0.66, p.y + r * 0.48, p.z + 0.004 * (k % 2), FLESH, MB.COL, Vector3(1, 0.7, 1.25), 6, 4)

## The morning's gathering: a basket full, more on the ground, two already opened, the parang beside them. 1.0 x 0.8.
static func _durian_heap(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.1, 0), Vector2(0.15, 0.08), Vector2(0.16, 0.13), Vector2(0.15, 0.135)]), -0.2, 0.0, -0.08, Color(0.78, 0.62, 0.38), MB.WEAVE, 11)
	for k in 4:
		ModelsDecor._durian(b, Vector3(-0.2 + cos(k * 1.7) * 0.06, 0.12 + 0.02 * (k % 2), -0.08 + sin(k * 1.7) * 0.06), 0.045, 9)
	for k in 6:
		var a := k * 1.05 + 0.4
		ModelsDecor._durian(b, Vector3(0.12 + cos(a) * (0.13 + 0.05 * (k % 2)), 0.04, -0.1 + sin(a) * 0.12), 0.04 + 0.006 * (k % 3), 9)
	_half(b, Vector3(-0.05, 0.0, 0.22), 0.05, 0.0)
	_half(b, Vector3(0.14, 0.0, 0.26), 0.05, 1.3)
	b.tube(_v([Vector3(0.3, 0.012, 0.2), Vector3(0.36, 0.012, 0.28)]), 0.01, TEAK, MB.WOOD, 5)
	b.box(0.035, 0.004, 0.15, 0.415, 0.008, 0.36, Color(0.72, 0.74, 0.76), MB.COL, Vector3(0, -0.65, 0))

static func _strip(b: MB, a: Vector2, c: Vector2, w: float, z := 0.0, col := DARK) -> void:
	var n := (c - a).orthogonal().normalized() * w * 0.5
	b.extrude(PackedVector2Array([a - n, c - n, c + n, a + n]), 0.003, 0, 0, z, col, MB.LEATHER, Vector3.ZERO, 0.0)

## A shadow puppet, flat, looking to the right; y = 0 is where it is stuck into the banana stem.
## 0 a slender prince, 1 a heavy ogre, 2 the tree of life that opens and closes the play.
static func _puppet(b: MB, k: int, z := 0.0, s := 1.0, x := 0.0, y := 0.0, flip := 1.0) -> void:
	var sh := func(pts: Array) -> void:
		var o := PackedVector2Array()
		for q: Vector2 in pts:
			o.append(Vector2(x + q.x * s * flip, y + q.y * s))
		b.extrude(o, 0.003, 0, 0, z, DARK, MB.LEATHER, Vector3.ZERO, 0.0)
	var ln := func(a: Vector2, c: Vector2, w: float) -> void:
		_strip(b, Vector2(x + a.x * s * flip, y + a.y * s), Vector2(x + c.x * s * flip, y + c.y * s), w * s, z)
	ln.call(Vector2(0, -0.06), Vector2(0, 0.06), 0.008)
	match k:
		0:
			sh.call([Vector2(-0.05, 0.02), Vector2(0.05, 0.02), Vector2(0.026, 0.13), Vector2(-0.03, 0.13)])
			sh.call([Vector2(-0.026, 0.13), Vector2(0.026, 0.13), Vector2(0.04, 0.215), Vector2(-0.034, 0.215)])
			sh.call([Vector2(-0.012, 0.215), Vector2(0.03, 0.215), Vector2(0.04, 0.245), Vector2(0.024, 0.272), Vector2(-0.012, 0.268)])
			sh.call([Vector2(0.036, 0.252), Vector2(0.082, 0.238), Vector2(0.038, 0.234)])
			sh.call([Vector2(-0.016, 0.262), Vector2(0.022, 0.27), Vector2(-0.05, 0.335)])
			ln.call(Vector2(0.03, 0.2), Vector2(0.085, 0.14), 0.011)
			ln.call(Vector2(0.085, 0.14), Vector2(0.13, 0.19), 0.01)
			ln.call(Vector2(-0.03, 0.2), Vector2(-0.07, 0.11), 0.011)
		1:
			sh.call([Vector2(-0.07, 0.02), Vector2(0.07, 0.02), Vector2(0.05, 0.12), Vector2(-0.05, 0.12)])
			sh.call([Vector2(-0.055, 0.12), Vector2(0.06, 0.12), Vector2(0.075, 0.17), Vector2(0.06, 0.225), Vector2(-0.05, 0.225)])
			sh.call([Vector2(-0.03, 0.225), Vector2(0.045, 0.225), Vector2(0.066, 0.26), Vector2(0.05, 0.3), Vector2(-0.01, 0.31), Vector2(-0.04, 0.28)])
			sh.call([Vector2(0.056, 0.275), Vector2(0.1, 0.25), Vector2(0.06, 0.24)])
			sh.call([Vector2(-0.04, 0.29), Vector2(0.0, 0.31), Vector2(-0.07, 0.34)])
			ln.call(Vector2(0.05, 0.21), Vector2(0.12, 0.17), 0.018)
			ln.call(Vector2(0.12, 0.17), Vector2(0.155, 0.235), 0.015)
			ln.call(Vector2(-0.045, 0.21), Vector2(-0.1, 0.13), 0.018)
		_:
			sh.call([Vector2(0, 0.03), Vector2(0.075, 0.12), Vector2(0.058, 0.24), Vector2(0, 0.36), Vector2(-0.058, 0.24), Vector2(-0.075, 0.12)])

## The screen of the shadow play under its little roof: lit cloth in a bamboo frame, the lamp behind it, a banana
## stem along its foot with the waiting puppets stuck in at either side. The puppet master sits behind, at z < 0.
## 1.6 wide; the audience is at z > 0.
static func _kelir(b: MB) -> void:
	for x: float in [-0.74, 0.74]:
		b.tube(_v([Vector3(x, 0, 0), Vector3(x, 1.0, 0)]), 0.022, BAMBOO, MB.BAMBOO, 6)
		b.tube(_v([Vector3(x, 0, -0.62), Vector3(x, 0.86, -0.62)]), 0.02, BAMBOO, MB.BAMBOO, 6)
		b.tube(_v([Vector3(x, 0.98, 0.02), Vector3(x, 0.84, -0.64)]), 0.016, BAMBOO, MB.BAMBOO, 5)
	b.tube(_v([Vector3(-0.78, 0.86, 0), Vector3(0.78, 0.86, 0)]), 0.018, BAMBOO, MB.BAMBOO, 6)
	b.tube(_v([Vector3(-0.78, 0.2, 0), Vector3(0.78, 0.2, 0)]), 0.018, BAMBOO, MB.BAMBOO, 6)
	b.gable(1.8, 0.2, 0.95, 0, 0.96, -0.3, Color(0.62, 0.52, 0.32), false, 0.0, MB.THATCH)
	b.box(1.44, 0.62, 0.006, 0, 0.22, 0, Color(1.0, 0.9, 0.66), MB.GLOW)   # the cloth, lit from behind
	b.box(1.46, 0.04, 0.012, 0, 0.82, 0, Color(0.6, 0.12, 0.1), MB.SONGKET)
	b.box(1.46, 0.035, 0.012, 0, 0.2, 0, Color(0.6, 0.12, 0.1), MB.SONGKET)
	b.tube(_v([Vector3(-0.72, 0.17, -0.06), Vector3(0.72, 0.17, -0.06)]), 0.04, Color(0.66, 0.72, 0.4), MB.PEEL, 7)   # the banana stem
	# the lamp, hung behind the middle of the cloth
	b.tube(_v([Vector3(0, 0.9, -0.2), Vector3(0, 0.62, -0.2)]), 0.004, DARK, MB.COL, 3)
	b.lathe(PackedVector2Array([Vector2(0.004, 0), Vector2(0.035, 0.012), Vector2(0.045, 0.03), Vector2(0.03, 0.034)]), 0, 0.585, -0.2, BRASS, MB.GOLD, 8)
	b.sph(0.022, 0, 0.64, -0.2, Color(1.0, 0.62, 0.2), MB.FIRE, Vector3(0.8, 1.5, 0.8), 6, 4)
	# those who wait their turn, their shadows at the edges of the cloth
	for q in 3:
		_puppet(b, q % 2, 0.007, 0.78, -0.62 + q * 0.085, 0.24, 1.0)
		_puppet(b, (q + 1) % 2, 0.007, 0.78, 0.62 - q * 0.085, 0.24, -1.0)
	# a mat for the master and his players
	ModelsBorneo._mat(b, 0, 0.002, -0.42, 1.3, 0.5, Color(0.82, 0.68, 0.42), Color(0.5, 0.2, 0.16))

## Where the teller of tales sits: a mat, a standing lamp, a tray of betel.
static func _teller(b: MB) -> void:
	ModelsBorneo._mat(b, 0, 0.002, 0, 0.8, 0.6, Color(0.84, 0.7, 0.44), Color(0.24, 0.42, 0.34))
	b.tube(_v([Vector3(0.36, 0, -0.16), Vector3(0.36, 0.3, -0.16)]), 0.012, TEAK, MB.WOOD, 6)
	b.lathe(PackedVector2Array([Vector2(0.01, 0), Vector2(0.04, 0.012), Vector2(0.05, 0.03), Vector2(0.036, 0.034)]), 0.36, 0.3, -0.16, BRASS, MB.GOLD, 8)
	b.sph(0.022, 0.36, 0.35, -0.16, Color(1.0, 0.62, 0.2), MB.FIRE, Vector3(0.8, 1.5, 0.8), 6, 4)
	b.lathe(PackedVector2Array([Vector2(0.002, 0), Vector2(0.06, 0.004), Vector2(0.072, 0.02), Vector2(0.066, 0.022)]), -0.3, 0.012, 0.16, BRASS, MB.GOLD, 9)
	for k in 4:
		b.box(0.034, 0.003, 0.022, -0.3 + cos(k * 1.6) * 0.03, 0.03, 0.16 + sin(k * 1.6) * 0.03, Color(0.3, 0.56, 0.26), MB.COL, Vector3(0, k, 0.2))

## The ground of a silat evening: four bamboo poles with torches, cords of little flags between them. 2.4 x 2.4.
static func _ring(b: MB) -> void:
	var cols := [Color(0.76, 0.14, 0.14), Color(0.94, 0.76, 0.2), Color(0.18, 0.46, 0.36)]
	for q in 4:
		var x := 1.2 * (1 if q % 2 == 1 else -1)
		var z := 1.2 * (1 if q > 1 else -1)
		b.tube(_v([Vector3(x, 0, z), Vector3(x, 0.78, z)]), 0.022, BAMBOO, MB.BAMBOO, 6)
		b.cyl(0.04, 0.02, 0.06, x, 0.78, z, Color(0.3, 0.22, 0.16), MB.WOOD, 7)
		b.sph(0.045, x, 0.86, z, Color(1.0, 0.56, 0.14), MB.FIRE, Vector3(0.8, 1.6, 0.8), 6, 4)
	for q in 3:   # the side toward the onlookers in front is left open
		var a: Vector3 = [Vector3(-1.2, 0.62, -1.2), Vector3(-1.2, 0.62, -1.2), Vector3(1.2, 0.62, -1.2)][q]
		var c: Vector3 = [Vector3(1.2, 0.62, -1.2), Vector3(-1.2, 0.62, 1.2), Vector3(1.2, 0.62, 1.2)][q]
		var mid := (a + c) * 0.5 + Vector3(0, -0.07, 0)
		b.tube(_v([a, mid, c]), 0.004, DARK, MB.COL, 3)
		for k in 9:
			var t := (k + 0.5) / 9.0
			var p := a.lerp(mid, t * 2.0) if t < 0.5 else mid.lerp(c, t * 2.0 - 1.0)
			b.box(0.07 if q == 0 else 0.005, 0.085, 0.005 if q == 0 else 0.07, p.x, p.y - 0.09, p.z, cols[k % 3], MB.CLOTH)

## What a ship's master brings to a wedding: a chest with brass bands, bolts of cloth laid on it.
static func _chest(b: MB) -> void:
	b.box(0.26, 0.13, 0.16, 0, 0, 0, TEAK, MB.WOOD)
	b.box(0.27, 0.035, 0.17, 0, 0.13, 0, TEAK.lightened(0.08), MB.CARVE)
	for x: float in [-0.085, 0.085]:
		b.box(0.022, 0.172, 0.166, x, 0.0, 0, BRASS, MB.GOLD)
	b.box(0.04, 0.04, 0.012, 0, 0.09, 0.084, BRASS, MB.GOLD)
	for k in 3:
		b.tube(_v([Vector3(-0.1, 0.19 + 0.012 * (k % 2), -0.045 + k * 0.045), Vector3(0.1, 0.19 + 0.012 * (k % 2), -0.045 + k * 0.045)]), 0.022, [Color(0.78, 0.14, 0.2), Color(0.16, 0.42, 0.66), Color(0.94, 0.76, 0.24)][k], MB.SONGKET, 7)

# ---------- the night (nights.gd) ----------

## A brass oil lamp on a turned stand, a hand high to the knee: its flame is the only light of the little gathering.
static func _pelita(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.045, 0), Vector2(0.05, 0.012), Vector2(0.014, 0.03), Vector2(0.012, 0.15), Vector2(0.03, 0.165), Vector2(0.04, 0.185), Vector2(0.03, 0.195)]), 0, 0, 0, BRASS, MB.GOLD, 9)
	b.cyl(0.0, 0.016, 0.05, 0, 0.193, 0, Color(1.0, 0.8, 0.36), MB.FIRE, 6)
	b.sph(0.012, 0, 0.2, 0, Color(1.0, 0.93, 0.6), MB.GLOW, Vector3.ONE, 6, 4)

## A pandan mat with a darker border, w x d.
static func _tikar(b: MB, w: float, d: float) -> void:
	b.box(w, 0.008, d, 0, 0.004, 0, Color(0.5, 0.36, 0.2), MB.WEAVE)
	b.box(w - 0.1, 0.006, d - 0.1, 0, 0.009, 0, Color(0.8, 0.69, 0.42), MB.WEAVE)

## A torch of dry palm leaves on a stake stuck in the bank, to bring the fish to the light.
static func _suluh(b: MB) -> void:
	b.tube(_v([Vector3(0, 0, 0), Vector3(0.012, 0.2, 0), Vector3(0.03, 0.36, 0)]), 0.009, BAMBOO.darkened(0.25), MB.BAMBOO, 5)
	b.cyl(0.03, 0.014, 0.07, 0.034, 0.34, 0, Color(0.45, 0.33, 0.16), MB.THATCH, 7, Vector3(0, 0, -0.1))
	b.cyl(0.0, 0.03, 0.1, 0.04, 0.4, 0, Color(1.0, 0.62, 0.2), MB.FIRE, 7)
	b.cyl(0.0, 0.016, 0.07, 0.04, 0.42, 0, Color(1.0, 0.9, 0.5), MB.GLOW, 6)

## The fisherman's creel, with the first of the catch beside it.
static func _bakul(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.045, 0), Vector2(0.065, 0.05), Vector2(0.05, 0.1), Vector2(0.03, 0.115), Vector2(0.03, 0.125)]), 0, 0, 0, Color(0.72, 0.56, 0.32), MB.WEAVE, 9)
	for k in 2:
		var from := b.mark()
		b.sph(0.02, 0.1 + k * 0.035, 0.012, 0.03 - k * 0.05, Color(0.72, 0.78, 0.84), MB.SCALE, Vector3(2.2, 0.6, 0.8), 7, 4)
		Coat.lay(b, from, 3.5, Vector3.RIGHT)

## A small fire in a ring of stones, with tapioca roasting in the embers and two sticks of it propped to the heat.
static func _api(b: MB) -> void:
	for k in 7:
		var a := k * TAU / 7.0
		b.sph(0.034, cos(a) * 0.13, 0.012, sin(a) * 0.13, Color(0.42, 0.4, 0.38).lightened(0.1 * (k % 2)), MB.DRESSED, Vector3(1.2, 0.7, 1.0), 6, 4, 0.3, k)
	for k in 3:
		var a := k * TAU / 3.0 + 0.4
		b.cyl(0.016, 0.02, 0.2, cos(a) * 0.035, 0.025, sin(a) * 0.035, Color(0.24, 0.15, 0.09), MB.WOOD, 6, Vector3(1.2 * cos(a), 0, 1.2 * sin(a)))
	b.sph(0.07, 0, 0.012, 0, Color(1.0, 0.42, 0.1), MB.GLOW, Vector3(1.2, 0.25, 1.2), 8, 4)
	b.cyl(0.0, 0.06, 0.2, 0, 0.03, 0, Color(1.0, 0.55, 0.14), MB.FIRE, 7)
	b.cyl(0.0, 0.035, 0.13, 0.02, 0.05, 0.01, Color(1.0, 0.86, 0.4), MB.GLOW, 6)
	for k in 2:
		b.sph(0.022, -0.06 + k * 0.1, 0.02, 0.07 - k * 0.02, Color(0.36, 0.24, 0.14), MB.PEEL, Vector3(2.0, 0.8, 0.9), 6, 4)
	for sgn: float in [-1.0, 1.0]:
		b.tube(_v([Vector3(sgn * 0.2, 0, 0.05), Vector3(sgn * 0.08, 0.12, 0.02)]), 0.005, BAMBOO, MB.BAMBOO, 4)
		b.sph(0.018, sgn * 0.085, 0.12, 0.02, Color(0.86, 0.68, 0.3), MB.COL, Vector3(1.5, 0.9, 0.9), 6, 4)
