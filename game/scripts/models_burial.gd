class_name ModelsBurial
extends RefCounted
## Things of the laying to rest (burial.gd): the open grave, the earth beside it, the fresh mound, and what is lowered,
## always covered: a form under a white cloth, a coffin under its pall, a boat-shaped coffin under a woven cloth, a
## lidded jar, a small pot of ashes tied up in yellow cloth. Nothing of a body is ever modelled.
## Origin: the middle of the grave on the ground; z is the long way of the grave, +z its foot (the front).

const EARTH := Color(0.47, 0.35, 0.24)
const DARK := Color(0.13, 0.09, 0.065)
const WHITE := Color(0.97, 0.96, 0.92)
const PIT_W := 0.26
const PIT_D := 0.58

static var _cache := {}

static func mesh(id: String) -> ArrayMesh:
	if not _cache.has(id):
		MB.init_materials()
		var b := MB.new()
		match id:
			"pit": _pit(b)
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

## The open grave, seen from above and from the front: the terrain is not cut, so it is a dark floor a hair above the
## ground with the far wall and the two side walls painted lighter, and a rim of loose earth. What is lowered sinks
## through it and is hidden by the ground.
static func _pit(b: MB) -> void:
	b.quad(PIT_W, PIT_D, 0, 0.011, 0, DARK)
	b.quad(PIT_W, 0.1, 0, 0.012, -PIT_D * 0.5 + 0.05, Color(0.3, 0.215, 0.145))
	for s: float in [-1.0, 1.0]:
		b.quad(0.035, PIT_D - 0.1, s * (PIT_W * 0.5 - 0.0175), 0.012, 0.05, Color(0.22, 0.155, 0.105))
		b.box(0.04, 0.016, PIT_D + 0.06, s * (PIT_W * 0.5 + 0.02), 0.0, 0, EARTH, MB.EARTH, Vector3.ZERO, 0.1)
		b.box(PIT_W + 0.08, 0.016, 0.04, 0, 0.0, s * (PIT_D * 0.5 + 0.02), EARTH.darkened(0.06), MB.EARTH, Vector3.ZERO, 0.1)

## The earth that came out, heaped beside the grave.
static func _heap(b: MB) -> void:
	b.sph(0.15, 0, -0.01, 0, EARTH, MB.EARTH, Vector3(1.0, 0.62, 0.85), 10, 5, 0.25, 7)
	b.sph(0.08, 0.1, -0.005, 0.07, EARTH.darkened(0.08), MB.EARTH, Vector3(1.0, 0.6, 1.0), 8, 4, 0.25, 3)
	for k in 5:
		b.sph(0.022, cos(k * 1.9) * 0.17, 0.004, sin(k * 1.9) * 0.14, EARTH.lightened(0.06), MB.EARTH, Vector3(1, 0.6, 1), 5, 3)

## The filled grave before its marker is set: fresh earth, a little higher than the ground.
static func _mound(b: MB) -> void:
	b.box(PIT_W + 0.04, 0.02, PIT_D + 0.04, 0, 0, 0, EARTH.darkened(0.05), MB.EARTH, Vector3.ZERO, 0.1)
	b.sph(0.1, 0, 0.012, 0, EARTH, MB.EARTH, Vector3(1.15, 0.55, 2.6), 9, 4, 0.12, 5)

## Two ropes laid across the grave, on which a coffin is let down.
static func _ropes(b: MB) -> void:
	for z: float in [-0.16, 0.16]:
		b.tube(_v([Vector3(-0.36, 0.014, z), Vector3(0.0, 0.02, z), Vector3(0.36, 0.014, z)]), 0.007, Color(0.72, 0.62, 0.42), MB.COL, 4)

## Malay: wrapped in white from head to foot and covered with a white cloth; no face, no limbs, only the cloth.
static func _shroud(b: MB) -> void:
	b.sph(0.062, 0, 0.05, 0, WHITE, MB.CLOTH, Vector3(1.0, 0.62, 3.9), 9, 5)
	b.box(0.17, 0.05, 0.5, 0, 0.012, 0, WHITE.darkened(0.03), MB.CLOTH, Vector3.ZERO, 0.08)
	for z: float in [-0.19, 0.0, 0.19]:
		b.box(0.176, 0.056, 0.012, 0, 0.011, z, WHITE.darkened(0.1), MB.CLOTH)

## Chinese: the round-topped coffin of the last walk (ModelsStage.litter 0) without its carrying poles.
static func _coffin(b: MB) -> void:
	b.box(0.19, 0.09, 0.54, 0, 0.0, 0, Color(0.42, 0.22, 0.14), MB.WOOD)
	b.cyl(0.095, 0.095, 0.54, 0, 0.085, 0, Color(0.46, 0.25, 0.16), MB.WOOD, 12, Vector3(PI * 0.5, 0, 0))
	b.box(0.205, 0.1, 0.32, 0, 0.082, 0, Color(0.95, 0.94, 0.9), MB.CLOTH, Vector3.ZERO, 0.1)
	b.box(0.085, 0.01, 0.55, 0, 0.18, 0, Color(0.3, 0.42, 0.62), MB.CLOTH)

## Iban: the boat-shaped coffin of the last walk (ModelsStage.litter 2) under its woven cloth.
static func _boat(b: MB) -> void:
	var wood := Color(0.4, 0.25, 0.15)
	b.box(0.17, 0.085, 0.5, 0, 0.0, 0, wood, MB.WOOD, Vector3.ZERO, 0.2)
	b.box(0.2, 0.07, 0.3, 0, 0.045, 0, Color(0.55, 0.14, 0.1), MB.SONGKET, Vector3.ZERO, 0.1)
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
