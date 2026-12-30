class_name ModelsFest
extends RefCounted
## The festival kit: decorations for the front of any building, feast tables, ceremony pieces, games, tin animal money
## and things people carry. Everything is in the dress of the Melaka age: bamboo, clay, cloth, paper, brass and tin.
## Props stand on y = 0 with their centre at the origin unless noted. Carried items have the grip at the origin.

const RED := Color(0.86, 0.1, 0.07)
const LANTERN := Color(0.66, 0.07, 0.03)     # deep red: glows without washing out
const AMBER := Color(0.75, 0.3, 0.07)       # oil light
const GOLD := Color(0.95, 0.75, 0.2)
const BRASS := Color(0.9, 0.66, 0.24)
const GREEN := Color(0.16, 0.55, 0.26)
const PALM := Color(0.46, 0.68, 0.25)
const YOUNG := Color(0.82, 0.86, 0.38)      # young coconut leaf
const YELLOW := Color(1.0, 0.8, 0.1)
const SAFFRON := Color(1.0, 0.52, 0.06)
const MARIGOLD := Color(1.0, 0.6, 0.05)
const CREAM := Color(0.95, 0.89, 0.75)
const WHITE := Color(0.96, 0.95, 0.91)
const CLAY := Color(0.7, 0.36, 0.22)
const BAMBOO := Color(0.74, 0.68, 0.36)
const GREENB := Color(0.45, 0.6, 0.24)
const TIMBER := Color(0.46, 0.31, 0.19)
const DARK := Color(0.2, 0.13, 0.1)
const BLACK := Color(0.1, 0.08, 0.08)
const FLAME := Color(1.0, 0.62, 0.16)
const LEAFC := Color(0.24, 0.52, 0.2)
const TIN := Color(0.4, 0.43, 0.48)

const FINE := {"cai_qing": 2.0, "kavadi": 1.6}   # small things looked at closely: their cloth is as fine

static var _cache := {}

## Mesh of a prop by the name of its function (cached): ModelsFest.mesh("kavadi").
static func mesh(id: String) -> ArrayMesh:
	if not _cache.has(id):
		var b := MB.new()
		Callable(ModelsFest, id).call(b)
		if FINE.has(id):
			b.pattern(0, FINE[id])
		_cache[id] = b.build()
	return _cache[id]

## Mesh of a decoration set for a footprint (cached).
static func decor_mesh(fest: String, w: float, d: float) -> ArrayMesh:
	var key := "decor:%s:%s:%s" % [fest, w, d]
	if not _cache.has(key):
		var b := MB.new()
		decor(b, fest, w, d)
		_cache[key] = b.build()
	return _cache[key]

# ---------- small shared pieces ----------

static func _v(a: Array) -> PackedVector3Array:
	return PackedVector3Array(a)

static func _h(k: int, s := 0) -> float:
	return Models._w_h(k, s)

## Bar without end caps.
static func _bar(b: MB, p0: Vector3, p1: Vector3, r: float, col: Color, mat := MB.WOOD, seg := 4, r1 := -1.0) -> void:
	b.tube(_v([p0, p1]), r, col, mat, seg, r1, 0.2, false)

## Upright bamboo pole.
static func _pole(b: MB, x: float, z: float, h: float, r := 0.014, col := BAMBOO) -> void:
	b.cyl(r, r * 1.15, h, x, 0, z, col, MB.BAMBOO, 4)

## Points of a slack line.
static func _swag(p0: Vector3, p1: Vector3, sag: float, n: int) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for k in n + 1:
		var t := float(k) / n
		pts.append(p0.lerp(p1, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0))
	return pts

## Little flame that always burns.
static func _flame(b: MB, x: float, y: float, z: float, s := 1.0) -> void:
	b.cyl(0.0, 0.017 * s, 0.062 * s, x, y, z, FLAME, MB.FIRE, 4)

## Open clay lamp (diya) with a flame at the lip.
static func _diya(b: MB, x: float, y: float, z: float, s := 1.0) -> void:
	b.cyl(0.042 * s, 0.022 * s, 0.026 * s, x, y, z, CLAY, MB.CLAY, 5)
	_flame(b, x + 0.012 * s, y + 0.022 * s, z + 0.012 * s, 1.4 * s)

## Woven rice parcel (ketupat): a pillow of palm leaf standing on its corner, with two leaf tails.
static func _ketupat(b: MB, x: float, y: float, z: float, s := 1.0, col := YOUNG, hang := true) -> void:
	if hang:
		b.box(0.1 * s, 0.1 * s, 0.045 * s, x, y - 0.141 * s, z, col, MB.PANDAN, Vector3(0, 0, PI * 0.25), 0.1)
		for q: float in [-1.0, 1.0]:
			Models._w_poly(b, _v([Vector3(x - 0.008 * s, y - 0.12 * s, z), Vector3(x + 0.008 * s, y - 0.12 * s, z), Vector3(x + q * 0.03 * s, y - 0.23 * s, z)]), PALM, MB.LEAF, Vector3(0, 0, 1))
	else:
		b.box(0.1 * s, 0.045 * s, 0.1 * s, x, y, z, col, MB.PANDAN, Vector3(0, x * 9.0 + z * 5.0, 0), 0.25)

## Rope of marigolds along a line of points: beads of flower colour, alternating.
static func _garland(b: MB, pts: PackedVector3Array, r: float, c0 := MARIGOLD, c1 := YELLOW, seg := 5) -> void:
	for k in pts.size() - 1:
		var fine := b.mark()
		b.tube(_v([pts[k], pts[k + 1]]), r, c0 if k % 2 == 0 else c1, MB.FEATHER, seg, -1.0, 0.35, false)
		b.pattern(fine, 1.6, false, true)

## Beaded garland: separate round blossoms (dearer than _garland, for things seen close).
static func _beads(b: MB, pts: PackedVector3Array, r: float, cols: Array) -> void:
	for k in pts.size():
		var fine := b.mark()
		b.sph(r, pts[k].x, pts[k].y, pts[k].z, cols[k % cols.size()], MB.FEATHER, Vector3.ONE, 5, 3, 0.2, k)
		b.pattern(fine, 1.6, false, true)

## Flat ribbon on the ground (kolam strokes); y is its height.
static func _stroke(b: MB, p: PackedVector2Array, w: float, y: float, col: Color, closed := false) -> void:
	var s := b.solid
	var n := p.size()
	var i0 := s.v.size()
	for k in n:
		var a := p[(k - 1 + n) % n] if closed or k > 0 else p[0]
		var c := p[(k + 1) % n] if closed or k < n - 1 else p[n - 1]
		var t := (c - a).normalized()
		var o := Vector2(-t.y, t.x) * w * 0.5
		for q: Vector2 in [p[k] - o, p[k] + o]:
			s.v.append(b.base * Vector3(q.x, y, q.y)); s.n.append((b.base.basis * Vector3.UP).normalized())
			s.c.append(b._shaded(col, 1.0)); s.uv.append(q); s.uv2.append(Vector2(MB.EARTH, 0))
	for k in (n if closed else n - 1):
		var j := i0 + k * 2
		var m := i0 + ((k + 1) % n) * 2
		b._face(s, j, j + 1, m + 1)
		b._face(s, j, m + 1, m)

static func _disc(b: MB, x: float, y: float, z: float, r: float, col: Color, mat := MB.COL, seg := 7) -> void:
	Models._w_disc(b, Vector3(x, y, z), Vector3.UP, r, col, mat, seg)

## Bowl with something in it.
static func _bowl(b: MB, x: float, y: float, z: float, r: float, col: Color, mat: float, fill: Color, heap := 0.0) -> void:
	b.lathe(PackedVector2Array([Vector2(r * 0.45, 0), Vector2(r * 0.85, r * 0.35), Vector2(r, r * 0.75)]), x, y, z, col, mat, 9)
	if heap > 0.0:
		var fine := b.mark()
		b.sph(r * 0.86, x, y + r * 0.72, z, fill, MB.EARTH, Vector3(1, heap, 1), 7, 4, 0.22, int(x * 97.0))
		b.pattern(fine, 2.0)
	else:
		_disc(b, x, y + r * 0.76, z, r * 0.88, fill, MB.COL, 9)

## Flat dish.
static func _dish(b: MB, x: float, y: float, z: float, r: float, col := BRASS, mat := MB.GOLD) -> void:
	b.cyl(r, r * 0.72, r * 0.2, x, y, z, col, mat, 10)

## Round-bellied clay cooking pot with a rim.
static func _pot(b: MB, x: float, y: float, z: float, s: float, col: Color, mat: float, fill: Color) -> void:
	b.lathe(PackedVector2Array([Vector2(0.03, 0) * s, Vector2(0.066, 0.025) * s, Vector2(0.07, 0.06) * s, Vector2(0.048, 0.088) * s, Vector2(0.06, 0.1) * s]), x, y, z, col, mat, 9)
	_disc(b, x, y + 0.102 * s, z, 0.052 * s, fill, MB.COL, 8)

## Banana leaf laid flat as a plate, pointing along ry.
static func _leaf_plate(b: MB, x: float, y: float, z: float, ln: float, w: float, ry: float) -> void:
	var old := Models._h_in(b, x, y, z, ry)
	for s: float in [-1.0, 1.0]:
		Models._w_poly(b, _v([Vector3(0, 0, -ln * 0.5), Vector3(s * w * 0.42, 0.006, -ln * 0.36), Vector3(s * w * 0.5, 0.008, ln * 0.1), Vector3(s * w * 0.3, 0.006, ln * 0.4), Vector3(0, 0, ln * 0.52)]), LEAFC.lightened(0.12 if s > 0.0 else 0.04), MB.LEAF, Vector3.UP)
	b.box(0.008, 0.005, ln, 0, 0.001, 0, YOUNG)
	b.base = old

## Seat cushion.
static func _cushion(b: MB, x: float, y: float, z: float, w: float, h: float, col: Color, mat := MB.SONGKET) -> void:
	b.sph(w * 0.5, x, y + h * 0.5, z, col, mat, Vector3(1.15, h / w, 1.0), 8, 5)

## Upright pointed blade of leaf or feather in the plane facing n.
static func _blade(b: MB, p: Vector3, d: Vector3, side: Vector3, w: float, c0: Color, n := Vector3(0, 0, 1)) -> void:
	Models._w_poly(b, _v([p, p + d * 0.35 + side * w, p + d, p + d * 0.35 - side * w]), c0, MB.LEAF, n)

## Tinsel palm (bunga manggar): a pole whose top bursts into drooping bright strands.
static func _manggar(b: MB, x: float, z: float, h: float, c0: Color, c1: Color, n := 11, ln := 0.36) -> void:
	_pole(b, x, z, h, 0.012, CREAM)
	b.sway = 0.35
	for k in n:
		var a := TAU * k / n + 0.2
		var o := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a)) * 0.026
		var p0 := Vector3(x, h, z)
		var p1 := p0 + o * ln * 0.45 + Vector3(0, ln * 0.42, 0)
		var p2 := p0 + o * ln * 0.85 + Vector3(0, ln * 0.12, 0)
		var p3 := p0 + o * ln + Vector3(0, -ln * 0.42, 0)
		var c := c0 if k % 2 == 0 else c1
		Models._w_poly(b, _v([p0, p1 - side, p1 + side]), c, MB.LEAF, Vector3.UP)
		Models._w_poly(b, _v([p1 - side, p1 + side, p2 + side, p2 - side]), c.lightened(0.12), MB.LEAF, o + Vector3.UP)
		Models._w_poly(b, _v([p2 - side, p2 + side, p3]), c, MB.LEAF, o)
	b.sway = 0.0

## Red paper lantern hanging from (x, y, z): ribbed belly, gilt caps, tassel. About 0.3 * s tall.
static func _lantern(b: MB, x: float, y: float, z: float, s := 1.0, col := LANTERN, seg := 8) -> void:
	b.sway = 0.2
	_bar(b, Vector3(x, y, z), Vector3(x, y - 0.045 * s, z), 0.004, DARK, MB.ROPE, 3)
	b.lathe(PackedVector2Array([Vector2(0.045, 0) * s, Vector2(0.094, 0.036) * s, Vector2(0.105, 0.078) * s, Vector2(0.094, 0.12) * s, Vector2(0.045, 0.156) * s]), x, y - 0.21 * s, z, col, MB.GLOW, seg, Vector3.ZERO, 0.0)
	b.cyl(0.043 * s, 0.05 * s, 0.022 * s, x, y - 0.058 * s, z, GOLD, MB.GOLD, 5)
	_blade(b, Vector3(x, y - 0.22 * s, z), Vector3(0, -0.11 * s, 0), Vector3(0.7, 0, -0.7), 0.022 * s, GOLD, Vector3(1, 0, 1))
	b.sway = 0.0

## Long banner facing +z in the current frame, hung from (x, y): cloth, borders and abstract gold strokes.
static func _scroll(b: MB, x: float, y: float, z: float, w: float, h: float, k: int) -> void:
	_bar(b, Vector3(x - w * 0.5 - 0.03, y, z), Vector3(x + w * 0.5 + 0.03, y, z), 0.011, DARK, MB.WOOD, 3)
	Models._h_card(b, w, h, x, y - h, z + 0.004, RED, MB.SILK)
	for q in 3:
		var yy := y - h * (0.2 + 0.28 * q)
		Models._h_card(b, w * 0.62, 0.016, x, yy, z + 0.008, GOLD, MB.GOLD)
		Models._h_card(b, 0.016, 0.07, x + [0.0, -0.014, 0.014][(q + k) % 3], yy - 0.045, z + 0.009, GOLD, MB.GOLD)
		Models._h_card(b, w * 0.42, 0.014, x, yy - 0.036 - 0.008 * ((q + k) % 2), z + 0.01, GOLD, MB.GOLD)

# ---------- decorations for the front of a building ----------

const FESTS := ["raya", "cny", "deepavali", "thaipusam", "kaamatan", "gawai"]

## Free-standing festival dress for a building with a footprint of w x d tiles: origin at the footprint corner,
## front = the +z edge. Leaves the middle of the front free for the door and the stairs.
static func decor(b: MB, fest: String, w: float, d: float) -> void:
	match fest:
		"raya": _d_raya(b, w, d)
		"cny": _d_cny(b, w, d)
		"deepavali": _d_deepavali(b, w, d)
		"thaipusam": _d_thaipusam(b, w, d)
		"kaamatan": _d_kaamatan(b, w, d)
		"gawai": _d_gawai(b, w, d)

## Oil lamp on a bamboo stake.
static func _stake_lamp(b: MB, x: float, z: float, h := 0.3) -> void:
	_bar(b, Vector3(x, 0, z), Vector3(x, h, z), 0.012, GREENB, MB.BAMBOO, 4)
	b.cyl(0.04, 0.024, 0.055, x, h, z, AMBER, MB.GLOW, 5)
	_flame(b, x, h + 0.05, z, 1.9)

static func _d_raya(b: MB, w: float, d: float) -> void:
	var z := d + 0.03
	for k in 3:   # lamps to both sides of the path, and round the corner
		var t := k * minf(0.32, (w * 0.5 - 0.28) / 2.0)
		_stake_lamp(b, 0.06 + t, z + 0.03)
		_stake_lamp(b, w - 0.06 - t, z + 0.03)
	_stake_lamp(b, w + 0.02, d - 0.5)
	# line of ketupat and bunting between two poles
	var top := 1.0
	var p0 := Vector3(0.05, top, z - 0.05)
	var p1 := Vector3(w - 0.05, top, z - 0.05)
	_pole(b, p0.x, p0.z, top + 0.05, 0.016, GREENB)
	_pole(b, p1.x, p1.z, top + 0.05, 0.016, GREENB)
	b.sway = 0.25
	var ln := _swag(p0, p1, 0.12, 6)
	b.tube(ln, 0.006, CREAM, MB.ROPE, 3, -1.0, 0.2, false)
	var n := int(round(w / 0.16))
	for k in n:
		var t := (k + 0.5) / n
		var p := p0.lerp(p1, t) - Vector3(0, 0.12 * 4.0 * t * (1.0 - t), 0)
		if k % 3 == 1:
			_ketupat(b, p.x, p.y, p.z, 1.45, YOUNG if k % 2 == 0 else Color(0.62, 0.78, 0.24))
		else:
			Models._w_poly(b, _v([p + Vector3(-0.075, 0, 0), p + Vector3(0.075, 0, 0), p + Vector3(0, -0.17, 0)]), GREEN if k % 2 == 0 else YELLOW, MB.LEAF, Vector3(0, 0, 1))
	b.sway = 0.0
	_manggar(b, w + 0.02, d - 0.14, 1.12, YELLOW, GREEN.lightened(0.15))

