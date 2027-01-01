class_name ModelsBurial
extends RefCounted
## Things of the laying to rest (burial.gd): the open grave, the earth beside it, the fresh mound, and what is lowered,
## always covered: a form under a white cloth, a coffin under its pall, a boat-shaped coffin under a woven cloth, a
## lidded jar, a small pot of ashes tied up in yellow cloth. Nothing of a body is ever modelled.
## Origin: the middle of the grave on the ground; z is the long way of the grave, +z its foot (the front).

const EARTH := Color(0.47, 0.35, 0.24)
const DARK := Color(0.13, 0.09, 0.065)
const WHITE := Color(0.93, 0.915, 0.87)
const PIT_W := 0.26
const PIT_D := 0.58
const LIP := 0.03           # the loose earth along its edge is so high (LIP in diorama_inc)
const DEEP := 0.21          # how deep it is dug (deeper, and nobody could see down to the floor of it)

static var _cache := {}

static func mesh(id: String) -> ArrayMesh:
	if not _cache.has(id):
		MB.init_materials()
		var b := MB.new()
		match id:
			"pit": _pit(b)
			"rim": _rim(b)
			"mat": _mat(b)
			"heap": _heap(b)
			"mound": _mound(b)
			"ropes": _ropes(b)
			"shroud": _shroud(b)
			"coffin": _coffin(b)
			"boat": _boat(b)
			"jar": _jar(b)
			"urn": _urn(b)
			"garland": _garland(b)
			"earth_basket": _basket(b)
			"earth_clod": _clod(b)
		_cache[id] = b.build()
	return _cache[id]

static func _v(a: Array) -> PackedVector3Array:
	return PackedVector3Array(a)

## The open grave, hanging from its edge at y = 0: four cut walls and the floor, really below the ground (the shader diorama_grave shows them within the mouth).
## The spade has cut them straight; the dark earth of the top lies over browner earth, and that over clay.
static func _pit(b: MB) -> void:
	var w := PIT_W * 0.5
	var d := PIT_D * 0.5
	var ys := [0.0, -0.065, -0.15, -DEEP - LIP]
	var cols := [Color(0.36, 0.26, 0.17), Color(0.58, 0.42, 0.28), Color(0.74, 0.5, 0.32)]
	for f in 4:
		var side := f < 2
		var s := -1.0 if f % 2 == 0 else 1.0
		var n := 6 if side else 3
		for k in 3:
			for j in n:
				var pts := PackedVector3Array()
				for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var u := (j + c.x) / float(n)
					var y: float = ys[k + c.y]
					if k + c.y == 1 or k + c.y == 2:   # (the layers do not lie level)
						y += 0.012 * sin(u * 7.0 + f * 1.9 + k)
					pts.append(Vector3(s * w, y, lerpf(-d, d, u)) if side else Vector3(lerpf(-w, w, u), y, s * d))
				var face := Vector3(-s, 0, 0) if side else Vector3(0, 0, -s)
				if (pts[2] - pts[0]).cross(pts[1] - pts[0]).dot(face) < 0.0:
					pts.reverse()
				Models._w_poly(b, pts, (cols[k] as Color).darkened(0.05 * ((j + f) % 2)), MB.EARTH, face)
	b.quad(PIT_W, PIT_D, 0, -DEEP - LIP, 0, Color(0.55, 0.39, 0.26), MB.EARTH)

## The loose earth along its edge.
static func _rim(b: MB) -> void:
	var w := PIT_W * 0.5
	var d := PIT_D * 0.5
	for s: float in [-1.0, 1.0]:
		b.box(0.04, LIP + 0.002, PIT_D + 0.08, s * (w + 0.019), 0.0, 0, EARTH, MB.EARTH, Vector3.ZERO, 0.1)
		b.box(PIT_W + 0.08, LIP + 0.002, 0.04, 0, 0.0, s * (d + 0.019), EARTH.darkened(0.06), MB.EARTH, Vector3.ZERO, 0.1)
		for k in 6:
			b.sph(0.019 + 0.007 * (k % 3), s * (w + 0.036), 0.012, -d + PIT_D * (k + 0.4 + 0.3 * (k % 2)) / 6.0, EARTH.lightened(0.05 * (k % 3)), MB.EARTH, Vector3(1.0, 0.75, 1.5), 6, 4, 0.3, k)

