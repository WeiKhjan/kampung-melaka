class_name ModelsTrophyA
extends RefCounted
## Trophies of the short runs (Cabaran): decorative buildings that are won, not bought. Each has three looks:
## 0 for a bronze medal, 1 for silver, 2 for gold. Footprint 2 x 2 tiles, origin at the corner (as in ModelsDecor).
## The looks share one scheme: 0 bare timber, stone and attap; 1 tin trim and brown shingles; 2 royal gold and dark green.

const SILVER := Color(0.8, 0.82, 0.86)
const GOLD := ModelsDecor.GOLD
const LATERITE := Color(0.7, 0.36, 0.25)
const YELLOW := Color(0.98, 0.76, 0.12)   # royal cloth

# ---------- what the looks have in common ----------

static func _metal(v: int) -> Color:
	return [ModelsDecor.WD, SILVER, GOLD][v]

static func _mmat(v: int) -> float:
	return MB.WOOD if v == 0 else MB.GOLD

static func _roofc(v: int) -> Color:
	return [Color(0.66, 0.55, 0.36), Color(0.5, 0.31, 0.22), Color(0.02, 0.44, 0.31)][v]

static func _roofm(v: int) -> float:
	return MB.THATCH if v == 0 else MB.SHINGLE

## Frame at (x, y, z) whose +x runs to the right across the screen and whose +z comes toward the camera.
static func _facing(b: MB, x: float, y: float, z: float, s := 1.0) -> Transform3D:
	return ModelsDecor._in(b, x, y, z, PI * 0.25, s)

## Finial of a tiered roof: a turned wooden bud, a tin spire, a tall gilt one with a ring of leaves.
static func _crown(b: MB, x: float, y: float, z: float, v: int, tall := true) -> void:
	if v == 0:
		b.lathe(ModelsDecor._pts([0.04, 0, 0.055, 0.04, 0.02, 0.07, 0.034, 0.1, 0.0, 0.17]), x, y, z, ModelsDecor.WD, MB.WOOD, 6)
		return
	if tall:
		Models._h_spire(b, x, y, z, 0.8 if v == 1 else 1.05, _metal(v), MB.GOLD)
	else:
		b.cyl(0.0, 0.038, 0.24, x, y, z, _metal(v), MB.GOLD, 8)
	if v == 2:
		for k in 6:
			var a := TAU * k / 6.0 + PI * 0.25
			var d := Vector3(cos(a), 0, sin(a))
			var p := Vector3(x, y + 0.01, z)
			var sd := Vector3(-d.z, 0, d.x) * 0.032
			Models._w_poly(b, PackedVector3Array([p + d * 0.03, p + d * 0.08 + sd + Vector3(0, 0.05, 0), p + d * 0.13 + Vector3(0, 0.13, 0), p + d * 0.08 - sd + Vector3(0, 0.05, 0)]), GOLD, MB.LEAF, (d + Vector3(0, 0.6, 0)).normalized())

## A long cloth hanging flat, facing +z in the current frame, with a coloured hem and a pointed foot.
static func _drop(b: MB, x: float, y: float, z: float, w: float, h: float, col: Color, hem: Color) -> void:
	b.sway = 0.1
	Models._h_card(b, w, h, x, y - h, z, col, MB.SONGKET)
	Models._w_poly(b, PackedVector3Array([Vector3(x - w * 0.5, y - h, z), Vector3(x + w * 0.5, y - h, z), Vector3(x, y - h - w * 0.55, z)]), hem, MB.SILK, Vector3(0, 0, 1))
	b.sway = 0.0

## Lamp post of the gold look: turned gilt stem and a glowing glass.
static func _lamp(b: MB, x: float, y: float, z: float, h: float, col: Color) -> void:
	b.lathe(ModelsDecor._pts([0.06, 0, 0.024, 0.05, 0.02, h - 0.06, 0.05, h]), x, y, z, col, MB.GOLD, 4, Vector3(0, PI * 0.25, 0))
	b.lathe(ModelsDecor._pts([0.04, 0, 0.066, 0.05, 0.046, 0.11]), x, y + h, z, ModelsDecor.LAMP, MB.GLOW, 4, Vector3(0, PI * 0.25, 0), 0.0)
	b.cyl(0.0, 0.078, 0.08, x, y + h + 0.108, z, col, MB.GOLD, 4, Vector3(0, PI * 0.25, 0))

## Carved fringe under all four eaves of a roof w x d centred at (1, z).
static func _fret(b: MB, y: float, z: float, w: float, d: float, flare: float, col: Color) -> void:
	for a: float in [0.0, PI]:
		var o := ModelsDecor._in(b, 1.0, y, z, a)
		Models._h_fret(b, 0, 0, 0, w, d, flare, col)
		b.base = o

## Round lantern hanging from (x, y, z).
static func _lantern(b: MB, x: float, y: float, z: float, s := 1.0) -> void:
	b.sway = 0.25
	b.box(0.008, 0.06 * s, 0.008, x, y - 0.06 * s, z, ModelsDecor.WD)
	b.sph(0.062 * s, x, y - 0.112 * s, z, Color(1.0, 0.5, 0.14), MB.GLOW, Vector3(1, 0.9, 1), 9, 5, 0.0001, 0, 0.1)
	for q: float in [-0.066, -0.17]:
		b.box(0.048 * s, 0.014 * s, 0.048 * s, x, y + q * s, z, GOLD, MB.GOLD)
	b.box(0.014 * s, 0.05 * s, 0.014 * s, x, y - 0.22 * s, z, GOLD, MB.GOLD)
	b.sway = 0.0

# ---------- Rumah Api: the harbour beacon ----------

