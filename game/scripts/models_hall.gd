class_name ModelsHall
extends RefCounted
## The balai besar and its festival square: the one place that belongs to every community of the village.
## The hall stands at the back (z 0..1.7), roofed over its rear part with an open verandah in front, so that guests are
## seen from above; the square (z 1.9..4) stays empty in the middle, with every fixture on its rim.
## Communities are always listed in the same order: Malay, Chinese, Indian, Kadazan-Dusun, Iban.

const GOLD := Color(0.93, 0.76, 0.2)
const LAMP := Color(0.94, 0.52, 0.18)
const RED := Color(0.74, 0.14, 0.1)
const BLACK := Color(0.12, 0.1, 0.1)
const CREAM := Color(0.95, 0.88, 0.72)
const BLUEP := Color(0.05, 0.5, 0.62)     # peacock blue
const MAGENTA := Color(0.82, 0.1, 0.42)
const CARVED := Color(0.86, 0.6, 0.26)    # gilded openwork, softer than plain gold
const EARTH := Color(0.66, 0.51, 0.34)
const TEALD := Color(0.07, 0.36, 0.37)    # pillars of the grand hall
const CLOTHS := [Color(0.05, 0.38, 0.22), Color(0.78, 0.1, 0.08), Color(0.97, 0.52, 0.08), Color(0.13, 0.1, 0.1), Color(0.5, 0.08, 0.08)]
const EDGES := [Color(0.93, 0.76, 0.2), Color(0.93, 0.76, 0.2), Color(0.82, 0.1, 0.42), Color(0.74, 0.14, 0.1), Color(0.95, 0.88, 0.72)]

# ---------- the five communities' ornament ----------

## One motif of community k, centred on (x, y), about s across, facing +z in the current frame.
static func _motif(b: MB, k: int, x: float, y: float, z: float, s: float) -> void:
	match k:
		0:   # eight-pointed songket star
			ModelsBorneo._dia(b, x, y, z, s, s, GOLD, MB.COTTON)
			Models._h_card(b, s * 0.68, s * 0.68, x, y - s * 0.34, z + 0.002, GOLD, MB.COTTON)
			ModelsBorneo._dia(b, x, y, z + 0.004, s * 0.5, s * 0.5, CLOTHS[0], MB.COTTON)
		1:   # squared cloud fret round a gold seed
			Models._h_card(b, s * 0.86, s * 0.86, x, y - s * 0.43, z, GOLD, MB.COTTON)
			Models._h_card(b, s * 0.6, s * 0.6, x, y - s * 0.3, z + 0.002, CLOTHS[1], MB.COTTON)
			ModelsBorneo._dia(b, x, y, z + 0.004, s * 0.4, s * 0.4, GOLD, MB.COTTON)
		2:   # open lotus: magenta and peacock petals
			for q: Array in [[-0.27, 0.0, BLUEP], [0.27, 0.0, BLUEP], [0.0, 0.08, MAGENTA]]:
				ModelsBorneo._dia(b, x + s * float(q[0]), y + s * float(q[1]), z + (0.002 if q[0] == 0.0 else 0.0), s * 0.5, s * (0.9 if q[0] == 0.0 else 0.6), q[2], MB.COTTON)
			ModelsBorneo._dia(b, x, y - s * 0.04, z + 0.004, s * 0.2, s * 0.4, Color(1.0, 0.84, 0.3), MB.COTTON)
		3:   # stepped diamonds in gold and red
			ModelsBorneo._dia(b, x, y, z, s, s, GOLD, MB.COTTON)
			ModelsBorneo._dia(b, x, y, z + 0.002, s * 0.68, s * 0.68, CLOTHS[3], MB.COTTON)
			ModelsBorneo._dia(b, x, y, z + 0.004, s * 0.4, s * 0.4, RED, MB.COTTON)
		_:   # ikat diamond with hooked arms
			ModelsBorneo._dia(b, x, y, z, s * 0.86, s, CREAM, MB.COTTON)
			ModelsBorneo._dia(b, x, y, z + 0.002, s * 0.58, s * 0.68, BLACK, MB.COTTON)
			ModelsBorneo._dia(b, x, y, z + 0.004, s * 0.28, s * 0.34, CREAM, MB.COTTON)
			for sx: float in [-1.0, 1.0]:
				Models._h_card(b, s * 0.12, s * 0.34, x + sx * s * 0.46, y + s * 0.12, z + 0.002, CREAM)

## Cloth or panel of community k, w wide and h high, standing on y: ground, coloured edges and a row of motifs.
static func _panel(b: MB, k: int, w: float, h: float, x: float, y: float, z: float, n: int) -> void:
	var tall := h > w
	Models._h_card(b, w, h, x, y, z, CLOTHS[k], MB.SONGKET if k == 0 else (MB.CLOTH if k == 4 else MB.COTTON), 1.0, 0.0)
	var e := minf(w, h) * 0.12
	for s: float in [-1.0, 1.0]:
		if tall:
			Models._h_card(b, e, h, x + s * (w - e) * 0.5, y, z + 0.004, EDGES[k], MB.COTTON)
		else:
			Models._h_card(b, w, e, x, y + (h - e if s > 0.0 else 0.0), z + 0.004, EDGES[k], MB.COTTON)
	for i in n:
		var t := (i + 0.5) / n
		if tall:
			_motif(b, k, x, y + h * t, z + 0.005, w * 0.68)
		else:
			_motif(b, k, x - w * 0.5 + w * t, y + h * 0.5, z + 0.005, h * 0.68)

