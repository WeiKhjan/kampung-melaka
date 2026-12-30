class_name ModelsStall
extends RefCounted
## The cloth stall (gerai_kain), 2 x 2, front toward +z / +x: one slope of thatch, high in front; a counter with the
## folded cloths, a pair of scales and a few tin blocks for money; a rail of hanging lengths at the right side; behind,
## a low shelf of headcloths on wooden blocks and a chest; at the left a corner behind hanging cloths, where people put on
## what they have bought.
##
## The cloth that is for sale is not in this mesh: it is as much as the stall has (stock, shown by ClothStall.show), one
## piece for every length. The places here are shared with ClothStall: the keeper stands at z 0.68 behind the counter's
## left half, which is kept clear for the length that is thrown open.

const WD := Models.WD
const WM := Models.WM
const WL := Models.WL
const TOP := 0.23                          # the counter
const COUNTER := Rect2(0.64, 0.86, 1.27, 0.3)   # x, z, width, depth
const PILES: Array[Vector3] = [Vector3(1.38, TOP, 1.0), Vector3(1.585, TOP, 1.0), Vector3(1.79, TOP, 1.0)]   # plain, dyed, fine
const RAIL_X := 1.93
const RAIL_Y := 0.93
const MOST: Array[int] = [6, 6, 4]
const PILED := [[0, 1, 1, 2, 3, 3, 4], [0, 1, 1, 2, 3, 3, 4], [0, 1, 1, 2, 2]]   # of n lengths so many lie folded, the others hang
const TIN := Color(0.66, 0.7, 0.76)
const BRASS := Color(0.86, 0.66, 0.3)
## Fine cloth off the ships: clear, deep colours with a lustre; no yellow.
const FINE: Array[Color] = [Color(0.8, 0.1, 0.22), Color(0.04, 0.45, 0.5), Color(0.46, 0.14, 0.46), Color(0.1, 0.24, 0.62)]
const FINE2: Array[Color] = [Color(0.97, 0.84, 0.6), Color(0.95, 0.9, 0.78), Color(0.95, 0.66, 0.6), Color(0.9, 0.92, 0.96)]