static func _d_cny(b: MB, w: float, d: float) -> void:
	var z := d + 0.04
	for s: float in [0.0, 1.0]:   # a big lantern on a bracket at each corner, a smaller one below the arm
		var x := lerpf(0.05, w - 0.05, s)
		var i := 1.0 if s == 0.0 else -1.0
		_pole(b, x, z - 0.06, 1.06, 0.017, RED.darkened(0.25))
		_bar(b, Vector3(x - i * 0.05, 1.0, z - 0.06), Vector3(x + i * 0.2, 1.06, z - 0.06), 0.011, RED.darkened(0.25), MB.WOOD, 3)
		_lantern(b, x + i * 0.16, 1.05, z - 0.04, 1.5, LANTERN, 6)
		# door banner on its own stand
		var bx := x + i * 0.36
		if w >= 1.9:
			_bar(b, Vector3(bx, 0, z - 0.09), Vector3(bx, 0.74, z - 0.09), 0.012, DARK, MB.WOOD, 3)
			_scroll(b, bx, 0.72, z - 0.07, 0.13, 0.5, int(s))
	# hanging firecrackers on the right-hand pole
	var fx := w - 0.02
	_bar(b, Vector3(w - 0.05, 0.86, z - 0.06), Vector3(w + 0.1, 0.9, z), 0.008, RED.darkened(0.25), MB.WOOD, 3)
	for k in 6:
		var q := Vector3(fx + 0.1, 0.86 - k * 0.075, z)
		_bar(b, q + Vector3(-0.035, -0.04, 0), q + Vector3(0.035, 0.025, 0), 0.021, RED if k % 3 else GOLD, MB.COTTON, 3)
	# potted kumquat on one side, plum blossom on the other
	var px := 0.24
	b.cyl(0.075, 0.055, 0.1, px, 0, z + 0.03, Color(0.2, 0.36, 0.64), MB.GLAZE, 6)
	b.sph(0.125, px, 0.2, z + 0.03, LEAFC, MB.LEAF, Vector3(1, 0.95, 1), 5, 3, 0.3, 2)
	for k in 7:
		var a := TAU * k / 7.0 - 0.5
		var o := Vector3(cos(a), 0.4 * sin(k * 2.1), sin(a)).normalized()
		Models._w_disc(b, Vector3(px, 0.2, z + 0.03) + o * 0.125, o + Vector3(0.5, 0.5, 0.5), 0.034, SAFFRON, MB.PEEL, 6)
	var qx := w - 0.26
	b.cyl(0.07, 0.05, 0.09, qx, 0, z + 0.03, Color(0.2, 0.36, 0.64), MB.GLAZE, 6)
	for k in 3:
		var a := k * 2.1 + 0.6
		var tip := Vector3(qx + cos(a) * 0.15, 0.36 + 0.05 * k, z + 0.03 + sin(a) * 0.1)
		_bar(b, Vector3(qx, 0.08, z + 0.03), tip, 0.011, DARK, MB.WOOD, 3, 0.004)
		for q in 4:
			var p := Vector3(qx, 0.08, z + 0.03).lerp(tip, 0.45 + q * 0.18)
			Models._w_disc(b, p + Vector3(0.008, 0.01, 0.012), Vector3(1, 1, 1), 0.036, Color(1.0, 0.45, 0.58) if q % 2 else Color(1.0, 0.72, 0.8), MB.FEATHER, 5)

## Rice-flour drawing: rings of petals round a star. r is its radius.
static func kolam_at(b: MB, x: float, y: float, z: float, r: float) -> void:
	var cols := [Color(0.95, 0.16, 0.42), Color(1.0, 0.76, 0.08), Color(0.12, 0.6, 0.85), Color(0.98, 0.45, 0.08), Color(0.35, 0.75, 0.25)]
	var old := Models._h_in(b, x, y, z)
	for k in 8:   # coloured petals between the lines
		var a := TAU * k / 8.0
		var p := PackedVector3Array()
		for q: Vector2 in [Vector2(0.3, 0), Vector2(0.62, 0.23), Vector2(0.96, 0), Vector2(0.62, -0.23)]:
			var v := q.rotated(a) * r
			p.append(Vector3(v.x, 0.0, v.y))
		Models._w_poly(b, p, cols[k % 2 * 2], MB.EARTH, Vector3.UP)
		var o := Vector2(1, 0).rotated(a + PI / 8.0) * r
		Models._w_poly(b, _v([Vector3(o.x * 0.34, 0.0012, o.y * 0.34), Vector3(o.x * 0.55 - o.y * 0.12, 0.0012, o.y * 0.55 + o.x * 0.12), Vector3(o.x * 0.72, 0.0012, o.y * 0.72), Vector3(o.x * 0.55 + o.y * 0.12, 0.0012, o.y * 0.55 - o.x * 0.12)]), cols[1 if k % 2 else 4], MB.EARTH, Vector3.UP)
	_disc(b, 0, 0.002, 0, r * 0.27, cols[3], MB.EARTH, 8)
	_disc(b, 0, 0.004, 0, r * 0.14, cols[1], MB.EARTH, 8)
	var ring := PackedVector2Array()   # one unbroken white line looping round the petals
	for k in 24:
		var a := TAU * k / 24.0
		ring.append(Vector2(cos(a), sin(a)) * r * (0.84 + 0.16 * cos(a * 8.0)))
	_stroke(b, ring, r * 0.055, 0.005, WHITE, true)
	b.base = old

static func _d_deepavali(b: MB, w: float, d: float) -> void:
	var z := d + 0.05
	kolam_at(b, w * 0.5, 0.034, d + 0.2, 0.27)
	for k in 6:   # rows of clay lamps, open in the middle where the kolam lies
		_diya(b, 0.1 + 0.2 * k if k < 3 else w - 0.1 - 0.2 * (k - 3), 0.0, z + 0.05, 1.45)
	# thoranam: mango leaves and marigolds between two poles
	var p0 := Vector3(0.05, 1.0, z - 0.06)
	var p1 := Vector3(w - 0.05, 1.0, z - 0.06)
	_pole(b, p0.x, p0.z, 1.03)
	_pole(b, p1.x, p1.z, 1.03)
	b.sway = 0.2
	_garland(b, _swag(p0, p1, 0.09, 6), 0.036, MARIGOLD, YELLOW, 4)
	for k in 13:
		var t := (k + 0.5) / 13.0
		var p := p0.lerp(p1, t) - Vector3(0, 0.36 * t * (1.0 - t) + 0.015, 0)
		if k % 3 == 1:
			b.tube(_v([p, p - Vector3(0, 0.18, 0)]), 0.028, SAFFRON, MB.PEEL, 3, 0.016, 0.2, false)
		else:
			_blade(b, p, Vector3(0, -0.19, 0), Vector3(1, 0, 0), 0.036, LEAFC)
	b.sway = 0.0
	for s: float in [0.0, 1.0]:   # banana stalks tied to the poles
		var x := lerpf(0.05, w - 0.05, s)
		_bar(b, Vector3(x, 0, z - 0.02), Vector3(x, 0.6, z - 0.02), 0.032, Color(0.6, 0.7, 0.34), MB.PEEL, 4, 0.018)
		for k in 3:
			b.frond(0.4, 0.13, 0.8, x, 0.58, z - 0.02, TAU * k / 3.0 + 0.5 + s, 0.95, LEAFC, PALM, true, 0.3)

static func _d_thaipusam(b: MB, w: float, d: float) -> void:
	var z := d + 0.03
	# coconut-leaf arch over the front
	for s: float in [0.0, 1.0]:
		var x := lerpf(0.04, w - 0.04, s)
		var i := 1.0 if s == 0.0 else -1.0
		var pts := _v([Vector3(x, 0, z), Vector3(x, 0.72, z), Vector3(x + i * w * 0.12, 1.0, z), Vector3(x + i * w * 0.3, 1.14, z), Vector3(w * 0.5, 1.18, z)])
		b.tube(pts, 0.016, YOUNG.darkened(0.2), MB.PANDAN, 3, -1.0, 0.2, false)
		b.sway = 0.25
		for k in 9:   # split leaflets hanging from it
			var q := k / 8.0 * 3.0
			var p := pts[1 + int(q)].lerp(pts[mini(2 + int(q), 4)], q - int(q))
			_blade(b, p, Vector3(i * 0.02, -0.26, 0.01), Vector3(1, 0, 0), 0.032, YOUNG if k % 2 else PALM)
		b.sway = 0.0
	b.sway = 0.15
	_garland(b, _swag(Vector3(0.04, 0.8, z + 0.02), Vector3(w * 0.5, 1.14, z + 0.02), 0.09, 5), 0.036, MARIGOLD, YELLOW, 4)
	_garland(b, _swag(Vector3(w * 0.5, 1.14, z + 0.02), Vector3(w - 0.04, 0.8, z + 0.02), 0.09, 5), 0.036, YELLOW, MARIGOLD, 4)
	b.sway = 0.0
	# pennants on tall poles at the corners
	for q: Array in [[0.0, d - 0.08, YELLOW], [w + 0.02, d - 0.1, SAFFRON], [w + 0.02, d - 0.6, YELLOW]]:
		_pole(b, q[0], q[1], 1.42, 0.012)
		b.sway = 0.6
		Models._w_poly(b, _v([Vector3(q[0], 1.4, q[1]), Vector3(q[0], 1.02, q[1]), Vector3(float(q[0]) + 0.34, 1.14, float(q[1]) - 0.26)]), q[2], MB.LEAF, Vector3(1, 0.2, 1))
		b.sway = 0.0
	# stand with a pot of water and pots of milk
	var x := w - 0.32
	b.box(0.36, 0.13, 0.17, x, 0, z + 0.04, TIMBER, MB.WOOD)
	b.box(0.38, 0.014, 0.19, x, 0.13, z + 0.04, YELLOW, MB.SONGKET)
	for k in 3:
		var s := 0.86 if k != 1 else 1.1
		b.lathe(PackedVector2Array([Vector2(0.026, 0) * s, Vector2(0.055, 0.04) * s, Vector2(0.026, 0.082) * s, Vector2(0.04, 0.1) * s]), x + (k - 1) * 0.12, 0.144, z + 0.04, BRASS, MB.GOLD, 6)
		_disc(b, x + (k - 1) * 0.12, 0.146 + 0.1 * s, z + 0.04, 0.034 * s, WHITE, MB.COL, 6)
	_diya(b, 0.2, 0, z + 0.05, 1.3)
	_diya(b, 0.34, 0, z + 0.07, 1.1)

## Sheaf of ripe rice tied round a pole; y is the height of the tie.
static func _sheaf(b: MB, x: float, y: float, z: float, s := 1.0) -> void:
	var c := Color(0.9, 0.68, 0.22)
	b.lathe(PackedVector2Array([Vector2(0.075, -0.2) * s, Vector2(0.03, 0.0) * s, Vector2(0.07, 0.11) * s]), x, y, z, c.darkened(0.12), MB.THATCH, 6)
	b.cyl(0.037 * s, 0.037 * s, 0.03 * s, x, y - 0.015 * s, z, RED, MB.ROPE, 6)
	b.sway = 0.15
	for k in 8:   # heavy ears nodding outward
		var a := TAU * k / 8.0
		var o := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a)) * 0.024 * s
		var p := Vector3(x, y + 0.08 * s, z) + o * 0.04 * s
		var m := p + (o * 0.08 + Vector3(0, 0.1, 0)) * s
		Models._w_poly(b, _v([p, m - side, m + side]), c, MB.LEAF, Vector3.UP)
		Models._w_poly(b, _v([m - side, m + side, m + (o * 0.09 + Vector3(0, -0.1, 0)) * s]), c.lightened(0.15), MB.LEAF, o + Vector3.UP)
	b.sway = 0.0

## Tall bamboo bending under a long banded streamer that faces the camera.
static func _streamer(b: MB, x: float, z: float, h: float, lean: Vector3, cols: Array, w := 0.16, bands := 7) -> void:
	var pts := PackedVector3Array()
	for k in 5:
		var t := k / 4.0
		pts.append(Vector3(x, h * (t - 0.18 * pow(t, 4.0)), z) + lean * pow(t, 3.0))
	b.tube(pts, 0.018, GREENB, MB.BAMBOO, 3, 0.006, 0.2, false)
	b.sway = 0.4
	var p := pts[4]
	var old := Models._h_in(b, p.x, p.y, p.z, PI * 0.25)
	var ln := h * 0.55
	for q in bands:
		Models._h_card(b, w, ln / bands, 0, -ln * (q + 1) / bands, 0, cols[q % cols.size()], MB.COTTON)
		if q % 2 == 0:
			ModelsBorneo._dia(b, 0, -ln * (q + 0.5) / bands, 0.005, w * 0.6, ln / bands * 0.7, cols[(q + 1) % cols.size()], MB.COTTON)
	Models._h_tri(b, w, -0.1, 0, -ln, 0, cols[bands % cols.size()])
	b.base = old
	b.sway = 0.0

static func _d_kaamatan(b: MB, w: float, d: float) -> void:
	var z := d + 0.03
	for s: float in [0.0, 1.0]:
		var x := lerpf(0.06, w - 0.06, s)
		_pole(b, x, z, 0.92, 0.018)
		_sheaf(b, x, 0.8, z, 1.25)
	b.sway = 0.2
	var p0 := Vector3(0.06, 0.62, z)
	var p1 := Vector3(w - 0.06, 0.62, z)
	var ln := _swag(p0 + Vector3(0, 0.26, 0), p1 + Vector3(0, 0.26, 0), 0.1, 5)
	b.tube(ln, 0.006, DARK, MB.ROPE, 3, -1.0, 0.2, false)
	var n := int(round(w / 0.15))
	for k in n:   # black, gold and red bunting
		var t := (k + 0.5) / n
		var p := p0.lerp(p1, t) + Vector3(0, 0.26 - 0.4 * t * (1.0 - t), 0)
		Models._w_poly(b, _v([p + Vector3(-0.075, 0, 0), p + Vector3(0.075, 0, 0), p + Vector3(0, -0.18, 0)]), [BLACK, GOLD, RED][k % 3], MB.LEAF, Vector3(0, 0, 1))
	b.sway = 0.0
	_streamer(b, w + 0.03, d - 0.2, 1.75, Vector3(0.12, 0, 0.3), [BLACK, GOLD, RED])
	_streamer(b, 0.0, d - 0.06, 1.55, Vector3(0.05, 0, 0.32), [RED, BLACK, GOLD])
	# a gong hung from a low frame
	var gx := w - 0.34
	for s: float in [-1.0, 1.0]:
		_bar(b, Vector3(gx + s * 0.15, 0, z + 0.07), Vector3(gx + s * 0.11, 0.38, z + 0.07), 0.015, DARK)
	_bar(b, Vector3(gx - 0.17, 0.37, z + 0.07), Vector3(gx + 0.17, 0.37, z + 0.07), 0.016, DARK)
	b.lathe(PackedVector2Array([Vector2(0.1, 0), Vector2(0.1, 0.026), Vector2(0.04, 0.032), Vector2(0.026, 0.05)]), gx, 0.22, z + 0.06, BRASS, MB.GOLD, 8, Vector3(PI * 0.5, 0, 0), 0.05)
	for k in 3:   # harvest lamps along the ground
		_diya(b, 0.2 + k * 0.17, 0, z + 0.06, 1.4)

static func _d_gawai(b: MB, w: float, d: float) -> void:
	var z := d + 0.03
	for s: float in [0.0, 1.0]:   # pua kumbu hung from bamboo frames beside the door
		var x := lerpf(0.24, w - 0.24, s)
		for q: float in [-1.0, 1.0]:
			_pole(b, x + q * 0.2, z - 0.02, 0.98, 0.013)
		_bar(b, Vector3(x - 0.24, 0.95, z - 0.02), Vector3(x + 0.24, 0.95, z - 0.02), 0.013, BAMBOO)
		ModelsBorneo._pua(b, 0.34, 0.66, x, 0.94, z, int(s))
	# ranyai: the festival tree hung with gifts and cloth
	var r := Vector3(w + 0.04, 0, d - 0.12)
	b.cyl(0.05, 0.08, 0.06, r.x, 0, r.z, TIMBER, MB.WOOD, 6)
	_pole(b, r.x, r.z, 1.16, 0.016, GREENB)
	b.sway = 0.15
	for t in 3:
		var rr := 0.21 - 0.05 * t
		var y := 0.52 + 0.25 * t
		for k in 5:
			var a := TAU * k / 5.0 + t * 0.6
			var p := r + Vector3(cos(a) * rr, y, sin(a) * rr)
			_bar(b, r + Vector3(0, y + 0.05, 0), p, 0.007, BAMBOO, MB.BAMBOO, 3)
			if (k + t) % 2 == 0:
				Models._w_poly(b, _v([p + Vector3(-0.03, 0, 0.02), p + Vector3(0.03, 0, -0.02), p + Vector3(0.026, -0.14, -0.018), p + Vector3(-0.026, -0.14, 0.018)]), [RED, YELLOW, CREAM][(k + t) % 3], MB.LEAF, Vector3(1, 0, 1))
			else:
				_blade(b, p, Vector3(0, -0.1, 0), Vector3(0.7, 0, -0.7), 0.034, [YELLOW, RED][k % 2], Vector3(1, 0, 1))
	b.sway = 0.0
	for k in 5:
		_blade(b, r + Vector3(0, 1.12, 0), Vector3(cos(TAU * k / 5.0) * 0.2, 0.1, sin(TAU * k / 5.0) * 0.2), Vector3(-sin(TAU * k / 5.0), 0, cos(TAU * k / 5.0)), 0.03, PALM, Vector3.UP)
	# mat, rice-wine jar and lamps
	ModelsBorneo._mat(b, w * 0.5 + 0.0, 0.03, z + 0.17, 0.44, 0.24, Color(0.78, 0.58, 0.3), RED)
	b.lathe(PackedVector2Array([Vector2(0.045, 0), Vector2(0.09, 0.09), Vector2(0.08, 0.15), Vector2(0.045, 0.19), Vector2(0.055, 0.21)]), 0.12, 0, z + 0.09, Color(0.45, 0.24, 0.13), MB.GLAZE, 6)
	b.cyl(0.0, 0.068, 0.05, 0.12, 0.2, z + 0.09, RED, MB.COTTON, 6)
	_stake_lamp(b, w - 0.03, z + 0.08, 0.3)