static func rumah_api(b: MB, v := 0) -> void:
	var rng := ModelsDecor._rng(810)
	var trim := _metal(v)
	var tm := _mmat(v)
	var wood: Color = [Color(0.5, 0.4, 0.29), Color(0.5, 0.31, 0.19), Color(0.5, 0.17, 0.11)][v]
	# quay: stone flags on the ground
	b.box(1.88, 0.05, 1.88, 1.0, 0, 1.0, ModelsDecor.GRANITE, MB.STONE)
	if v > 0:
		b.box(1.6, 0.035, 1.6, 1.0, 0.045, 1.0, ModelsDecor.STONEC, MB.PLASTER)
	var y0 := 0.05 if v == 0 else 0.08
	# laterite foot, battered, with a cap course
	Models._h_loft(b, 1.06, 1.06, 0.84, 0.84, 0.56 - y0, 1.0, y0, 1.0, LATERITE, MB.BRICK)
	b.box(1.14, 0.033, 1.14, 1.0, y0, 1.0, LATERITE.darkened(0.25) if v == 0 else ModelsDecor.LIME, MB.PLASTER)
	b.box(0.92, 0.05, 0.92, 1.0, 0.55, 1.0, ModelsDecor.STONEC if v == 0 else ModelsDecor.LIME, MB.PLASTER)
	if v > 0:
		b.box(0.94, 0.022, 0.94, 1.0, 0.565, 1.0, trim, MB.GOLD)
	# door on the front, two steps
	b.box(0.36, 0.4, 0.1, 1.0, y0, 1.47, wood.darkened(0.15), MB.WOOD)
	Models._h_card(b, 0.24, 0.32, 1.0, y0 + 0.03, 1.524, wood.lightened(0.18), MB.WOOD)
	ModelsDecor._bar(b, Vector3(1.0, y0 + 0.04, 1.526), Vector3(1.0, y0 + 0.34, 1.526), 0.006, ModelsDecor.WD, 3)
	b.box(0.44, 0.033, 0.14, 1.0, y0 + 0.4, 1.48, trim if v > 0 else ModelsDecor.WD, tm)
	b.box(0.44, 0.06, 0.16, 1.0, y0, 1.6, ModelsDecor.STONEC, MB.STONE)
	# timber stage leaning a little outward, posts at its corners
	Models._h_loft(b, 0.62, 0.62, 0.7, 0.7, 0.28, 1.0, 0.6, 1.0, wood.lightened(0.1), MB.WOOD)
	for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
		ModelsDecor._bar(b, Vector3(1.0 + c.x * 0.31, 0.6, 1.0 + c.y * 0.31), Vector3(1.0 + c.x * 0.47, 0.89, 1.0 + c.y * 0.47), 0.028, wood.darkened(0.25), 5)
	for a: float in [0.0, PI * 0.5]:
		var o := ModelsDecor._in(b, 1.0, 0.63, 1.0, a)
		Models._h_card(b, 0.3, 0.17, 0, 0.03, 0.352, ModelsDecor.LAMP if v > 0 else ModelsDecor.WD, MB.GLOW if v > 0 else MB.WOOD)
		for x: float in [-0.1, 0.0, 0.1]:
			b.box(0.022, 0.18, 0.02, x, 0.025, 0.355, wood.darkened(0.3), MB.WOOD)
		b.base = o
	# gallery
	var gy := 0.88
	b.box(1.04, 0.05, 1.04, 1.0, gy, 1.0, wood.lightened(0.16), MB.WOOD)
	for q: Array in [[0.0, true], [PI * 0.5, true], [PI, false], [PI * 1.5, false]]:
		var o := ModelsDecor._in(b, 1.0, gy + 0.05, 1.0, q[0])
		b.box(1.02, 0.028, 0.033, 0, 0.17, 0.49, trim if v == 2 else wood.darkened(0.1), MB.GOLD if v == 2 else MB.WOOD)
		b.box(0.033 if v > 0 else 0.045, 0.23, 0.033 if v > 0 else 0.045, 0.49, 0, 0.49, wood.darkened(0.25), MB.WOOD)
		if v > 0:
			b.cyl(0.0, 0.028, 0.06, 0.49, 0.23, 0.49, trim, MB.GOLD, 6)
		if q[1] or v > 0:
			if v == 0:   # plain crossed laths
				for s: float in [-1.0, 1.0]:
					for t: float in [-0.235, 0.235]:
						ModelsDecor._bar(b, Vector3(t - s * 0.21, 0.02, 0.49), Vector3(t + s * 0.21, 0.165, 0.49), 0.01, wood.darkened(0.1), 4)
			else:
				Models._h_card(b, 0.94, 0.14, 0, 0.025, 0.49, [wood, Color(0.88, 0.7, 0.42), GOLD][v], MB.CARVE, 1.2)
				Models._h_card(b, 1.02, 0.03, 0, -0.045, 0.523, trim, MB.GOLD)
		b.base = o
	# four posts round the fire
	var ty := gy + 0.05
	var ey := 1.62
	# (they stand at the middle of the sides, not at the corners: so none is in front of the flames)
	for k in 4:
		var o := ModelsDecor._in(b, 1.0, ty, 1.0, PI * 0.5 * k)
		b.cyl(0.03, 0.034, ey - ty, 0, 0, 0.35, wood.darkened(0.1), MB.WOOD, 7)
		if v > 0:
			b.box(0.076, 0.03, 0.076, 0, 0.42, 0.35, trim, MB.GOLD)
		for s: float in [-1.0, 1.0]:
			ModelsDecor._bar(b, Vector3(s * 0.01, ey - ty - 0.2, 0.35), Vector3(s * 0.3, ey - ty, 0.35), 0.0139, wood.darkened(0.2), 4)
		b.base = o
	# the fire basket on its stone hearth
	var iron: Color = [Color(0.24, 0.21, 0.2), Color(0.3, 0.3, 0.33), GOLD.darkened(0.12)][v]
	var im := MB.GOLD if v == 2 else MB.IRON
	b.box(0.3, 0.05, 0.3, 1.0, ty, 1.0, ModelsDecor.STONEC, MB.STONE)
	b.lathe(ModelsDecor._pts([0.1, 0, 0.035, 0.035, 0.15, 0.1]), 1.0, ty + 0.05, 1.0, iron, im, 10)
	b.cyl(0.15, 0.13, 0.1, 1.0, ty + 0.13, 1.0, Color(1.0, 0.42, 0.1), MB.GLOW, 10, Vector3.ZERO, 0.0)
	for k in 10:
		var a := TAU * k / 10.0
		ModelsDecor._bar(b, Vector3(1.0 + cos(a) * 0.145, ty + 0.13, 1.0 + sin(a) * 0.145), Vector3(1.0 + cos(a) * 0.185, ty + 0.27, 1.0 + sin(a) * 0.185), 0.011, iron, 3, im)
	b.torus(0.172, 0.013, 1.0, ty + 0.235, 1.0, trim if v > 0 else iron, MB.GOLD if v > 0 else MB.IRON, 12, 4)
	Models._w_flame(b, 1.0, ty + 0.2, 1.0, 1.35 + 0.12 * v)
	b.smoke(1.0, ty + 0.42, 1.0, Smoke.HEARTH, 0.5, 0.6)
	for k in 5:   # tongues licking up round it
		var a := TAU * k / 5.0 + 0.5
		b.lathe(ModelsDecor._pts([0.03, 0, 0.044, 0.05, 0.0, 0.16 + 0.03 * (k % 2)]), 1.0 + cos(a) * 0.095, ty + 0.2, 1.0 + sin(a) * 0.095, Color(1.0, 0.55 + 0.12 * (k % 2), 0.14), MB.FLAME, 4)
	# tiered roof
	var rc := _roofc(v)
	var rm := _roofm(v)
	b.box(0.76, 0.033, 0.76, 1.0, ey - 0.01, 1.0, wood.darkened(0.2), MB.WOOD)
	Models._h_loft(b, 0.94, 0.94, 0.36, 0.36, 0.24, 1.0, ey, 1.0, rc, rm, 0.35, 0.035, 0.035)
	b.box(0.34, 0.1, 0.34, 1.0, ey + 0.21, 1.0, [wood, ModelsDecor.LAMP, ModelsDecor.LAMP][v], [MB.WOOD, MB.GLOW, MB.GLOW][v], Vector3.ZERO, 0.1)
	if v > 0:
		for a: float in [0.0, PI * 0.5]:
			var o := ModelsDecor._in(b, 1.0, ey + 0.21, 1.0, a)
			Models._h_card(b, 0.34, 0.1, 0, 0, 0.174, trim, MB.CARVE, 1.6)
			b.base = o
	Models._h_loft(b, 0.56, 0.56, 0.03, 0.03, 0.27, 1.0, ey + 0.29, 1.0, rc.lightened(0.06), rm, 0.35, 0.03, 0.03)
	Models._h_hips(b, 0.94, 0.94, 0.36, 0.36, 0.24, 1.0, ey, 1.0, trim if v > 0 else rc.darkened(0.35), tm, 0.35, 0.035, 0.0139)
	Models._h_hips(b, 0.56, 0.56, 0.03, 0.03, 0.27, 1.0, ey + 0.29, 1.0, trim if v > 0 else rc.darkened(0.35), tm, 0.35, 0.03, 0.0139)
	if v == 2:
		_fret(b, ey - 0.005, 1.0, 0.93, 0.93, 0.035, GOLD)
	_crown(b, 1.0, ey + 0.54, 1.0, v)
	# signal pennant on a slanting spar
	var sp := Vector3(1.86, 1.72, 0.3)
	ModelsDecor._bar(b, Vector3(1.42, 0.9, 0.5), sp, 0.018, ModelsDecor.WL, 5, MB.WOOD, 0.011)
	b.sph(0.026, sp.x, sp.y, sp.z, trim if v > 0 else ModelsDecor.WD, MB.GOLD if v > 0 else MB.WOOD, Vector3.ONE, 7, 4, 0.0001)
	var across := Vector3(0.7071, 0, -0.7071)
	var flag := Vector3(1.42, 0.9, 0.5).lerp(sp, 0.97)
	Models._w_pennant(b, flag.x, flag.y, flag.z, -across, 0.38, 0.19, [Color(0.76, 0.2, 0.13), Color(0.12, 0.36, 0.52), YELLOW][v], [ModelsDecor.LIME, SILVER, Color(0.76, 0.14, 0.1)][v])
	# mooring post with its rope, coil on the flags, anchor
	for q: Array in [[1.72, 1.72, 0.44], [0.3, 1.74, 0.34]]:
		b.cyl(0.062, 0.072, q[2], q[0], 0.04, q[1], wood.darkened(0.2) if v < 2 else wood, MB.WOOD, 8)
		b.cyl(0.082, 0.078, 0.05, q[0], 0.02 + float(q[2]), q[1], trim if v > 0 else wood.darkened(0.35), tm, 8)
		b.lathe(ModelsDecor._pts([0.068, 0, 0.095, 0.017, 0.08, 0.034, 0.096, 0.051, 0.066, 0.068]), q[0], 0.23, q[1], Models.W_ROPE, MB.WEAVE, 10)
	Models._w_rope(b, Vector3(1.66, 0.25, 1.76), Vector3(0.36, 0.25, 1.78), 0.075, 0.015)
	b.lathe(ModelsDecor._pts([0.14, 0, 0.165, 0.025, 0.142, 0.05, 0.155, 0.072, 0.13, 0.096, 0.138, 0.118, 0.11, 0.14, 0.0, 0.1]), 1.7, y0, 1.26, Models.W_ROPE, MB.WEAVE, 14, Vector3.ZERO, 0.4)
	if v > 0:
		var o := b.base   # anchor leaning on the tower, ring up
		var lean := Vector3(0.3, -0.954, 0)
		b.base = o * Transform3D(Basis(Vector3(0, 0, 1), lean.cross(Vector3(0, 0, 1)), lean), Vector3(1.56, y0 + 0.28, 0.86))
		Models._w_anchor(b, 0, 0, 0, 0, 1.15)
		b.base = o
	else:
		Props._boulder(b, 0.32, 0.03, 1.3, Vector3(0.13, 0.13, 0.11), Props._g("a9a094"), rng, 0.5, 6)
		Props._boulder(b, 0.42, 0.03, 1.46, Vector3(0.08, 0.08, 0.08), Props._g("b5ac9d"), rng, 0.5, 5)
	# lanterns at the corners of the gallery, yellow cloths under it
	if v > 0:
		for c: Vector2 in ([Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1)] if v == 2 else [Vector2(1, 1)]):
			_lantern(b, 1.0 + c.x * 0.52, gy + 0.02, 1.0 + c.y * 0.52, 1.15)
	if v == 2:
		for a: float in [0.0, PI * 0.5]:
			var o := ModelsDecor._in(b, 1.0, 0, 1.0, a)
			for x: float in [-0.33, 0.33]:
				_drop(b, x, gy, 0.53, 0.15, 0.36, YELLOW, Color(0.76, 0.14, 0.1))
			b.base = o

