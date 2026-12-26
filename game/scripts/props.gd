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
	b.cyl(0.018, 0.026, h, x, 0, z, MB.C("5a4632"), MB.WOOD, 5)
	b.box(0.07, 0.045, 0.07, x, 0, z, MB.C("a89f90"), MB.STONE)
	b.box(0.15, 0.018, 0.15, x, h, z, MB.C("6b4a30"), MB.WOOD)
	b.box(0.095, 0.11, 0.095, x, h + 0.018, z, MB.C("ffc060"), MB.GLOW, Vector3.ZERO, 0.0)
	for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
		b.box(0.014, 0.11, 0.014, x + c.x * 0.049, h + 0.018, z + c.y * 0.049, MB.C("4a3222"))
	b.hip(0.21, 0.09, 0.21, x, h + 0.125, z, MB.C("7a5234"), 0.0, false, MB.COL)
	b.cyl(0.0, 0.016, 0.05, x, h + 0.2, z, MB.C("e8c050"), MB.GOLD, 4)

## Post-and-rail fence with pointed posts.
static func fence(b: MB, x0: float, z0: float, x1: float, z1: float, h := 0.26, col := Color(0.5, 0.39, 0.27)) -> void:
	var d := Vector2(x1 - x0, z1 - z0)
	var ln := d.length()
	var n := maxi(1, int(round(ln / 0.34)))
	var ry := -atan2(d.y, d.x)
	for i in n + 1:
		var t := float(i) / n
		b.cyl(0.02, 0.023, h + 0.03, x0 + d.x * t, 0, z0 + d.y * t, col, MB.WOOD, 4)
		b.cyl(0.0, 0.02, 0.035, x0 + d.x * t, h + 0.03, z0 + d.y * t, col.lightened(0.2), MB.WOOD, 4)
	for k in 2:
		b.box(ln, 0.028, 0.02, (x0 + x1) * 0.5, h * (0.4 + 0.42 * k), (z0 + z1) * 0.5, col.lightened(0.1 + 0.06 * k), MB.WOOD, Vector3(0, ry, 0))

static func sampan(b: MB, col := Color(0.48, 0.34, 0.22)) -> void:
	# small river boat pointing along +z
	b.box(0.34, 0.1, 1.0, 0, 0, 0, col, MB.WOOD)
	b.box(0.26, 0.1, 0.3, 0, 0.02, 0.6, col.darkened(0.1), MB.WOOD, Vector3(-0.35, 0, 0))
	b.box(0.26, 0.1, 0.3, 0, 0.02, -0.6, col.darkened(0.1), MB.WOOD, Vector3(0.35, 0, 0))
	b.box(0.36, 0.02, 0.1, 0, 0.1, 0.15, col.lightened(0.15), MB.WOOD)
	b.box(0.36, 0.02, 0.1, 0, 0.1, -0.2, col.lightened(0.15), MB.WOOD)

## Slatted crate with corner battens.
static func crate(b: MB, x: float, y: float, z: float, s := 0.2, col := Color(0.62, 0.47, 0.3)) -> void:
	b.box(s * 0.94, s * 0.96, s * 0.94, x, y, z, col, MB.WOOD)
	for k in 2:
		b.box(s, s * 0.12, s, x, y + s * 0.86 * k, z, col.darkened(0.25), MB.WOOD)
	for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
		b.box(s * 0.12, s * 0.8, s * 0.12, x + c.x * s * 0.45, y + s * 0.1, z + c.y * s * 0.45, col.darkened(0.25), MB.WOOD)

## Plump tied sack.
static func sack(b: MB, x: float, y: float, z: float, col := Color(0.78, 0.7, 0.52)) -> void:
	b.sph(0.1, x, y + 0.075, z, col, MB.PANDAN, Vector3(1, 0.8, 0.8), 7, 5)
	b.cyl(0.04, 0.016, 0.04, x, y + 0.145, z, col.lightened(0.12), MB.COL, 5)
	b.cyl(0.021, 0.021, 0.012, x, y + 0.14, z, MB.C("7a4a2c"), MB.COL, 5)

## Bellied cask with hoops.
static func barrel(b: MB, x: float, y: float, z: float) -> void:
	b.lathe(PackedVector2Array([Vector2(0.066, 0), Vector2(0.085, 0.07), Vector2(0.085, 0.13), Vector2(0.066, 0.2)]), x, y, z, MB.C("8f6640"), MB.WOOD, 8)
	for k in 2:
		b.cyl(0.082, 0.082, 0.014, x, y + 0.035 + 0.115 * k, z, MB.C("4c3a2c"), MB.COL, 8)