# ---------- feasts: food set out on mats, one table for every community ----------

## Heap of round things: rings of n, n-?, ... up to one on top.
static func _pyramid(b: MB, x: float, y: float, z: float, r: float, col: Color, mat := MB.PEEL, sc := Vector3.ONE) -> void:
	for q: Array in [[5, 1.55, 0.0], [3, 0.95, 1.25], [1, 0.0, 2.35]]:
		for k in int(q[0]):
			var a := TAU * k / float(q[0]) + float(q[2])
			b.sph(r, x + cos(a) * r * float(q[1]), y + r * (sc.y + float(q[2]) * sc.y), z + sin(a) * r * float(q[1]), col.lightened(0.08 * (k % 2)), mat, sc, 5, 3)

## Tall-necked clay water jug with a spout (kendi / labu sayong).
static func _kendi(b: MB, x: float, y: float, z: float, s: float, col: Color, mat := MB.GLAZE) -> void:
	b.lathe(PackedVector2Array([Vector2(0.03, 0) * s, Vector2(0.058, 0.04) * s, Vector2(0.05, 0.08) * s, Vector2(0.018, 0.11) * s, Vector2(0.018, 0.16) * s, Vector2(0.028, 0.18) * s]), x, y, z, col, mat, 9)
	_bar(b, Vector3(x + 0.04 * s, y + 0.06 * s, z + 0.02 * s), Vector3(x + 0.09 * s, y + 0.1 * s, z + 0.045 * s), 0.013 * s, col, mat, 5, 0.008 * s)

## Small cup.
static func _cup(b: MB, x: float, y: float, z: float, r: float, col: Color, mat: float, fill: Color) -> void:
	b.cyl(r, r * 0.7, r * 1.3, x, y, z, col, mat, 7)
	_disc(b, x, y + r * 1.3 + 0.002, z, r * 0.78, fill, MB.COL, 7)

## Standing brass oil lamp with a ring of wicks.
static func _brass_lamp(b: MB, x: float, y: float, z: float, h: float, wicks := 5) -> void:
	b.lathe(PackedVector2Array([Vector2(0.075, 0), Vector2(0.06, 0.02), Vector2(0.016, 0.04), Vector2(0.024, h * 0.4), Vector2(0.016, h * 0.8), Vector2(0.062, h * 0.88), Vector2(0.066, h * 0.93), Vector2(0.012, h * 0.95), Vector2(0.016, h * 1.05), Vector2(0.001, h * 1.18)]), x, y, z, BRASS, MB.GOLD, 8)
	for k in wicks:
		var a := TAU * k / wicks + 0.6
		_flame(b, x + cos(a) * 0.054, y + h * 0.93, z + sin(a) * 0.054, 1.0)

## Hari Raya: ketupat, lemang in bamboo, rendang and kuih round a brass tray. About 1.2 x 0.9.
static func feast_raya(b: MB) -> void:
	ModelsBorneo._mat(b, 0, 0.004, 0, 1.2, 0.9, Color(0.86, 0.72, 0.42), GREEN)
	b.box(0.92, 0.008, 0.52, 0, 0.022, 0, Color(0.1, 0.42, 0.3), MB.SONGKET)
	var y := 0.032
	# raised brass tray with a heap of ketupat
	b.lathe(PackedVector2Array([Vector2(0.08, 0), Vector2(0.05, 0.03), Vector2(0.17, 0.05), Vector2(0.18, 0.065)]), 0, y, 0, BRASS, MB.GOLD, 12)
	for k in 5:
		var a := TAU * k / 5.0
		_ketupat(b, cos(a) * 0.1, y + 0.066, sin(a) * 0.1, 0.85, YOUNG if k % 2 else Color(0.6, 0.74, 0.28), false)
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		_ketupat(b, cos(a) * 0.05, y + 0.104, sin(a) * 0.05, 0.85, YOUNG.lightened(0.05 * k), false)
	_ketupat(b, 0.004, y + 0.142, 0, 0.8, Color(0.7, 0.8, 0.32), false)
	# lemang: glutinous rice roasted in bamboo, one split open
	for k in 4:
		var z := -0.17 + k * 0.05
		var l := y + 0.024 + (0.036 if k == 3 else 0.0)
		z = -0.12 if k == 3 else z
		_bar(b, Vector3(-0.44, l, z), Vector3(-0.2, l, z), 0.024, GREENB if k % 2 else GREENB.darkened(0.2), MB.BAMBOO, 7)
		Models._w_disc(b, Vector3(-0.199, l, z), Vector3.RIGHT, 0.023, CREAM, MB.EARTH, 7)
		_bar(b, Vector3(-0.33, l, z), Vector3(-0.32, l, z), 0.027, GREENB.darkened(0.45), MB.BAMBOO, 6)
	for k in 4:   # slices on a leaf
		b.cyl(0.026, 0.026, 0.018, -0.39 + k * 0.05, y + 0.008, 0.0 + 0.012 * (k % 2), CREAM, MB.EARTH, 7, Vector3(0.3, 0, 0.35))
	_leaf_plate(b, -0.31, y + 0.004, 0.0, 0.26, 0.12, PI * 0.5)
	# rendang and curries
	_pot(b, 0.29, y, -0.13, 1.15, CLAY, MB.CLAY, Color(0.36, 0.17, 0.07))
	b.sph(0.045, 0.29, y + 0.112, -0.13, Color(0.42, 0.2, 0.08), MB.PEEL, Vector3(1, 0.4, 1), 6, 3, 0.5, 3)
	_bowl(b, 0.42, y + 0.003, 0.0, 0.06, Color(0.93, 0.93, 0.92), MB.GLAZE, Color(0.95, 0.68, 0.16))
	_bowl(b, 0.29, y, 0.04, 0.05, Color(0.93, 0.93, 0.92), MB.GLAZE, Color(0.75, 0.13, 0.06))
	# kuih in many colours
	_dish(b, 0.15, y, 0.19, 0.085)
	_dish(b, -0.1, y, 0.2, 0.085)
	for k in 6:
		var a := TAU * k / 6.0
		b.box(0.036, 0.028, 0.036, 0.15 + cos(a) * 0.045, y + 0.018, 0.19 + sin(a) * 0.045, [Color(0.35, 0.68, 0.3), Color(0.98, 0.95, 0.9), Color(0.94, 0.45, 0.55)][k % 3], MB.EARTH, Vector3(0, a, 0))
		b.sph(0.02, -0.1 + cos(a) * 0.045, y + 0.034, 0.2 + sin(a) * 0.045, [Color(0.25, 0.56, 0.24), Color(0.72, 0.42, 0.14)][k % 2], MB.PEEL, Vector3.ONE, 6, 4)
	_kendi(b, 0.46, y - 0.012, 0.21, 1.0, Color(0.93, 0.93, 0.92))
	for k in 3:
		_cup(b, -0.4 + k * 0.075, y, 0.17, 0.022, BRASS, MB.GOLD, Color(0.93, 0.4, 0.45))
	for s: float in [-1.0, 1.0]:
		_stake_lamp(b, s * 0.54, -0.38, 0.14)

## Chinese New Year: whole fish, mandarin oranges, steamed cakes and tea on a low lacquer table. About 1.2 x 0.9.
static func feast_cny(b: MB) -> void:
	ModelsBorneo._mat(b, 0, 0.004, 0, 1.2, 0.9, Color(0.84, 0.68, 0.4), RED)
	var y := 0.135
	b.box(0.86, 0.028, 0.5, 0, y - 0.028, 0, RED.darkened(0.12), MB.GLAZE)
	b.box(0.82, 0.035, 0.46, 0, y - 0.064, 0, GOLD, MB.CARVE)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.tube(_v([Vector3(sx * 0.4, 0.014, sz * 0.22), Vector3(sx * 0.37, 0.05, sz * 0.2), Vector3(sx * 0.4, 0.1, sz * 0.22)]), 0.022, RED.darkened(0.25), MB.WOOD, 4, 0.028)
	# whole steamed fish on a porcelain platter
	b.lathe(PackedVector2Array([Vector2(0.075, 0), Vector2(0.115, 0.014), Vector2(0.12, 0.02)]), 0.02, y, 0.1, Color(0.94, 0.95, 0.96), MB.GLAZE, 12)
	var fish := Color(0.93, 0.42, 0.2)
	var fine := b.mark()
	b.sph(0.05, 0.015, y + 0.034, 0.1, fish, MB.SCALE, Vector3(1.95, 0.55, 0.85), 9, 5)
	b.sph(0.03, -0.075, y + 0.034, 0.1, fish.lightened(0.15), MB.SCALE, Vector3(1.1, 0.75, 1.1), 7, 4)
	b.pattern(fine, 2.6, true)
	Models._w_poly(b, _v([Vector3(0.09, y + 0.04, 0.1), Vector3(0.165, y + 0.045, 0.045), Vector3(0.14, y + 0.04, 0.1), Vector3(0.165, y + 0.045, 0.155)]), fish.darkened(0.15), MB.LEAF, Vector3.UP)
	Models._w_poly(b, _v([Vector3(-0.03, y + 0.058, 0.09), Vector3(0.05, y + 0.06, 0.09), Vector3(0.03, y + 0.085, 0.05)]), fish.darkened(0.2), MB.LEAF, Vector3(0, 1, 0.4))
	_disc(b, -0.085, y + 0.058, 0.112, 0.008, BLACK, MB.COL, 6)
	for k in 5:   # spring onion
		b.box(0.05, 0.005, 0.007, -0.02 + k * 0.024, y + 0.063, 0.1 + 0.012 * (k % 2), Color(0.4, 0.75, 0.3), MB.PEEL, Vector3(0, 0.6 - k * 0.5, 0))
	# mandarin oranges in a footed bowl
	b.lathe(PackedVector2Array([Vector2(0.04, 0), Vector2(0.025, 0.02), Vector2(0.075, 0.045)]), -0.3, y, 0.08, RED, MB.GLAZE, 9)
	_pyramid(b, -0.3, y + 0.03, 0.08, 0.031, Color(1.0, 0.5, 0.05))
	Models._w_poly(b, _v([Vector3(-0.3, y + 0.15, 0.08), Vector3(-0.27, y + 0.165, 0.06), Vector3(-0.245, y + 0.15, 0.08), Vector3(-0.27, y + 0.15, 0.1)]), LEAFC, MB.LEAF, Vector3.UP)
	# split-topped steamed cakes, and a round sticky cake with a red paper
	_dish(b, 0.3, y, 0.1, 0.095, Color(0.94, 0.95, 0.96), MB.GLAZE)
	for k in 4:
		var p := Vector3(0.3 + cos(k * PI * 0.5 + 0.5) * 0.047, y + 0.016, 0.1 + sin(k * PI * 0.5 + 0.5) * 0.047)
		b.cyl(0.036, 0.026, 0.034, p.x, p.y, p.z, Color(0.97, 0.55, 0.62), MB.PEEL, 7)
		for q in 3:
			b.sph(0.016, p.x + cos(q * 2.1) * 0.016, p.y + 0.038, p.z + sin(q * 2.1) * 0.016, Color(1.0, 0.8, 0.82), MB.PEEL, Vector3.ONE, 4, 2)
	b.cyl(0.07, 0.066, 0.05, 0.13, y, -0.11, Color(0.66, 0.35, 0.12), MB.GLAZE, 11)
	b.box(0.05, 0.004, 0.05, 0.13, y + 0.05, -0.11, RED, MB.COTTON, Vector3(0, PI * 0.25, 0))
	# teapot and cups, bamboo steamer, red candles
	b.sph(0.05, -0.05, y + 0.045, -0.12, Color(0.94, 0.95, 0.96), MB.GLAZE, Vector3(1.15, 0.9, 1.15), 9, 6)
	b.sph(0.013, -0.05, y + 0.096, -0.12, RED, MB.GLAZE, Vector3.ONE, 5, 4)
	_bar(b, Vector3(-0.005, y + 0.04, -0.12), Vector3(0.035, y + 0.08, -0.12), 0.012, Color(0.94, 0.95, 0.96), MB.GLAZE, 5, 0.007)
	b.torus(0.03, 0.007, -0.105, y + 0.05, -0.12, Color(0.94, 0.95, 0.96), MB.GLAZE, 7, 3, Vector3(PI * 0.5, 0, 0))
	for q: Vector2 in [Vector2(-0.19, -0.07), Vector2(-0.12, -0.02), Vector2(0.2, -0.0), Vector2(-0.16, 0.2), Vector2(0.17, 0.21)]:
		_cup(b, q.x, y, q.y, 0.021, Color(0.94, 0.95, 0.96), MB.GLAZE, Color(0.7, 0.45, 0.15))
	for k in 2:
		b.cyl(0.08, 0.08, 0.034, -0.29, y + k * 0.036, -0.13, Color(0.8, 0.64, 0.38), MB.WEAVE, 10)
	b.sph(0.03, -0.29, y + 0.078, -0.13, WHITE, MB.PEEL, Vector3(1, 0.8, 1), 6, 4)
	for s: float in [-1.0, 1.0]:
		var x := 0.3 + s * 0.07
		b.cyl(0.024, 0.032, 0.024, x, y, -0.15, GOLD, MB.GOLD, 7)
		b.cyl(0.013, 0.013, 0.11, x, y + 0.02, -0.15, RED, MB.COL, 6)
		_flame(b, x, y + 0.13, -0.15, 1.1)

## Deepavali: food served on banana leaves round a standing brass lamp. About 1.2 x 1.0.
static func feast_deepavali(b: MB) -> void:
	ModelsBorneo._mat(b, 0, 0.004, 0, 1.2, 1.0, Color(0.88, 0.7, 0.4), Color(0.72, 0.12, 0.42))
	var y := 0.022
	kolam_at(b, 0, y + 0.002, 0, 0.2)
	_brass_lamp(b, 0, y + 0.004, 0, 0.27, 5)
	for k in 4:   # a leaf each: rice, gravies, vegetables, a crisp wafer
		var a := PI * 0.5 * k + PI * 0.25
		var old := Models._h_in(b, cos(a) * 0.36, y, sin(a) * 0.29, -a + PI * 0.5 + (0.5 if k % 2 else -0.5))
		_leaf_plate(b, 0, 0, 0, 0.36, 0.2, PI * 0.5)
		b.sph(0.042, -0.02, 0.012, 0.01, WHITE, MB.EARTH, Vector3(1.2, 0.75, 1), 6, 3, 0.12, k)
		_disc(b, -0.015, 0.044, 0.012, 0.018, Color(0.93, 0.62, 0.12), MB.COL, 6)
		for q in 3:
			b.sph(0.02, 0.075 - q * 0.05, 0.012, -0.055, [Color(0.85, 0.3, 0.08), Color(0.35, 0.6, 0.2), Color(0.95, 0.76, 0.2), Color(0.55, 0.22, 0.1)][q], MB.PEEL, Vector3(1.1, 0.6, 1), 5, 3, 0.25, q)
		b.cyl(0.036, 0.036, 0.006, 0.09, 0.014, 0.02, Color(0.96, 0.82, 0.46), MB.PEEL, 6, Vector3(0.25, 0, 0.2))
		b.base = old
	# sweets: golden balls and coloured squares
	_dish(b, 0.0, y, 0.38, 0.1)
	_pyramid(b, 0.0, y + 0.018, 0.38, 0.027, Color(1.0, 0.64, 0.1))
	_dish(b, 0.44, y, 0.0, 0.1)
	for k in 9:
		b.box(0.036, 0.024, 0.036, 0.44 + (k % 3 - 1) * 0.044, y + 0.02, (floorf(k / 3.0) - 1.0) * 0.044, [Color(0.98, 0.93, 0.86), Color(0.98, 0.55, 0.66), Color(0.5, 0.76, 0.35)][k % 3], MB.EARTH)
	# murukku: crisp coils
	_dish(b, -0.45, y, 0.0, 0.105, CLAY, MB.CLAY)
	for k in 4:
		var p := Vector3(-0.45 + cos(k * PI * 0.5) * 0.048, y + 0.026, sin(k * PI * 0.5) * 0.048) if k < 3 else Vector3(-0.46, y + 0.044, 0.02)
		b.torus(0.034, 0.0085, p.x, p.y, p.z, Color(0.86, 0.55, 0.18), MB.PEEL, 8, 3)
		b.torus(0.014, 0.0085, p.x, p.y + 0.003, p.z, Color(0.92, 0.64, 0.24), MB.PEEL, 6, 3)
	_pot(b, 0.0, y, -0.38, 1.0, BRASS, MB.GOLD, WHITE)
	for s: float in [-1.0, 1.0]:
		_cup(b, s * 0.13, y, -0.38, 0.026, BRASS, MB.GOLD, Color(0.8, 0.55, 0.3))
		for q: float in [-1.0, 1.0]:
			_diya(b, s * 0.54, y, q * 0.43, 1.1)