# ---------- Tugu Helang: the sea eagle ----------

## One stiff carved feather from p along d; n is the way its broad face looks.
static func _quill(b: MB, p: Vector3, d: Vector3, n: Vector3, ln: float, w: float, col: Color, th := 0.022, mat := MB.HAIR) -> void:
	d = d.normalized()
	n = (n - d * n.dot(d)).normalized()
	var old := b.base
	b.base = old * Transform3D(Basis(d.cross(n), d, n), p)
	b.extrude(ModelsDecor._pts([-w * 0.3, 0, w * 0.3, 0, w * 0.5, ln * 0.66, 0, ln, -w * 0.5, ln * 0.62]), th, 0, 0, 0, col, mat, Vector3.ZERO, 0.14)
	b.base = old

## Brahminy kite about to take off: looks toward local +x, feet at the origin, wings half open.
static func _eagle(b: MB, v: int) -> void:
	var red: Color = [Color(0.5, 0.25, 0.14), Color(0.6, 0.25, 0.11), Color(0.68, 0.25, 0.08)][v]
	var dark := Color(0.2, 0.1, 0.07)
	var white: Color = [Color(0.88, 0.84, 0.76), Color(0.95, 0.93, 0.88), Color(0.98, 0.96, 0.91)][v]
	var beak := Color(0.96, 0.7, 0.12)
	var claw := beak if v < 2 else GOLD
	# body: chestnut behind and below, white from the breast up
	ModelsBorneo._swell(b, ModelsDecor._pts([-0.25, 0.13, -0.17, 0.2, -0.07, 0.31, 0.02, 0.43, 0.08, 0.55, 0.12, 0.64, 0.155, 0.71, 0.2, 0.76, 0.255, 0.775, 0.3, 0.765]),
		ModelsDecor._pts([0.05, 0.07, 0.105, 0.115, 0.15, 0.155, 0.16, 0.165, 0.135, 0.14, 0.098, 0.105, 0.092, 0.096, 0.1, 0.098, 0.078, 0.075, 0.03, 0.03]), [red, red, red, white, white, white, white, white, white], 12, MB.FEATHER)
	b.sph(0.16, -0.05, 0.45, 0, red, MB.FEATHER, Vector3(0.78, 1.25, 1.0), 12, 7, 0.0001)   # mantle
	# hooked beak, brows, eyes
	b.tube(PackedVector3Array([Vector3(0.265, 0.768, 0), Vector3(0.34, 0.768, 0), Vector3(0.385, 0.735, 0), Vector3(0.388, 0.68, 0)]), 0.046, beak if v < 2 else GOLD, MB.PEEL if v < 2 else MB.GOLD, 7, 0.006)
	b.tube(PackedVector3Array([Vector3(0.27, 0.735, 0), Vector3(0.335, 0.728, 0)]), 0.028, beak.darkened(0.15), MB.PEEL, 6, 0.014)
	for s: float in [-1.0, 1.0]:
		b.sph(0.02, 0.247, 0.79, s * 0.068, Color(0.08, 0.06, 0.05), MB.COL, Vector3.ONE, 6, 4, 0.0001)
		ModelsDecor._bar(b, Vector3(0.19, 0.835, s * 0.085), Vector3(0.29, 0.805, s * 0.05), 0.015, white.darkened(0.12), 5, MB.COL, 0.008)
	# legs: feathered thighs, yellow shanks and gripping toes
	for s: float in [-1.0, 1.0]:
		var hip := Vector3(0.0, 0.3, s * 0.1)
		b.tube(PackedVector3Array([hip, Vector3(0.05, 0.2, s * 0.115), Vector3(0.03, 0.11, s * 0.12)]), 0.0695, red.darkened(0.1), MB.FEATHER, 8, 0.036)
		ModelsDecor._bar(b, Vector3(0.03, 0.13, s * 0.12), Vector3(0.05, 0.025, s * 0.12), 0.024, claw, 6, MB.PEEL if v < 2 else MB.GOLD)
		for a: float in [-0.5, 0.0, 0.5, PI]:
			var d := Vector3(cos(a), 0, sin(a))
			var f := Vector3(0.05, 0.03, s * 0.12)
			var tip := f + d * (0.12 if a < 3.0 else 0.07) - Vector3(0, 0.005, 0)
			ModelsDecor._bar(b, f, tip, 0.023, claw, 6, MB.PEEL if v < 2 else MB.GOLD, 0.015)
			ModelsDecor._bar(b, tip, tip + d * 0.03 - Vector3(0, 0.05, 0), 0.0139, Color(0.12, 0.1, 0.1), 4, MB.COL, 0.002)
	# fanned tail, pale at the tips
	for k in 7:
		var a := (k - 3) * 0.23
		var d := Vector3(-cos(a) * 0.86, -0.4 - 0.04 * absf(k - 3), sin(a) * 1.05).normalized()
		var p := Vector3(-0.17, 0.2 + 0.006 * (k % 2), (k - 3) * 0.016)
		_quill(b, p, d, Vector3(-0.3, 1, 0), 0.42, 0.125, white.darkened(0.06) if v < 2 else GOLD, 0.014)
		_quill(b, p + Vector3(0, 0.002, 0), d, Vector3(-0.3, 1, 0), 0.37, 0.13, red.darkened(0.1 * (k % 2)), 0.026)
	# wings
	for s: float in [-1.0, 1.0]:
		var sh := Vector3(-0.01, 0.52, s * 0.1)
		var el := Vector3(-0.07, 0.68, s * 0.27)
		var wr := Vector3(0.0, 0.88, s * 0.42)
		var n := Vector3(1, 0.12, -s * 0.18)
		for k in 7:   # long flight feathers fan out from the wrist, black at the ends
			var a := lerpf(0.1, 1.75, k / 6.0)
			var d := Vector3(-0.1 - 0.05 * k, cos(a), s * sin(a))
			var p := wr + Vector3(-0.004 * k, -0.02, 0) - d * 0.03
			_quill(b, p, d, n, 0.5 - 0.018 * absf(k - 1.5), 0.115, dark if k < 5 else dark.lerp(red, 0.5), 0.016)
			_quill(b, p, d, n, 0.29 - 0.01 * k, 0.12, red.darkened(0.12 * (k % 2)), 0.024)
		for k in 6:   # shorter ones along the arm
			var t := k / 5.0
			var a := lerpf(1.9, 2.75, t)
			var d := Vector3(-0.42, cos(a), s * sin(a))
			var p := wr.lerp(el, minf(t * 2.0, 1.0)).lerp(sh, maxf(t * 2.0 - 1.0, 0.0)) - Vector3(0.01 + 0.004 * k, 0, 0)
			_quill(b, p, d, n, lerpf(0.4, 0.27, t), 0.12, red.darkened(0.06 + 0.12 * (k % 2)), 0.018)
		for k in 8:   # coverts: a row of scales, lighter; gilt at the highest look
			var t := k / 7.0
			var a := lerpf(0.9, 2.6, t)
			var d := Vector3(-0.2, cos(a), s * sin(a))
			var p := wr.lerp(el, minf(t * 2.0, 1.0)).lerp(sh, maxf(t * 2.0 - 1.0, 0.0))
			_quill(b, p, d, n, 0.16, 0.115, red.lightened(0.14) if v < 2 else GOLD, 0.0299, MB.HAIR if v < 2 else MB.GOLD)
		b.tube(PackedVector3Array([sh, el, wr, wr + Vector3(0.01, 0.06, s * 0.03)]), 0.068, red.lightened(0.05), MB.FEATHER, 8, 0.03)