## Woven basket with a rolled rim, optionally heaped with something.
static func basket(b: MB, x: float, y: float, z: float, fill := Color(-1, 0, 0)) -> void:
	b.cyl(0.085, 0.06, 0.1, x, y, z, MB.C("c8a468"), MB.WEAVE, 8)
	b.torus(0.084, 0.011, x, y + 0.1, z, MB.C("94703e"), MB.COL, 8, 3)
	if fill.r >= 0.0:
		b.sph(0.076, x, y + 0.095, z, fill, MB.COL, Vector3(1, 0.5, 1), 7, 4, 0.25, 3)

## Small earthen water jar.
static func jar(b: MB, x: float, y: float, z: float, col := Color(0.45, 0.3, 0.22)) -> void:
	b.lathe(PackedVector2Array([Vector2(0.045, 0), Vector2(0.086, 0.075), Vector2(0.078, 0.13), Vector2(0.036, 0.165), Vector2(0.05, 0.195)]), x, y, z, col, MB.GLAZE, 8)
	b.cyl(0.036, 0.036, 0.002, x, y + 0.196, z, col.darkened(0.6), MB.COL, 6)

## Swallow-tailed banner on a gilt-tipped pole.
static func banner(b: MB, x: float, z: float, h: float, col: Color) -> void:
	b.cyl(0.012, 0.018, h, x, 0, z, MB.C("6b4a30"), MB.WOOD, 5)
	b.box(0.016, 0.016, 0.27, x, h * 0.965, z + 0.12, MB.C("6b4a30"), MB.WOOD)
	b.sway = 0.6
	b.box(0.014, h * 0.36, 0.22, x, h * 0.6, z + 0.13, col, MB.SONGKET, Vector3.ZERO, 0.1)
	for s: float in [-1.0, 1.0]:
		b.box(0.014, h * 0.09, 0.08, x, h * 0.515, z + 0.13 + s * 0.07, col.darkened(0.08), MB.CLOTH, Vector3.ZERO, 0.1)
	b.sway = 0.0
	b.sph(0.027, x, h + 0.025, z, MB.C("e8c050"), MB.GOLD, Vector3(1, 1.5, 1), 5, 3)

# ---------- yard and shop pieces ----------

## Big glazed water jar (tempayan) with a coconut-shell dipper on its lid.
static func tempayan(b: MB, x: float, y: float, z: float, col := Color(0.5, 0.29, 0.18)) -> void:
	b.lathe(PackedVector2Array([Vector2(0.065, 0), Vector2(0.118, 0.09), Vector2(0.112, 0.17), Vector2(0.07, 0.22), Vector2(0.086, 0.245)]), x, y, z, col, MB.GLAZE, 9)
	b.cyl(0.078, 0.082, 0.014, x, y + 0.245, z, MB.C("a87f4e"), MB.WOOD, 8)
	b.sph(0.026, x, y + 0.268, z, MB.C("5c3b22"), MB.COL, Vector3(1, 0.8, 1), 5, 3)
	b.box(0.1, 0.009, 0.011, x + 0.06, y + 0.262, z, MB.C("a87f4e"), MB.COL)

## Washing line between two forked poles, hung with sarongs and batik.
static func clothesline(b: MB, x0: float, z0: float, x1: float, z1: float, pick := 0) -> void:
	var v := Vector2(x1 - x0, z1 - z0)
	var ln := v.length()
	var ry := -atan2(v.y, v.x)
	var pal := [MB.C("c23a34"), MB.C("2f7fa0"), MB.C("eab13c"), MB.C("7a3f86"), MB.C("3c8f5e")]
	b.cyl(0.012, 0.016, 0.44, x0, 0, z0, MB.C("7a5c3c"), MB.WOOD, 4)
	b.cyl(0.012, 0.016, 0.44, x1, 0, z1, MB.C("7a5c3c"), MB.WOOD, 4)
	b.box(ln, 0.01, 0.01, (x0 + x1) * 0.5, 0.415, (z0 + z1) * 0.5, MB.C("d8c49a"), MB.COL, Vector3(0, ry, 0))
	b.sway = 0.5
	for k in 3:
		var t := 0.2 + 0.3 * k
		var hh: float = [0.24, 0.19, 0.26][k]
		b.box(ln * 0.25, hh, 0.012, x0 + v.x * t, 0.424 - hh, z0 + v.y * t, pal[(k + pick) % pal.size()], [MB.CLOTH, MB.SONGKET, MB.CLOTH][k], Vector3(0, ry, 0), 0.1)
	b.sway = 0.0