## Kaamatan: hinava (raw fish cured in lime), rice wine in jars and bamboo cups, rice wrapped in leaves. About 1.2 x 0.9.
static func feast_kaamatan(b: MB) -> void:
	ModelsBorneo._mat(b, 0, 0.004, 0, 1.2, 0.9, Color(0.8, 0.6, 0.32), BLACK)
	b.box(0.98, 0.008, 0.3, 0, 0.02, 0.0, BLACK, MB.COTTON)
	for s: float in [-1.0, 1.0]:
		b.box(0.98, 0.0085, 0.022, 0, 0.022, s * 0.12, GOLD, MB.SILK)
		b.box(0.98, 0.0085, 0.012, 0, 0.0225, s * 0.095, RED, MB.SILK)
	var y := 0.034
	# hinava in a wooden bowl, dressed with lime, chilli and shallot
	b.lathe(PackedVector2Array([Vector2(0.06, 0), Vector2(0.12, 0.03), Vector2(0.135, 0.055)]), 0, y, 0, Color(0.5, 0.32, 0.18), MB.WOOD, 12)
	b.sph(0.115, 0, y + 0.045, 0, Color(0.97, 0.86, 0.78), MB.EARTH, Vector3(1, 0.32, 1), 10, 4, 0.12, 5)
	for k in 9:
		var a := k * 2.4
		var r := 0.03 + 0.008 * k
		b.box(0.03, 0.007, 0.012, cos(a) * r, y + 0.083 - r * 0.2, sin(a) * r, [RED, Color(0.45, 0.72, 0.25), Color(0.72, 0.3, 0.5)][k % 3], MB.PEEL, Vector3(0, a, 0.2))
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		b.cyl(0.022, 0.022, 0.008, cos(a) * 0.105, y + 0.054, sin(a) * 0.105, Color(0.62, 0.8, 0.25), MB.PEEL, 7, Vector3(sin(a) * 0.5, 0, -cos(a) * 0.5))
	# rice wine: jar with drinking straws, bamboo cups
	ModelsBorneo._tajau(b, -0.4, 0.014, -0.17, 0.95, ModelsBorneo.EARTHJ, 1)
	ModelsBorneo._tajau(b, 0.43, 0.014, -0.2, 0.8, Color(0.3, 0.2, 0.14), 0)
	for k in 3:
		_bar(b, Vector3(0.43, 0.16, -0.2), Vector3(0.43 + 0.07 * cos(k * 2.0), 0.36, -0.2 + 0.07 * sin(k * 2.0)), 0.006, BAMBOO, MB.BAMBOO, 4)
	for q: Vector2 in [Vector2(-0.28, -0.3), Vector2(-0.18, -0.24), Vector2(0.26, -0.28), Vector2(-0.44, 0.2), Vector2(0.45, 0.2)]:
		b.cyl(0.024, 0.026, 0.066, q.x, 0.014, q.y, GREENB.lightened(0.15), MB.BAMBOO, 7)
		b.cyl(0.027, 0.027, 0.008, q.x, 0.03, q.y, GREENB.darkened(0.25), MB.BAMBOO, 7)
		_disc(b, q.x, 0.081, q.y, 0.018, CREAM, MB.COL, 6)
	# linopot: rice parcels in leaves, one opened
	for k in 5:
		var p := Vector3(0.27 + (k % 3) * 0.062 - (0.03 if k > 2 else 0.0), y + (0.0 if k < 3 else 0.034), 0.0 + 0.03 * (k % 2))
		b.box(0.058, 0.034, 0.086, p.x, p.y, p.z, LEAFC.lightened(0.1 * (k % 3)), MB.PANDAN, Vector3(0, 0.25 * (k % 3 - 1), 0), 0.35)
		b.box(0.06, 0.036, 0.008, p.x, p.y, p.z, CREAM, MB.ROPE, Vector3(0, 0.25 * (k % 3 - 1), 0))
	_leaf_plate(b, -0.3, y, 0.03, 0.26, 0.16, PI * 0.5)
	b.sph(0.055, -0.3, y + 0.012, 0.03, Color(0.86, 0.72, 0.5), MB.PEEL, Vector3(1.3, 0.6, 0.9), 8, 4, 0.12, 9)
	# new rice standing in a basket, fruit
	Props.basket(b, 0.0, 0.014, -0.32, Color(0.92, 0.74, 0.32))
	for k in 4:
		b.tube(_v([Vector3(0.17 + k * 0.022, 0.03, 0.3), Vector3(0.19 + k * 0.022, 0.05, 0.34), Vector3(0.18 + k * 0.022, 0.035, 0.38)]), 0.013, YELLOW, MB.PEEL, 4, 0.007)
	for k in 5:
		b.sph(0.027, -0.2 + 0.045 * (k % 3), 0.036 + (0.04 if k > 2 else 0.0), 0.31 + 0.03 * (k % 2), Color(0.78, 0.16, 0.14), MB.PEEL, Vector3.ONE, 6, 4, 0.25, k)
	_dish(b, 0.0, 0.014, 0.33, 0.07, CLAY, MB.CLAY)
	b.sph(0.05, 0.0, 0.028, 0.33, Color(0.55, 0.3, 0.12), MB.PEEL, Vector3(1, 0.5, 1), 7, 4, 0.4, 4)

## Gawai: pansoh (chicken roasted in bamboo), glutinous rice, rice wine and woven plates on a pua kumbu. About 1.2 x 0.9.
static func feast_gawai(b: MB) -> void:
	ModelsBorneo._mat(b, 0, 0.004, 0, 1.2, 0.9, Color(0.8, 0.6, 0.32), ModelsBorneo.DEEP)
	b.box(1.0, 0.008, 0.36, 0, 0.02, 0.02, ModelsBorneo.DEEP, MB.STRIPE)
	for k in 6:   # pua figures
		var x := -0.42 + k * 0.168
		Models._w_poly(b, _v([Vector3(x - 0.06, 0.03, 0.02), Vector3(x, 0.03, -0.12), Vector3(x + 0.06, 0.03, 0.02), Vector3(x, 0.03, 0.16)]), CREAM, MB.COTTON, Vector3.UP)
		Models._w_poly(b, _v([Vector3(x - 0.042, 0.032, 0.02), Vector3(x, 0.032, -0.08), Vector3(x + 0.042, 0.032, 0.02), Vector3(x, 0.032, 0.12)]), ModelsBorneo.DEEP.darkened(0.2), MB.COTTON, Vector3.UP)
	var y := 0.032
	# a stand of bamboo tubes stoppered with leaves over glowing charcoal
	b.cyl(0.13, 0.14, 0.012, -0.36, 0.012, -0.2, Color(0.2, 0.17, 0.16), MB.EARTH, 9)
	for k in 5:
		b.sph(0.024, -0.45 + k * 0.045, 0.03, -0.2 + 0.03 * (k % 2), Color(0.95, 0.26, 0.05) if k % 2 else Color(0.2, 0.16, 0.15), MB.FIRE if k % 2 else MB.WOOD, Vector3(1.2, 0.7, 1), 5, 3, 0.3, k)
	b.smoke(-0.38, 0.05, -0.2, Smoke.HEARTH, 0.36, 0.7)
	for s: float in [-1.0, 1.0]:
		_bar(b, Vector3(-0.36 + s * 0.15, 0.01, -0.29), Vector3(-0.36 + s * 0.15, 0.21, -0.29), 0.012, TIMBER)
	_bar(b, Vector3(-0.54, 0.2, -0.29), Vector3(-0.18, 0.2, -0.29), 0.012, TIMBER)
	for k in 4:
		var p := Vector3(-0.465 + k * 0.07, 0.035, -0.15)
		var t := p + Vector3(0, 0.25, -0.19)
		_bar(b, p, t, 0.027, GREENB.darkened(0.08 * (k % 2)), MB.BAMBOO, 7)
		_bar(b, p, p.lerp(t, 0.22), 0.031, Color(0.3, 0.26, 0.17), MB.BAMBOO, 7)
		for q in 3:
			_blade(b, t, Vector3((q - 1) * 0.045, 0.055, -0.02), Vector3(0.8, 0, -0.6), 0.02, LEAFC.lightened(0.1 * q), Vector3(1, 1, 1))
	# one tube split open: chicken in tapioca leaves
	_bar(b, Vector3(-0.12, y + 0.022, 0.14), Vector3(0.18, y + 0.022, 0.16), 0.032, GREENB, MB.BAMBOO, 7)
	b.sph(0.03, 0.03, y + 0.043, 0.15, Color(0.8, 0.5, 0.2), MB.PEEL, Vector3(4.0, 0.55, 0.85), 8, 4, 0.35, 6)
	# glutinous rice on woven plates
	for q: Array in [[-0.17, 0.0, CREAM], [0.12, -0.05, Color(0.35, 0.18, 0.3)], [0.36, 0.08, Color(0.95, 0.72, 0.25)]]:
		b.lathe(PackedVector2Array([Vector2(0.06, 0), Vector2(0.092, 0.014), Vector2(0.096, 0.022)]), q[0], y, q[1], Color(0.84, 0.66, 0.38), MB.WEAVE, 10)
		b.sph(0.064, q[0], y + 0.016, q[1], q[2], MB.PEEL, Vector3(1, 0.7, 1), 8, 4, 0.14, 2)
	ModelsBorneo._tajau(b, 0.4, 0.014, -0.24, 1.08, ModelsBorneo.EARTHJ, 1, true)
	b.cyl(0.03, 0.02, 0.026, 0.24, 0.014, -0.26, Color(0.45, 0.3, 0.18), MB.WOOD, 7)   # ladle bowl
	_bar(b, Vector3(0.24, 0.035, -0.26), Vector3(0.12, 0.06, -0.33), 0.007, TIMBER)
	for q: Vector2 in [Vector2(-0.38, 0.06), Vector2(0.24, 0.3), Vector2(-0.05, -0.27), Vector2(-0.3, 0.3)]:
		b.cyl(0.024, 0.026, 0.06, q.x, 0.016, q.y, BAMBOO, MB.BAMBOO, 7)
		_disc(b, q.x, 0.078, q.y, 0.018, CREAM, MB.COL, 6)
	_disc(b, 0.0, 0.026, 0.33, 0.07, LEAFC, MB.LEAF, 8)
	for k in 5:   # layered cake, cut in striped slices
		for q in 3:
			b.box(0.018, 0.014, 0.05, -0.044 + k * 0.022, 0.028 + q * 0.014, 0.33, [RED, YELLOW, Color(0.3, 0.6, 0.25)][(k + q) % 3], MB.WOOD)

# ---------- ceremony ----------

## Peacock tail feather growing from p along d in the plane z.
static func _feather(b: MB, p: Vector3, d: Vector3, ln: float) -> void:
	var u := d.normalized()
	var side := Vector3(-u.y, u.x, 0)
	Models._w_poly(b, _v([p, p + u * ln * 0.55 + side * 0.026, p + u * ln * 0.86 + side * 0.04, p + u * ln, p + u * ln * 0.86 - side * 0.04, p + u * ln * 0.55 - side * 0.026]), Color(0.1, 0.52, 0.34), MB.LEAF, Vector3(0, 0, 1))
	var e := p + u * ln * 0.8
	for q: Array in [[0.03, Color(0.86, 0.68, 0.2), 0.004], [0.02, Color(0.08, 0.6, 0.72), 0.008], [0.011, Color(0.1, 0.12, 0.45), 0.012]]:
		Models._w_disc(b, e + Vector3(0, 0, q[2]), Vector3(0, 0, 1), q[0], q[1], MB.FEATHER, 6)
	Models._w_disc(b, e - Vector3(0, 0, 0.004), Vector3(0, 0, -1), 0.028, Color(0.86, 0.68, 0.2), MB.FEATHER, 6)

## Kavadi: the arch of flowers, feathers and bells that a Thaipusam bearer carries. Carried item:
## the origin rests on the shoulders behind the neck, the arch stands across the bearer (x) and faces +z.
static func kavadi(b: MB) -> void:
	var r := 0.225
	var cy := 0.075
	# yoke round the neck, padded with yellow cloth
	for s: float in [-1.0, 1.0]:
		_bar(b, Vector3(s * 0.085, 0.006, 0.09), Vector3(s * 0.085, 0.006, -0.09), 0.014, YELLOW, MB.SONGKET, 6)
	_bar(b, Vector3(-r - 0.03, 0.012, -0.075), Vector3(r + 0.03, 0.012, -0.075), 0.011, Color(0.6, 0.22, 0.12), MB.WOOD, 5)
	for s: float in [-1.0, 1.0]:   # open in front, so that the bearer's face is free
		_bar(b, Vector3(s * 0.08, 0.012, 0.075), Vector3(s * (r + 0.03), 0.012, 0.075), 0.011, Color(0.6, 0.22, 0.12), MB.WOOD, 5)
	# twin arches with a cloth roof between them
	var rows := []
	for q: float in [-0.075, 0.075]:
		var row := PackedVector3Array()
		for k in 11:
			var a := PI * k / 10.0
			row.append(Vector3(cos(a) * r, cy + sin(a) * r * 1.12, q))
		rows.append(row)
		b.tube(row, 0.013, GOLD, MB.GOLD, 5)
		for s: float in [-1.0, 1.0]:
			_bar(b, Vector3(s * r, 0.012, q), Vector3(s * r, cy, q), 0.013, GOLD, MB.GOLD, 5)
	Models._w_skin(b, rows, [YELLOW], MB.SONGKET, Vector3(0, cy, -1), Vector3(0, cy, 1))
	# fan of peacock feathers behind the front arch
	for k in 13:
		var a := PI * (k + 0.5) / 13.0
		var u := Vector3(cos(a), sin(a) * 1.05, 0)
		_feather(b, Vector3(u.x * r, cy + u.y * r * 1.06, 0.035 if k % 2 else -0.03), u, 0.17 + 0.03 * sin(a))
	# marigolds and jasmine along the front arch
	for k in 15:
		var a := PI * k / 14.0
		b.sph(0.024 if k % 3 else 0.028, cos(a) * r, cy + sin(a) * r * 1.12, 0.09, [MARIGOLD, YELLOW, Color(0.92, 0.16, 0.2)][k % 3], MB.FEATHER, Vector3.ONE, 5, 3, 0.2, k)
	b.sway = 0.2
	for s: float in [-1.0, 1.0]:
		_garland(b, _v([Vector3(s * r, cy, 0.095), Vector3(s * (r + 0.004), cy - 0.05, 0.1), Vector3(s * r, cy - 0.1, 0.1), Vector3(s * r, cy - 0.14, 0.1)]), 0.017, WHITE, MARIGOLD, 5)
	b.sway = 0.0
	# small brass bells inside the arch, milk pots at both ends
	for k in 5:
		var a := PI * (k + 1.0) / 6.0
		var p := Vector3(cos(a) * r * 0.9, cy + sin(a) * r * 0.98, 0.085)
		b.cyl(0.005, 0.015, 0.024, p.x, p.y - 0.034, p.z, BRASS, MB.GOLD, 6)
	for s: float in [-1.0, 1.0]:
		b.lathe(PackedVector2Array([Vector2(0.018, 0), Vector2(0.034, 0.024), Vector2(0.02, 0.05), Vector2(0.027, 0.06)]), s * (r + 0.045), 0.016, 0.0, BRASS, MB.GOLD, 7)
		_disc(b, s * (r + 0.045), 0.078, 0.0, 0.022, WHITE, MB.COL, 6)
	# plain spear-leaf emblem at the crown
	var top := cy + r * 1.12
	b.cyl(0.012, 0.03, 0.03, 0, top + 0.01, 0.05, GOLD, MB.GOLD, 7)
	_bar(b, Vector3(0, top + 0.03, 0.05), Vector3(0, top + 0.1, 0.05), 0.008, GOLD, MB.GOLD, 5)
	b.extrude(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0.035), Vector2(0.034, 0.055), Vector2(0.0, 0.13), Vector2(-0.034, 0.055), Vector2(-0.03, 0.035)]), 0.012, 0, top + 0.09, 0.05, GOLD, MB.GOLD)
	b.sph(0.012, 0, top + 0.145, 0.06, Color(0.85, 0.1, 0.12), MB.GLAZE, Vector3.ONE, 6, 4)

## Brass milk pot carried on the head; origin at its base.
static func paal_kudam(b: MB) -> void:
	b.torus(0.045, 0.012, 0, 0.008, 0, YELLOW, MB.SONGKET, 9, 4)
	b.lathe(PackedVector2Array([Vector2(0.034, 0.008), Vector2(0.072, 0.045), Vector2(0.074, 0.07), Vector2(0.036, 0.108), Vector2(0.05, 0.122)]), 0, 0, 0, BRASS, MB.GOLD, 11)
	b.lathe(PackedVector2Array([Vector2(0.062, 0.106), Vector2(0.05, 0.126), Vector2(0.0, 0.142)]), 0, 0, 0, YELLOW, MB.SONGKET, 9)
	for k in 9:
		var a := TAU * k / 9.0
		b.sph(0.013, cos(a) * 0.049, 0.103, sin(a) * 0.049, MARIGOLD if k % 2 else WHITE, MB.FEATHER, Vector3.ONE, 5, 3)
	for k in 4:
		var a := TAU * k / 4.0 + 0.5
		_blade(b, Vector3(cos(a) * 0.01, 0.13, sin(a) * 0.01), Vector3(cos(a) * 0.045, 0.05, sin(a) * 0.045), Vector3(-sin(a), 0, cos(a)), 0.014, LEAFC, Vector3(cos(a), 0.5, sin(a)))