## Tall banner pole with the long pennant of community k, turned to the viewer.
static func _banner(b: MB, x: float, z: float, h: float, k: int, lvl: int) -> void:
	var old := Models._h_in(b, x, 0, z, PI * 0.25)
	b.box(0.1, 0.06, 0.1, 0, 0, 0, Models.STONEC, MB.STONE)
	b.cyl(0.011, 0.018, h, 0, 0, 0, Models.WD if lvl < 3 else RED.darkened(0.15), MB.WOOD, 5)
	b.box(0.2, 0.014, 0.014, 0.075, h - 0.07, 0.0, Models.WL if lvl < 3 else GOLD, MB.WOOD if lvl < 3 else MB.GOLD)
	b.lathe(PackedVector2Array([Vector2(0.012, 0), Vector2(0.03, 0.03), Vector2(0.0, 0.11)]), 0, h, 0, GOLD, MB.GOLD, 5)
	b.sway = 0.14
	var ph := h * 0.5
	_panel(b, k, 0.145, ph, 0.092, h - 0.075 - ph, 0.012, 5)
	# swallow-tail and tassel
	for s: float in [-1.0, 1.0]:
		Models._w_poly(b, PackedVector3Array([Vector3(0.092, h - 0.075 - ph, 0.012), Vector3(0.092 + s * 0.0725, h - 0.075 - ph, 0.012), Vector3(0.092 + s * 0.0725, h - 0.16 - ph, 0.012)]), EDGES[k], MB.COTTON, Vector3(0, 0, 1))
	b.sway = 0.0
	b.base = old

# ---------- square ----------

## Flat ring between two radii, split into n parts coloured in turn.
static func _ring(b: MB, x: float, y: float, z: float, r0: float, r1: float, n: int, cols: Array, mat := MB.COL) -> void:
	for k in n:
		var a := TAU * k / n
		var c := TAU * (k + 1) / n
		var u := Vector3(cos(a), 0, sin(a))
		var v := Vector3(cos(c), 0, sin(c))
		var o := Vector3(x, y, z)
		Models._w_poly(b, PackedVector3Array([o + u * r0, o + u * r1, o + v * r1, o + v * r0]), cols[k % cols.size()], mat, Vector3.UP)

## Compass star of n points, each split into a light and a dark half.
static func _star(b: MB, x: float, y: float, z: float, r: float, waist: float, n: int, turn: float, lite: Color, dark: Color) -> void:
	var o := Vector3(x, y, z)
	for k in n:
		var a := turn + TAU * k / n
		var tip := o + Vector3(cos(a), 0, sin(a)) * r
		for s: float in [-1.0, 1.0]:
			var c := a + s * PI / n
			Models._w_poly(b, PackedVector3Array([o, tip, o + Vector3(cos(c), 0, sin(c)) * waist]), lite if s < 0.0 else dark, MB.DRESSED, Vector3.UP)

static func _square(b: MB, lvl: int) -> void:
	if lvl == 1:
		for layer in 2:   # beaten earth with worn, uneven edges
			var pts := PackedVector3Array()
			for k in 32:
				var a := TAU * (k + 0.5) / 32.0
				var e := Vector2(cos(a), sin(a))
				e = e / pow(pow(absf(e.x), 16.0) + pow(absf(e.y), 16.0), 1.0 / 16.0) * (1.99 - 0.07 * layer - 0.05 * Models._w_h(k, 31))
				pts.append(Vector3(2.0 + e.x, 0.01 + 0.007 * layer, 2.0 + e.y))
			Models._w_poly(b, pts, EARTH.darkened(0.2) if layer == 0 else EARTH, MB.EARTH, Vector3.UP)
		_ring(b, 2.0, 0.024, 2.9, 0.0, 0.86, 18, [EARTH.lightened(0.1)], MB.EARTH)   # trodden dancing circle
		for k in 16:   # ring of river pebbles
			var a := TAU * (k + 0.3) / 16.0
			b.cyl(0.022, 0.032, 0.02, 2.0 + cos(a) * 0.9, 0.018, 2.9 + sin(a) * 0.9, Models.STONEC.darkened(0.1 * (k % 3)), MB.DRESSED, 5)
		return
	var y := 0.03
	if lvl == 2:   # laterite paving in a kerb of river stone, round patterned centre
		b.box(3.98, 0.026, 3.98, 2.0, 0, 2.0, Color(0.7, 0.66, 0.58), MB.STONE)
		b.box(3.66, 0.005, 2.14, 2.0, 0.026, 2.8, Color(0.78, 0.47, 0.32), MB.BRICK)
		_ring(b, 2.0, y + 0.005, 2.9, 0.0, 0.84, 24, [Color(0.78, 0.66, 0.47)], MB.PLASTER)
		_ring(b, 2.0, y + 0.009, 2.9, 0.7, 0.78, 24, [Color(0.6, 0.27, 0.19)], MB.LIMEWASH)
		_star(b, 2.0, y + 0.009, 2.9, 0.62, 0.2, 8, 0.0, Color(0.72, 0.34, 0.22), Color(0.55, 0.24, 0.17))
		_ring(b, 2.0, y + 0.013, 2.9, 0.0, 0.1, 10, [CREAM], MB.LIMEWASH)
		return
	# fine paving: cream and rose slabs, brick border, compass medallion ringed with the five colours
	Models._c_paving(b, 0.01, 1.5, 3.99, 3.99, 14, Color(0.68, 0.58, 0.43), Color(0.62, 0.5, 0.36), 0.026)
	b.box(3.98, 0.03, 1.5, 2.0, 0, 0.76, Color(0.72, 0.36, 0.26), MB.BRICK)
	for q: Array in [[3.98, 0.13, 2.0, 3.925], [0.13, 2.1, 3.925, 2.8], [0.13, 2.1, 0.075, 2.8]]:
		b.box(q[0], 0.008, q[1], q[2], 0.03, q[3], Color(0.72, 0.36, 0.26), MB.BRICK)
	var c := Vector2(2.0, 2.9)
	var ivory := Color(0.77, 0.67, 0.49)
	_ring(b, c.x, 0.036, c.y, 0.0, 0.93, 30, [Color(0.62, 0.3, 0.22)], MB.LIMEWASH)
	_ring(b, c.x, 0.04, c.y, 0.0, 0.74, 30, [ivory], MB.LIMEWASH)
	for k in 20:   # inlaid diamonds in the colours of the five communities
		var a := TAU * k / 20.0
		var u := Vector3(cos(a), 0, sin(a))
		var v := Vector3(-u.z, 0, u.x)
		for q in 2:
			var o := Vector3(c.x, 0.04 + 0.004 * q, c.y) + u * 0.835
			var m := 1.0 - 0.38 * q
			Models._w_poly(b, PackedVector3Array([o + u * 0.08 * m, o + v * 0.115 * m, o - u * 0.08 * m, o - v * 0.115 * m]), ivory if q == 0 else CLOTHS[k % 5], MB.LIMEWASH, Vector3.UP)
	_star(b, c.x, 0.045, c.y, 0.6, 0.3, 8, PI / 8.0, Color(0.76, 0.5, 0.33), Color(0.62, 0.35, 0.23))
	_star(b, c.x, 0.049, c.y, 0.72, 0.19, 8, 0.0, Color(0.17, 0.4, 0.42), Color(0.07, 0.26, 0.3))
	_ring(b, c.x, 0.053, c.y, 0.0, 0.13, 12, [GOLD.darkened(0.12)], MB.LIMEWASH)
	_star(b, c.x, 0.057, c.y, 0.11, 0.05, 8, 0.0, ivory, ivory.darkened(0.12))