static func tugu_helang(b: MB, v := 0) -> void:
	var rng := ModelsDecor._rng(820)
	var trim := _metal(v)
	var stone: Color = [ModelsDecor.GRANITE, ModelsDecor.STONEC, ModelsDecor.LIME][v]
	var rock := Props._g("a7a096")
	# round basin: a ring of field stones about dry sand, then a dressed kerb about shallow water, then a gilded one
	var wy: float = [0.055, 0.11, 0.13][v]   # height of the sand or the water
	var rim := wy + 0.07
	if v == 0:
		b.cyl(0.9, 0.92, 0.05, 1.0, 0, 1.0, Color(0.72, 0.62, 0.43), MB.EARTH, 22)
		for k in 20:
			var a := TAU * k / 20.0
			var s := 0.085 + 0.025 * Models._w_h(k, 21)
			Props._boulder(b, 1.0 + cos(a) * 0.88, -0.02, 1.0 + sin(a) * 0.88, Vector3(s, 0.15 + 0.05 * Models._w_h(k, 22), s), Props._g("b5ac9d").darkened(0.2 * Models._w_h(k, 23)), rng, 0.35, 5)
	else:
		b.lathe(ModelsDecor._pts([0.98, 0, 0.98, 0.04, 0.94, 0.045, 0.94, rim - 0.035, 0.97, rim - 0.03, 0.97, rim, 0.81, rim, 0.81, wy - 0.01]), 1.0, 0, 1.0, stone, MB.PLASTER, 22, Vector3.ZERO, 0.15)
		b.torus(0.965, 0.0139, 1.0, rim - 0.012, 1.0, trim, MB.GOLD, 22, 4)
	if v > 0:
		for k in 16:   # carved panels round the basin
			var a := TAU * k / 16.0
			var o := ModelsDecor._in(b, 1.0, 0, 1.0, a)
			Models._h_card(b, 0.3, rim - 0.09, 0, 0.05, 0.948, trim, MB.CARVE, 1.3)
			b.base = o
	ModelsDecor._patch(b, 1.0, wy, 1.0, 0.83, Color(0.87, 0.77, 0.56) if v == 0 else ModelsDecor.WATER, MB.EARTH if v == 0 else MB.PADDY, 22, 0.0, 0)
	if v == 0:
		for k in 2:   # raked ripples in the sand
			ModelsHall._ring(b, 1.0, wy + 0.003, 1.0, 0.58 + 0.12 * k, 0.592 + 0.12 * k, 22, [Color(0.72, 0.62, 0.43)])
	else:
		ModelsHall._ring(b, 1.0, wy + 0.003, 1.0, 0.5, 0.56, 20, [Color(0.78, 0.92, 0.92), Color(0.6, 0.82, 0.84)])
		ModelsHall._ring(b, 1.0, wy + 0.003, 1.0, 0.68, 0.692, 22, [Color(0.45, 0.72, 0.76)])
	# the sea rock, wet and weedy at the foot
	Props._boulder(b, 0.98, 0.0, 0.98, Vector3(0.42, 0.78, 0.4), rock, rng, 0.25, 9)
	for q: Array in [[1.34, 1.2, 0.22, 0.42], [0.72, 1.32, 0.2, 0.34], [1.22, 0.6, 0.2, 0.44], [0.58, 0.86, 0.17, 0.3], [1.1, 1.42, 0.15, 0.2]]:
		Props._boulder(b, q[0], 0.0, q[1], Vector3(q[2], q[3], q[2]), rock.darkened(0.12 * rng.randf()), rng, 0.4, 7)
	# shells, pebbles and a starfish
	for k in 7:
		var a := TAU * k / 7.0 + 0.3
		var r := 0.7 + 0.05 * Models._w_h(k, 5)
		var s := 0.04 + 0.02 * Models._w_h(k, 6)
		Props._boulder(b, 1.0 + cos(a) * r, wy - 0.01, 1.0 + sin(a) * r, Vector3(s * 1.2, s, s), [Props._g("d8cdb8"), Props._g("9a9088"), Props._g("c9a98c")][k % 3], rng, 0.0, 5)
	for q: Array in [[1.5, 1.5, 1.0, 1.15], [0.42, 1.4, 2.2, 0.95], [1.66, 0.76, 0.2, 0.95]]:
		var o := ModelsDecor._in(b, q[0], wy, q[1], q[2], q[3])
		_shell(b, Color(0.99, 0.9, 0.82), Color(0.93, 0.56, 0.46))
		b.base = o
	var star := ModelsDecor._in(b, 1.08, wy + 0.01, 1.7, 0.4)
	for k in 5:
		var d := Vector3(cos(TAU * k / 5.0), 0, sin(TAU * k / 5.0))
		ModelsDecor._bar(b, Vector3(0, 0.012, 0), d * 0.1, 0.026, Color(0.92, 0.42, 0.2), 4, MB.PEEL, 0.008)
	b.base = star
	# the eagle
	var old := ModelsDecor._in(b, 1.0, 0.745, 1.0, -PI * 0.25 - 0.36, 1.04)
	_eagle(b, v)
	if v > 0:   # its catch
		Models._w_fish(b, 0.09, 0.005, -0.23, 0.46, [Color.WHITE, Color(0.72, 0.78, 0.84), Color(1.0, 0.74, 0.16)][v], true)
	b.base = old
	if v > 0:   # lotus on the water
		for q: Array in [[0.34, 0.7, 0.8], [1.6, 1.24, 1.0]]:
			ModelsDecor._bloom(b, Vector3(q[0], wy + 0.03, q[1]), Vector3.UP, 0.1, Color(1.0, 0.85, 0.3), Color(0.96, 0.6, 0.72), 7, 0.44, 0.6)
			Props.lily_pad(b, Vector3(float(q[0]) + 0.09, wy + 0.008, float(q[1]) + 0.03), Vector3.UP, 0.07, 0.0, q[2], Props._g("4f8f3e"))
	if v == 1:   # tin balls on four stones of the kerb
		for k in 4:
			var a := PI * 0.5 * k + PI * 0.25
			b.box(0.14, 0.033, 0.14, 1.0 + cos(a) * 0.885, rim, 1.0 + sin(a) * 0.885, stone, MB.PLASTER, Vector3(0, -a, 0))
			b.sph(0.062, 1.0 + cos(a) * 0.885, rim + 0.09, 1.0 + sin(a) * 0.885, SILVER, MB.GOLD, Vector3.ONE, 9, 6, 0.0001)
	elif v == 2:   # lamps there instead
		for k in 4:
			var a := PI * 0.5 * k + PI * 0.25
			b.box(0.15, 0.033, 0.15, 1.0 + cos(a) * 0.885, rim, 1.0 + sin(a) * 0.885, stone, MB.PLASTER, Vector3(0, -a, 0))
			_lamp(b, 1.0 + cos(a) * 0.885, rim + 0.033, 1.0 + sin(a) * 0.885, 0.32, GOLD)