## Fire-walking pit: a long bed of embers edged with stones and flower garlands, a milk trough at the far end.
## 0.75 x 2.75 overall, ember bed 0.6 x 2.0; walkers go from +z to the trough at -z.
static func fire_pit(b: MB) -> void:
	ModelsBorneo._ground(b, -0.42, -1.42, 0.42, 1.32, Color(0.5, 0.4, 0.3))
	b.quad(0.58, 2.02, 0, 0.03, 0.12, Color(0.34, 0.04, 0.01), MB.FIRE)
	for k in 40:   # lumps of charcoal, most of them glowing
		var x := (_h(k, 1) - 0.5) * 0.52
		var z := 0.12 + (_h(k, 2) - 0.5) * 1.92
		var hot := k % 2 == 0
		var c := Color(0.95, 0.2 + 0.24 * _h(k, 3), 0.03) if hot else Color(0.16, 0.12, 0.12)
		b.sph(0.034 + 0.022 * _h(k, 4), x, 0.034, z, c * (0.75 if hot else 1.0), MB.FIRE if hot else MB.EARTH, Vector3(1.3, 0.6, 1.0), 4, 3, 0.5, k)
	for k in 5:   # low tongues of flame
		_flame(b, (_h(k, 7) - 0.5) * 0.46, 0.04, 0.12 + (k - 2) * 0.4, 1.5)
	for z: float in [-0.4, 0.6]:
		b.smoke(0.05, 0.05, z, Smoke.HEARTH, 0.6, 0.45)   # (thin: it has burnt down to embers)
	for k in 24:   # stone kerb
		var t := (k % 12 + 0.5) / 12.0
		var s := -1.0 if k < 12 else 1.0
		b.cyl(0.05, 0.078, 0.075 + 0.03 * _h(k, 5), s * (0.345 + 0.015 * _h(k, 6)), 0.0, 0.12 + (t - 0.5) * 2.1, Color(0.62, 0.6, 0.57).darkened(0.2 * _h(k, 8)), MB.DRESSED, 5, Vector3(0, k, 0))
	# garlands swung between turmeric-yellow posts
	for s: float in [-1.0, 1.0]:
		for k in 4:
			var z := -0.9 + k * 0.68
			b.cyl(0.014, 0.018, 0.27, s * 0.42, 0, z, YELLOW, MB.WOOD, 4)
			b.sph(0.024, s * 0.42, 0.28, z, Color(0.92, 0.16, 0.2), MB.PEEL, Vector3.ONE, 5, 2)
			if k < 3:
				_garland(b, _swag(Vector3(s * 0.42, 0.25, z), Vector3(s * 0.42, 0.25, z + 0.68), 0.09, 4), 0.022, MARIGOLD, YELLOW if k % 2 else WHITE, 4)
	# trough of milk to cool the feet
	b.box(0.62, 0.075, 0.3, 0, 0.0, -1.16, Color(0.6, 0.45, 0.32), MB.WOOD)
	b.box(0.54, 0.004, 0.22, 0, 0.076, -1.16, Color(0.98, 0.97, 0.93), MB.COTTON)
	for k in 6:
		_disc(b, -0.2 + 0.08 * k, 0.083, -1.16 + 0.06 * sin(k * 2.0), 0.02, MARIGOLD if k % 2 else Color(0.95, 0.3, 0.4), MB.COL, 5)
	for s: float in [-1.0, 1.0]:   # banana stalks as a gateway at the start
		_bar(b, Vector3(s * 0.4, 0, 1.24), Vector3(s * 0.4, 0.6, 1.24), 0.032, Color(0.6, 0.7, 0.34), MB.PEEL, 6, 0.02)
		for k in 4:
			b.frond(0.36, 0.12, 0.8, s * 0.4, 0.58, 1.24, TAU * k / 4.0 + 0.4, 0.95, LEAFC, PALM, true, 0.3)
	b.sway = 0.15
	_garland(b, _swag(Vector3(-0.4, 0.58, 1.24), Vector3(0.4, 0.58, 1.24), 0.08, 8), 0.022, MARIGOLD, YELLOW, 5)
	b.sway = 0.0

## Leather shadow puppet in the current frame (facing +z), feet at y = 0, about h tall: lean body, long jointed arms,
## curling headdress. k varies the figure; sgn is the way it looks.
static func _puppet(b: MB, x: float, y: float, z: float, h: float, sgn: float, k: int) -> void:
	var old := Models._h_in(b, x, y, z)
	var c := BLACK
	var f := func(q: Vector2) -> Vector3: return Vector3(q.x * h * sgn, q.y * h, 0)
	var body := [Vector2(-0.07, 0.62), Vector2(0.09, 0.6), Vector2(0.05, 0.42), Vector2(-0.05, 0.42)]
	var skirt := [Vector2(-0.05, 0.43), Vector2(0.05, 0.43), Vector2(0.19, 0.08), Vector2(0.02, 0.02), Vector2(-0.16, 0.06)]
	var head := [Vector2(-0.05, 0.68), Vector2(0.03, 0.66), Vector2(0.15, 0.71), Vector2(0.04, 0.78), Vector2(-0.05, 0.77)]
	for poly: Array in [body, skirt, head]:
		var pts := PackedVector3Array()
		for q: Vector2 in poly:
			pts.append(f.call(q))
		Models._w_poly(b, pts, c, MB.LEATHER, Vector3(0, 0, 1))
	var ribs := [
		[[Vector2(0.0, 0.6), Vector2(-0.01, 0.68)], 0.05, 0.05],                                              # neck
		[[Vector2(-0.03, 0.76), Vector2(-0.12, 0.84), Vector2(-0.1, 0.95), Vector2(-0.01, 0.97), Vector2(0.01, 0.9)], 0.07, 0.025],   # headdress
		[[Vector2(0.07, 0.59), Vector2(0.2, 0.46), Vector2(0.34 + 0.04 * (k % 2), 0.6 + 0.1 * (k % 3))], 0.045, 0.02],   # front arm
		[[Vector2(-0.06, 0.6), Vector2(-0.2, 0.44), Vector2(-0.12 - 0.12 * (k % 2), 0.28)], 0.045, 0.02],       # back arm
		[[Vector2(0.14, 0.08), Vector2(0.17, 0.0), Vector2(0.27, 0.01)], 0.05, 0.02],
		[[Vector2(-0.1, 0.07), Vector2(-0.12, 0.0), Vector2(-0.02, -0.01)], 0.05, 0.02],
		[[Vector2(-0.13, 0.3), Vector2(-0.24, 0.36), Vector2(-0.27, 0.48)], 0.05, 0.01],                         # sash
	]
	for r: Array in ribs:
		var p := PackedVector2Array()
		for q: Vector2 in r[0]:
			p.append(Vector2(q.x * h * sgn, q.y * h))
		ModelsBorneo._rib(b, p, float(r[1]) * h, float(r[2]) * h, 0.0015, c)
	# pierced work lets the lamplight through
	for q: Vector2 in [Vector2(0.01, 0.52), Vector2(0.02, 0.33), Vector2(0.03, 0.2), Vector2(-0.05, 0.13), Vector2(0.1, 0.12)]:
		ModelsBorneo._dia(b, q.x * h * sgn, q.y * h, 0.004, 0.035 * h, 0.05 * h, Color(0.58, 0.28, 0.09), MB.GLOW)
	b.base = old

## Wayang kulit: a raised bamboo booth, a white screen lit from behind and the shadows of the epics. 1.7 x 1.25.
static func wayang(b: MB) -> void:
	var fl := 0.3    # floor
	var zf := 0.3    # plane of the screen
	# floor on posts, front skirt of woven bamboo
	b.box(1.5, 0.04, 0.95, 0, fl - 0.04, -0.15, Models.WL, MB.WOOD)
	b.box(1.44, fl - 0.06, 0.86, 0, 0.0, -0.15, Color(0.7, 0.54, 0.32), MB.WEAVE)
	for x: float in [-0.72, -0.24, 0.24, 0.72]:
		b.cyl(0.018, 0.02, fl, x, 0, zf + 0.02, TIMBER, MB.WOOD, 5)
	for x: float in [-0.72, 0.72]:
		b.cyl(0.024, 0.026, 1.12, x, 0, zf, BAMBOO, MB.BAMBOO, 6)
		b.cyl(0.024, 0.026, 1.14, x, 0, -0.58, BAMBOO, MB.BAMBOO, 6)
	# side walls, low enough to show the puppeteer's lamp
	b.box(0.02, 0.5, 0.84, 0.72, fl, -0.14, Color(0.82, 0.66, 0.4), MB.WEAVE)
	b.box(0.02, 0.5, 0.84, -0.72, fl, -0.14, Color(0.82, 0.66, 0.4), MB.WEAVE)
	b.box(1.44, 0.62, 0.02, 0, fl, -0.58, Color(0.82, 0.66, 0.4), MB.WEAVE)
	# the screen: glowing cloth, brighter where the lamp hangs behind it
	var sw := 1.24
	var sh := 0.6
	var sy := fl + 0.13
	Models._h_card(b, sw, sh, 0, sy, zf, Color(0.52, 0.22, 0.06), MB.GLOW, 0.0)
	var glow := PackedVector3Array()
	for r: Array in [[0.3, Color(0.6, 0.29, 0.09)], [0.2, Color(0.66, 0.36, 0.13)], [0.11, Color(0.72, 0.44, 0.19)]]:
		glow.clear()
		for k in 14:
			var a := TAU * k / 14.0
			glow.append(Vector3(cos(a) * float(r[0]) * 1.25, sy + sh * 0.56 + sin(a) * float(r[0]) * 0.86, zf + 0.004 * (4.0 - float(r[0]) * 10.0)))
		Models._w_poly(b, glow, r[1], MB.GLOW, Vector3(0, 0, 1))
	b.box(sw + 0.06, 0.05, 0.03, 0, sy - 0.05, zf + 0.01, RED.darkened(0.3), MB.WOOD)
	b.box(sw + 0.02, 0.04, 0.03, 0, sy + sh, zf + 0.01, RED.darkened(0.3), MB.WOOD)
	for s: float in [-1.0, 1.0]:
		b.box(0.045, sh + 0.06, 0.03, s * (sw * 0.5 + 0.01), sy - 0.03, zf + 0.01, RED.darkened(0.3), MB.WOOD)
		b.box(0.05, 0.05, 0.034, s * (sw * 0.5 + 0.01), sy + sh, zf + 0.012, GOLD, MB.GOLD)
	Models._h_card(b, sw, 0.05, 0, sy + sh - 0.05, zf + 0.022, Color(0.12, 0.38, 0.32), MB.SONGKET)
	# shadows: the tree of life between two companies of heroes
	var zs := zf + 0.02
	var leaf := PackedVector3Array()
	for q: Vector2 in [Vector2(-0.05, 0.0), Vector2(0.05, 0.0), Vector2(0.1, 0.11), Vector2(0.085, 0.22), Vector2(0.03, 0.36), Vector2(0.0, 0.46), Vector2(-0.03, 0.36), Vector2(-0.085, 0.22), Vector2(-0.1, 0.11)]:
		leaf.append(Vector3(q.x, sy + 0.03 + q.y, zs))
	Models._w_poly(b, leaf, BLACK, MB.LEATHER, Vector3(0, 0, 1))
	var lit := Color(0.6, 0.3, 0.1)
	ModelsBorneo._rib(b, PackedVector2Array([Vector2(0, sy + 0.06), Vector2(0, sy + 0.4)]), 0.014, 0.004, zs + 0.004, lit, 1.0, MB.GLOW)
	for k in 4:
		for s: float in [-1.0, 1.0]:
			var y0 := sy + 0.12 + k * 0.062
			var e := 0.072 - 0.013 * k
			ModelsBorneo._rib(b, PackedVector2Array([Vector2(0, y0), Vector2(s * e * 0.7, y0 + 0.016), Vector2(s * e, y0 + 0.05)]), 0.011, 0.005, zs + 0.004, lit, 1.0, MB.GLOW)
	_puppet(b, -0.22, sy + 0.05, zs, 0.38, 1.0, 0)
	_puppet(b, -0.46, sy + 0.03, zs, 0.4, 1.0, 1)
	_puppet(b, 0.23, sy + 0.04, zs, 0.4, -1.0, 2)
	_puppet(b, 0.47, sy + 0.06, zs, 0.34, -1.0, 3)
	# attap roof, kept short so that the screen is always seen
	b.roof(1.66, 0.34, 0.98, 0, 1.13, -0.2, Color(0.66, 0.52, 0.31), false, 0.3, 0.1, 0.04, 0.045, MB.THATCH, true, Color(0.55, 0.4, 0.26), 0.12)
	for s: float in [-1.0, 1.0]:
		Models._finial(b, s * 0.8, 1.55, -0.2)
		_lantern(b, s * 0.79, 1.12, zf + 0.06, 0.72, LANTERN, 6)
	# banana trunk on the ledge with puppets waiting their turn
	_bar(b, Vector3(-0.66, fl + 0.045, zf + 0.085), Vector3(0.3, fl + 0.045, zf + 0.085), 0.034, Color(0.62, 0.72, 0.36), MB.PEEL, 7)
	b.box(1.5, 0.03, 0.16, 0, fl - 0.03, zf + 0.09, Models.WL, MB.WOOD)
	for k in 4:
		var x := -0.56 + k * 0.1
		_bar(b, Vector3(x, fl + 0.06, zf + 0.09), Vector3(x + 0.01, fl + 0.2, zf + 0.09), 0.005, BAMBOO, MB.BAMBOO, 3)
		Models._w_poly(b, _v([Vector3(x - 0.02, fl + 0.12, zf + 0.092), Vector3(x + 0.03, fl + 0.12, zf + 0.092), Vector3(x + 0.022, fl + 0.21, zf + 0.092), Vector3(x + 0.035, fl + 0.25, zf + 0.092), Vector3(x - 0.012, fl + 0.24, zf + 0.092)]), [Color(0.72, 0.2, 0.12), Color(0.86, 0.62, 0.2), Color(0.2, 0.4, 0.34), Color(0.5, 0.2, 0.3)][k], MB.LEAF, Vector3(0, 0, 1))
	# the players' instruments: gongs on a frame, kettle gongs, a barrel drum
	var old := Models._h_in(b, 0.56, 0, 0.62, 0.12)
	Models._w_gong(b, 0.1, 0.0, 0.1)
	b.base = old
	b.box(0.44, 0.05, 0.13, -0.02, 0.0, 0.62, RED.darkened(0.3), MB.CARVE)
	for k in 4:
		b.lathe(PackedVector2Array([Vector2(0.044, 0), Vector2(0.05, 0.02), Vector2(0.034, 0.036), Vector2(0.013, 0.038), Vector2(0.008, 0.052)]), -0.17 + k * 0.1, 0.05, 0.62, BRASS, MB.GOLD, 8)
	b.lathe(PackedVector2Array([Vector2(0.055, -0.15), Vector2(0.082, 0.0), Vector2(0.066, 0.15)]), -0.5, 0.11, 0.62, Color(0.55, 0.26, 0.14), MB.WOOD, 9, Vector3(0, 0, PI * 0.5))
	for s: float in [-1.0, 1.0]:
		Models._w_disc(b, Vector3(-0.5 - s * 0.153, 0.11, 0.62), Vector3(-s, 0, 0), 0.056 if s < 0.0 else 0.064, CREAM, MB.LEATHER, 9)
		b.box(0.03, 0.07, 0.16, -0.5 + s * 0.08, 0, 0.62, DARK, MB.WOOD)

## Tower of flowers in a gilt vase.
static func _flower_tower(b: MB, x: float, y: float, z: float, h: float, pal: Array) -> void:
	b.lathe(PackedVector2Array([Vector2(0.045, 0), Vector2(0.025, 0.03), Vector2(0.05, 0.08)]), x, y, z, GOLD, MB.GOLD, 8)
	for r in 3:
		var n := 5 - r
		var rr := 0.085 * (1.0 - r * 0.27)
		for k in n:
			var a := TAU * k / n + r * 0.5
			b.sph(0.04 - 0.005 * r, x + cos(a) * rr, y + 0.1 + (h - 0.12) * r / 2.3, z + sin(a) * rr, pal[(k + r) % pal.size()], MB.FEATHER, Vector3.ONE, 5, 3, 0.2, k)
	b.cyl(0.02, 0.07, h - 0.1, x, y + 0.08, z, LEAFC, MB.TURF, 6)