static func build(b: MB, _lvl: int) -> void:
	var post := Color(0.44, 0.27, 0.16)
	b.cyl(1.0, 1.04, 0.012, 1.0, 0, 1.0, ModelsCloth.EARTH, MB.EARTH, 14)
	# ---- posts, beams, the roof
	for q: Array in [[0.05, 0.14, 0.93], [0.62, 0.14, 0.93], [1.93, 0.14, 0.93], [0.03, 1.02, 1.22], [1.93, 1.06, 1.22]]:
		b.cyl(0.024, 0.031, q[2], q[0], 0, q[1], post, MB.WOOD, 7)
		b.torus(0.03, 0.006, q[0], float(q[2]) - 0.05, q[1], ModelsCloth.RATTAN, MB.ROPE, 8, 3)
		b.box(0.1, 0.03, 0.1, q[0], 0, q[1], Models.STONEC, MB.STONE)
	Models._w_bar(b, Vector3(-0.02, 1.2, 1.04), Vector3(1.99, 1.2, 1.04), 0.021, post, 6, -1.0, MB.WOOD, true)
	Models._w_bar(b, Vector3(-0.02, 0.92, 0.14), Vector3(1.99, 0.92, 0.14), 0.02, post, 6, -1.0, MB.WOOD, true)
	for x: float in [0.05, 0.62, 1.93]:
		Models._w_bar(b, Vector3(x, 0.93, 0.14), Vector3(x, 1.2, 1.04), 0.014, post, 5)
	ModelsCloth._shed_roof(b, -0.06, 2.04, 0.02, 1.15, 0.91, 1.25, Color(0.66, 0.54, 0.34), ModelsCloth.BAMBOO)
	# ---- walls of split bamboo behind, and round the corner where one dresses
	var wall := ModelsCloth.BAMBOO.darkened(0.12)
	Models._h_card(b, 1.88, 0.5, 0.99, 0.0, 0.165, wall, MB.WEAVE)
	Models._h_card(b, 0.57, 0.86, 0.335, 0.0, 0.17, wall.darkened(0.05), MB.WEAVE)
	b.box(0.014, 0.84, 0.74, 0.62, 0, 0.52, wall, MB.WEAVE)
	b.box(0.014, 0.74, 0.44, 0.045, 0, 0.36, wall, MB.WEAVE)
	for y: float in [0.28, 0.82]:
		Models._w_bar(b, Vector3(0.62, y, 0.14), Vector3(0.62, y, 0.9), 0.012, ModelsCloth.BAMBOO, 5, -1.0, MB.BAMBOO)
	Models._w_bar(b, Vector3(0.62, 0.0, 0.89), Vector3(0.62, 0.97, 0.89), 0.018, post, 6)
	Models._w_bar(b, Vector3(0.14, 0.86, 0.92), Vector3(0.66, 0.86, 0.92), 0.011, ModelsCloth.BAMBOO, 6, -1.0, MB.BAMBOO, true)
	for k in 2:   # the hanging cloths before it: these are the stall's own and stay
		b.at(0.29 + 0.235 * k, 0.86, 0.92 + 0.012 * k)
		curtain(b, k)
	b.reset()
	# ---- the counter: boards on a frame, a front of split bamboo, a cloth hung over its corner
	var c := COUNTER
	var mx := c.position.x + c.size.x * 0.5
	var mz := c.position.y + c.size.y * 0.5
	for k in 3:
		b.box(c.size.x, 0.024, c.size.y / 3.0 - 0.004, mx, TOP - 0.024, c.position.y + c.size.y * (k + 0.5) / 3.0, WL.darkened(0.05 * (k % 2)), MB.WOOD)
	b.box(c.size.x - 0.05, TOP - 0.03, 0.016, mx, 0, c.end.y - 0.03, ModelsCloth.BAMBOO, MB.BAMBOO)
	b.box(0.016, TOP - 0.03, c.size.y - 0.05, c.end.x - 0.03, 0, mz, ModelsCloth.BAMBOO.darkened(0.06), MB.BAMBOO)
	for x: float in [c.position.x + 0.03, mx, c.end.x - 0.03]:
		b.box(0.036, TOP - 0.022, 0.036, x, 0, c.end.y - 0.024, WM, MB.WOOD)
	b.box(c.size.x, 0.02, 0.016, mx, TOP - 0.06, c.end.y - 0.02, WM, MB.WOOD)
	# ---- the scales and the money: small tapered blocks of tin
	scales(b, Vector3(1.2, TOP, 0.95))
	for k in 5:
		var at: Vector3 = [Vector3(1.17, 0, 1.1), Vector3(1.215, 0, 1.105), Vector3(1.26, 0, 1.095), Vector3(1.192, 0.022, 1.1), Vector3(1.24, 0.022, 1.1)][k]
		b.lathe(PackedVector2Array([Vector2(0.026, 0), Vector2(0.019, 0.02), Vector2(0.001, 0.0205)]), at.x, TOP + at.y, at.z, TIN.lightened(0.04 * (k % 3)), MB.GOLD, 4, Vector3(0, PI * 0.25 + 0.1 * k, 0))
	# ---- the shelf behind: headcloths, each on its wooden block
	b.box(1.02, 0.022, 0.24, 1.17, 0.21, 0.31, WL.darkened(0.08), MB.WOOD)
	for x: float in [0.7, 1.17, 1.64]:
		b.box(0.03, 0.21, 0.2, x, 0, 0.31, WM, MB.WOOD)
	for k in 5:
		headblock(b, Vector3(0.76 + 0.2 * k, 0.232, 0.32), k)
	chest(b, Vector3(1.77, 0.012, 0.42))
	for k in 2:   # rolls of matting to lay the cloth on
		ModelsCloth.mat_roll(b, Vector3(0.95 + 0.32 * k, 0.06, 0.32), Vector3(1, 0, 0.1), 0.036)
	# ---- the rail for the hanging lengths, along the right side
	Models._w_bar(b, Vector3(RAIL_X, RAIL_Y, 0.12), Vector3(RAIL_X, RAIL_Y, 1.1), 0.01, ModelsCloth.BAMBOO, 6, -1.0, MB.BAMBOO, true)
	# ---- a mat before the corner, for whoever comes out of it; a basket of remnants
	ModelsCloth.mat(b, 0.4, 0.012, 1.4, 0.5, 0.34, Color(0.8, 0.68, 0.44))
	b.at(0.12, 0.0, 1.76, 0.4)
	ModelsCloth.basket_of_cloth(b)
	b.reset()
	Models._w_lantern(b, 1.24, 1.2, 1.08, 0.045, Color(1.0, 0.7, 0.34))
	Models._w_lantern(b, 0.3, 1.2, 1.08, 0.04, Color(1.0, 0.7, 0.34))
	for k in 3:
		Models._w_blades(b, [0.04, 1.95, 1.96][k], 0, [1.94, 1.5, 0.1][k], 4, 0.11, k + 930)