## Neat stack of split firewood between two stakes; ry turns the row.
static func firewood(b: MB, x: float, y: float, z: float, ry := 0.0) -> void:
	var c := cos(ry)
	var s := sin(ry)
	for r in 3:
		for k in 4 - r:
			var o := (k - (3 - r) * 0.5) * 0.085
			b.cyl(0.04, 0.04, 0.24, x + o * c - 0.12 * s, y + 0.04 + r * 0.068, z - o * s - 0.12 * c, [MB.C("d9a566"), MB.C("eec08a"), MB.C("c08a52")][(k + r) % 3], MB.COL, 5, Vector3(PI * 0.5, ry, 0), 0.62)

## Bell-shaped bamboo coop (serkap) with a chick beside it.
static func serkap(b: MB, x: float, y: float, z: float) -> void:
	b.lathe(PackedVector2Array([Vector2(0.15, 0), Vector2(0.14, 0.09), Vector2(0.09, 0.16), Vector2(0.03, 0.19), Vector2(0.036, 0.22)]), x, y, z, MB.C("cda562"), MB.WEAVE, 9)
	b.sph(0.032, x + 0.05, y + 0.032, z + 0.21, MB.C("ffd95a"), MB.COL, Vector3(1.1, 1, 1), 5, 3)
	b.sph(0.02, x + 0.065, y + 0.07, z + 0.225, MB.C("ffd95a"), MB.COL, Vector3.ONE, 4, 3)

## Hollowed-log rice mortar (lesung) with its pestle.
static func lesung(b: MB, x: float, y: float, z: float) -> void:
	b.lathe(PackedVector2Array([Vector2(0.09, 0), Vector2(0.06, 0.06), Vector2(0.1, 0.17), Vector2(0.07, 0.17), Vector2(0.05, 0.13)]), x, y, z, MB.C("8a6040"), MB.WOOD, 8)
	b.cyl(0.066, 0.066, 0.004, x, y + 0.145, z, MB.C("f4ecd2"), MB.COL, 7)
	b.cyl(0.024, 0.02, 0.36, x + 0.02, y + 0.12, z, MB.C("c79a62"), MB.WOOD, 5, Vector3(0.2, 0, -0.22))

## Slanting bamboo rack with fish drying in the sun.
static func drying_rack(b: MB, x: float, z: float, ry := 0.0) -> void:
	var old := b.base
	b.base = old * Transform3D(Basis(Vector3.UP, ry), Vector3(x, 0, z))
	for s: float in [-1.0, 1.0]:
		b.box(0.02, 0.32, 0.02, s * 0.2, 0, -0.1, MB.C("9a7b4c"), MB.WOOD)
		b.box(0.02, 0.18, 0.02, s * 0.2, 0, 0.12, MB.C("9a7b4c"), MB.WOOD)
	b.box(0.46, 0.012, 0.29, 0, 0.235, 0.01, MB.C("d9bd82"), MB.WEAVE, Vector3(0.56, 0, 0))
	for k in 5:
		b.box(0.035, 0.014, 0.15, -0.17 + k * 0.085, 0.248, 0.015, MB.C("e4ddcf") if k % 2 == 0 else MB.C("d49a6a"), MB.COL, Vector3(0.56, 0, 0))
	b.base = old

## Standing sheaf of ripe rice tied at the waist.
static func sheaf(b: MB, x: float, y: float, z: float) -> void:
	b.lathe(PackedVector2Array([Vector2(0.075, 0), Vector2(0.034, 0.13), Vector2(0.085, 0.24), Vector2(0.05, 0.28)]), x, y, z, MB.C("e8bd55"), MB.THATCH, 7)
	b.cyl(0.042, 0.042, 0.024, x, y + 0.12, z, MB.C("a0522d"), MB.COL, 6)