## Wedding dais (pelamin) for the bersanding: stepped platform, songket backdrop, two seats, flower towers. 1.7 x 1.2.
static func pelamin(b: MB) -> void:
	b.box(1.64, 0.07, 1.1, 0, 0, 0.0, Color(0.5, 0.1, 0.14), MB.COTTON)
	b.box(1.66, 0.018, 1.12, 0, 0.044, 0.0, GOLD, MB.GOLD)
	b.box(1.4, 0.075, 0.76, 0, 0.07, -0.14, Color(0.58, 0.12, 0.16), MB.CARVE)
	b.box(1.42, 0.016, 0.78, 0, 0.12, -0.14, GOLD, MB.GOLD)
	b.box(1.36, 0.006, 0.72, 0, 0.145, -0.14, Color(0.72, 0.12, 0.16), MB.PANDAN)
	b.box(0.34, 0.008, 1.08, 0, 0.07, 0.024, Color(0.72, 0.12, 0.16), MB.SONGKET)
	b.box(0.34, 0.036, 0.13, 0, 0.074, 0.3, Color(0.72, 0.12, 0.16), MB.SONGKET)
	var y := 0.152
	# backdrop with gilt posts, crest and drawn curtains
	b.box(1.2, 0.92, 0.025, 0, y, -0.48, Color(0.62, 0.1, 0.18), MB.SONGKET)
	for s: float in [-1.0, 1.0]:
		b.cyl(0.024, 0.028, 1.0, s * 0.63, y, -0.46, GOLD, MB.GOLD, 7)
		Models._w_bud(b, s * 0.63, y + 1.0, -0.46, 0.85)
		b.sway = 0.08
		var rows := []
		for k in 5:
			var t := k / 4.0
			var x0 := s * (0.6 - 0.02 * sin(t * 9.0))
			var x1 := s * (0.6 - lerpf(0.42, 0.1, pow(t, 0.6)) - (0.1 * maxf(0.0, t - 0.7)))
			rows.append(_v([Vector3(x0, y + 0.92 - t * 0.86, -0.455), Vector3(lerpf(x0, x1, 0.33), y + 0.92 - t * 0.86, -0.42), Vector3(lerpf(x0, x1, 0.66), y + 0.92 - t * 0.86, -0.445), Vector3(x1, y + 0.92 - t * 0.86, -0.415)]))
		Models._w_skin(b, rows, [YELLOW], MB.SONGKET, Vector3(s * 0.5, 0, -1.4), Vector3(s * 0.5, 2, -1.4))
		b.sway = 0.0
		b.torus(0.05, 0.012, s * 0.55, y + 0.32, -0.42, GOLD, MB.GOLD, 8, 4)
	b.extrude(PackedVector2Array([Vector2(-0.66, 0), Vector2(0.66, 0), Vector2(0.5, 0.09), Vector2(0.2, 0.13), Vector2(0, 0.25), Vector2(-0.2, 0.13), Vector2(-0.5, 0.09)]), 0.03, 0, y + 0.9, -0.46, GOLD, MB.CARVE)
	for k in 5:
		b.sph(0.03, (k - 2) * 0.1, y + 0.93 + 0.02 * (2 - absi(k - 2)), -0.435, [Color(1.0, 0.94, 0.9), Color(0.98, 0.5, 0.6)][k % 2], MB.FEATHER, Vector3.ONE, 5, 2)
	# a pair of seats
	for s: float in [-1.0, 1.0]:
		var x := s * 0.19
		b.box(0.3, 0.07, 0.24, x, y, -0.24, GOLD, MB.CARVE)
		b.box(0.27, 0.035, 0.22, x, y + 0.07, -0.235, Color(0.14, 0.42, 0.34) if s < 0.0 else Color(0.7, 0.16, 0.3), MB.SONGKET)
		b.extrude(PackedVector2Array([Vector2(-0.14, 0), Vector2(0.14, 0), Vector2(0.145, 0.24), Vector2(0.07, 0.33), Vector2(0, 0.38), Vector2(-0.07, 0.33), Vector2(-0.145, 0.24)]), 0.03, x, y + 0.02, -0.37, GOLD, MB.GOLD)
		b.box(0.2, 0.22, 0.02, x, y + 0.11, -0.35, Color(0.14, 0.42, 0.34) if s < 0.0 else Color(0.7, 0.16, 0.3), MB.SONGKET)
		_cushion(b, x, y + 0.1, -0.23, 0.18, 0.05, YELLOW)
		_flower_tower(b, s * 0.5, y, -0.2, 0.42, [Color(1.0, 0.95, 0.92), Color(0.98, 0.52, 0.62), Color(1.0, 0.8, 0.3)])
		_manggar(b, s * 0.8, -0.1, 0.92, [YELLOW, RED][int(s > 0.0)], Color(0.98, 0.5, 0.65), 11, 0.3)   # stand: beside the couple, not between them and the camera
		# bunga telur: gilt trees of wrapped eggs and paper flowers
		var q := Vector3(s * 0.5, 0.075, 0.38)
		b.cyl(0.045, 0.06, 0.05, q.x, q.y, q.z, GOLD, MB.GOLD, 8)
		for k in 7:
			var a := TAU * k / 7.0
			var p := q + (Vector3(cos(a) * 0.09, 0.15, sin(a) * 0.09) if k < 6 else Vector3(0, 0.22, 0))
			_bar(b, q + Vector3(0, 0.04, 0), p, 0.004, GOLD, MB.GOLD, 3)
			b.sph(0.02, p.x, p.y, p.z, [Color(0.98, 0.45, 0.55), WHITE, YELLOW][k % 3], MB.PEEL, Vector3(1, 1.3, 1), 5, 2)
	_stake_lamp(b, -0.74, -0.42, 0.62)
	_stake_lamp(b, 0.74, -0.42, 0.62)

## Funeral litter: a covered bier on two carrying poles, draped in undyed cloth, with a wreath of white flowers.
## Carried by four: the origin is at the centre, level with the poles (the bearers' shoulders). 1.5 long (z), 0.5 wide.
static func bier(b: MB) -> void:
	for s: float in [-1.0, 1.0]:
		_bar(b, Vector3(s * 0.17, 0, -0.75), Vector3(s * 0.17, 0, 0.75), 0.017, TIMBER, MB.WOOD, 6)
		for e: float in [-1.0, 1.0]:
			b.sph(0.022, s * 0.17, 0, e * 0.75, TIMBER.darkened(0.2), MB.WOOD, Vector3.ONE, 6, 4)
	b.box(0.36, 0.03, 0.86, 0, 0.012, 0, Models.WM, MB.WOOD)
	# arched cover of cloth over a bamboo frame, its hem hanging past the poles
	var linen := Color(0.9, 0.87, 0.78)
	var rows := []
	for k in 6:
		var z := lerpf(-0.42, 0.42, k / 5.0)
		var row := PackedVector3Array()
		row.append(Vector3(-0.215, -0.05 - 0.012 * (k % 2), z))
		for q in 7:
			var a := PI * (1.0 - q / 6.0)
			row.append(Vector3(cos(a) * 0.205, 0.05 + sin(a) * 0.185, z))
		row.append(Vector3(0.215, -0.05 - 0.012 * (k % 2), z))
		rows.append(row)
	b.sway = 0.05
	Models._w_skin(b, rows, [linen], MB.COTTON, Vector3(0, 0.03, -1), Vector3(0, 0.03, 1))
	b.sway = 0.0
	for e: float in [-1.0, 1.0]:
		var row: PackedVector3Array = rows[0] if e < 0.0 else rows[5]
		Models._w_poly(b, row, linen.darkened(0.08), MB.COTTON, Vector3(0, 0, e))
	# quiet woven borders and a runner along the top
	for e: float in [-0.36, 0.36]:
		var band := []
		for q: float in [-0.02, 0.02]:
			var r2 := PackedVector3Array()
			for p: Vector3 in rows[0]:
				r2.append(Vector3(p.x * 1.02, p.y + 0.005, e + q))
			band.append(r2)
		Models._w_skin(b, band, [Color(0.4, 0.5, 0.46)], MB.COTTON, Vector3(0, 0.03, -1), Vector3(0, 0.03, 1))
	b.box(0.12, 0.012, 0.8, 0, 0.234, 0, Color(0.97, 0.95, 0.9), MB.COTTON)
	# white frangipani and pandan along the crest
	for k in 9:
		var z := -0.32 + 0.08 * k
		Props._flower(b, Vector3(0.018 * (k % 3 - 1), 0.254, z), Vector3(0.2, 1, 0.2).normalized(), 0.034, WHITE if k % 3 else Color(0.98, 0.93, 0.72))
		_blade(b, Vector3(0, 0.25, z), Vector3(0.09 if k % 2 else -0.09, -0.01, 0.03), Vector3(0, 0, 1), 0.013, LEAFC.darkened(0.1), Vector3.UP)

## Tray of offerings for Qingming, with the broom that sweeps the tomb. 0.55 x 0.4.
static func offer_qingming(b: MB) -> void:
	ModelsBorneo._mat(b, 0, 0.002, 0, 0.5, 0.36, Color(0.82, 0.68, 0.42), Color(0.55, 0.4, 0.26))
	b.box(0.36, 0.02, 0.2, -0.03, 0.018, -0.02, Color(0.4, 0.16, 0.1), MB.WOOD)
	var y := 0.04
	for k in 3:   # tea
		_cup(b, -0.12 + k * 0.06, y, 0.05, 0.019, Color(0.94, 0.95, 0.96), MB.GLAZE, Color(0.66, 0.45, 0.18))
	_dish(b, 0.08, y, 0.0, 0.055, Color(0.94, 0.95, 0.96), MB.GLAZE)
	for k in 4:
		b.sph(0.027, 0.08 + (cos(k * 2.1) * 0.028 if k < 3 else 0.0), y + 0.034 + (0.038 if k == 3 else 0.0), (sin(k * 2.1) * 0.028 if k < 3 else 0.0), Color(1.0, 0.52, 0.08), MB.PEEL, Vector3.ONE, 7, 5)
	# joss sticks smouldering in a clay pot
	b.lathe(PackedVector2Array([Vector2(0.026, 0), Vector2(0.036, 0.03), Vector2(0.034, 0.05)]), -0.1, y, -0.05, CLAY, MB.CLAY, 8)
	_disc(b, -0.1, y + 0.051, -0.05, 0.029, Color(0.72, 0.68, 0.6), MB.EARTH, 7)
	for k in 3:
		var tip := Vector3(-0.1 + (k - 1) * 0.02, y + 0.15, -0.05)
		_bar(b, Vector3(-0.1 + (k - 1) * 0.008, y + 0.05, -0.05), tip, 0.0035, Color(0.6, 0.16, 0.1), MB.WOOD, 3)
		b.sph(0.005, tip.x, tip.y, tip.z, Color(1.0, 0.35, 0.08), MB.FIRE, Vector3.ONE, 4, 2)
	b.smoke(-0.1, y + 0.15, -0.05, Smoke.INCENSE, 0.42, 0.75)
	for k in 5:   # folded paper
		b.box(0.05, 0.006, 0.035, 0.19 + 0.004 * k, 0.018 + k * 0.007, 0.08, [Color(0.95, 0.86, 0.6), Color(0.9, 0.72, 0.3)][k % 2], MB.COTTON, Vector3(0, 0.2 * k, 0))
	for k in 3:   # chrysanthemums
		Props._flower(b, Vector3(0.18 + 0.03 * k, 0.05, -0.1 + 0.025 * k), Vector3(0.3, 1, 0.4).normalized(), 0.03, YELLOW if k % 2 else WHITE)
		_bar(b, Vector3(0.18 + 0.03 * k, 0.045, -0.1 + 0.025 * k), Vector3(0.12, 0.02, -0.15), 0.004, LEAFC, MB.COL, 3)
	# broom of palm ribs laid beside the tray
	_bar(b, Vector3(-0.26, 0.022, -0.2), Vector3(-0.255, 0.022, 0.06), 0.009, BAMBOO, MB.BAMBOO, 5)
	b.cyl(0.012, 0.045, 0.15, -0.252, 0.03, 0.2, Color(0.62, 0.46, 0.24), MB.THATCH, 7, Vector3(-PI * 0.5, 0, 0))

## For visiting graves at Hari Raya: a jug of water, a basket of petals and pandan leaves. 0.45 x 0.35.
static func offer_ziarah(b: MB) -> void:
	ModelsBorneo._mat(b, 0, 0.002, 0, 0.44, 0.32, Color(0.84, 0.72, 0.46), Color(0.3, 0.46, 0.34))
	_kendi(b, -0.11, 0.016, -0.03, 1.15, Color(0.62, 0.34, 0.22), MB.CLAY)
	b.lathe(PackedVector2Array([Vector2(0.055, 0), Vector2(0.08, 0.05), Vector2(0.086, 0.056)]), 0.08, 0.016, 0.02, Color(0.84, 0.68, 0.42), MB.WEAVE, 10)
	b.sph(0.076, 0.08, 0.062, 0.02, Color(0.96, 0.75, 0.78), MB.PEEL, Vector3(1, 0.3, 1), 8, 4, 0.15, 3)
	for k in 14:   # rose and jasmine petals
		var a := k * 2.4
		var r := 0.016 * sqrt(float(k))
		Models._w_disc(b, Vector3(0.08 + cos(a) * r, 0.088 - r * 0.2, 0.02 + sin(a) * r), Vector3(cos(a) * 0.4, 1, sin(a) * 0.4).normalized(), 0.015, [Color(0.93, 0.35, 0.45), WHITE, Color(0.98, 0.7, 0.75)][k % 3], MB.PEEL, 5)
	for k in 5:
		b.frond(0.2, 0.026, 0.12, -0.06 + 0.02 * k, 0.024 + 0.003 * k, 0.12, PI * 0.5 + 0.12 * (k - 2), 0.03, LEAFC, PALM, false, 0.3)
	b.box(0.014, 0.012, 0.09, 0.0, 0.026, 0.12, CREAM, MB.WOOD)
	b.box(0.09, 0.024, 0.066, 0.17, 0.016, -0.1, Color(0.2, 0.42, 0.34), MB.CHECK)   # folded cloth

# ---------- games ----------

## Rattan ball alone, centred on the origin, 0.1 across.
static func raga_ball(b: MB) -> void:
	_raga(b, Vector3.ZERO, 0.05)

static func _raga(b: MB, p: Vector3, r: float) -> void:
	b.sph(r * 0.86, p.x, p.y, p.z, Color(0.42, 0.26, 0.13), MB.WEAVE, Vector3.ONE, 7, 4)
	for k in 5:   # woven hoops
		var rot: Vector3 = [Vector3.ZERO, Vector3(PI * 0.5, 0, 0), Vector3(0, 0, PI * 0.5), Vector3(PI * 0.3, 0.6, 0), Vector3(-PI * 0.3, 0.6, 0), Vector3(0.4, 0, PI * 0.3)][k]
		b.torus(r * 0.93, r * 0.1, p.x, p.y, p.z, Color(0.88, 0.7, 0.4) if k % 2 else Color(0.8, 0.58, 0.3), MB.ROPE, 9, 3, rot)

## Sepak raga: a ring marked on beaten earth with the rattan ball. Ring 1.5 across.
static func sepak_raga(b: MB) -> void:
	ModelsBorneo._ground(b, -0.86, -0.86, 0.86, 0.86, Color(0.68, 0.55, 0.37))
	for q: Array in [[0.74, 28], [0.2, 14]]:
		var ring := PackedVector2Array()
		for k in int(q[1]):
			var a := TAU * k / float(q[1])
			ring.append(Vector2(cos(a), sin(a)) * float(q[0]))
		_stroke(b, ring, 0.028, 0.026, WHITE, true)
	_raga(b, Vector3(0.08, 0.075, 0.05), 0.05)
	for k in 4:   # corner flags of cloth
		var a := TAU * k / 4.0 + PI * 0.25
		_pole(b, cos(a) * 0.82, sin(a) * 0.82, 0.3, 0.01)
		b.sway = 0.5
		Models._w_poly(b, _v([Vector3(cos(a) * 0.82, 0.3, sin(a) * 0.82), Vector3(cos(a) * 0.82, 0.19, sin(a) * 0.82), Vector3(cos(a) * 0.82 + 0.1, 0.245, sin(a) * 0.82 - 0.06)]), [RED, YELLOW][k % 2], MB.LEAF, Vector3(1, 0, 1))
		b.sway = 0.0

## Congkak: the boat-shaped board with its pits and marbles, on a mat. 0.75 x 0.45.
static func congkak(b: MB) -> void:
	ModelsBorneo._mat(b, 0, 0.002, 0, 0.72, 0.42, Color(0.84, 0.68, 0.4), Color(0.6, 0.2, 0.16))
	var wood := Color(0.56, 0.32, 0.17)
	var ol := PackedVector2Array()
	for k in 16:   # boat outline
		var a := TAU * k / 16.0
		ol.append(Vector2(cos(a) * 0.3 * (1.0 + 0.1 * absf(cos(a))), sin(a) * 0.095))
	b.extrude(ol, 0.05, 0, 0.062, 0, wood, MB.WOOD, Vector3(PI * 0.5, 0, 0), 0.0)
	b.box(0.26, 0.028, 0.09, 0, 0.014, 0, wood.darkened(0.3), MB.WOOD)
	for s: float in [-1.0, 1.0]:   # curled prow and stern
		b.tube(_v([Vector3(s * 0.3, 0.07, 0), Vector3(s * 0.36, 0.1, 0), Vector3(s * 0.375, 0.145, 0), Vector3(s * 0.345, 0.165, 0)]), 0.022, wood.lightened(0.08), MB.WOOD, 5, 0.01)
		_disc(b, s * 0.25, 0.09, 0, 0.04, wood.darkened(0.45), MB.WOOD, 9)
		for k in 7:
			_disc(b, -0.168 + k * 0.056, 0.09, s * 0.04, 0.023, wood.darkened(0.45), MB.WOOD, 7)
			for q in (2 if (k + int(s)) % 3 else 1):
				b.sph(0.009, -0.168 + k * 0.056 + (q - 0.5) * 0.016, 0.096, s * 0.04, [Color(0.2, 0.55, 0.85), Color(0.95, 0.9, 0.7), RED, Color(0.2, 0.65, 0.4)][(k + q) % 4], MB.GLAZE, Vector3.ONE, 5, 3)
		for k in 5:
			var a := k * 1.35
			b.sph(0.0105, s * 0.25 + cos(a) * 0.018, 0.098, sin(a) * 0.018, [Color(0.2, 0.55, 0.85), Color(0.95, 0.9, 0.7), RED][k % 3], MB.GLAZE, Vector3.ONE, 5, 3)