## The long cloths one goes behind: striped, down to a hand's breadth over the ground.
static func curtain(b: MB, k: int) -> void:
	var rows: Array = []
	var h := 0.76
	for r in 10:
		var y: float = [-0.12, -0.03, 0.012, 0.0, -h * 0.14, -h * 0.3, -h * 0.48, -h * 0.66, -h * 0.84, -h][r]
		var z: float = [-0.013, -0.013, 0.0, 0.013, 0.014, 0.016, 0.018, 0.019, 0.02, 0.022][r]
		var row := PackedVector3Array()
		for j in 13:
			var u := j / 12.0
			row.append(Vector3((u - 0.5) * 0.25, y, z + 0.013 * sin(u * 19.0 + k * 2.1) * clampf(-y / h * 2.0, 0.0, 1.0)))
		rows.append(row)
	b.sway = 0.3
	ModelsCloth.sheet(b, rows, func(u: float, v: float) -> Color:
		if v > 0.9:
			return ModelsCloth.INDIGO2 if k == 0 else Color(0.42, 0.09, 0.1)
		if k == 0:
			return ModelsCloth.PLAIN if int(u * 12.0) % 4 == 1 else ModelsCloth.INDIGO.lightened(0.06)
		return ModelsCloth.PLAIN2 if int(u * 12.0) % 4 == 2 else ModelsCloth.MENGKUDU.darkened(0.18), MB.COTTON, h)
	b.sway = 0.0

## A small balance on a foot, brass pans on cords, a block of tin in one of them.
static func scales(b: MB, p: Vector3) -> void:
	b.cyl(0.03, 0.036, 0.014, p.x, p.y, p.z, WD, MB.WOOD, 9)
	b.cyl(0.005, 0.007, 0.17, p.x, p.y + 0.012, p.z, BRASS, MB.GOLD, 6)
	b.sph(0.01, p.x, p.y + 0.185, p.z, BRASS, MB.GOLD, Vector3.ONE, 6, 4)
	var l := p + Vector3(-0.07, 0.158, 0.0)
	var r := p + Vector3(0.07, 0.176, 0.0)
	b.tube(PackedVector3Array([l, r]), 0.0042, BRASS, MB.GOLD, 5)
	for q: Vector3 in [l, r]:
		var pan := q + Vector3(0, -0.1, 0)
		for k in 3:
			var a := TAU * k / 3.0
			b.tube(PackedVector3Array([q, pan + Vector3(cos(a) * 0.03, 0.004, sin(a) * 0.03)]), 0.0014, WD, MB.ROPE, 3, -1.0, 0.0, false)
		b.lathe(PackedVector2Array([Vector2(0.002, 0), Vector2(0.024, 0.003), Vector2(0.034, 0.012)]), pan.x, pan.y - 0.006, pan.z, BRASS.lightened(0.06), MB.GOLD, 10)
	b.lathe(PackedVector2Array([Vector2(0.018, 0), Vector2(0.013, 0.016), Vector2(0.001, 0.0165)]), l.x, l.y - 0.1, l.z, TIN, MB.GOLD, 4)