## Shade tree in the front left corner with a round bench.
static func _tree(b: MB, x: float, z: float, lvl: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	b.at(x, 0.02, z, 0.6, 0.4 + 0.02 * lvl)
	Props.rain_tree(b, rng, 2.4)
	b.reset()
	if lvl == 1:   # split logs to sit on
		for a: float in [0.2, 1.7]:
			var old := Models._h_in(b, x + sin(a) * 0.23, 0.02, z + cos(a) * 0.23, a)
			b.box(0.27, 0.075, 0.085, 0, 0, 0, Models.WM, MB.WOOD)
			b.base = old
		return
	b.cyl(0.19, 0.2, 0.05, x, 0.026, z, Color(0.36, 0.27, 0.18), MB.EARTH, 12)
	b.torus(0.225, 0.03, x, 0.11, z, Models.WL if lvl == 2 else Color(0.6, 0.38, 0.22), MB.WOOD, 14, 4)
	b.torus(0.225, 0.02, x, 0.06, z, Models.STONEC, MB.STONE, 14, 4)
	if lvl >= 3:
		for k in 9:
			var a := TAU * k / 9.0
			b.sph(0.034, x + cos(a) * 0.155, 0.1, z + sin(a) * 0.155, [Color(0.95, 0.3, 0.4), Color(0.3, 0.55, 0.22), Color(1.0, 0.8, 0.25)][k % 3], MB.COL, Vector3.ONE, 5, 3)
	# lanterns among the branches
	for q: Vector3 in [Vector3(0.3, 0.72, 0.18), Vector3(0.05, 0.66, 0.36), Vector3(0.38, 0.7, -0.14)]:
		Models._h_lantern(b, x + q.x, q.y, z + q.z, 0.8, Color(1.0, 0.55, 0.16))

## Great drum (gendang raya) lying on a carved cradle, its skin towards the square.
static func _drum(b: MB, x: float, z: float, lvl: int) -> void:
	var r := 0.12 + 0.014 * lvl
	var wood := Models.WM if lvl == 1 else Color(0.62, 0.14, 0.1)
	var y := r + 0.14
	for s: float in [-1.0, 1.0]:
		b.box(0.035, y + 0.02, 0.04, x + s * r * 0.95, 0.02, z - 0.09, Models.WD, MB.WOOD)
		b.box(0.035, y + 0.02, 0.04, x + s * r * 0.95, 0.02, z + 0.09, Models.WD, MB.WOOD)
		b.box(0.04, 0.035, 0.32, x + s * r * 0.95, 0.02, z, Models.WD, MB.WOOD)
	b.box(r * 2.0, 0.03, 0.035, x, 0.1, z + 0.09, Models.WD if lvl < 3 else GOLD, MB.WOOD if lvl < 3 else MB.CARVE)
	b.lathe(PackedVector2Array([Vector2(r * 0.86, 0), Vector2(r * 1.02, 0.09), Vector2(r * 1.02, 0.22), Vector2(r * 0.88, 0.31)]), x, y, z - 0.155, wood, MB.WOOD, 14, Vector3(PI * 0.5, 0, 0), 0.0)
	for q: float in [0.018, 0.268]:
		b.cyl(r * 0.95, r * 0.95, 0.03, x, y, z - 0.155 + q, GOLD if lvl > 1 else Models.WL, MB.GOLD if lvl > 1 else MB.WOOD, 14, Vector3(PI * 0.5, 0, 0))
	b.cyl(r * 0.86, r * 0.86, 0.006, x, y, z + 0.154, Color(0.94, 0.86, 0.68), MB.LEATHER, 14, Vector3(PI * 0.5, 0, 0))
	if lvl >= 2:   # painted heart of the skin
		b.cyl(r * 0.34, r * 0.34, 0.004, x, y, z + 0.162, Color(0.2, 0.13, 0.1), MB.COL, 10, Vector3(PI * 0.5, 0, 0))
	# two beaters leaning on the cradle
	b.cyl(0.007, 0.007, 0.2, x - r * 0.6, 0.03, z + 0.17, Models.WL, MB.WOOD, 4, Vector3(-0.25, 0, 0.3))
	b.sph(0.02, x - r * 0.6 - 0.057, 0.215, z + 0.122, RED, MB.COL, Vector3.ONE, 5, 3)

## Big bronze gong hanging in a carved frame.
static func _gong(b: MB, x: float, z: float, lvl: int) -> void:
	var wood := Models.WD if lvl < 3 else Color(0.55, 0.1, 0.09)
	var h := 0.52
	for s: float in [-1.0, 1.0]:
		b.box(0.034, h, 0.034, x + s * 0.165, 0.02, z, wood, MB.WOOD)
		b.box(0.05, 0.04, 0.22, x + s * 0.165, 0.02, z, wood.darkened(0.2), MB.WOOD)
	b.tube(PackedVector3Array([Vector3(x - 0.235, h + 0.09, z), Vector3(x - 0.15, h + 0.02, z), Vector3(x + 0.15, h + 0.02, z), Vector3(x + 0.235, h + 0.09, z)]), 0.02, GOLD if lvl >= 3 else wood, MB.GOLD if lvl >= 3 else MB.WOOD, 5)
	Models._h_card(b, 0.3, 0.06, x, h - 0.06, z + 0.006, GOLD if lvl >= 3 else Models.WL, MB.CARVE, 1.8)
	b.lathe(PackedVector2Array([Vector2(0.128, 0), Vector2(0.132, 0.03), Vector2(0.112, 0.042), Vector2(0.05, 0.042), Vector2(0.034, 0.068)]), x, 0.27, z - 0.02, Color(0.86, 0.6, 0.22), MB.GOLD, 16, Vector3(PI * 0.5, 0, 0), 0.0)
	for s: float in [-1.0, 1.0]:
		b.box(0.007, 0.13, 0.007, x + s * 0.06, 0.36, z, Models.W_ROPE, MB.ROPE)

## Performance stage (pentas) on the left of the square, facing it (+x), with its backdrop frame.
static func _stage(b: MB, z0: float, z1: float, lvl: int) -> void:
	var zc := (z0 + z1) * 0.5
	var ln := z1 - z0
	var old := Models._h_in(b, 0.11, 0, zc, PI * 0.5)   # local: x runs along the stage, +z towards the audience
	var top := 0.16 if lvl == 2 else 0.2
	b.box(ln, top - 0.03, 0.6, 0, 0.02, 0.31, Models.WM if lvl == 2 else Color(0.45, 0.13, 0.1), MB.WOOD)
	b.box(ln + 0.03, 0.03, 0.63, 0, top - 0.02, 0.31, Models.WL if lvl == 2 else GOLD, MB.WOOD if lvl == 2 else MB.GOLD)
	b.quad(ln - 0.05, 0.54, 0, top + 0.014, 0.31, Color(0.8, 0.66, 0.42) if lvl == 2 else Color(0.62, 0.09, 0.13), MB.PANDAN if lvl == 2 else MB.SONGKET)
	Models._h_card(b, ln - 0.02, top - 0.06, 0, 0.034, 0.616, Models.WL if lvl == 2 else CARVED, MB.CARVE, 1.3)
	b.box(0.26, 0.09, 0.09, 0, 0.026, 0.665, Models.WL if lvl == 2 else CREAM, MB.WOOD if lvl == 2 else MB.PLASTER)   # step up
	# backdrop
	var h := 0.78 if lvl == 2 else 0.92
	var post := Models.WD if lvl == 2 else TEALD
	for s: float in [-1.0, 1.0]:
		b.box(0.045, h, 0.045, s * (ln * 0.5 - 0.03), top, 0.05, post, MB.WOOD)
		if lvl >= 3:
			b.box(0.06, 0.03, 0.06, s * (ln * 0.5 - 0.03), top + h * 0.5, 0.05, GOLD, MB.GOLD)
	b.box(ln + 0.06, 0.045, 0.045, 0, top + h - 0.03, 0.05, post, MB.WOOD)
	var cw := ln - 0.12
	b.box(cw, h - 0.05, 0.012, 0, top + 0.02, 0.045, Color(0.45, 0.06, 0.12) if lvl >= 3 else Color(0.93, 0.86, 0.68), MB.SONGKET if lvl >= 3 else MB.COTTON, Vector3.ZERO, 0.08)
	if lvl == 2:   # white shadow-play screen with a red border and the tree-of-life puppet
		for s: float in [-1.0, 1.0]:
			Models._h_card(b, 0.07, h - 0.05, s * (cw * 0.5 - 0.035), top + 0.02, 0.056, RED, MB.COTTON)
		Models._h_card(b, cw, 0.08, 0, top + 0.02, 0.058, RED, MB.COTTON)
		Models._h_card(b, cw, 0.07, 0, top + h - 0.1, 0.058, RED, MB.COTTON)
		for q in 2:
			var m := 1.0 - 0.3 * q
			var pts := PackedVector3Array()
			for p: Vector2 in [Vector2(-0.1, 0.0), Vector2(0.1, 0.0), Vector2(0.15, 0.09), Vector2(0.13, 0.18), Vector2(0.06, 0.3), Vector2(0.0, 0.42), Vector2(-0.06, 0.3), Vector2(-0.13, 0.18), Vector2(-0.15, 0.09)]:
				pts.append(Vector3(p.x * m, top + 0.21 + 0.05 * q + p.y * m, 0.058 + 0.004 * q))
			Models._w_poly(b, pts, Color(0.42, 0.24, 0.12) if q == 0 else GOLD, MB.WOOD if q == 0 else MB.CARVE, Vector3(0, 0, 1))
		Models._h_card(b, 0.014, 0.16, 0, top + 0.07, 0.064, Color(0.42, 0.24, 0.12))
		b.box(0.14, 0.02, 0.012, 0, top + 0.19, 0.062, Color(0.42, 0.24, 0.12), MB.WOOD)
	else:
		# gathered curtains, a gilded medallion and the five cloths along the top
		b.sway = 0.08
		for s: float in [-1.0, 1.0]:
			Models._w_poly(b, PackedVector3Array([Vector3(s * cw * 0.5, top + h - 0.1, 0.062), Vector3(s * cw * 0.14, top + h - 0.1, 0.062), Vector3(s * cw * 0.4, top + 0.36, 0.062), Vector3(s * cw * 0.42, top + 0.03, 0.062), Vector3(s * cw * 0.5, top + 0.03, 0.062)]), Color(0.08, 0.42, 0.42), MB.COTTON, Vector3(0, 0, 1))
			Models._h_card(b, 0.1, 0.03, s * cw * 0.445, top + 0.35, 0.068, GOLD, MB.GOLD)
		b.sway = 0.0
		ModelsBorneo._dia(b, 0, top + 0.4, 0.056, 0.36, 0.46, GOLD, MB.CARVE)
		ModelsBorneo._dia(b, 0, top + 0.4, 0.06, 0.17, 0.22, Color(0.62, 0.09, 0.13), MB.LIMEWASH)
		for k in 5:
			_panel(b, k, cw / 5.0 - 0.012, 0.11, -cw * 0.5 + cw * (k + 0.5) / 5.0, top + h - 0.15, 0.076, 2)
		# narrow tiled roof over the backdrop
		Models._h_roof(b, ln + 0.16, 0.17, 0.24, 0, top + h + 0.02, 0.06, _roof_col(3), false, 0.07, {"mat": MB.TILE, "trim": GOLD, "tmat": MB.GOLD, "cap": GOLD, "cmat": MB.GOLD, "capr": 0.018, "vent": false, "inset": 0.05, "fcol": GOLD})
	for s: float in [-1.0, 1.0]:
		Models._h_lantern(b, s * (ln * 0.5 - 0.03), top + h - 0.05, 0.11, 0.95)
	# footlights along the edge
	for k in 5 if lvl >= 3 else 3:
		var n := 5.0 if lvl >= 3 else 3.0
		var fx := -ln * 0.5 + 0.05 + (ln - 0.1) * k / (n - 1.0)
		if absf(fx) > 0.05:
			ModelsTown._pelita(b, fx, top + 0.01, 0.6, 0.9)
	b.base = old

## Lantern post on the rim of the square.
static func _post(b: MB, x: float, z: float, h: float, lvl: int) -> void:
	b.box(0.1, 0.07, 0.1, x, 0.02, z, Models.STONEC, MB.STONE)
	b.cyl(0.015, 0.021, h, x, 0.02, z, Models.WD if lvl < 3 else TEALD, MB.WOOD, 6)
	if lvl == 2:
		b.box(0.24, 0.016, 0.016, x, h - 0.05, z, Models.WM, MB.WOOD, Vector3(0, PI * 0.25, 0))
		for s: float in [-1.0, 1.0]:
			Models._h_lantern(b, x + s * 0.075, h - 0.05, z - s * 0.075, 0.95, Color(1.0, 0.36, 0.14) if s > 0.0 else Color(1.0, 0.6, 0.16))
		return
	# glazed lamp house on a gilded collar
	b.box(0.05, 0.018, 0.05, x, h * 0.5, z, GOLD, MB.GOLD)
	b.cyl(0.045, 0.02, 0.03, x, h, z, GOLD, MB.GOLD, 6)
	b.cyl(0.05, 0.036, 0.1, x, h + 0.03, z, LAMP, MB.GLOW, 6)
	b.cyl(0.0, 0.085, 0.07, x, h + 0.13, z, _roof_col(3), MB.CLAY, 6)
	b.sph(0.016, x, h + 0.21, z, GOLD, MB.GOLD, Vector3.ONE, 5, 3)

## Low flower planter between two points of the rim.
static func _planter(b: MB, x0: float, z0: float, x1: float, z1: float) -> void:
	var v := Vector2(x1 - x0, z1 - z0)
	var ln := v.length()
	var old := Models._h_in(b, (x0 + x1) * 0.5, 0.034, (z0 + z1) * 0.5, -atan2(v.y, v.x))
	b.box(ln, 0.085, 0.13, 0, 0, 0, CREAM, MB.PLASTER, Vector3.ZERO, 0.15)
	b.box(ln + 0.02, 0.016, 0.15, 0, 0.08, 0, Color(0.72, 0.36, 0.26), MB.CLAY)
	var n := int(round(ln / 0.1))
	b.sway = 0.1
	for k in n:
		var x := -ln * 0.5 + ln * (k + 0.5) / n
		b.sph(0.056, x, 0.115, 0, Color(0.24, 0.48, 0.2) if k % 2 == 0 else Color(0.36, 0.58, 0.24), MB.LEAF, Vector3(1.0, 0.85, 0.95), 5, 3, 0.35, k)
		for q in 2:
			b.sph(0.021, x + 0.025 - 0.05 * q, 0.158 - 0.014 * q, 0.026 - 0.04 * q, [Color(0.95, 0.2, 0.3), Color(1.0, 0.78, 0.2), Color(1.0, 0.5, 0.7), Color(0.98, 0.95, 0.88)][(k + q * 2) % 4], MB.COL, Vector3.ONE, 4, 2)
	b.sway = 0.0
	b.base = old

## Bench: timber seat on stone blocks, along x or z.
static func _bench(b: MB, x: float, z: float, ln: float, along_z: bool) -> void:
	var old := Models._h_in(b, x, 0.03, z, PI * 0.5 if along_z else 0.0)
	b.box(ln, 0.026, 0.12, 0, 0.075, 0, Models.WL, MB.WOOD)
	for s: float in [-1.0, 1.0]:
		b.box(0.06, 0.075, 0.1, s * (ln * 0.5 - 0.07), 0, 0, Models.STONEC, MB.STONE)
	b.base = old

# ---------- hall ----------

static func _roof_col(lvl: int) -> Color:
	return [Color(0.62, 0.53, 0.36), Color(0.84, 0.66, 0.35), Color(0.7, 0.25, 0.16)][lvl - 1]

static func _hall(b: MB, lvl: int) -> void:
	var fy: float = [0.12, 0.16, 0.2][lvl - 1]        # floor
	var eave: float = [1.22, 1.36, 1.52][lvl - 1]      # underside of the lowest roof
	var post: Color = [Models.WD.lightened(0.05), Color(0.5, 0.17, 0.11), TEALD][lvl - 1]
	var trim: Color = [Models.WL, Color(0.86, 0.66, 0.32), GOLD][lvl - 1]
	var tmat: float = MB.GOLD if lvl >= 3 else MB.WOOD
	var roof := _roof_col(lvl)
	var x0 := 0.32
	var bay := 0.672       # five bays, one for each community
	var x1 := x0 + bay * 5.0
	var zb := 0.16
	var zf := 1.2
	# floor on its plinth, open verandah in front
	if lvl == 1:
		b.box(3.6, fy - 0.05, 1.42, 2.0, 0.02, 0.88, Color(0.22, 0.16, 0.11), MB.WOOD)
		b.box(3.76, 0.035, 1.56, 2.0, fy - 0.035, 0.88, Models.WL, MB.WOOD)
	else:
		b.box(3.72, fy - 0.03, 1.52, 2.0, 0.01, 0.88, Color(0.76, 0.42, 0.3) if lvl == 2 else CREAM, MB.BRICK if lvl == 2 else MB.PLASTER, Vector3.ZERO, 0.12)
		b.box(3.78, 0.032, 1.58, 2.0, fy - 0.032, 0.88, Models.WL if lvl == 2 else Color(0.66, 0.42, 0.25), MB.WOOD)
	if lvl >= 3:   # gilded carving round the plinth
		for q: Array in [[0.55, 0.405], [0.55, 3.595]]:
			Models._h_card(b, q[0], 0.1, q[1], 0.05, 1.644, CARVED, MB.CARVE, 1.0)
		var o2 := Models._h_in(b, 3.864, 0.05, 0.88, PI * 0.5)
		Models._h_card(b, 1.4, 0.1, 0, 0, 0, CARVED, MB.CARVE, 1.0)
		b.base = o2
	# wide front steps across the three middle bays
	var sw := bay * 3.0 + 0.06
	var ns := 2 if lvl < 3 else 3
	var run := 0.12 if lvl < 3 else 0.085
	for k in ns:
		var hh := fy * float(ns - k) / (ns + 1.0)
		var sz := 1.67 + run * (k + 0.5)
		b.box(sw, hh, run, 2.0, 0.01, sz, [Models.WM, Color(0.88, 0.8, 0.66), Color(0.96, 0.9, 0.78)][lvl - 1], [MB.WOOD, MB.PLASTER, MB.PLASTER][lvl - 1], Vector3.ZERO, 0.2)
		if lvl >= 3:
			for t in 15:   # one riser tile after another in the five colours
				Models._h_card(b, sw / 15.0 - 0.02, 0.034, 2.0 - sw * 0.5 + sw * (t + 0.5) / 15.0, hh - 0.036, sz + run * 0.5 + 0.004, CLOTHS[(t + k) % 5], MB.GLAZE)
	for s: float in [-1.0, 1.0]:   # stair ends
		var ex := 2.0 + s * (sw * 0.5 + 0.045)
		b.box(0.09, fy + 0.03, ns * run + 0.05, ex, 0.01, 1.67 + ns * run * 0.5, Models.WD if lvl == 1 else CREAM, MB.WOOD if lvl == 1 else MB.PLASTER)
		if lvl >= 2:
			b.box(0.11, 0.02, ns * run + 0.07, ex, fy + 0.04, 1.67 + ns * run * 0.5, Color(0.72, 0.36, 0.26) if lvl == 2 else GOLD, MB.LIMEWASH if lvl == 2 else MB.GOLD)
	# pillars: front row and right side in full dress, the hidden back row plain
	var ph := eave - fy + 0.03
	for i in 6:
		var x := x0 + bay * i
		Models._h_col(b, x, fy, zf, ph, post, 0.026 + 0.003 * lvl, trim, tmat)
		b.box(0.05, ph, 0.05, x, fy, zb, post, MB.WOOD)
		if lvl >= 2:   # carved brackets under the beam
			for s: float in [-1.0, 1.0]:
				if (i == 0 and s < 0.0) or (i == 5 and s > 0.0):
					continue
				Models._w_poly(b, PackedVector3Array([Vector3(x + s * 0.03, eave - 0.05, zf + 0.002), Vector3(x + s * 0.17, eave - 0.05, zf + 0.002), Vector3(x + s * 0.03, eave - 0.24, zf + 0.002)]), trim, MB.CARVE, Vector3(0, 0, 1))
	Models._h_col(b, x1, fy, (zb + zf) * 0.5, ph, post, 0.026 + 0.003 * lvl, trim, tmat)
	b.box(x1 - x0 + 0.1, 0.05, 0.05, 2.0, eave - 0.05, zf, post, MB.WOOD)
	b.box(0.05, 0.05, zf - zb, x1, eave - 0.05, (zb + zf) * 0.5, post, MB.WOOD)
	# carved screen behind the dais, plain planks to either side
	b.box(x1 - x0, 0.5, 0.03, 2.0, fy, zb, Models.WM if lvl < 3 else Color(0.5, 0.3, 0.18), MB.WOOD)
	# railings: outer bays of the verandah and both ends
	var rz := 1.63
	var rh := 0.15
	var panel := Models.NOC if lvl == 1 else CARVED
	var rp := post if lvl < 3 else Color(0.55, 0.1, 0.09)
	Models._h_rail(b, 0.15, rz, 0.92, rz, fy, rh, rp, panel, 0.4)
	Models._h_rail(b, 3.08, rz, 3.85, rz, fy, rh, rp, panel, 0.4)
	Models._h_rail(b, 3.85, rz, 3.85, 0.14, fy, rh, rp, panel, 0.5)
	b.box(0.03, rh, 1.5, 0.15, fy, 0.88, rp, MB.WOOD)
	# dais for elders and guests of honour, with five cushions
	var dh := 0.09
	b.box(2.0, dh, 0.56, 2.0, fy, 0.48, Models.WM if lvl < 3 else Color(0.5, 0.12, 0.1), MB.WOOD)
	b.box(1.94, 0.008, 0.5, 2.0, fy + dh, 0.48, [Color(0.8, 0.66, 0.42), Color(0.66, 0.13, 0.14), Color(0.6, 0.08, 0.13)][lvl - 1], MB.PANDAN if lvl == 1 else MB.SONGKET)
	Models._h_card(b, 1.98, dh - 0.02, 2.0, fy + 0.01, 0.766, Models.WL if lvl == 1 else CARVED, MB.CARVE, 1.3)
	for k in 5:
		b.cyl(0.07, 0.078, 0.035, 1.3 + 0.35 * k, fy + dh + 0.008, 0.6, CLOTHS[k] if lvl >= 2 else [RED, Color(0.2, 0.4, 0.3)][k % 2], MB.CLOTH, 8)
	# long woven mats for the feasts, a walkway left free in the middle
	for s: float in [-1.0, 1.0]:
		ModelsBorneo._mat(b, 2.0 + s * 0.95, fy + 0.001, 0.98, 1.4, 0.3, Color(0.84, 0.69, 0.44), RED if s < 0.0 else Color(0.1, 0.42, 0.34))
		if lvl >= 2:
			ModelsBorneo._mat(b, 2.0 + s * 1.15, fy + 0.001, 1.42, 0.98, 0.26, Color(0.84, 0.69, 0.44), Color(0.1, 0.42, 0.34) if s < 0.0 else RED)
	if lvl >= 3:
		b.box(0.3, 0.008, 0.86, 2.0, fy + 0.001, 1.21, Color(0.62, 0.09, 0.13), MB.SONGKET)   # carpet up to the dais
	# lamps hanging below the front eave, one in every bay, so that they light up the verandah
	var ly := eave - (0.03 if lvl == 1 else (0.13 if lvl == 2 else 0.15))
	for i in 5:
		var x := x0 + bay * (i + 0.5)
		if lvl >= 2:
			Models._h_lantern(b, x, ly, 1.385, 1.2 + 0.15 * (lvl - 2), Color(1.0, 0.55, 0.15) if i % 2 == 0 else Color(1.0, 0.33, 0.13))
		else:
			ModelsBorneo._lamp(b, x, ly, 1.36, 1.2)
	if lvl >= 3:   # small gilt drops between the big lanterns
		for i in 20:
			if i % 4 != 1 and i % 4 != 2:
				b.cyl(0.02, 0.004, 0.045, 0.23 + 3.54 * i / 19.0, ly - 0.05, 1.39, LAMP, MB.GLOW, 5)
	# oil lamps along the verandah rail
	for x: float in ([0.17, 3.83] if lvl == 1 else [0.17, 0.52, 3.46, 3.83]):
		ModelsTown._pelita(b, x, fy + rh + (0.05 if x < 0.2 or x > 3.8 else 0.026), rz, 1.3)
	for z: float in ([0.8] if lvl == 1 else [0.4, 0.8, 1.2]):
		ModelsTown._pelita(b, 3.85, fy + rh + 0.026, z, 1.3)
	for z: float in [0.42, 0.94]:
		ModelsBorneo._lamp(b, x1 + 0.02, eave - 0.05, z, 1.2)
	if lvl >= 2:   # little oil lamps on the stair ends and railing
		for x: float in [0.92, 3.08]:
			ModelsTown._pelita(b, x, fy + 0.06, 1.78, 1.2)
	_roofs(b, lvl, eave, roof, trim, post)

## The roofs: one long gable, then a skirt with a raised gable, then two skirts and a gilded crown.
static func _roofs(b: MB, lvl: int, eave: float, roof: Color, trim: Color, post: Color) -> void:
	var zc := 0.67
	if lvl == 1:
		Models._h_roof(b, 3.84, 0.68, 1.42, 2.0, eave + 0.05, zc, roof, false, 0.14, {"trim": trim, "fret": true, "gable": Color(0.55, 0.4, 0.25)})
		return
	var mat := MB.THATCH if lvl == 2 else MB.TILE
	var cap := roof.darkened(0.28) if lvl == 2 else GOLD
	var cmat := MB.THATCH if lvl == 2 else MB.GOLD
	var tmat := MB.WOOD if lvl == 2 else MB.GOLD
	var ro := {"mat": mat, "trim": trim, "tmat": tmat, "cap": cap, "cmat": cmat, "gable": Color(0.5, 0.17, 0.11) if lvl == 2 else TEALD, "screen": trim, "lit": true, "crest": 0 if lvl == 2 else 5}
	var y := eave + 0.05
	var tiers := [[3.88, 1.44, 3.1, 0.8, 0.34]] if lvl == 2 else [[3.92, 1.44, 3.3, 0.92, 0.27], [3.3, 1.14, 2.66, 0.62, 0.27]]
	for k in tiers.size():
		var t: Array = tiers[k]
		Models._h_loft(b, t[0], t[1], t[2], t[3], t[4], 2.0, y, zc, roof.lightened(0.03 * k), mat, 0.25, 0.05, 0.05)
		Models._h_hips(b, t[0], t[1], t[2], t[3], t[4], 2.0, y, zc, cap, cmat, 0.25, 0.05, 0.024)
		if lvl >= 3:   # upswept gilded horns on the corners
			for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
				var p := Vector3(2.0 + c.x * float(t[0]) * 0.5, y + 0.05, zc + c.y * float(t[1]) * 0.5)
				var d := Vector3(c.x, 0, c.y)
				b.tube(PackedVector3Array([p - d * 0.04, p + d * 0.02 + Vector3(0, 0.02, 0), p + d * 0.035 + Vector3(0, 0.1, 0)]), 0.017, GOLD, MB.GOLD, 4, 0.005)
		if k == 1:
			Models._h_fret(b, 2.0, y - 0.03, zc, float(t[0]) - 0.03, float(t[1]) - 0.03, 0.05, trim)
		y += float(t[4]) - 0.02
		# lamplit band between the tiers
		var ch := 0.13
		b.box(float(t[2]) - 0.04, ch, float(t[3]) - 0.04, 2.0, y, zc, post, MB.WOOD)
		Models._h_clere(b, 2.0, y + 0.035, zc, float(t[2]) - 0.04, float(t[3]) - 0.04, 0.07, 10 - 2 * k, trim, post)
		y += ch
	if lvl == 2:
		Models._h_roof(b, 3.5, 0.5, 1.06, 2.0, y, zc, roof.lightened(0.05), false, 0.16, ro)
	else:
		Models._h_roof(b, 3.0, 0.46, 0.86, 2.0, y, zc, roof.lightened(0.06), false, 0.18, ro)
		Models._h_spire(b, 2.0, y + 0.46, zc, 1.5)
	# gabled front over the steps, facing the square
	var ge := eave + 0.13
	var gw := 1.0 if lvl == 2 else 1.2
	var go := ro.duplicate()
	go["crest"] = 0
	go["inset"] = 0.07
	Models._h_roof(b, 0.8, 0.36 if lvl == 2 else 0.42, gw, 2.0, ge, 1.06, roof.lightened(0.04), true, 0.05, go)
	# fascia under the front eave: one painted panel for each community, in gilt frames
	var fw := 3.7
	var fh := 0.12 if lvl == 2 else 0.14
	var fz := zc + 0.72 + 0.006
	var y0 := eave + 0.005 - fh
	b.box(fw + 0.04, fh + 0.03, 0.02, 2.0, y0 - 0.015, fz - 0.014, trim, tmat)
	for k in 5:
		_panel(b, k, fw / 5.0 - 0.035, fh, 2.0 - fw * 0.5 + fw * (k + 0.5) / 5.0, y0, fz, 5 if lvl == 2 else 6)
	var old := Models._h_in(b, 3.94, y0, zc, PI * 0.5)
	b.box(1.36, fh + 0.015, 0.02, 0, 0, -0.012, trim, tmat)
	Models._h_card(b, 1.3, fh - 0.03, 0, 0.015, 0.003, trim if lvl == 2 else TEALD.lightened(0.15), MB.CARVE, 1.0)
	b.base = old

# ---------- the whole place ----------

static func balai(b: MB, lvl: int) -> void:
	_square(b, lvl)
	_hall(b, lvl)
	_tree(b, 0.5, 3.52, lvl)
	_drum(b, 3.45, 1.98, lvl)
	if lvl == 1:
		ModelsBorneo._mat(b, 0.42, 0.022, 2.4, 0.6, 1.0, Color(0.84, 0.69, 0.44), RED)   # performers' mat
		Models._h_umbul(b, 0.17, 3.83, 1.7, Color(0.93, 0.72, 0.16))
		Models._h_umbul(b, 3.8, 3.8, 1.7, Color(0.7, 0.14, 0.12))
		for q: Vector2 in [Vector2(0.12, 1.9), Vector2(3.93, 1.75), Vector2(3.92, 3.1), Vector2(2.75, 3.92), Vector2(1.25, 3.92)]:
			Models._w_torch(b, q.x, 0.02, q.y, 0.5)
		Models._h_payung(b, 0.86, 1.86, 0.86, GOLD)
		Models._h_payung(b, 3.14, 1.86, 0.86, GOLD)
		_bench(b, 3.35, 3.86, 0.6, false)
		Props.tempayan(b, 3.8, 0.018, 1.92)   # water jar for the guests
		_bench(b, 3.84, 3.5, 0.46, true)
		return
	_gong(b, 3.79, 1.98, lvl)
	_stage(b, 1.86, 2.88, lvl)
	for k in 5:   # five banners in a row along the left edge, behind the stage
		_banner(b, 0.055, 1.95 + 0.49 * k, 1.95 if lvl == 2 else 2.15, k, lvl)
	Models._h_payung(b, 0.86, 1.98, 0.9 if lvl == 2 else 1.02, GOLD, lvl - 1)
	Models._h_payung(b, 3.16, 1.98, 0.9 if lvl == 2 else 1.02, GOLD, lvl - 1)
	var rim := [Vector2(3.93, 1.75), Vector2(3.92, 3.1), Vector2(3.92, 3.92), Vector2(2.75, 3.92), Vector2(1.25, 3.92)]
	var h := 0.86 if lvl == 2 else 1.1
	for q: Vector2 in rim:   # those along the front are low, not to stand before the dancers
		_post(b, q.x, q.y, h if q.y < 3.5 else h * 0.52, lvl)
	if lvl == 2:
		_bench(b, 3.35, 3.88, 0.7, false)
		_bench(b, 3.88, 3.52, 0.56, true)
		return
	# lantern lines from the hall down its right side
	var hy := h - 0.01
	var prev := Vector3(3.88, 1.46, 1.36)
	for k in 2:
		var next := Vector3(rim[k].x, hy, rim[k].y)
		ModelsTown._string(b, prev, next, clampi(int(round(prev.distance_to(next) / 0.2)), 3, 7), 0.07, k)
		prev = next
	_planter(b, 2.86, 3.9, 3.8, 3.9)
	_planter(b, 0.84, 3.9, 1.15, 3.9)
	_planter(b, 3.91, 3.2, 3.91, 3.8)
	_bench(b, 3.76, 3.5, 0.5, true)