## Two-wheeled handcart loaded with rice sacks.
static func cart(b: MB, x: float, z: float, ry := 0.0) -> void:
	var old := b.base
	b.base = old * Transform3D(Basis(Vector3.UP, ry), Vector3(x, 0, z))
	b.box(0.26, 0.03, 0.4, 0, 0.13, 0, MB.C("a87848"), MB.WOOD)
	for s: float in [-1.0, 1.0]:
		b.torus(0.1, 0.014, s * 0.155, 0.11, 0, MB.C("5a3c26"), MB.WOOD, 9, 3, Vector3(0, 0, PI * 0.5))
		b.box(0.016, 0.018, 0.19, s * 0.155, 0.1, 0, MB.C("7a5234"))
		b.box(0.016, 0.19, 0.018, s * 0.155, 0.015, 0, MB.C("7a5234"))
		b.box(0.02, 0.02, 0.3, s * 0.11, 0.14, 0.33, MB.C("7a5234"), MB.WOOD)
	b.sph(0.1, 0, 0.21, -0.08, MB.C("dcc592"), MB.PANDAN, Vector3(1, 0.7, 0.75), 6, 4)
	b.sph(0.1, 0, 0.21, 0.08, MB.C("c9ae78"), MB.PANDAN, Vector3(1, 0.7, 0.75), 6, 4)
	b.base = old

## Open sack with a cone of ground spice.
static func spice(b: MB, x: float, y: float, z: float, col: Color) -> void:
	b.lathe(PackedVector2Array([Vector2(0.066, 0), Vector2(0.084, 0.06), Vector2(0.074, 0.11), Vector2(0.086, 0.125)]), x, y, z, MB.C("dcc592"), MB.PANDAN, 8)
	b.cyl(0.0, 0.072, 0.075, x, y + 0.115, z, col, MB.COL, 8)

## Trestle with rolled batik and a length of songket hanging over the front (faces +x).
static func cloth_bolts(b: MB, x: float, y: float, z: float) -> void:
	b.box(0.17, 0.14, 0.42, x, y, z, MB.C("8a5a36"), MB.WOOD)
	var pal := [MB.C("c42f4a"), MB.C("2b62a8"), MB.C("e9a72c"), MB.C("2f8f72"), MB.C("8a3f94")]
	for k in 5:
		b.cyl(0.034, 0.034, 0.18, x - 0.09, y + 0.172, z - 0.16 + k * 0.08, pal[k], MB.CLOTH, 6, Vector3(0, 0, -PI * 0.5), 0.1)
	b.box(0.01, 0.13, 0.13, x + 0.092, y + 0.02, z, MB.C("a01c30"), MB.SONGKET)

## Flowering plant in a pot.
static func plant_pot(b: MB, x: float, y: float, z: float, pot := Color(0.72, 0.4, 0.28)) -> void:
	b.cyl(0.07, 0.048, 0.1, x, y, z, pot, MB.GLAZE, 7)
	b.sway = 0.2
	b.sph(0.1, x, y + 0.17, z, MB.C("4f8f3e"), MB.COL, Vector3(1, 0.95, 1), 6, 4, 0.4, 2)
	for k in 3:
		b.sph(0.03, x + [0.06, -0.03, 0.03][k], y + [0.22, 0.25, 0.17][k], z + [0.03, 0.05, 0.09][k], [MB.C("e8364a"), MB.C("ff8fb0"), MB.C("e8364a")][k], MB.COL, Vector3.ONE, 4, 3)
	b.sway = 0.0

## Domed rattan birdcage hanging from (x, y, z).
static func birdcage(b: MB, x: float, y: float, z: float) -> void:
	b.sway = 0.2
	b.box(0.008, 0.06, 0.008, x, y - 0.06, z, MB.C("5a4632"))
	b.lathe(PackedVector2Array([Vector2(0.06, 0), Vector2(0.066, 0.09), Vector2(0.04, 0.13), Vector2(0.0, 0.145)]), x, y - 0.205, z, MB.C("e0b768"), MB.WEAVE, 7)
	b.cyl(0.07, 0.07, 0.014, x, y - 0.212, z, MB.C("8a5a36"), MB.WOOD, 7)
	b.sway = 0.0

## Carved garden lantern of pale stone.
static func stone_lantern(b: MB, x: float, y: float, z: float) -> void:
	var c := MB.C("c9c3b4")
	b.lathe(PackedVector2Array([Vector2(0.085, 0), Vector2(0.07, 0.04), Vector2(0.034, 0.06), Vector2(0.034, 0.22), Vector2(0.075, 0.26)]), x, y, z, c, MB.COL, 7)
	b.box(0.085, 0.09, 0.085, x, y + 0.26, z, MB.C("ffc060"), MB.GLOW, Vector3.ZERO, 0.0)
	b.cyl(0.02, 0.125, 0.07, x, y + 0.35, z, c, MB.COL, 6)
	b.sph(0.024, x, y + 0.435, z, c, MB.COL, Vector3.ONE, 4, 3)