## A headcloth, wound ready, on a block of wood: a band, the folded corner standing up from it, the loose end.
static func headblock(b: MB, p: Vector3, k: int) -> void:
	var c: Color = [ModelsCloth.INDIGO, Color(0.92, 0.89, 0.82), ModelsCloth.SAPPAN, Color(0.13, 0.16, 0.28), FINE[1]][k % 5]
	var e: Color = [ModelsCloth.PLAIN, Color(0.62, 0.2, 0.18), ModelsCloth.INDIGO2, Color(0.74, 0.22, 0.18), FINE2[1]][k % 5]
	var m := MB.SILK if k % 5 == 4 else MB.COTTON
	b.cyl(0.045, 0.05, 0.066, p.x, p.y, p.z, WL, MB.WOOD, 9)
	b.sph(0.045, p.x, p.y + 0.066, p.z, WL, MB.WOOD, Vector3(1, 0.7, 1), 9, 5)
	b.torus(0.051, 0.0155, p.x, p.y + 0.062, p.z, c, m, 13, 5, Vector3(0.1, 0, 0.06))
	b.torus(0.048, 0.013, p.x, p.y + 0.082, p.z, c.lightened(0.06), m, 13, 5, Vector3(-0.08, 0, -0.1))
	b.torus(0.0545, 0.0045, p.x, p.y + 0.054, p.z, e, m, 13, 3, Vector3(0.1, 0, 0.06))
	if k % 5 != 1:   # the corner folded up (not on a turban)
		b.extrude(PackedVector2Array([Vector2(-0.03, 0), Vector2(0.03, 0), Vector2(0.008, 0.062)]), 0.008, p.x - 0.012, p.y + 0.076, p.z + 0.044, c.lightened(0.1), m, Vector3(-0.12, 0.1, 0.12))
	else:
		b.sph(0.034, p.x, p.y + 0.098, p.z, c, m, Vector3(1, 0.6, 1), 8, 4)
	b.tube(PackedVector3Array([p + Vector3(0.05, 0.06, 0.02), p + Vector3(0.066, 0.03, 0.03), p + Vector3(0.062, 0.004, 0.034)]), 0.009, c.darkened(0.08), m, 5, 0.005)

## Where the takings and the best cloth are kept: dark wood, brass at the corners.
static func chest(b: MB, p: Vector3) -> void:
	var w := Color(0.36, 0.2, 0.13)
	b.box(0.26, 0.13, 0.17, p.x, p.y, p.z, w, MB.WOOD)
	b.box(0.27, 0.035, 0.18, p.x, p.y + 0.132, p.z, w.lightened(0.07), MB.WOOD)
	for s: float in [-1.0, 1.0]:
		b.box(0.022, 0.17, 0.184, p.x + s * 0.085, p.y, p.z, BRASS.darkened(0.12), MB.GOLD)
	b.box(0.03, 0.04, 0.012, p.x, p.y + 0.105, p.z + 0.09, BRASS, MB.GOLD)

# ---------- the cloth that is for sale ----------

static var _stock := {}

## `n` lengths of the cloth of a grade, in the stall's own frame: some folded on the counter, some hanging from the rail.
static func stock(grade: int, n: int) -> ArrayMesh:
	var key := grade * 16 + n
	if not _stock.has(key):
		var b := MB.new()
		var piled: int = PILED[grade][n]
		for k in piled:
			fold(b, Transform3D(Basis(Vector3.UP, 0.05 * ((k * 2 + grade) % 3 - 1)), PILES[grade] + Vector3(0.004 * (k % 2), k * 0.036, 0)), grade, k)
		for k in n - piled:
			b.base = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(RAIL_X, RAIL_Y, 0.31 + (grade * 2 + k) * 0.128))
			length(b, grade, k)
		b.reset()
		_stock[key] = b.build() if n > 0 else null
	return _stock[key]

static func colour(grade: int, k: int) -> Color:
	match grade:
		0:
			return ModelsCloth.PLAIN.darkened(0.1) if k % 2 == 0 else ModelsCloth.PLAIN2.darkened(0.04)
		1:
			return [ModelsCloth.INDIGO, ModelsCloth.SAPPAN, ModelsCloth.BROWN, Color(0.24, 0.48, 0.78)][k % 4]
	return FINE[k % 4]

static func trim(grade: int, k: int) -> Color:
	match grade:
		0:
			return Color(0.74, 0.3, 0.22) if k % 2 == 0 else Color(0.3, 0.42, 0.62)
		1:
			return ModelsCloth.PLAIN if k % 2 == 0 else ModelsCloth.INDIGO2
	return FINE2[k % 4]