static func _top(b: MB, p: Vector3, s: float, c: Color, rot := Vector3.ZERO) -> void:
	b.lathe(PackedVector2Array([Vector2(0.004, 0), Vector2(0.02, 0.02), Vector2(0.075, 0.045), Vector2(0.08, 0.06), Vector2(0.055, 0.078), Vector2(0.018, 0.085), Vector2(0.014, 0.115)]) if s == 1.0 else PackedVector2Array([Vector2(0.004, 0), Vector2(0.075, 0.045) * s, Vector2(0.055, 0.078) * s, Vector2(0.014, 0.11) * s]), p.x, p.y, p.z, c, MB.WOOD, 10, rot)
	var old := b.base
	b.base = old * Transform3D(Basis.from_euler(rot), p)
	b.cyl(0.082 * s, 0.082 * s, 0.014 * s, 0, 0.047 * s, 0, BRASS, MB.GOLD, 10)
	b.base = old

## Gasing: heavy spinning tops, one still turning, with a throwing cord. 0.6 x 0.6.
static func gasing(b: MB) -> void:
	b.cyl(0.27, 0.29, 0.02, 0, 0, 0, Color(0.66, 0.52, 0.35), MB.EARTH, 16)
	b.torus(0.275, 0.014, 0, 0.018, 0, Color(0.8, 0.66, 0.4), MB.ROPE, 18, 4)
	_top(b, Vector3(0.03, 0.02, 0.02), 1.0, Color(0.62, 0.2, 0.14), Vector3(0.09, 0, -0.07))
	_top(b, Vector3(-0.17, 0.05, 0.08), 0.8, Color(0.3, 0.42, 0.24), Vector3(1.05, 0.5, 0))
	_top(b, Vector3(0.13, 0.055, -0.16), 0.8, Color(0.75, 0.52, 0.2), Vector3(0, 0, 1.2))
	var cord := PackedVector3Array()
	for k in 13:
		var a := k * 0.75
		cord.append(Vector3(-0.1 + cos(a) * (0.025 + k * 0.007), 0.032, -0.12 + sin(a) * (0.025 + k * 0.007)))
	b.tube(cord, 0.007, CREAM, MB.ROPE, 4)

## The kite itself, facing +z, 0.9 wide and 1.0 tall, centred on the origin: wing, moon, spine, tassels, humming bow.
static func _wau(b: MB) -> void:
	var c0 := Color(0.1, 0.1, 0.3)
	var layers := [[1.0, RED, 0.0], [0.86, YELLOW, 0.006], [0.76, c0, 0.012]]
	for l: Array in layers:
		var s: float = l[0]
		for g: float in [-1.0, 1.0]:   # paper is seen from both sides
			var z: float = float(l[2]) * g + 0.002 * g
			for sx: float in [-1.0, 1.0]:   # leaf-shaped wing, in two halves with swept tips
				var w := PackedVector3Array()
				for q: Vector2 in [Vector2(0, 0.17), Vector2(0.14, 0.175), Vector2(0.3, 0.13), Vector2(0.45, 0.0), Vector2(0.3, -0.075), Vector2(0.14, -0.105), Vector2(0, -0.11)]:
					w.append(Vector3(sx * q.x * lerpf(s, 1.0, 0.25), 0.14 + (q.y - 0.03) * s + 0.03, z))
				Models._w_poly(b, w, l[1], MB.COTTON, Vector3(0, 0, g))
			# crescent moon below
			var n := 14
			for k in n:
				var a0 := PI * (0.86 + 1.28 * k / n)
				var a1 := PI * (0.86 + 1.28 * (k + 1) / n)
				var quad := PackedVector3Array()
				for q: Vector2 in [Vector2(a0, 0.0), Vector2(a1, 0.0), Vector2(a1, 1.0), Vector2(a0, 1.0)]:
					var th := 0.13 * maxf(0.03, sin((q.x / PI - 0.86) / 1.28 * PI)) * s
					var rr := 0.225 - (1.0 - s) * 0.045 - (th if q.y > 0.5 else 0.0)
					quad.append(Vector3(cos(q.x) * rr, -0.2 + sin(q.x) * rr * 0.92, z))
				Models._w_poly(b, quad, l[1], MB.COTTON, Vector3(0, 0, g))
	# vine and blossom in cut paper
	for sx: float in [-1.0, 1.0]:
		ModelsBorneo._rib(b, PackedVector2Array([Vector2(sx * 0.03, 0.15), Vector2(sx * 0.12, 0.2), Vector2(sx * 0.22, 0.14), Vector2(sx * 0.31, 0.17)]), 0.014, 0.005, 0.018, Color(0.3, 0.75, 0.4))
		for q: Array in [[0.11, 0.155, 0.038], [0.22, 0.19, 0.03], [0.3, 0.135, 0.024]]:
			for k in 5:
				var a := TAU * k / 5.0
				Models._w_disc(b, Vector3(sx * float(q[0]) + cos(a) * float(q[2]) * 0.6, float(q[1]) + sin(a) * float(q[2]) * 0.6, 0.021), Vector3(0, 0, 1), float(q[2]) * 0.5, [Color(1.0, 0.45, 0.55), Color(1.0, 0.72, 0.2), Color(0.4, 0.8, 0.95)][int(float(q[2]) * 100.0) % 3], MB.COTTON, 5)
			Models._w_disc(b, Vector3(sx * float(q[0]), q[1], 0.025), Vector3(0, 0, 1), float(q[2]) * 0.35, CREAM, MB.COTTON, 6)
		b.sway = 0.4   # tassels at the wing tips
		_bar(b, Vector3(sx * 0.44, 0.13, 0), Vector3(sx * 0.45, -0.02, 0), 0.016, RED, MB.ROPE, 4, 0.004)
		b.sway = 0.0
	for k in 5:
		var a := PI * (1.18 + 0.64 * k / 4.0)
		Models._w_disc(b, Vector3(cos(a) * 0.165, -0.2 + sin(a) * 0.152, 0.02), Vector3(0, 0, 1), 0.024 if k % 2 == 0 else 0.017, [Color(1.0, 0.45, 0.55), Color(1.0, 0.72, 0.2)][k % 2], MB.COTTON, 6)
	# bamboo spine, waist and the bow that hums in the wind
	_bar(b, Vector3(0, -0.42, 0), Vector3(0, 0.47, 0), 0.01, BAMBOO, MB.BAMBOO, 5)
	for g: float in [0.024, -0.024]:
		b.box(0.05, 0.2, 0.004, 0, -0.1, g, RED, MB.COTTON)
	b.tube(_v([Vector3(-0.2, 0.37, 0), Vector3(-0.1, 0.42, 0), Vector3(0, 0.44, 0), Vector3(0.1, 0.42, 0), Vector3(0.2, 0.37, 0)]), 0.008, BAMBOO.darkened(0.25), MB.BAMBOO, 4)
	_bar(b, Vector3(-0.2, 0.37, 0), Vector3(0.2, 0.37, 0), 0.003, CREAM, MB.ROPE, 3)
	b.sway = 0.5
	_bar(b, Vector3(0, 0.47, 0), Vector3(0, 0.36, 0.03), 0.02, YELLOW, MB.WOOD, 4, 0.004)
	b.sway = 0.0

## Wau bulan alone, for flying: centred on the origin and facing +z. 0.9 wide, 0.95 tall.
static func wau_fly(b: MB) -> void:
	_wau(b)

## Wau bulan leaning on its bamboo stand. 0.95 x 0.5, 1.2 tall.
static func wau(b: MB) -> void:
	for s: float in [-1.0, 1.0]:
		_bar(b, Vector3(s * 0.26, 0, 0.12), Vector3(s * 0.05, 0.98, -0.08), 0.014, BAMBOO, MB.BAMBOO, 5)
	_bar(b, Vector3(0, 0, -0.32), Vector3(0, 0.98, -0.08), 0.014, BAMBOO, MB.BAMBOO, 5)
	_bar(b, Vector3(-0.28, 0.2, 0.085), Vector3(0.28, 0.2, 0.085), 0.014, BAMBOO.darkened(0.15), MB.BAMBOO, 5)
	b.base = Transform3D(Basis.from_euler(Vector3(-0.2, 0, 0)), Vector3(0, 0.67, 0.045))
	_wau(b)
	b.reset()
	b.lathe(PackedVector2Array([Vector2(0.03, -0.07), Vector2(0.018, -0.03), Vector2(0.034, 0.0), Vector2(0.018, 0.03), Vector2(0.03, 0.07)]), 0.36, 0.036, 0.16, TIMBER, MB.WOOD, 7, Vector3(0, 0, PI * 0.5))   # reel of string
	b.sph(0.03, 0.36, 0.036, 0.16, CREAM, MB.ROPE, Vector3(1.4, 1, 1), 7, 4)

# ---------- tin animal money ----------

## Crocodile ingot, looking along +x.
static func tin_croc(b: MB) -> void:
	var m := MB.GOLD
	ModelsBorneo._swell(b, PackedVector2Array([Vector2(0.17, 0.035), Vector2(0.135, 0.036), Vector2(0.09, 0.044), Vector2(0.06, 0.046), Vector2(0.0, 0.047), Vector2(-0.05, 0.042), Vector2(-0.1, 0.034), Vector2(-0.15, 0.03), Vector2(-0.19, 0.036)]),
		PackedVector2Array([Vector2(0.008, 0.014), Vector2(0.015, 0.024), Vector2(0.027, 0.036), Vector2(0.025, 0.034), Vector2(0.036, 0.052), Vector2(0.031, 0.042), Vector2(0.021, 0.026), Vector2(0.013, 0.015), Vector2(0.002, 0.003)]), [TIN], 8, m)
	for s: float in [-1.0, 1.0]:
		b.sph(0.013, 0.085, 0.07, s * 0.018, TIN.lightened(0.15), m, Vector3.ONE, 6, 4)
		for x: float in [0.035, -0.06]:
			b.tube(_v([Vector3(x, 0.04, s * 0.035), Vector3(x - 0.005, 0.038, s * 0.07), Vector3(x + 0.022, 0.012, s * 0.08)]), 0.014, TIN, m, 5, 0.01)
	for k in 9:   # ridged back
		b.cyl(0.0, 0.012, 0.022 - absf(k - 3.0) * 0.0015, 0.045 - k * 0.026, 0.072 - 0.0011 * k * k * 0.5, 0, TIN.lightened(0.1), m, 4)

## Tortoise ingot, looking along +x.
static func tin_tortoise(b: MB) -> void:
	var m := MB.GOLD
	b.lathe(PackedVector2Array([Vector2(0.07, 0.012), Vector2(0.104, 0.04), Vector2(0.09, 0.08), Vector2(0.055, 0.106), Vector2(0.001, 0.116)]), 0, 0, 0, TIN, m, 10)
	b.torus(0.098, 0.014, 0, 0.036, 0, TIN.darkened(0.12), m, 12, 4)
	for k in 7:   # shell plates
		var a := TAU * k / 6.0
		var p := Vector3(cos(a) * 0.066, 0.092, sin(a) * 0.056) if k < 6 else Vector3(0, 0.112, 0)
		b.sph(0.026, p.x, p.y - 0.004, p.z, TIN.lightened(0.12), m, Vector3(1, 0.45, 1), 6, 3)
	b.tube(_v([Vector3(0.09, 0.045, 0), Vector3(0.13, 0.06, 0), Vector3(0.155, 0.066, 0)]), 0.022, TIN, m, 7, 0.018)
	b.sph(0.027, 0.158, 0.068, 0, TIN, m, Vector3(1.15, 0.95, 0.95), 7, 5)
	for s: float in [-1.0, 1.0]:
		b.sph(0.006, 0.172, 0.078, s * 0.019, DARK, MB.COL, Vector3.ONE, 5, 3)
		for x: float in [0.066, -0.068]:
			b.sph(0.027, x, 0.02, s * 0.085, TIN.darkened(0.08), m, Vector3(1.2, 0.75, 1), 6, 4)
	b.cyl(0.0, 0.014, 0.04, -0.105, 0.03, 0, TIN, m, 5, Vector3(0, 0, PI * 0.55))

## Rooster ingot on a small base, looking along +x.
static func tin_rooster(b: MB) -> void:
	var m := MB.GOLD
	b.box(0.13, 0.02, 0.08, 0, 0, 0, TIN.darkened(0.15), m)
	b.cyl(0.015, 0.026, 0.05, 0, 0.018, 0, TIN, m, 6)
	ModelsBorneo._swell(b, PackedVector2Array([Vector2(-0.075, 0.13), Vector2(-0.04, 0.105), Vector2(0.01, 0.098), Vector2(0.05, 0.125), Vector2(0.066, 0.165), Vector2(0.075, 0.2), Vector2(0.08, 0.225)]),
		PackedVector2Array([Vector2(0.018, 0.016), Vector2(0.04, 0.034), Vector2(0.048, 0.042), Vector2(0.038, 0.034), Vector2(0.024, 0.023), Vector2(0.024, 0.022), Vector2(0.004, 0.004)]), [TIN], 8, m)
	b.cyl(0.0, 0.011, 0.032, 0.093, 0.203, 0, TIN.lightened(0.1), m, 5, Vector3(0, 0, -PI * 0.55))
	for k in 3:
		b.sph(0.013, 0.058 + k * 0.017, 0.232 - absf(k - 1.0) * 0.004, 0, TIN.lightened(0.15), m, Vector3(0.8, 1.2, 0.5), 6, 4)
	b.sph(0.011, 0.094, 0.18, 0, TIN.lightened(0.1), m, Vector3(0.7, 1.3, 0.6), 5, 4)
	for k in 5:   # sickle tail
		var t := k / 4.0
		b.tube(_v([Vector3(-0.06, 0.125, 0), Vector3(-0.095 - 0.03 * t, 0.2 - 0.05 * t, (k - 2) * 0.006), Vector3(-0.135 - 0.022 * t, 0.19 - 0.075 * t, (k - 2) * 0.009)]), 0.013, TIN.lightened(0.05 * (k % 2)), m, 4, 0.005)
	for s: float in [-1.0, 1.0]:
		b.sph(0.036, -0.005, 0.11, s * 0.036, TIN.lightened(0.08), m, Vector3(1.25, 0.8, 0.35), 7, 4)
		b.sph(0.005, 0.085, 0.207, s * 0.019, DARK, MB.COL, Vector3.ONE, 4, 3)

## Elephant ingot, looking along +x.
static func tin_elephant(b: MB) -> void:
	var m := MB.GOLD
	ModelsBorneo._swell(b, PackedVector2Array([Vector2(-0.125, 0.12), Vector2(-0.1, 0.12), Vector2(-0.04, 0.13), Vector2(0.03, 0.13), Vector2(0.07, 0.135)]),
		PackedVector2Array([Vector2(0.01, 0.01), Vector2(0.05, 0.045), Vector2(0.064, 0.056), Vector2(0.058, 0.05), Vector2(0.03, 0.03)]), [TIN], 9, m)
	b.sph(0.05, 0.095, 0.16, 0, TIN, m, Vector3(1, 1.05, 0.95), 9, 6)
	b.tube(_v([Vector3(0.13, 0.15, 0), Vector3(0.158, 0.1, 0), Vector3(0.156, 0.05, 0), Vector3(0.18, 0.03, 0)]), 0.021, TIN, m, 6, 0.01)
	for s: float in [-1.0, 1.0]:
		for x: float in [0.04, -0.075]:
			b.cyl(0.024, 0.027, 0.1, x, 0, s * 0.032, TIN.darkened(0.06), m, 7)
		b.sph(0.042, 0.075, 0.16, s * 0.055, TIN.lightened(0.1), m, Vector3(0.85, 1.15, 0.25), 8, 5)
		_bar(b, Vector3(0.12, 0.135, s * 0.024), Vector3(0.165, 0.12, s * 0.036), 0.007, TIN.lightened(0.25), m, 5, 0.002)
		b.sph(0.0065, 0.135, 0.176, s * 0.03, DARK, MB.COL, Vector3.ONE, 5, 3)
	b.tube(_v([Vector3(-0.125, 0.13, 0), Vector3(-0.145, 0.09, 0), Vector3(-0.142, 0.06, 0)]), 0.007, TIN, m, 4)
	b.box(0.09, 0.014, 0.12, -0.03, 0.186, 0, TIN.lightened(0.15), m)   # saddle cloth

