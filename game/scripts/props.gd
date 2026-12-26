class_name Props
extends RefCounted
## Vegetation and small scenery pieces. Each function adds primitives to an MB at the builder's current base transform.

static func _r(rng: RandomNumberGenerator, a: float, b: float) -> float:
	return rng.randf_range(a, b)

static func coconut_palm(b: MB, rng: RandomNumberGenerator, h := 3.0) -> void:
	var lean := _r(rng, 0.08, 0.3)
	var dir := _r(rng, 0, TAU)
	var segs := 6
	var p := Vector3.ZERO
	var trunk := MB.C("8f7a5c")
	for i in segs:
		var t := float(i) / segs
		var ang := lean * (1.0 - t) * 1.4
		var r0 := lerpf(0.11, 0.065, t)
		var sl := h / segs
		b.cyl(r0 * 0.9, r0, sl * 1.04, p.x, p.y, p.z, trunk.darkened(0.12 * (i % 2)), MB.WOOD, 6, Vector3(sin(dir) * ang, 0, -cos(dir) * ang), 0.1)
		p += Vector3(-cos(dir) * sin(ang), cos(ang), -sin(dir) * sin(ang)) * sl
	b.sway = 0.9
	var n := 9
	for i in n:
		var a := TAU * i / n + _r(rng, -0.2, 0.2)
		b.frond(_r(rng, 1.25, 1.6), 0.42, _r(rng, 0.45, 0.7), p.x, p.y, p.z, a, _r(rng, 0.15, 0.6), MB.C("3d7d36"), MB.C("86a94a"))
	for i in 4:
		b.frond(1.0, 0.3, 0.2, p.x, p.y, p.z, TAU * i / 4.0 + 0.4, 1.1, MB.C("4f9440"), MB.C("9cc05a"))
	b.sway = 0.0
	for i in 3:
		var a := TAU * i / 3.0
		b.sph(0.085, p.x + cos(a) * 0.1, p.y - 0.08, p.z + sin(a) * 0.1, MB.C("6b7a2e"), MB.COL, Vector3.ONE, 6, 4)

static func banana(b: MB, rng: RandomNumberGenerator) -> void:
	b.cyl(0.05, 0.08, 0.7, 0, 0, 0, MB.C("7f9a4a"), MB.COL, 6)
	b.sway = 0.7
	for i in 6:
		b.frond(_r(rng, 0.8, 1.1), 0.4, _r(rng, 0.3, 0.6), 0, 0.65, 0, TAU * i / 6.0 + _r(rng, -0.3, 0.3), _r(rng, 0.5, 1.0), MB.C("4c9a3c"), MB.C("9fc552"), true, 0.25)
	b.sway = 0.0
	if rng.randf() < 0.5:
		b.cyl(0.03, 0.05, 0.16, 0.1, 0.5, 0.05, MB.C("d8c23a"), MB.COL, 5, Vector3(0.6, 0, 0))

static func rain_tree(b: MB, rng: RandomNumberGenerator, h := 3.2, hue := 0.0) -> void:
	var trunk := MB.C("5e4a36")
	b.cyl(0.1, 0.2, h * 0.55, 0, 0, 0, trunk, MB.WOOD, 7)
	for i in 3:
		var a := TAU * i / 3.0 + _r(rng, 0, 1)
		b.cyl(0.04, 0.1, 0.5, cos(a) * 0.13, 0, sin(a) * 0.13, trunk, MB.WOOD, 5, Vector3(sin(a) * 0.35, 0, -cos(a) * 0.35))
	b.sway = 0.45
	var n := rng.randi_range(7, 9)
	for i in n:
		var a := TAU * i / n * 1.7 + _r(rng, -0.3, 0.3)
		var rr := _r(rng, 0.3, 0.75) * (0.0 if i == 0 else 1.0)
		var cr := _r(rng, 0.42, 0.66)
		var g := Color.from_hsv(_r(rng, 0.25, 0.33) + hue, _r(rng, 0.5, 0.66), _r(rng, 0.34, 0.5))
		b.sph(cr, cos(a) * rr, h * _r(rng, 0.62, 0.95), sin(a) * rr, g, MB.COL, Vector3(1, 0.74, 1), 9, 6, 0.3, rng.randi() % 99, 0.5)
	b.sway = 0.0