## The earth that came out, heaped beside the grave: a real heap, with the clods that rolled off it.
static func _heap(b: MB) -> void:
	b.sph(0.16, 0, -0.01, 0, EARTH, MB.EARTH, Vector3(1.0, 0.8, 0.85), 12, 7, 0.22, 7)
	b.sph(0.1, 0.1, -0.005, 0.06, EARTH.darkened(0.08), MB.EARTH, Vector3(1.0, 0.75, 1.0), 10, 5, 0.25, 3)
	b.sph(0.085, -0.1, -0.005, 0.03, Color(0.55, 0.37, 0.23), MB.EARTH, Vector3(1.0, 0.7, 1.1), 9, 5, 0.25, 5)
	for k in 9:
		var a := k * 1.9
		b.sph(0.016 + 0.008 * (k % 3), cos(a) * (0.16 + 0.02 * (k % 2)), 0.004, sin(a) * (0.13 + 0.02 * (k % 3)), EARTH.lightened(0.04 * (k % 3)), MB.EARTH, Vector3(1, 0.7, 1), 6, 4, 0.3, k)

## The filled grave before its marker is set: fresh earth, a little higher than the ground.
static func _mound(b: MB) -> void:
	b.sph(0.17, 0, -0.012, 0, EARTH.darkened(0.05), MB.EARTH, Vector3(0.98, 0.24, 1.95), 16, 6, 0.12, 9)
	b.sph(0.125, 0, 0.0, 0, EARTH, MB.EARTH, Vector3(0.95, 0.56, 2.1), 16, 7, 0.1, 5)
	for k in 10:
		var a := k * 2.4
		b.sph(0.012 + 0.006 * (k % 3), cos(a) * 0.14, 0.006, sin(a) * 0.29, EARTH.lightened(0.05 * (k % 3)), MB.EARTH, Vector3(1, 0.7, 1), 6, 4, 0.3, k)

## Two ropes laid across the grave, on which a coffin is let down.
static func _ropes(b: MB) -> void:
	for z: float in [-0.16, 0.16]:
		b.tube(_v([Vector3(-0.36, 0.014, z), Vector3(0.0, 0.02, z), Vector3(0.36, 0.014, z)]), 0.007, Color(0.72, 0.62, 0.42), MB.COL, 4)

## A soft long form as rings along z: half its width, its height, the middle's height; `fold` how deep the folds of the cloth are.
static func _soft(b: MB, rings: Array, col: Color, mat: float, fold: float, seg := 18) -> void:
	var rows := []
	for k in rings.size():
		var r: Array = rings[k]
		var row := PackedVector3Array()
		for j in seg + 1:
			var a := TAU * j / seg
			var q := 1.0 + fold * (sin(a * 5.0 + r[0] * 21.0) + 0.6 * sin(a * 9.0 - r[0] * 34.0)) * (float(r[4]) if r.size() > 4 else 1.0)
			var y := sin(a) * float(r[2]) * q
			row.append(Vector3(cos(a) * float(r[1]) * q, maxf(float(r[3]) + y, 0.004), r[0]))
		rows.append(row)
	Models._w_skin(b, rows, [col], mat, Vector3(0, 0.045, -1), Vector3(0, 0.045, 1))