## Scallop lying open side down: ribs fanning from the hinge.
static func _shell(b: MB, c0: Color, c1: Color) -> void:
	for k in 7:
		var u := Vector3(sin((k - 3.5) * 0.36), 0, cos((k - 3.5) * 0.36))
		var w := Vector3(sin((k - 2.5) * 0.36), 0, cos((k - 2.5) * 0.36))
		var c := c0 if k % 2 == 0 else c1
		var up := Vector3(0, 0.05, 0)
		Models._w_poly(b, PackedVector3Array([Vector3(0, 0.02, 0), u * 0.07 + up, w * 0.07 + up]), c.darkened(0.08), MB.GLAZE, Vector3(0, 1, -0.3).normalized())
		Models._w_poly(b, PackedVector3Array([u * 0.07 + up, w * 0.07 + up, w * 0.13, u * 0.13]), c, MB.GLAZE, (u + w + Vector3(0, 2.0, 0)).normalized())

# ---------- Astaka Juara: the champions' pavilion ----------

static func astaka_juara(b: MB, v := 0) -> void:
	var trim := _metal(v)
	var tm := _mmat(v)
	var wood: Color = [Color(0.5, 0.39, 0.27), Color(0.5, 0.29, 0.17), Color(0.5, 0.14, 0.09)][v]
	var stone: Color = [ModelsDecor.GRANITE, ModelsDecor.STONEC, ModelsDecor.LIME][v]
	var cz := 0.92
	# two steps of stone, a timber floor, stairs to the front
	b.box(1.94, 0.1, 1.74, 1.0, 0, cz, stone.darkened(0.08), MB.STONE if v == 0 else MB.PLASTER)
	b.box(1.5, 0.14, 1.36, 1.0, 0.1, cz, LATERITE if v == 0 else stone, MB.BRICK if v == 0 else MB.PLASTER)
	b.box(1.58, 0.05, 1.44, 1.0, 0.24, cz, wood.lightened(0.2), MB.WOOD)
	var fy := 0.29
	if v > 0:
		for q: Array in [[0.0, 0.68, 1.46], [PI * 0.5, 0.75, 1.32], [PI, 0.68, 1.46], [PI * 1.5, 0.75, 1.32]]:
			var o := ModelsDecor._in(b, 1.0, 0.115, cz, q[0])
			Models._h_card(b, q[2], 0.11, 0, 0, float(q[1]) + 0.004, trim if v == 2 else Color(0.62, 0.36, 0.2), MB.CARVE, 1.2)
			b.base = o
	for k in 3:
		b.box(0.52, 0.29 - 0.075 * k - 0.03, 0.12, 1.0, 0, 1.68 + 0.11 * k, stone if v > 0 else stone.lightened(0.08), MB.PLASTER if v > 0 else MB.STONE)
	# posts, beams
	var px := 0.62
	var pz := 0.4
	var ey := 1.4
	for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var x := 1.0 + c.x * px
		var z := cz + c.y * pz
		b.box(0.11, 0.033, 0.11, x, fy, z, trim if v > 0 else ModelsDecor.STONEC, MB.GOLD if v > 0 else MB.STONE)
		b.cyl(0.034, 0.038, ey - fy, x, fy, z, wood, MB.WOOD if v < 2 else MB.WOOD, 8)
		if v > 0:
			if c.x == c.y:   # (the other two wear the curtains)
				b.box(0.086, 0.032, 0.086, x, fy + 0.3, z, trim, MB.GOLD)
			b.box(0.1, 0.033, 0.1, x, ey - 0.09, z, trim, MB.GOLD)
	for s: float in [-1.0, 1.0]:
		b.box(px * 2.0 + 0.2, 0.055, 0.055, 1.0, ey - 0.05, cz + s * pz, wood.darkened(0.12), MB.WOOD)
		b.box(0.055, 0.055, pz * 2.0 + 0.2, 1.0 + s * px, ey - 0.05, cz, wood.darkened(0.12), MB.WOOD)
	# roof: a swept skirt, a carved neck, and a saddle ridge above it
	var rc := _roofc(v)
	var rm := _roofm(v)
	Models._h_loft(b, 1.7, 1.26, 0.94, 0.56, 0.25, 1.0, ey, cz, rc, rm, 0.35, 0.06, 0.04)
	Models._h_hips(b, 1.7, 1.26, 0.94, 0.56, 0.25, 1.0, ey, cz, trim if v > 0 else rc.darkened(0.35), tm, 0.35, 0.06, 0.0139)
	b.box(0.92, 0.12, 0.54, 1.0, ey + 0.22, cz, [wood, Color(0.88, 0.7, 0.42), Color(0.5, 0.12, 0.08)][v], MB.WOOD if v == 0 else MB.WOOD)
	if v > 0:
		for q: Array in [[0.0, 0.27, 0.9], [PI * 0.5, 0.46, 0.52], [PI, 0.27, 0.9], [PI * 1.5, 0.46, 0.52]]:
			var o := ModelsDecor._in(b, 1.0, ey + 0.235, cz, q[0])
			Models._h_card(b, q[2], 0.095, 0, 0, float(q[1]) + 0.005, [wood, Color(0.5, 0.29, 0.17), GOLD][v], MB.CARVE, 1.4)
			b.base = o
	var ry := ey + 0.33
	b.roof(1.26, 0.32, 0.8, 1.0, ry, cz, rc.lightened(0.05), false, 0.35, 0.12, 0.04, 0.045, rm, true, wood.lightened(0.15), 0.1)
	b.tube(PackedVector3Array([Vector3(0.36, ry + 0.45, cz), Vector3(0.62, ry + 0.36, cz), Vector3(1.0, ry + 0.325, cz), Vector3(1.38, ry + 0.36, cz), Vector3(1.64, ry + 0.45, cz)]), 0.03, trim if v > 0 else rc.darkened(0.35), tm if v > 0 else MB.THATCH, 6)
	# upswept ridge ends
	for s: float in [-1.0, 1.0]:
		var h := 0.09 + 0.045 * v
		b.tube(PackedVector3Array([Vector3(1.0 + s * 0.62, ry + 0.44, cz), Vector3(1.0 + s * 0.72, ry + 0.48 + h * 0.5, cz), Vector3(1.0 + s * 0.73, ry + 0.48 + h * 1.3, cz)]), 0.028, trim, tm, 6, 0.008)
	if v > 0:
		for s: float in [-1.0, 1.0]:
			Models._h_strip(b, PackedVector3Array([Vector3(1.636, ry + 0.04, cz + s * 0.4), Vector3(1.636, ry + 0.19, cz + s * 0.18), Vector3(1.636, ry + 0.44, cz + s * 0.01)]), 0.05, Vector3(1, 0, 0), trim, MB.GOLD)
		_fret(b, ey - 0.01, cz, 1.69, 1.25, 0.06, trim)
	if v == 2:
		_crown(b, 1.0, ry + 0.34, cz, 2, false)
	_prize(b, 1.0, fy, cz + 0.12, v)
	# yellow cloth gathered at two posts, clear of the prize
	if v > 0:
		_curtain(b, 1.0 - px, cz + pz, ey - 0.06, fy)
		_curtain(b, 1.0 + px, cz - pz, ey - 0.06, fy)
	# lanterns hang from the eaves
	if v > 0:
		for q: Vector2 in ([Vector2(-0.76, 0.54), Vector2(0.76, -0.54), Vector2(0.78, 0.0)] if v == 2 else [Vector2(-0.76, 0.54), Vector2(0.76, -0.54)]):
			_lantern(b, 1.0 + q.x, ey + (0.03 if q.x * q.y != 0.0 else 0.0), cz + q.y, 1.3)
	# on the lower step: pots of flowers; a royal umbrella and lamps for the gold
	if v == 0:
		for x: float in [0.62, 1.38]:
			Props.jar(b, x, 0.0, 1.88, Color(0.6, 0.36, 0.25))
	else:
		for x: float in ([0.16, 1.84] if v == 1 else [1.84]):
			Props.plant_pot(b, x, 0.1, 1.66, Color(0.16, 0.36, 0.5))
	if v == 2:
		b.cyl(0.0139, 0.018, 1.0, 0.24, 0.1, 1.62, Color(0.6, 0.15, 0.1), MB.WOOD, 6)
		b.cyl(0.215, 0.22, 0.05, 0.24, 0.97, 1.62, YELLOW, MB.SONGKET, 14)
		b.cyl(0.0, 0.225, 0.13, 0.24, 1.02, 1.62, YELLOW, MB.SONGKET, 14)
		b.cyl(0.0, 0.024, 0.11, 0.24, 1.13, 1.62, GOLD, MB.GOLD, 6)
		for x: float in [0.66, 1.34]:
			_lamp(b, x, 0.1, 1.74, 0.3, GOLD)
		for k in 3:   # carpet down the stairs
			b.box(0.3, 0.008, 0.125, 1.0, 0.26 - 0.075 * k, 1.68 + 0.11 * k, Color(0.62, 0.07, 0.12), MB.SONGKET, Vector3.ZERO, 0.0)
			Models._h_card(b, 0.3, 0.075, 1.0, 0.187 - 0.075 * k, 1.743 + 0.11 * k, Color(0.62, 0.07, 0.12), MB.SONGKET)
		b.box(0.3, 0.006, 0.5, 1.0, fy, 1.36, Color(0.62, 0.07, 0.12), MB.SONGKET, Vector3.ZERO, 0.0)