static func tall_tree(b: MB, rng: RandomNumberGenerator, h := 5.0) -> void:
	var trunk := MB.C("73624e")
	b.cyl(0.09, 0.17, h * 0.8, 0, 0, 0, trunk, MB.WOOD, 7)
	for i in 4:
		var a := TAU * i / 4.0 + 0.3
		b.box(0.05, 0.6, 0.36, cos(a) * 0.2, 0, sin(a) * 0.2, trunk.darkened(0.1), MB.WOOD, Vector3(0, -a + PI * 0.5, 0))
	b.sway = 0.5
	for i in 4:
		var a := TAU * i / 4.0 + _r(rng, 0, 1)
		var g := Color.from_hsv(_r(rng, 0.26, 0.33), 0.55, _r(rng, 0.3, 0.44))
		b.sph(_r(rng, 0.6, 0.9), cos(a) * 0.5, h * _r(rng, 0.78, 0.95), sin(a) * 0.5, g, MB.COL, Vector3(1.15, 0.55, 1.15), 8, 5, 0.45, rng.randi() % 99)
	b.sph(0.7, 0, h, 0, MB.C("4f8a3a"), MB.COL, Vector3(1, 0.6, 1), 8, 5, 0.45, 7)
	b.sway = 0.0

static func bamboo(b: MB, rng: RandomNumberGenerator) -> void:
	for i in 6:
		var x := _r(rng, -0.22, 0.22)
		var z := _r(rng, -0.22, 0.22)
		var h := _r(rng, 1.8, 2.8)
		var lean := Vector3(_r(rng, -0.12, 0.12), 0, _r(rng, -0.12, 0.12))
		b.sway = 0.35
		b.cyl(0.018, 0.03, h, x, 0, z, MB.C("7fa04a"), MB.COL, 5, lean, 0.3)
		b.sway = 0.9
		for k in 4:
			b.frond(0.5, 0.14, 0.5, x + lean.z * h * -1.0, h * _r(rng, 0.6, 1.0), z + lean.x * h, _r(rng, 0, TAU), _r(rng, 0.2, 0.8), MB.C("5c9a3e"), MB.C("a5c860"))
	b.sway = 0.0

static func bush(b: MB, rng: RandomNumberGenerator, flower := Color(-1, 0, 0)) -> void:
	b.sway = 0.3
	for i in 3:
		var g := Color.from_hsv(_r(rng, 0.25, 0.34), 0.55, _r(rng, 0.36, 0.5))
		b.sph(_r(rng, 0.16, 0.26), _r(rng, -0.15, 0.15), 0.14, _r(rng, -0.15, 0.15), g, MB.COL, Vector3(1, 0.8, 1), 6, 4, 0.5, rng.randi() % 99)
	if flower.r >= 0.0:
		for i in 5:
			var a := _r(rng, 0, TAU)
			b.sph(0.045, cos(a) * _r(rng, 0.05, 0.25), _r(rng, 0.2, 0.34), sin(a) * _r(rng, 0.05, 0.25), flower, MB.COL, Vector3(1, 0.6, 1), 5, 3)
	b.sway = 0.0

static func fern(b: MB, rng: RandomNumberGenerator) -> void:
	b.sway = 0.6
	for i in 7:
		b.frond(_r(rng, 0.35, 0.6), 0.16, 0.7, 0, 0.03, 0, TAU * i / 7.0 + _r(rng, -0.2, 0.2), _r(rng, 0.5, 1.0), MB.C("3f8436"), MB.C("8ab64e"))
	b.sway = 0.0

static func rock(b: MB, rng: RandomNumberGenerator, s := 0.3) -> void:
	var g := Color.from_hsv(_r(rng, 0.07, 0.12), 0.12, _r(rng, 0.56, 0.72))
	b.sph(s, 0, s * 0.35, 0, g, MB.COL, Vector3(_r(rng, 0.9, 1.4), _r(rng, 0.6, 0.9), _r(rng, 0.9, 1.3)), 7, 5, 0.4, rng.randi() % 99, 0.35)

static func grass_tuft(b: MB, rng: RandomNumberGenerator) -> void:
	b.sway = 0.8
	for i in 5:
		b.frond(_r(rng, 0.14, 0.24), 0.05, 0.3, _r(rng, -0.05, 0.05), 0, _r(rng, -0.05, 0.05), _r(rng, 0, TAU), _r(rng, 0.9, 1.4), MB.C("6f9a45"), MB.C("9cc05c"))
	b.sway = 0.0