## Malay: wrapped in soft white cotton from head to foot (kafan), the cloth in folds, tied with strips of the same cloth at both ends
## and round the middle; no face, no limbs, only the cloth.
static func _shroud(b: MB) -> void:
	_soft(b, [[-0.292, 0.036, 0.026, 0.036, 1.6], [-0.272, 0.03, 0.022, 0.034, 1.6], [-0.255, 0.02, 0.017, 0.034, 1.0], [-0.236, 0.036, 0.034, 0.04, 1.4], [-0.21, 0.052, 0.045, 0.047],
		[-0.17, 0.057, 0.047, 0.048], [-0.135, 0.064, 0.043, 0.045], [-0.09, 0.077, 0.045, 0.046], [-0.03, 0.074, 0.043, 0.044], [0.03, 0.068, 0.041, 0.042], [0.09, 0.062, 0.039, 0.04],
		[0.15, 0.053, 0.036, 0.037], [0.2, 0.046, 0.035, 0.036], [0.235, 0.036, 0.034, 0.036, 1.4], [0.255, 0.019, 0.016, 0.032, 1.0], [0.272, 0.03, 0.02, 0.03, 1.6], [0.29, 0.035, 0.022, 0.03, 1.6]], WHITE, MB.COTTON, 0.05)
	for t: Array in [[-0.255, 0.024, 0.02, 0.034], [-0.09, 0.08, 0.048, 0.046], [0.03, 0.071, 0.044, 0.042], [0.15, 0.056, 0.039, 0.037], [0.255, 0.023, 0.019, 0.032]]:   # the ties
		var ring := PackedVector3Array()
		for j in 17:
			var a := TAU * j / 16.0
			ring.append(Vector3(cos(a) * float(t[1]), maxf(float(t[3]) + sin(a) * float(t[2]), 0.006), t[0]))
		b.tube(ring, 0.0045, WHITE.darkened(0.1), MB.COTTON, 5)
		var top := Vector3(0.012, float(t[3]) + float(t[2]), t[0])   # a bow lying to one side
		b.sph(0.0075, top.x, top.y + 0.002, top.z, WHITE.darkened(0.08), MB.COTTON, Vector3.ONE, 6, 4)
		for q: float in [-1.0, 1.0]:
			b.tube(_v([top, top + Vector3(0.016, 0.003, q * 0.012), top + Vector3(0.032, -0.008, q * 0.02)]), 0.0038, WHITE.darkened(0.06), MB.COTTON, 4, 0.002)

## The mat of screw-pine leaves it waits on.
static func _mat(b: MB) -> void:
	ModelsBorneo._mat(b, 0, 0.004, 0, 0.27, 0.68, Color(0.84, 0.72, 0.46), Color(0.36, 0.5, 0.42))

## A cloth laid over something long: down to `y0` on both sides, its hem in soft waves.
static func _pall(b: MB, w: float, top: float, y0: float, ln: float, col: Color, mat: float) -> void:
	var rows := []
	for k in 13:
		var z := lerpf(-ln, ln, k / 12.0) * 0.5
		var row := PackedVector3Array()
		for j in 13:
			var u := j / 6.0 - 1.0                       # -1 .. 1 across
			var out := smoothstep(0.55, 1.0, absf(u))    # hanging down
			var wave := 0.009 * out * sin(k * 2.4 + signf(u))
			row.append(Vector3(signf(u) * (minf(absf(u) / 0.62, 1.0) * w * 0.5 + wave + 0.006 * out), lerpf(top - 0.05 * absf(u) * absf(u), y0 + 0.006 * sin(k * 1.7), smoothstep(0.5, 1.0, absf(u))), z + 0.008 * sin(j * 1.3) * (1.0 if k == 0 or k == 12 else 0.0)))
		rows.append(row)
	Models._w_skin(b, rows, [col], mat, Vector3(0, 0.03, -1), Vector3(0, 0.03, 1))