## Yellow curtain gathered against a post.
static func _curtain(b: MB, x: float, z: float, y1: float, y0: float) -> void:
	var h := y1 - y0
	b.lathe(ModelsDecor._pts([0.08, 0, 0.045, h * 0.42, 0.08, h * 0.72, 0.09, h]), x, y0, z, YELLOW, MB.SONGKET, 8, Vector3.ZERO, 0.3)
	b.cyl(0.055, 0.055, 0.03, x, y0 + h * 0.41, z, Color(0.76, 0.14, 0.1), MB.ROPE, 8)

## The prize: a great lidded vessel with two handles on a cloth-draped, carved stand. Bronze, tin, gold.
static func _prize(b: MB, x: float, y: float, z: float, v: int) -> void:
	var c: Color = [Color(0.72, 0.42, 0.2), Color(0.86, 0.88, 0.92), Color(1.0, 0.78, 0.16)][v]
	var dark := Color(0.4, 0.2, 0.12)
	b.box(0.5, 0.033, 0.5, x, y, z, dark.lightened(0.12), MB.WOOD)
	b.box(0.38, 0.16, 0.38, x, y + 0.03, z, dark, MB.WOOD)
	b.box(0.46, 0.033, 0.46, x, y + 0.185, z, dark.lightened(0.12), MB.WOOD)
	b.box(0.42, 0.018, 0.42, x, y + 0.216, z, YELLOW, MB.SONGKET, Vector3.ZERO, 0.0)
	for a: float in [0.0, PI * 0.5]:
		var o := ModelsDecor._in(b, x, y, z, a)
		Models._w_poly(b, PackedVector3Array([Vector3(-0.2, 0.232, 0.234), Vector3(0.2, 0.232, 0.234), Vector3(0, 0.08, 0.236)]), YELLOW, MB.SONGKET, Vector3(0, 0, 1))
		b.base = o
	var old := _facing(b, x, y + 0.234, z, 1.0)
	b.lathe(ModelsDecor._pts([0.1, 0, 0.09, 0.02, 0.035, 0.045, 0.035, 0.085, 0.1, 0.115, 0.155, 0.17, 0.165, 0.23, 0.15, 0.28, 0.17, 0.3, 0.17, 0.315]), 0, 0, 0, c, MB.GOLD, 14, Vector3.ZERO, 0.2)
	b.lathe(ModelsDecor._pts([0.16, 0, 0.155, 0.025, 0.13, 0.06, 0.08, 0.09, 0.03, 0.105, 0.02, 0.12, 0.04, 0.145, 0.03, 0.17, 0.0, 0.24]), 0, 0.31, 0, c.lightened(0.05), MB.GOLD, 14, Vector3.ZERO, 0.1)
	for s: float in [-1.0, 1.0]:
		b.tube(PackedVector3Array([Vector3(s * 0.15, 0.27, 0), Vector3(s * 0.23, 0.31, 0), Vector3(s * 0.27, 0.25, 0), Vector3(s * 0.23, 0.17, 0), Vector3(s * 0.13, 0.14, 0)]), 0.017, c, MB.GOLD, 6)
	b.torus(0.163, 0.01, 0, 0.215, 0, Color(0.7, 0.12, 0.1) if v == 2 else c.darkened(0.25), MB.GOLD, 14, 4)
	b.base = old