## Heap of tin on a wooden tray: plain stepped ingots and a few animals. 0.55 x 0.4.
static func tin_stack(b: MB) -> void:
	var m := MB.GOLD
	b.box(0.54, 0.024, 0.38, 0, 0, 0, Color(0.42, 0.2, 0.12), MB.WOOD)
	for s: float in [-1.0, 1.0]:
		b.box(0.54, 0.042, 0.02, 0, 0, s * 0.19, Color(0.5, 0.25, 0.14), MB.WOOD)
		b.box(0.02, 0.042, 0.38, s * 0.27, 0, 0, Color(0.5, 0.25, 0.14), MB.WOOD)
	for k in 7:   # hat-shaped tampang ingots
		var x := -0.19 + (k % 3) * 0.095 + (0.045 if k > 5 else 0.0)
		var z := -0.1 + (0.095 if k > 2 and k < 6 else 0.0) + (0.045 if k > 5 else 0.0)
		var y := 0.024 + (0.05 if k > 5 else 0.0)
		b.box(0.088, 0.014, 0.088, x, y, z, TIN.darkened(0.06 * (k % 2)), m)
		b.cyl(0.024, 0.045, 0.036, x, y + 0.014, z, TIN, m, 4, Vector3(0, PI * 0.25, 0))
	var old := Models._h_in(b, 0.15, 0.024, -0.08, 0.5)
	b.base = b.base.scaled_local(Vector3(0.75, 0.75, 0.75))
	tin_tortoise(b)
	b.base = old * Transform3D(Basis(Vector3.UP, -0.15).scaled(Vector3(0.8, 0.8, 0.8)), Vector3(0.05, 0.024, 0.115))
	tin_croc(b)
	b.base = old

# ---------- the lion's companions ----------

## Great drum on a two-wheeled cart with the drummer's step. 0.8 x 0.55, 0.6 tall.
static func lion_drum(b: MB) -> void:
	b.box(0.66, 0.035, 0.36, 0.0, 0.13, 0, RED.darkened(0.2), MB.WOOD)
	b.box(0.68, 0.02, 0.38, 0.0, 0.118, 0, GOLD, MB.GOLD)
	for s: float in [-1.0, 1.0]:
		Models._w_wheel(b, -0.05, 0.13, s * 0.215, 0.13, 3)
		_bar(b, Vector3(0.3, 0.14, s * 0.13), Vector3(0.62, 0.16, s * 0.1), 0.014, TIMBER, MB.WOOD, 5)
	_bar(b, Vector3(0.61, 0.16, -0.14), Vector3(0.61, 0.16, 0.14), 0.015, TIMBER, MB.WOOD, 5)
	b.cyl(0.014, 0.018, 0.13, 0.28, 0, 0, TIMBER, MB.WOOD, 5)
	# barrel with a hide skin, gilt studs, painted cloud bosses
	var x := 0.08
	b.lathe(PackedVector2Array([Vector2(0.15, 0), Vector2(0.185, 0.09), Vector2(0.195, 0.16), Vector2(0.185, 0.23), Vector2(0.165, 0.3)]), x, 0.19, 0, RED, MB.GLAZE, 14)
	Models._w_disc(b, Vector3(x, 0.494, 0), Vector3.UP, 0.158, CREAM, MB.LEATHER, 14)
	Models._w_disc(b, Vector3(x, 0.497, 0), Vector3.UP, 0.05, Color(0.86, 0.74, 0.54), MB.LEATHER, 10)
	b.torus(0.166, 0.011, x, 0.488, 0, GOLD, MB.GOLD, 14, 4)
	for k in 12:
		var a := TAU * k / 12.0
		b.sph(0.011, x + cos(a) * 0.176, 0.455, sin(a) * 0.176, GOLD, MB.GOLD, Vector3.ONE, 4, 3)
	for k in 3:
		var a := PI * 0.25 + (k - 1) * 0.95
		var d := Vector3(cos(a), 0, sin(a))
		Models._w_disc(b, Vector3(x, 0.35, 0) + d * 0.199, d, 0.045, GOLD, MB.GOLD, 9)
		Models._w_disc(b, Vector3(x, 0.35, 0) + d * 0.203, d, 0.03, RED.darkened(0.2), MB.WOOD, 8)
	for s: float in [-1.0, 1.0]:
		b.box(0.05, 0.09, 0.05, x + s * 0.13, 0.16, 0.0, RED.darkened(0.3), MB.WOOD)
		_bar(b, Vector3(x + 0.02, 0.51, s * 0.05), Vector3(x - 0.15, 0.53, s * 0.075), 0.009, Color(0.8, 0.6, 0.35), MB.WOOD, 5)   # sticks
	# drummer's step at the back
	b.box(0.2, 0.09, 0.26, -0.44, 0, 0, TIMBER, MB.WOOD)
	b.box(0.22, 0.02, 0.28, -0.44, 0.09, 0, RED, MB.WOOD)
	b.sway = 0.4
	for s: float in [-1.0, 1.0]:   # pennants
		_bar(b, Vector3(-0.3, 0.15, s * 0.17), Vector3(-0.3, 0.72, s * 0.17), 0.009, GOLD, MB.GOLD, 4)
		Models._w_poly(b, _v([Vector3(-0.3, 0.72, s * 0.17), Vector3(-0.3, 0.52, s * 0.17), Vector3(-0.12, 0.6, s * 0.17 - 0.08)]), YELLOW if s > 0.0 else RED, MB.LEAF, Vector3(1, 0, 1))
	b.sway = 0.0

## Gong hung in a red frame with two pairs of cymbals on its foot. 0.6 x 0.3, 0.66 tall.
static func lion_gong(b: MB) -> void:
	Models._w_gong(b, 0, 0, 0.17)
	b.box(0.5, 0.05, 0.16, 0, 0.0, 0.0, RED.darkened(0.25), MB.WOOD)
	for s: float in [-1.0, 1.0]:
		for k in 2:
			var p := Vector3(s * 0.11 + k * 0.02, 0.055 + k * 0.026, 0.13 - k * 0.02)
			b.lathe(PackedVector2Array([Vector2(0.075, 0), Vector2(0.03, 0.012), Vector2(0.022, 0.03), Vector2(0.004, 0.034)]), p.x, p.y - 0.03, p.z, BRASS, MB.GOLD, 10, Vector3(0.3, 0, 0))
			b.sph(0.013, p.x, p.y + 0.008, p.z + 0.01, RED, MB.ROPE, Vector3.ONE, 5, 3)
	b.box(0.4, 0.012, 0.18, 0, 0.012, 0.15, RED, MB.SILK)
	b.sph(0.026, 0.21, 0.36, 0.05, CREAM, MB.COTTON, Vector3.ONE, 6, 4)   # beater hung on the post
	_bar(b, Vector3(0.21, 0.35, 0.05), Vector3(0.23, 0.18, 0.05), 0.007, TIMBER, MB.WOOD, 4)

## Cai qing: lettuce and a red packet hung high on a bamboo pole for the lion to pluck; the greens hang at 1.0.
## Stands on its own foot; the greens are 0.36 toward +z of the pole.
static func cai_qing(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.13, 0), Vector2(0.11, 0.07), Vector2(0.03, 0.09)]), 0, 0, 0, Color(0.6, 0.57, 0.52), MB.STONE, 9)
	b.tube(_v([Vector3(0, 0.05, 0), Vector3(0, 0.7, 0.0), Vector3(0, 1.16, 0.06), Vector3(0, 1.38, 0.2), Vector3(0, 1.4, 0.36)]), 0.018, GREENB, MB.BAMBOO, 5, 0.009)
	for k in 3:
		b.cyl(0.021, 0.021, 0.012, 0, 0.3 + 0.25 * k, 0, GREENB.darkened(0.35), MB.BAMBOO, 5)
	b.sway = 0.25
	_bar(b, Vector3(0, 1.4, 0.36), Vector3(0, 1.1, 0.36), 0.005, RED, MB.ROPE, 3)
	for r in 2:   # head of lettuce, root up
		for k in 6:
			var a := TAU * k / 6.0 + r * 0.5
			b.frond(0.17 - 0.03 * r, 0.12, 0.35, 0, 1.12, 0.36, a, -1.0 - 0.3 * r, Color(0.5, 0.78, 0.28) if r == 0 else Color(0.7, 0.88, 0.45), Color(0.78, 0.92, 0.5), true, 0.5)
	b.cyl(0.02, 0.03, 0.04, 0, 1.1, 0.36, CREAM, MB.PEEL, 6)
	b.box(0.075, 0.11, 0.008, 0.02, 0.84, 0.42, RED, MB.COTTON, Vector3(0, 0.5, 0))
	b.box(0.03, 0.03, 0.01, 0.02, 0.885, 0.42, GOLD, MB.GOLD, Vector3(0, 0.5, PI * 0.25))
	_bar(b, Vector3(0.02, 1.08, 0.4), Vector3(0.02, 0.95, 0.42), 0.004, GOLD, MB.ROPE, 3)
	b.sway = 0.4
	for s: float in [-1.0, 1.0]:   # red ribbons
		Models._w_poly(b, _v([Vector3(0, 1.38, 0.3), Vector3(s * 0.05, 1.2, 0.32), Vector3(s * 0.08, 1.02, 0.31), Vector3(s * 0.04, 1.2, 0.3)]), RED, MB.LEAF, Vector3(1, 0, 1))
	b.sway = 0.0

## Bamboo cannon (meriam buluh) on crossed props; its mouth is at (0, 0.27, 0.42) and points along (0, 0.3, 1).
static func meriam_buluh(b: MB) -> void:
	var p0 := Vector3(0, 0.07, -0.4)
	var p1 := Vector3(0, 0.27, 0.42)
	_bar(b, p0, p1, 0.052, GREENB, MB.BAMBOO, 10)
	for k in 4:
		var t := 0.04 + k * 0.31
		_bar(b, p0.lerp(p1, t), p0.lerp(p1, t + 0.025), 0.057, GREENB.darkened(0.35), MB.BAMBOO, 10)
	var d := (p1 - p0).normalized()
	Models._w_disc(b, p1 + d * 0.003, d, 0.05, CREAM, MB.BAMBOO, 10)
	Models._w_disc(b, p1 + d * 0.006, d, 0.038, BLACK, MB.COL, 10)
	Models._w_disc(b, p0.lerp(p1, 0.17) + Vector3(0, 0.053, 0), Vector3(0, 1, -0.2).normalized(), 0.015, BLACK, MB.COL, 6)   # touch hole
	for s: float in [-1.0, 1.0]:
		_bar(b, Vector3(s * 0.15, 0, 0.24), Vector3(-s * 0.05, 0.3, 0.24), 0.016, TIMBER, MB.WOOD, 5)
	b.box(0.18, 0.04, 0.08, 0, 0, -0.38, TIMBER, MB.WOOD)
	b.torus(0.07, 0.01, 0, 0.21, 0.24, CREAM, MB.ROPE, 8, 3, Vector3(PI * 0.5, 0, 0))
	_diya(b, 0.18, 0, -0.22, 1.2)

# ---------- carried items: the grip is at the origin, the shaft runs along +y ----------

## Paper lantern swinging from a stick held up and forward (+z).
static func lantern_hand(b: MB) -> void:
	b.tube(_v([Vector3(0, -0.06, -0.02), Vector3(0, 0.1, 0.05), Vector3(0, 0.17, 0.15)]), 0.007, BAMBOO, MB.BAMBOO, 5, 0.005)
	_lantern(b, 0, 0.17, 0.15, 0.62, Color(1.0, 0.36, 0.08), 7)

## Sparkler: a thin stick with a burst of light at its tip.
static func sparkler(b: MB) -> void:
	_bar(b, Vector3(0, -0.04, 0), Vector3(0, 0.15, 0.02), 0.0045, TIMBER, MB.WOOD, 4)
	var c := Vector3(0, 0.16, 0.021)
	b.sph(0.013, c.x, c.y, c.z, Color(1.0, 0.85, 0.5), MB.FIRE, Vector3.ONE, 6, 4)
	for k in 14:
		var y := 1.0 - 2.0 * (k + 0.5) / 14.0
		var a := k * 2.4
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y)) * (0.05 + 0.03 * _h(k, 4))
		_bar(b, c + d * 0.25, c + d, 0.0045, Color(1.0, 0.72, 0.3), MB.FIRE, 3, 0.0008)

## Bunch of ketupat hanging from the hand by their leaf tails.
static func ketupat_bunch(b: MB) -> void:
	for k in 5:
		var a := TAU * k / 5.0
		var p := Vector3(cos(a) * 0.034, -0.02 - 0.035 * (k % 2), sin(a) * 0.034)
		_bar(b, Vector3(0, 0.012, 0), p, 0.004, PALM, MB.PANDAN, 3)
		_ketupat(b, p.x, p.y + 0.005, p.z, 0.6, YOUNG if k % 2 else Color(0.62, 0.78, 0.24))
	b.sph(0.013, 0, 0.004, 0, PALM, MB.PANDAN, Vector3.ONE, 5, 3)

## Big-headed mask of the laughing teaser who leads the lion. Origin at the chin grip. To wear it, show this
## mesh in place of the villager's own head mesh (same origin, the neck): a hat or hair would poke through it.
static func buddha_mask(b: MB) -> void:
	var skin := Color(0.98, 0.72, 0.58)
	var l := Chars.Loft.new([[0.0, 0.0, 0.07, 0.07], [0.03, 0.004, 0.115, 0.115], [0.09, 0.006, 0.148, 0.143], [0.16, 0.0, 0.142, 0.138], [0.225, -0.008, 0.115, 0.115], [0.275, -0.014, 0.06, 0.06], [0.288, -0.016, 0.001, 0.001]])
	l.skin(b, 14, 9, skin, MB.GLAZE)
	var f := Chars.FRONT
	for s: float in [-1.0, 1.0]:
		l.line(b, 0.63, f + s * 0.42, [Vector2(-0.036, 0), Vector2(-0.016, 0.016), Vector2(0.016, 0.016), Vector2(0.036, 0)], 0.014, BLACK, 0.004, 0.4)   # laughing eyes
		l.line(b, 0.74, f + s * 0.42, [Vector2(-0.03, 0), Vector2(0, 0.012), Vector2(0.03, 0)], 0.012, BLACK, 0.004, 0.3)
		l.dot(b, 0.45, f + s * 0.72, 0.034, 0.03, Color(0.97, 0.42, 0.4), 0.004, 9)
		b.sph(0.034, s * 0.148, 0.12, -0.01, skin, MB.GLAZE, Vector3(0.45, 1.45, 0.8), 7, 5)
		b.sph(0.034, s * 0.07, 0.262, -0.02, BLACK, MB.HAIR, Vector3.ONE, 7, 5)   # hair knots
		b.torus(0.022, 0.007, s * 0.066, 0.244, -0.018, RED, MB.ROPE, 7, 3)
	l.line(b, 0.38, f, [Vector2(-0.066, 0.022), Vector2(-0.034, -0.004), Vector2(0, -0.011), Vector2(0.034, -0.004), Vector2(0.066, 0.022)], 0.034, Color(0.75, 0.12, 0.1), 0.004, 0.3)
	l.line(b, 0.395, f, [Vector2(-0.046, 0.014), Vector2(0, -0.004), Vector2(0.046, 0.014)], 0.013, WHITE, 0.007, 0.3)
	l.dot(b, 0.83, f, 0.012, 0.012, RED, 0.004, 7)
	b.sph(0.018, 0, 0.145, 0.142, skin.darkened(0.06), MB.GLAZE, Vector3(1.3, 0.85, 0.8), 6, 4)
	b.cyl(0.016, 0.016, 0.03, 0, -0.03, 0, RED, MB.COTTON, 6)

## Palm-leaf fan (the teaser's fan, also for hot evenings).
static func fan_hand(b: MB) -> void:
	_bar(b, Vector3(0, -0.06, 0), Vector3(0, 0.07, 0), 0.007, BAMBOO, MB.BAMBOO, 5)
	var pts := PackedVector3Array([Vector3(0, 0.035, 0)])
	for k in 9:
		var a := lerpf(-0.35, PI + 0.35, k / 8.0)
		pts.append(Vector3(cos(a) * 0.088, 0.105 + sin(a) * 0.078, 0))
	Models._w_poly(b, pts, Color(0.9, 0.78, 0.46), MB.LEAF, Vector3(0, 0, 1))
	for k in 8:
		_bar(b, pts[k + 1], pts[k + 2], 0.006, RED, MB.BAMBOO, 3)
	for k in 5:
		_bar(b, Vector3(0, 0.04, 0), pts[1 + k * 2].lerp(Vector3(0, 0.105, 0), 0.1), 0.0035, Color(0.7, 0.52, 0.25), MB.BAMBOO, 3)

## Clay oil lamp held on the palm.
static func oil_lamp_hand(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.018, 0), Vector2(0.034, 0.012), Vector2(0.04, 0.026)]), 0, 0, 0, CLAY, MB.CLAY, 8)
	_disc(b, 0, 0.0275, 0, 0.034, Color(0.85, 0.62, 0.2), MB.COL, 7)
	b.lathe(PackedVector2Array([Vector2(0.008, 0), Vector2(0.015, 0.017), Vector2(0.001, 0.055)]), 0.012, 0.028, 0.02, FLAME, MB.FIRE, 5)