## Chinese: the round-topped coffin of the last walk (ModelsStage.litter 0) without its carrying poles.
static func _coffin(b: MB) -> void:
	b.box(0.19, 0.09, 0.54, 0, 0.0, 0, Color(0.42, 0.22, 0.14), MB.WOOD)
	b.cyl(0.095, 0.095, 0.54, 0, 0.085, -0.27, Color(0.46, 0.25, 0.16), MB.WOOD, 14, Vector3(PI * 0.5, 0, 0))
	_pall(b, 0.2, 0.19, 0.035, 0.36, Color(0.95, 0.94, 0.9), MB.COTTON)
	b.box(0.085, 0.006, 0.5, 0, 0.187, 0, Color(0.3, 0.42, 0.62), MB.COTTON)

## Iban: the boat-shaped coffin of the last walk (ModelsStage.litter 2) under its woven cloth.
static func _boat(b: MB) -> void:
	var wood := Color(0.4, 0.25, 0.15)
	b.box(0.17, 0.085, 0.5, 0, 0.0, 0, wood, MB.WOOD, Vector3.ZERO, 0.2)
	_pall(b, 0.19, 0.115, 0.03, 0.34, Color(0.55, 0.14, 0.1), MB.SONGKET)
	for e: float in [-1.0, 1.0]:
		b.tube(_v([Vector3(0, 0.04, e * 0.24), Vector3(0, 0.1, e * 0.3), Vector3(0, 0.16, e * 0.285)]), 0.02, wood, MB.WOOD, 6, 0.008)

## Kadazan: the burial jar, its mouth closed with a lid. The same jar as stands under the little roof afterwards
## (ModelsStage.grave 3), so that nothing jumps when the finished grave takes its place.
static func _jar(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.07, 0), Vector2(0.13, 0.12), Vector2(0.12, 0.22), Vector2(0.07, 0.28), Vector2(0.085, 0.3)]), 0, 0.0, 0, Color(0.42, 0.26, 0.16), MB.GLAZE, 13)
	b.cyl(0.0, 0.1, 0.05, 0, 0.29, 0, Color(0.5, 0.34, 0.2), MB.WOOD, 11)

## Indian: after the cremation, which is not shown, the ashes are in a small clay pot tied up in a yellow cloth, with
## a string of marigolds round its neck.
static func _urn(b: MB) -> void:
	var cloth := Color(0.96, 0.78, 0.16)
	b.lathe(PackedVector2Array([Vector2(0.03, 0), Vector2(0.06, 0.035), Vector2(0.058, 0.075), Vector2(0.03, 0.105), Vector2(0.012, 0.118)]), 0, 0.0, 0, cloth, MB.CLOTH, 10)
	b.sph(0.02, 0, 0.128, 0, cloth.darkened(0.08), MB.CLOTH, Vector3(1.2, 0.8, 1.2), 6, 4)
	_ring(b, 0.045, 0.1, 9, 0.014)

## A string of marigolds lying on the water.
static func _garland(b: MB) -> void:
	_ring(b, 0.07, 0.004, 12, 0.019)

static func _ring(b: MB, r: float, y: float, n: int, s: float) -> void:
	for k in n:
		var a := TAU * k / float(n)
		b.sph(s, cos(a) * r, y, sin(a) * r, [Color(1.0, 0.58, 0.05), Color(1.0, 0.84, 0.15)][k % 2], MB.COL, Vector3(1, 0.7, 1), 5, 3)

## A shallow basket of earth, carried in both hands (slot "both": centred between the hands).
static func _basket(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.03, -0.03), Vector2(0.06, -0.015), Vector2(0.072, 0.012), Vector2(0.066, 0.014)]), 0, 0, 0, Color(0.74, 0.6, 0.36), MB.WEAVE, 10)
	b.sph(0.058, 0, 0.004, 0, EARTH, MB.EARTH, Vector3(1, 0.42, 1), 8, 4, 0.2, 2)

## A handful of earth.
static func _clod(b: MB) -> void:
	for k in 4:
		b.sph(0.011, cos(k * 1.7) * 0.012, sin(k * 2.3) * 0.006, sin(k * 1.7) * 0.012, EARTH if k % 2 else EARTH.darkened(0.12), MB.COL, Vector3.ONE, 5, 3)