## One length, folded, on the frame `o`: two rounded folds toward the front, the border showing at one side.
static func fold(b: MB, o: Transform3D, grade: int, k: int, w := 0.18) -> void:
	b.base = o
	var c := colour(grade, k)
	var e := trim(grade, k)
	var m := MB.SILK if grade == 2 else MB.COTTON
	for q in 2:
		b.box(w, 0.0165, 0.13, 0, 0.002 + q * 0.0175, -0.004, c.darkened(0.05 * q), m, Vector3.ZERO, 0.12)
		b.cyl(0.009, 0.009, w, -w * 0.5, 0.0105 + q * 0.0175, 0.061, c.lightened(0.07), m, 7, Vector3(0, 0, -PI * 0.5), 0.1)
	for s: float in ([-0.34, 0.34] if grade < 2 else [-0.38, -0.3, 0.3, 0.38]):
		b.box(0.013 if grade < 2 else 0.007, 0.0385, 0.1425, s * w, 0.001, 0.001, e, m, Vector3.ZERO, 0.0)
	if grade == 2:
		for i in 5:
			var mid := Vector3((i - 2) * w * 0.1, 0.028, 0.0705)
			var x := Vector3.RIGHT * w * 0.043
			var y := Vector3.UP * (0.006 if i % 2 == 0 else 0.0035)
			Models._w_poly(b, PackedVector3Array([mid + x, mid + y, mid - x, mid - y]), e, m, Vector3.BACK)

## One length hung over the rail at the origin (along x), the long side before it.
static func length(b: MB, grade: int, k: int, w := 0.112, h := 0.42) -> void:
	var c := colour(grade, k)
	var e := trim(grade, k)
	var rows: Array = []
	# Narrow picks at the hem of the silk for the woven border.
	var drops := [-h * 0.45, -h * 0.2, -0.02, 0.012, -0.015, -h * 0.2, -h * 0.4, -h * 0.6]
	for f: float in ([0.68, 0.72, 0.76, 0.8, 0.84, 0.88, 0.92, 0.96, 1.0] if grade == 2 else [0.8, 1.0]):
		drops.append(-h * f)
	for r in drops.size():
		var y: float = drops[r]
		var z: float = [-0.018, -0.016, -0.012, 0.0, 0.012][r] if r < 5 else 0.014 - 0.009 * y / h
		var row := PackedVector3Array()
		for j in 9:
			var u := j / 8.0
			var ripple := sin(u * 12.0 + k * 1.7 + grade) * clampf(-y / h, 0.0, 1.0)
			row.append(Vector3((u - 0.5) * w, y + 0.005 * ripple, z + 0.011 * ripple))
		rows.append(row)
	b.sway = 0.35
	ModelsCloth.sheet(b, rows, func(u: float, v: float) -> Color:
		var j := int(u * 8.0)
		if grade == 2:
			var r := int(v * (rows.size() - 1))
			var d := absf(j - 3.5) + absf(r - 11.5)
			if r == 8 or r == 15 or d == 3.0 or d == 1.0:
				return e
			if r >= 9:
				return c.darkened(0.26)
			return c.lerp(e, 0.23) if j in [0, 7] else c
		if v > 0.88:
			return e
		if grade == 1:
			return e if (j in [1, 6] and k % 2 == 0) or (v > 0.72 and v < 0.8) else c
		return e if j in [1, 6] else c, MB.SILK if grade == 2 else MB.COTTON, h)
	b.sway = 0.0

## The picture of fine cloth for the panels: a folded length, and one end thrown over it.
static func icon(b: MB) -> void:
	var from := b.mark()
	for k in 3:
		var c := FINE[k]
		var y := k * 0.225
		for q in 2:
			b.box(0.86, 0.1, 0.52, 0, y + q * 0.108, -0.03, c.darkened(0.07 * q), MB.SILK, Vector3.ZERO, 0.15)
			b.cyl(0.053, 0.053, 0.86, -0.43, y + 0.05 + q * 0.108, 0.23, c.lightened(0.12), MB.SILK, 8, Vector3(0, 0, -PI * 0.5), 0.12)
		for s: float in [-0.34, -0.28, 0.28, 0.34]:
			b.box(0.025, 0.225, 0.575, s, y - 0.003, 0.0, FINE2[k], MB.SILK, Vector3.ZERO, 0.0)
	b.pattern(from, 0.3)
	for k in 4:   # it shines
		b.sph(0.035, [-0.12, 0.1, 0.02, -0.05][k], [0.69, 0.55, 0.36, 0.14][k], [0.2, 0.3, 0.3, 0.3][k], Color(1.0, 0.86, 0.5), MB.GOLD, Vector3(1, 1, 0.6), 6, 4)