## A standing oil lamp (pelita) on a post.
static func pelita(b: MB, x: float, z: float, h := 0.7) -> void:
	b.cyl(0.02, 0.028, h, x, 0, z, MB.C("5a4632"), MB.WOOD, 5)
	b.box(0.16, 0.02, 0.16, x, h, z, MB.C("4a3a2a"))
	b.box(0.1, 0.12, 0.1, x, h + 0.02, z, MB.C("ffc060"), MB.GLOW, Vector3.ZERO, 0.0)
	b.hip(0.2, 0.08, 0.2, x, h + 0.14, z, MB.C("4a3a2a"), 0.0, false, MB.COL)

static func fence(b: MB, x0: float, z0: float, x1: float, z1: float, h := 0.26, col := Color(0.5, 0.39, 0.27)) -> void:
	var d := Vector2(x1 - x0, z1 - z0)
	var ln := d.length()
	var n := maxi(1, int(round(ln / 0.34)))
	var ry := -atan2(d.y, d.x)
	for i in n + 1:
		var t := float(i) / n
		b.cyl(0.018, 0.022, h + 0.05, x0 + d.x * t, 0, z0 + d.y * t, col, MB.WOOD, 4)
	for k in 2:
		b.box(ln, 0.025, 0.02, (x0 + x1) * 0.5, h * (0.45 + 0.45 * k), (z0 + z1) * 0.5, col.lightened(0.08), MB.WOOD, Vector3(0, ry, 0))

static func sampan(b: MB, col := Color(0.48, 0.34, 0.22)) -> void:
	# small river boat pointing along +z
	b.box(0.34, 0.1, 1.0, 0, 0, 0, col, MB.WOOD)
	b.box(0.26, 0.1, 0.3, 0, 0.02, 0.6, col.darkened(0.1), MB.WOOD, Vector3(-0.35, 0, 0))
	b.box(0.26, 0.1, 0.3, 0, 0.02, -0.6, col.darkened(0.1), MB.WOOD, Vector3(0.35, 0, 0))
	b.box(0.36, 0.02, 0.1, 0, 0.1, 0.15, col.lightened(0.15), MB.WOOD)
	b.box(0.36, 0.02, 0.1, 0, 0.1, -0.2, col.lightened(0.15), MB.WOOD)

static func crate(b: MB, x: float, y: float, z: float, s := 0.2, col := Color(0.62, 0.47, 0.3)) -> void:
	b.box(s, s, s, x, y, z, col, MB.WOOD)

static func sack(b: MB, x: float, y: float, z: float, col := Color(0.78, 0.7, 0.52)) -> void:
	b.sph(0.1, x, y + 0.08, z, col, MB.CLOTH, Vector3(1, 0.85, 0.8), 6, 4)

static func barrel(b: MB, x: float, y: float, z: float) -> void:
	b.cyl(0.07, 0.085, 0.1, x, y, z, MB.C("7a5a3c"), MB.WOOD, 7)
	b.cyl(0.085, 0.07, 0.1, x, y + 0.1, z, MB.C("7a5a3c"), MB.WOOD, 7)

static func basket(b: MB, x: float, y: float, z: float, fill := Color(-1, 0, 0)) -> void:
	b.cyl(0.085, 0.06, 0.1, x, y, z, MB.C("b89a62"), MB.WEAVE, 7)
	if fill.r >= 0.0:
		b.sph(0.075, x, y + 0.09, z, fill, MB.COL, Vector3(1, 0.45, 1), 6, 3)

static func jar(b: MB, x: float, y: float, z: float, col := Color(0.45, 0.3, 0.22)) -> void:
	b.sph(0.085, x, y + 0.09, z, col, MB.COL, Vector3(1, 1.15, 1), 7, 5)
	b.cyl(0.04, 0.04, 0.03, x, y + 0.17, z, col.darkened(0.2), MB.COL, 6)

static func banner(b: MB, x: float, z: float, h: float, col: Color) -> void:
	b.cyl(0.015, 0.018, h, x, 0, z, MB.C("5a4632"), MB.WOOD, 4)
	b.sway = 0.8
	b.box(0.02, h * 0.42, 0.22, x, h * 0.55, z + 0.12, col, MB.CLOTH, Vector3.ZERO, 0.1)
	b.sway = 0.0
	b.sph(0.03, x, h + 0.02, z, MB.C("e8c050"), MB.GOLD, Vector3.ONE, 5, 3)
