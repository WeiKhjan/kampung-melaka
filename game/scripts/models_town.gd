class_name ModelsTown
extends RefCounted
## Town life: the healer's house, the royal infirmary, the hall of learning, the mamak warung, the night bazaar and
## the burial grounds, as a 15th-century Malay port would have built them. Three levels each.
## Origin at the footprint corner, front toward +z. The camera sees the roofs and the +x / +z faces.
## Every function starts with a "people:" note: open floor for villagers as (x, y, z) inside the footprint.

const WD := Models.WD
const WM := Models.WM
const WL := Models.WL
const BAMBOO := Models.BAMBOO
const ROYAL := Models.ROYAL
const RED := Models.RED
const TEAL := Models.TEAL
const LIME := Models.LIME
const LAMPC := Models.LAMPC
const STONEC := Models.STONEC
const EARTH := Models.EARTH
const LINEN := Color(0.95, 0.93, 0.86)
const CLAY := Color(0.62, 0.33, 0.2)
const BRASS := Color(0.86, 0.62, 0.22)
const TURMERIC := Color(0.93, 0.66, 0.16)
const INDIGO := Color(0.2, 0.3, 0.6)
const LEAFG := Color(0.33, 0.55, 0.24)
const TILEC := Color(0.78, 0.4, 0.26)

# ---------- shared pieces ----------

static func _rng(k: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = 9001 + k * 77
	return r

static func _post(lvl: int) -> Color:
	return [WD, Color(0.4, 0.25, 0.16), Color(0.44, 0.2, 0.13)][lvl - 1]

## Roof settings shared by every hall: bargeboards, gable screen, finials.
static func _ro(trim: Color, lvl: int, more := {}) -> Dictionary:
	var o := {"trim": trim, "screen": trim, "gable": Color(0.5, 0.36, 0.23), "lit": lvl >= 2, "inset": 0.1}
	o.merge(more, true)
	return o

## Flat strip of ground a little above the grass.
static func _pad(b: MB, x0: float, z0: float, x1: float, z1: float, y: float, col: Color, mat := MB.EARTH) -> void:
	b.box(x1 - x0, y, z1 - z0, (x0 + x1) * 0.5, 0, (z0 + z1) * 0.5, col, mat, Vector3.ZERO, 0.12)

## Woven mat with a coloured border.
static func _mat(b: MB, x: float, y: float, z: float, w: float, d: float, col: Color, ry := 0.0) -> void:
	var old := Models._h_in(b, x, y, z, ry)
	b.quad(w, d, 0, 0.005, 0, col, MB.PANDAN)
	b.quad(w - 0.035, d - 0.035, 0, 0.009, 0, Color(0.87, 0.76, 0.52), MB.PANDAN)
	b.base = old

## Raised open hall: floor on footed stilts, columns, wall plates. Returns the height at which the roof sits.
static func _hall(b: MB, x0: float, z0: float, x1: float, z1: float, st: float, h: float, post: Color, trim: Color, step := 0.55) -> float:
	var w := x1 - x0
	var d := z1 - z0
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	b.box(w + 0.06, 0.05, d + 0.06, cx, st - 0.05, cz, WL.darkened(0.06), MB.WOOD)
	b.box(w + 0.075, 0.03, d + 0.075, cx, st - 0.075, cz, post, MB.WOOD)
	var nx := maxi(1, int(round(w / step)))
	var nz := maxi(1, int(round(d / step)))
	for i in nx + 1:
		for k in nz + 1:
			if i > 0 and i < nx and k > 0 and k < nz:
				continue
			var px := x0 + 0.03 + (w - 0.06) * i / nx
			var pz := z0 + 0.03 + (d - 0.06) * k / nz
			var seen := i == nx or k == nz
			if st > 0.12:
				b.cyl(0.028, 0.032, st - 0.05, px, 0, pz, post, MB.WOOD, 5)
				if seen:
					b.box(0.1, 0.045, 0.1, px, 0, pz, STONEC, MB.STONE)
			if seen:
				Models._h_col(b, px, st, pz, h, post, 0.022, trim)
			else:
				b.box(0.036, h, 0.036, px, st, pz, post, MB.WOOD)
	for s: float in [-1.0, 1.0]:
		b.box(w + 0.04, 0.045, 0.04, cx, st + h, cz + s * (d * 0.5 - 0.03), post, MB.WOOD)
		b.box(0.04, 0.045, d + 0.04, cx + s * (w * 0.5 - 0.03), st + h, cz, post, MB.WOOD)
	return st + h + 0.035

## Lime-washed skirting between the stilts on the two faces the camera sees.
static func _skirt(b: MB, x1: float, z1: float, w: float, d: float, h: float) -> void:
	b.box(w - 0.04, h, d - 0.04, x1 - w * 0.5, 0, z1 - d * 0.5, LIME.lightened(0.15), MB.PLASTER, Vector3.ZERO, 0.08)
	for k in int(w / 0.5):   # ventilation slots
		Models._h_card(b, 0.16, 0.055, x1 - 0.27 - k * 0.55, h * 0.42, z1 - 0.012, Color(0.25, 0.2, 0.17), MB.IRON)

## Strips of batik joined along the fall of the awning. The cloth gives between the seams,
## tucked over the two rails. Look up from under it and the pattern is still visible.
static func _sail(b: MB, x0: float, x1: float, zb: float, zf: float, yb: float, yf: float, n: int, c0: Color, c1: Color, sag := 0.05, lit := false) -> void:
	var w := (x1 - x0) / n
	var buf := b.solid
	for i in n:
		var c := c0 if i % 2 == 0 else c1
		var hem := c1 if i % 2 == 0 else c0
		if lit:
			hem = hem.lerp(LAMPC, 0.18)
		var fold := 0.009 + 0.004 * sin(i * 3.8)
		for side: float in [1.0, -1.0]:
			var start := b.mark()
			for k in 4:
				var t := k / 3.0
				var free := 4.0 * t * (1.0 - t)
				var z := lerpf(zb, zf, t)
				for j in 3:
					var u := j * 0.5
					var x := x0 + w * (i + u)
					var dip := sag + (fold if j == 1 else 0.0)
					var y := lerpf(yb, yf, t) - dip * free
					var dx := 4.0 * (1.0 - 2.0 * u) * fold * free / w
					var dz := (yb - yf + 4.0 * dip * (1.0 - 2.0 * t)) / (zf - zb)
					var shade := (1.0 if side > 0.0 else 0.78) - 0.09 * t - (0.04 * free if j != 1 else 0.0)
					buf.v.append(b.base * Vector3(x, y, z))
					buf.n.append((b.base.basis * Vector3(dx, 1, dz)).normalized() * side)
					buf.uv.append(Vector2(x, z))
					buf.uv2.append(Vector2(MB.CLOTH, 4.0))   # wind_sway: the belly rises with a gust
					buf.c.append(Color(c.r * shade, c.g * shade, c.b * shade, 1.0 - 0.16 * free))
			_sew(b, start, 4)
			# The bound scallops hang free below the front rail. The lamps behind them
			# light the stall; the hem itself casts no halo over the vendor's face.
			start = b.mark()
			for k in 3:
				for j in 3:
					var x := x0 + w * (i + j * 0.5)
					var drop := 0.043 + (0.031 if j == 1 else 0.0)
					var h := 0.0 if k == 0 else (drop - 0.009 if k == 1 else drop)
					var curl := h * (0.18 if j == 1 else 0.035)
					var dye := (c if k == 2 else hem).darkened(0.17 if k == 0 or side < 0.0 else 0.0)
					buf.v.append(b.base * Vector3(x, yf - h, zf + curl))
					buf.n.append((b.base.basis * Vector3(0, 0.12, 1)).normalized() * side)
					buf.uv.append(Vector2(x, h))
					buf.uv2.append(Vector2(MB.COTTON, 0))
					buf.c.append(Color(dye.r, dye.g, dye.b, 1.0 - 3.4 * h))
			_sew(b, start, 3)

## Join rows of three points with the winding of this side.
static func _sew(b: MB, start: int, rows: int) -> void:
	for k in rows - 1:
		for j in 2:
			var i := start + k * 3 + j
			b._face(b.solid, i, i + 1, i + 3)
			b._face(b.solid, i + 3, i + 1, i + 4)

## A soot-dark mouth behind a raised clay lip. The embers and the short flames share the
## building's work switch, so the lamps can stay lit after the stove has gone cold.
static func _firebox(b: MB, x: float, y: float, z: float, size := 1.0) -> void:
	var old := Models._h_in(b, x, y, z)
	b.base.basis = b.base.basis.scaled(Vector3.ONE * size)
	Models._c_arch(b, 0.156, 0.142, 0, 0, 0, Color(0.115, 0.075, 0.052))
	Models._c_archrim(b, 0.156, 0.142, 0, 0, 0.012, 0.014, CLAY.darkened(0.29), MB.CLAY)
	Models._c_arch(b, 0.122, 0.085, 0, 0.005, 0.003, Color(0.53, 0.13, 0.035), MB.FIRE)
	b.flame(0, 0.021, 0.012, 0.065, 0.081, 3)
	for k in 4:
		b.box(0.027, 0.017 + 0.006 * (k % 2), 0.021, k * 0.031 - 0.046, 0.005, 0.021, Color(0.21, 0.135, 0.09), MB.WOOD, Vector3(0, 0.12 * k, 0.24 * sin(k * 4.0)))
	b.box(0.18, 0.017, 0.05, 0, -0.012, 0.015, CLAY.darkened(0.15), MB.CLAY)
	b.base = old

## Hanging brass oil lamp; y is where it hangs from.
static func _oil(b: MB, x: float, y: float, z: float, s := 1.0) -> void:
	b.box(0.007, 0.07 * s, 0.007, x, y - 0.07 * s, z, WD, MB.WOOD)
	b.cyl(0.012 * s, 0.045 * s, 0.03 * s, x, y - 0.09 * s, z, BRASS, MB.GOLD, 6)
	b.flame(x, y - 0.153 * s, z, 0.03 * s, 0.075 * s, 1, 0, 0.0, 0.012, 0.0, true)
	b.cyl(0.034 * s, 0.012 * s, 0.02 * s, x, y - 0.172 * s, z, BRASS, MB.GOLD, 6)

## Little oil lamp standing on a table or on the ground.
static func _pelita(b: MB, x: float, y: float, z: float, s := 1.0) -> void:
	b.cyl(0.03 * s, 0.022 * s, 0.03 * s, x, y, z, CLAY, MB.CLAY, 5)
	b.flame(x, y + 0.029 * s, z, 0.024 * s, 0.085 * s, 1, 0, 0.0, 0.012, 0.0, true)

## Tall lamp post of the walkways: carved post, roofed lamp house. Shares its look with the street lamp.
static func _lamp(b: MB, x: float, z: float, h := 0.56, y := 0.0) -> void:
	var old := Models._h_in(b, x, y, z)
	Props.pelita(b, 0, 0, h)
	b.base = old

## Low bench or table: top on two legs.
static func _bench(b: MB, x: float, y: float, z: float, w: float, d: float, h: float, ry := 0.0, col := WL) -> void:
	var old := Models._h_in(b, x, y, z, ry)
	b.box(w, 0.028, d, 0, h - 0.028, 0, col, MB.WOOD)
	for s: float in [-1.0, 1.0]:
		b.box(0.03, h - 0.028, d * 0.8, s * (w * 0.5 - 0.045), 0, 0, col.darkened(0.35), MB.WOOD)
	b.base = old

static func _stool(b: MB, x: float, z: float, h := 0.12, col := WM) -> void:
	b.cyl(0.062, 0.05, h, x, 0, z, col, MB.WOOD, 6)

## Small stoppered jar.
static func _pot(b: MB, x: float, y: float, z: float, s: float, col: Color, mat := MB.GLAZE) -> void:
	b.lathe(PackedVector2Array([Vector2(0.026, 0) * s, Vector2(0.045, 0.04) * s, Vector2(0.02, 0.078) * s, Vector2(0.026, 0.092) * s]), x, y, z, col, mat, 6)

const JARC := [Color(0.94, 0.95, 0.96), Color(0.36, 0.52, 0.44), Color(0.55, 0.3, 0.18), Color(0.25, 0.4, 0.62), Color(0.78, 0.56, 0.24)]

## Row of n medicine jars.
static func _jars(b: MB, x0: float, x1: float, y: float, z: float, n: int, s := 0.9, k0 := 0) -> void:
	for k in n:
		_pot(b, lerpf(x0, x1, (k + 0.5) / n), y, z, s * (0.85 + 0.3 * Models._w_h(k + k0, 5)), JARC[(k + k0) % JARC.size()])

## Open rack of shelves (facing +z in the current frame) filled with jars.
static func _shelf(b: MB, w: float, rows: int, n: int, col: Color, gap := 0.15) -> void:
	for s: float in [-1.0, 1.0]:
		b.box(0.022, rows * gap + 0.06, 0.1, s * w * 0.5, 0, 0, col, MB.WOOD)
	for r in rows:
		b.box(w, 0.016, 0.1, 0, 0.04 + r * gap, 0, col.lightened(0.12), MB.WOOD)
		_jars(b, -w * 0.46, w * 0.46, 0.056 + r * gap, 0.01, n, 0.9, r * 3)

## Bunch of herbs hung upside down to dry.
static func _herb(b: MB, x: float, y: float, z: float, s: float, col: Color) -> void:
	b.sway = 0.25
	b.cyl(0.012 * s, 0.042 * s, 0.12 * s, x, y - 0.13 * s, z, col, MB.THATCH, 5)
	b.box(0.026 * s, 0.018 * s, 0.026 * s, x, y - 0.035 * s, z, RED)
	b.sway = 0.0

const HERBS := [Color(0.42, 0.58, 0.26), Color(0.72, 0.6, 0.3), Color(0.56, 0.42, 0.3), Color(0.35, 0.5, 0.3), Color(0.78, 0.45, 0.28), Color(0.6, 0.5, 0.62)]

static func _herbs(b: MB, p0: Vector3, p1: Vector3, n: int, s := 1.0) -> void:
	for k in n:
		var p := p0.lerp(p1, (k + 0.5) / n)
		_herb(b, p.x, p.y, p.z, s * (0.85 + 0.3 * Models._w_h(k, 8)), HERBS[k % HERBS.size()])

## Cooking pot on three stones over a fire.
static func _cook(b: MB, x: float, y: float, z: float, s := 1.0, pot := Color(0.4, 0.25, 0.19), food := Color(0.95, 0.92, 0.82)) -> void:
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		b.cyl(0.03 * s, 0.042 * s, 0.075 * s, x + cos(a) * 0.085 * s, y, z + sin(a) * 0.085 * s, STONEC.darkened(0.3), MB.DRESSED, 5)
	b.cyl(0.04 * s, 0.05 * s, 0.01 * s, x, y + 0.005, z, Color(1.0, 0.42, 0.1), MB.FIRE, 6)   # embers
	b.flame(x, y + 0.01, z, 0.11 * s, 0.13 * s, 5, 1, 0.45 * s, y + 0.012)
	b.lathe(PackedVector2Array([Vector2(0.05, 0) * s, Vector2(0.112, 0.055) * s, Vector2(0.1, 0.12) * s, Vector2(0.115, 0.14) * s]), x, y + 0.07 * s, z, pot, MB.GLAZE, 9)
	b.cyl(0.09 * s, 0.09 * s, 0.006, x, y + 0.208 * s, z, food, MB.COL, 8)
	b.smoke(x, y + 0.2 * s, z, Smoke.STEAM, 0.8 * s)

## Sleeping platform, head toward -z in its own frame: mattress, pillow, folded blanket and a tied-back mosquito net.
static func _bed(b: MB, x: float, y: float, z: float, ry: float, cloth: Color, net := true, frame := WM) -> void:
	var old := Models._h_in(b, x, y, z, ry)
	b.box(0.27, 0.075, 0.48, 0, 0, 0, frame, MB.WOOD)
	b.box(0.25, 0.035, 0.46, 0, 0.075, 0, LINEN, MB.COTTON, Vector3.ZERO, 0.1)
	b.box(0.255, 0.018, 0.2, 0, 0.104, 0.125, cloth, MB.CLOTH, Vector3.ZERO, 0.1)
	b.sph(0.05, 0, 0.125, -0.16, Color(1.0, 0.98, 0.94), MB.COTTON, Vector3(1.9, 0.6, 0.9), 6, 4, 0.0, 0, 0.12)
	if net:
		# white netting gathered at a ring above the pillow, drawn back to the two head corners
		var top := Vector3(0, 0.5, -0.24)
		b.sway = 0.12
		var wh := Color(0.97, 0.98, 0.95)
		for s: float in [-1.0, 1.0]:
			Models._w_poly(b, PackedVector3Array([top + Vector3(s * 0.1, 0, 0), Vector3(s * 0.15, 0.12, -0.05), Vector3(s * 0.155, 0.08, -0.245)]), wh, MB.LEAF, Vector3(s, 0.4, 0))
			Models._w_poly(b, PackedVector3Array([top + Vector3(s * 0.1, 0, 0), Vector3(s * 0.155, 0.08, -0.245), Vector3(0, 0.08, -0.25), top]), wh.darkened(0.06), MB.LEAF, Vector3(0, 0.2, 1))
		b.sway = 0.0
		b.box(0.22, 0.014, 0.022, 0, 0.495, -0.24, frame, MB.WOOD)   # stand: a rail as wide as the pillow, the head lies free below
	b.base = old

## Small shade tree. pal = dark, mid, light leaf colours.
static func _tree(b: MB, x: float, y: float, z: float, h: float, r: float, seed_: int, hue := 0.27, leaves := 26, blobs := 4) -> void:
	var old := Models._h_in(b, x, y, z)
	var rng := _rng(seed_)
	var bark := Color(0.5, 0.41, 0.32)
	b.lathe(PackedVector2Array([Vector2(0.1, 0), Vector2(0.055, h * 0.1), Vector2(0.045, h * 0.6)]), 0, -0.02, 0, bark, MB.WOOD, 6)
	var pal := [Color.from_hsv(hue + 0.05, 0.7, 0.26), Color.from_hsv(hue, 0.62, 0.52), Color.from_hsv(hue - 0.05, 0.58, 0.74)]
	b.sway = 0.35
	for i in blobs:
		var a := TAU * i / (blobs - 1.0) + 0.6
		var top := i == blobs - 1
		var c := Vector3(cos(a) * r * 0.55, h * (0.86 if top else 0.68), sin(a) * r * 0.55) if not top else Vector3(0, h * 0.86, 0)
		Props._mass(b, c, Vector3(r * 0.68, r * 0.46, r * 0.68), leaves, r * 0.42, pal, h * 0.5, h * 1.05, rng, 6)
	b.sway = 0.0
	b.base = old

## Frangipani (kemboja): grey forked limbs, whorls of leaves and white-and-gold flowers.
static func _kemboja(b: MB, x: float, y: float, z: float, h: float, seed_: int, petal := Color(1.0, 0.97, 0.9)) -> void:
	var old := Models._h_in(b, x, y, z)
	var rng := _rng(seed_)
	var bark := Color(0.62, 0.56, 0.5)
	var turn := rng.randf() * TAU
	var fork := Vector3(0.03, h * 0.34, 0.02)
	b.tube(PackedVector3Array([Vector3(0, -0.02, 0), fork]), 0.06, bark, MB.WOOD, 6, 0.045, 0.3, false)
	for i in 3:
		var a := turn + TAU * i / 3.0
		var d := Vector3(cos(a), 0, sin(a))
		var m := fork + d * h * 0.2 + Vector3(0, h * 0.24, 0)
		b.tube(PackedVector3Array([fork, m]), 0.04, bark, MB.WOOD, 5, 0.028, 0.3, false)
		for s: float in [-0.7, 0.0, 0.7]:
			var e := d.rotated(Vector3.UP, s)
			var tip := m + e * h * 0.17 + Vector3(0, h * (0.27 if s == 0.0 else 0.16), 0)
			b.tube(PackedVector3Array([m, tip]), 0.026, bark, MB.WOOD, 4, 0.018, 0.3, false)
			b.sway = 0.3
			for q in 7:
				var l := Vector3(cos(TAU * q / 7.0), 0, sin(TAU * q / 7.0))
				var g := Color(0.22, 0.45, 0.18).lerp(Color(0.5, 0.7, 0.3), rng.randf())
				Props._leaf(b, tip, tip + l * h * 0.17 + Vector3(0, h * 0.035, 0), Vector3(-l.z, 0, l.x) * h * 0.034, Vector3(l.x * 0.4, 1, l.z * 0.4), g.darkened(0.3), g, 0.6)
			for q in 2:
				Props._flower(b, tip + Vector3(0.05 * (q * 2 - 1), h * 0.05, 0.04), Vector3(0.45, 1, 0.45).normalized(), 0.052, petal, Color(1.0, 0.78, 0.2))
			b.sway = 0.0
	b.base = old

## Fallen petals and small ground flowers.
static func _petals(b: MB, x0: float, z0: float, x1: float, z1: float, y: float, n: int, col: Color, k0 := 0) -> void:
	for k in n:
		var x := lerpf(x0, x1, Models._w_h(k + k0, 31))
		var z := lerpf(z0, z1, Models._w_h(k + k0, 32))
		Models._w_poly(b, PackedVector3Array([Vector3(x, y, z - 0.018), Vector3(x + 0.018, y, z), Vector3(x, y, z + 0.018), Vector3(x - 0.018, y, z)]), col, MB.LEAF, Vector3.UP)

## A plant from the shared kit at any height and scale.
static func _plant(b: MB, fn: String, x: float, y: float, z: float, s: float, seed_: int) -> void:
	var old := b.base
	b.base = old * Transform3D(Basis.from_scale(Vector3(s, s, s)), Vector3(x, y, z))
	Callable(Props, fn).call(b, _rng(seed_))
	b.base = old

## Pair of sandals (selipar) left at the foot of the steps.
static func _sandals(b: MB, x: float, z: float, col: Color, ry := 0.0) -> void:
	for s: float in [-1.0, 1.0]:
		b.box(0.028, 0.012, 0.07, x + s * 0.022, 0.005, z, col, MB.LEATHER, Vector3(0, ry, 0))

## Open book on a folding rest (rehal); the reader sits on its +x side when ry = 0.
static func _rehal(b: MB, x: float, y: float, z: float, ry := 0.0) -> void:
	var old := Models._h_in(b, x, y, z, ry)
	for s: float in [-1.0, 1.0]:
		b.box(0.13, 0.012, 0.1, 0, 0.032, 0, Color(0.6, 0.36, 0.18), MB.WOOD, Vector3(0, 0, s * 0.5))
		b.box(0.06, 0.008, 0.085, s * 0.034, 0.055, 0, Color(0.98, 0.95, 0.86), MB.COL, Vector3(0, 0, s * 0.42), 0.0)
	b.base = old

## Moon kite (wau bulan) in the plane facing +z of the current frame, about 0.5 s high.
static func _wau(b: MB, s: float, c0: Color, c1: Color) -> void:
	var f := Vector3(0, 0, 1)
	var wing := PackedVector3Array()
	for p: Vector2 in [Vector2(-0.25, 0.1), Vector2(-0.12, 0.05), Vector2(0.12, 0.05), Vector2(0.25, 0.1), Vector2(0.15, 0.17), Vector2(0, 0.19), Vector2(-0.15, 0.17)]:
		wing.append(Vector3(p.x, p.y, 0) * s)
	Models._w_poly(b, wing, c0, MB.LEAF, f)
	Models._w_poly(b, PackedVector3Array([Vector3(-0.14, 0.085, 0.006) * s, Vector3(0, 0.07, 0.006) * s, Vector3(0.14, 0.085, 0.006) * s, Vector3(0, 0.165, 0.006) * s]), c1, MB.LEAF, f)
	Models._w_poly(b, PackedVector3Array([Vector3(-0.022, 0.06, 0.002) * s, Vector3(0.022, 0.06, 0.002) * s, Vector3(0.022, -0.16, 0.002) * s, Vector3(-0.022, -0.16, 0.002) * s]), WL, MB.LEAF, f)
	Models._w_poly(b, PackedVector3Array([Vector3(0, 0.26, 0.004) * s, Vector3(0.03, 0.2, 0.004) * s, Vector3(0, 0.17, 0.004) * s, Vector3(-0.03, 0.2, 0.004) * s]), c1, MB.LEAF, f)
	# crescent tail
	for q: float in [-1.0, 1.0]:
		Models._w_poly(b, PackedVector3Array([Vector3(0, -0.2, 0.004) * s, Vector3(0, -0.13, 0.004) * s, Vector3(q * 0.09, -0.12, 0.004) * s, Vector3(q * 0.15, -0.03, 0.004) * s, Vector3(q * 0.14, -0.13, 0.004) * s, Vector3(q * 0.08, -0.19, 0.004) * s]), c0, MB.LEAF, f)
		b.sway = 0.4
		Models._w_poly(b, PackedVector3Array([Vector3(q * 0.25, 0.1, 0.004) * s, Vector3(q * 0.265, 0.02, 0.004) * s, Vector3(q * 0.235, 0.02, 0.004) * s]), c1, MB.LEAF, f)
		b.sway = 0.0

## Low wall of stones with a lime coping, between two points.
static func _wall(b: MB, x0: float, z0: float, x1: float, z1: float, h := 0.2, cap := LIME, y := 0.0) -> void:
	var v := Vector2(x1 - x0, z1 - z0)
	var old := Models._h_in(b, (x0 + x1) * 0.5, y, (z0 + z1) * 0.5, -atan2(v.y, v.x))
	b.box(v.length(), h, 0.085, 0, 0, 0, Color(0.72, 0.7, 0.65), MB.STONE, Vector3.ZERO, 0.1)
	b.box(v.length() + 0.02, 0.03, 0.115, 0, h, 0, cap, MB.LIMEWASH, Vector3.ZERO, 0.1)
	b.base = old

# ---------- tabib: the healer's house ----------

## The sick-bay beside the healer's house (from level 2): where its cots stand (see Agents._spots).
const TABIB_COTS := [[], [0.95], [0.93, 1.19]]
const TABIB_COT_X := 1.62
const TABIB_COT_Y := 0.29

static func tabib(b: MB, lvl: int) -> void:
	# people: healer sits (0.5, 0.36, 1.45) facing +x; patient lies on the couch (0.96, 0.47, 1.4), head toward -x;
	# a relative stands (1.22, 0.35, 1.58); someone pounding (0.5, 0, 1.98); gardener (1.36, 0, 1.5). Entrance: steps at x 1.15, z 1.68..2.
	var post := _post(lvl)
	var trim: Color = [Color(0.62, 0.48, 0.32), Color(0.93, 0.86, 0.68), Color(0.88, 0.68, 0.36)][lvl - 1]
	var paint: Color = [Color(0.45, 0.42, 0.26), Color(0.26, 0.5, 0.34), Color(0.2, 0.46, 0.34)][lvl - 1]
	var wall: Color = [Color(0.85, 0.72, 0.48), Color(0.88, 0.78, 0.55), Color(0.76, 0.48, 0.28)][lvl - 1]
	var st := 0.3
	var fy := st + 0.05
	var roof := Models._th(1)
	var cx := 0.76
	var wh := 0.56 + 0.03 * lvl
	Models._house(b, cx, 0.6, 1.14, 0.74, st, wh, 0.56 + 0.05 * lvl, wall, roof, false, 0.12, MB.WEAVE if lvl < 3 else MB.WOOD, _ro(trim, lvl, {"ox": 0.3, "oz": 0.34, "dado": paint.darkened(0.1)}))
	Models._window(b, cx + 0.57, fy + 0.18, 0.62, 0.18, 0.2, true, paint)
	Models._door(b, 1.12, fy, 0.97, 0.2, 0.36, true, paint)
	# consulting verandah: only its back half is roofed, so the couch lies in the light
	Models._h_deck(b, cx, 1.33, 1.22, 0.72, st, post)
	for k in 3:
		Models._h_col(b, 0.21 + 0.55 * k, fy, 1.26, 0.5, post, 0.02, trim)   # stand: clear of the patient's head
	Models._h_lean(b, cx, 0.95, 1.3, 0.44, fy + 0.66, 0.13, roof.darkened(0.06), trim)
	_herbs(b, Vector3(0.2, fy + 0.52, 1.29), Vector3(1.36, fy + 0.52, 1.29), 3 + lvl * 2, 1.2)
	Models._h_rail(b, 0.18, 1.66, 0.95, 1.66, fy, 0.13, post, trim if lvl >= 2 else Models.NOC, 0.38)
	# the patient's couch and the mats
	var old := Models._h_in(b, 0.96, fy, 1.4, PI * 0.5)
	b.box(0.24, 0.085, 0.46, 0, 0, 0, WM, MB.WOOD)
	b.box(0.22, 0.03, 0.44, 0, 0.085, 0, LINEN, MB.COTTON)
	b.box(0.225, 0.016, 0.18, 0, 0.108, 0.12, Color(0.3, 0.55, 0.5), MB.CLOTH)
	b.box(0.16, 0.035, 0.08, 0, 0.115, -0.165, Color(1, 0.98, 0.94), MB.COTTON)
	b.base = old
	_mat(b, 0.5, fy, 1.42, 0.34, 0.38, paint)
	# medicine tray, bowl and a brass water ewer beside the healer
	b.cyl(0.075, 0.06, 0.02, 0.58, fy + 0.012, 1.5, BRASS, MB.GOLD, 8)
	_pot(b, 0.56, fy + 0.03, 1.49, 0.6, JARC[0])
	_pot(b, 0.61, fy + 0.03, 1.52, 0.5, JARC[2])
	# rack of herb jars at the sunny end of the verandah
	old = Models._h_in(b, 0.22, fy, 1.43, PI * 0.5)
	_shelf(b, 0.4, 1 + mini(lvl, 2), 3 if lvl == 1 else 4, post, 0.14)
	b.base = old
	_oil(b, 0.76, fy + 0.52, 1.2, 0.95)
	Models._stairs(b, 1.15, 1.68, 0.24, st, 3 if lvl < 2 else 2, lvl >= 2)
	if lvl == 1:
		_pot(b, 0.78, 0, 1.84, 2.4, Color(0.5, 0.29, 0.18))
	else:
		Props.tempayan(b, 0.78, 0, 1.82, Color(0.36, 0.44, 0.4))
	# decoction simmering on a small fire, mortar and grinding slab
	_cook(b, 0.2, 0, 1.83, 0.85, CLAY.darkened(0.25), Color(0.35, 0.42, 0.18))
	Props.lesung(b, 0.5, 0, 1.86)
	# medicine garden in a raised bed: lemongrass, turmeric, pandan
	var z0: float = [1.2, 1.2, 1.4][lvl - 1]   # (the sick-bay takes the back of it)
	b.box(0.44, 0.07, 1.9 - z0, 1.7, 0, (1.9 + z0) * 0.5, Color(0.4, 0.28, 0.19), MB.EARTH)
	for z: float in [z0, 1.92]:
		b.box(0.5, 0.09, 0.04, 1.7, 0, z, WM if lvl < 3 else STONEC, MB.WOOD if lvl < 3 else MB.STONE)
	for x: float in [1.46, 1.94]:
		b.box(0.04, 0.09, 1.92 - z0, x, 0, (z0 + 1.92) * 0.5, WM if lvl < 3 else STONEC, MB.WOOD if lvl < 3 else MB.STONE)
	b.sway = 0.5
	for k in 3:   # lemongrass
		Models._w_blades(b, 1.56 + k * 0.14, 0.06, 1.82, 8, 0.22, 20 + k, Color(0.55, 0.7, 0.32), 0.03)
	for k in (3 if lvl == 1 else 6):   # turmeric: broad leaves, yellow flower spikes
		var x := 1.56 + (k % 3) * 0.14
		var z := 1.62 - floorf(k / 3.0) * 0.13
		for q in (2 if lvl == 1 else 3):
			b.frond(0.19, 0.06, 0.6, x, 0.07, z, TAU * q / 3.0 + k, 1.1, Color(0.32, 0.58, 0.24), Color(0.56, 0.75, 0.3), true, 0.2)
	b.sway = 0.0
	if lvl >= 2:
		_plant(b, "pandan", 1.7, 0.02, z0 + 0.1, 0.42 if lvl == 2 else 0.3, 3)
	else:
		Models._w_blades(b, 1.7, 0.06, 1.33, 14, 0.24, 31, Color(0.4, 0.62, 0.26), 0.06)
	if lvl == 1:
		return
	# --- level 2: a second treatment room for the midwife, a drying tray, a lamp by the steps
	Models._house(b, 1.62, 0.52, 0.5, 0.56, st - 0.06, 0.44, 0.34, wall.darkened(0.06), roof.darkened(0.05), true, 0.06, MB.WEAVE if lvl < 3 else MB.WOOD, _ro(trim, lvl, {"ox": 0.24, "oz": 0.22, "dado": paint.darkened(0.1)}))
	Models._window(b, 1.62, st + 0.13, 0.8, 0.17, 0.17, false, paint)
	Models._window(b, 1.87, st + 0.13, 0.52, 0.17, 0.17, true, paint)
	_lamp(b, 0.96, 1.94, 0.5)
	Models._w_tray(b, 0.38, 0.0, 1.72, 0.1, TURMERIC)
	# the sick-bay: an open verandah before that room, with a cot for every bed the healer has more
	var sd := 0.32 if lvl == 2 else 0.56
	Models._h_deck(b, TABIB_COT_X, 0.8 + sd * 0.5, 0.52, sd, TABIB_COT_Y - 0.05, post)
	for s: float in [-1.0, 1.0]:
		Models._h_col(b, TABIB_COT_X + s * 0.235, TABIB_COT_Y, 0.8 + sd - 0.03, 0.4, post, 0.018, trim)
	Models._h_lean(b, TABIB_COT_X, 0.79, 0.6, sd + 0.06, TABIB_COT_Y + 0.5, 0.1, roof.darkened(0.06), trim)
	for z: float in TABIB_COTS[lvl - 1]:
		var was := Models._h_in(b, TABIB_COT_X, TABIB_COT_Y, z, PI * 0.5)
		b.box(0.22, 0.075, 0.44, 0, 0, 0, WM, MB.WOOD)
		b.box(0.2, 0.028, 0.42, 0, 0.075, 0, LINEN, MB.COTTON)
		b.box(0.205, 0.015, 0.17, 0, 0.097, 0.115, Color(0.3, 0.55, 0.5) if z < 1.0 else Color(0.62, 0.4, 0.3), MB.CLOTH)
		b.box(0.15, 0.032, 0.075, 0, 0.103, -0.16, Color(1, 0.98, 0.94), MB.COTTON)
		b.base = was
	if lvl == 2:
		return
	# --- level 3: raised ventilating roof, gilded crest, carved panels, more jars, a paved apron
	var ry := fy + wh + 0.44
	Models._h_vent(b, cx, ry, 0.6, 0.5, 0.3, 0.13, 0.26, wall, roof, _ro(trim, lvl, {"vent": false}), trim)
	Models._w_bud(b, cx, ry + 0.44, 0.6, 1.0)
	b.box(1.12, 0.06, 0.02, cx, fy + 0.47, 1.325, trim, MB.CARVE)
	_oil(b, 0.28, fy + 0.52, 1.42, 0.95)
	_oil(b, 1.3, fy + 0.52, 1.42, 0.95)
	b.box(0.62, 0.02, 0.22, 1.1, 0, 1.88, STONEC.lightened(0.1), MB.STONE)
	_pot(b, 1.32, 0.02, 1.62, 2.2, JARC[0])

# ---------- hospital: the royal infirmary ----------

static func hospital(b: MB, lvl: int) -> void:
	# people: patients lie on the beds (mattress top y 0.41). Long ward, heads toward -z: level 1 x 0.42 / 0.78 / 1.14 / 1.88 / 2.22 / 2.56, z 1.07;
	# levels 2-3 x 1.26 / 1.86 / 2.18, z 0.95. Side wing (levels 2-3), heads toward -x: x 0.78, z 1.46 / 1.77 / 2.08.
	# physician on the ward mat (1.51, 0.3, 1.07), levels 2-3 (1.56, 0.3, 0.95); dispenser (2.62, 0.3, 0.8) from level 2; porridge cook (0.95, 0, 2.6);
	# court (1.3..2.2, 0.02, 1.8..2.7). Entrance: front edge at x 1.6 to the steps at x 1.51 / 1.56, foot at z 1.72 (level 1) or 1.6.
	var post := _post(lvl)
	var trim: Color = [Color(0.66, 0.52, 0.34), Color(0.95, 0.9, 0.76), Color(0.9, 0.72, 0.4)][lvl - 1]
	var st := 0.3
	var roof := Models._th(1)
	var h := 0.82 + 0.02 * lvl
	var cloths := [Color(0.3, 0.58, 0.62), Color(0.86, 0.5, 0.42), Color(0.42, 0.6, 0.36), Color(0.88, 0.68, 0.3), Color(0.5, 0.42, 0.66)]
	var ro := _ro(trim, lvl, {"gable": Color(0.82, 0.76, 0.62), "lit": false})
	if lvl >= 3:
		ro.merge({"mat": MB.TILE, "cap": LIME, "cmat": MB.PLASTER, "fcol": ROYAL}, true)
		roof = TILEC
	# court
	if lvl >= 2:
		_pad(b, 1.12, 1.3, 2.92, 2.94, 0.02, Color(0.72, 0.62, 0.45) if lvl == 2 else Color(0.68, 0.64, 0.57), MB.EARTH if lvl == 2 else MB.STONE)
	# the long ward: lime-washed base, woven back wall, open front
	var x0 := 0.2 if lvl == 1 else 0.14
	var x1 := 2.8 if lvl == 1 else 2.86
	var zb := 0.3 if lvl == 1 else 0.2
	var zf := 1.34 if lvl == 1 else 1.22
	_skirt(b, x1, zf, x1 - x0, zf - zb, st - 0.07)
	var ry := _hall(b, x0, zb, x1, zf, st, h, post, trim, 0.62)
	Models._h_blinds(b, (x0 + x1) * 0.5, st, zb + 0.03, x1 - x0 - 0.06, h, 4, post, Color(0.9, 0.82, 0.62))
	b.box(0.03, h, zf - zb, x0 + 0.02, st, (zb + zf) * 0.5, Color(0.9, 0.82, 0.62), MB.WEAVE)
	Models._h_roof(b, x1 - x0 + 0.3, 0.56, zf - zb + 0.24, (x0 + x1) * 0.5, ry, (zb + zf) * 0.5, roof, false, 0.12, ro)
	var bz := zf - 0.27
	var row := [0.42, 0.78, 1.14, 1.88, 2.22, 2.56] if lvl == 1 else [1.26, 1.86, 2.18]
	for k in row.size():
		_bed(b, row[k], st, bz, 0.0, cloths[k % 5])
	# physician's mat and a lamp in the middle of the ward
	_mat(b, 1.51 if lvl == 1 else 1.56, st, bz, 0.26, 0.4, TEAL)
	Models._stairs(b, 1.51 if lvl == 1 else 1.56, zf + 0.03, 0.32, st, 3, lvl >= 2)
	for k in 3:
		_oil(b, lerpf(x0 + (0.42 if lvl == 1 else 1.2), x1 - 0.3, k * 0.5), ry - 0.05, zf + 0.09, 0.95)
	# white pennants with a green leaf: the sign of the healing house
	for x: float in ([0.12, 2.9] if lvl == 1 else [1.12]):
		var bx: float = x
		var bzz := zf + 0.22 if lvl == 1 else 2.92
		b.cyl(0.012, 0.018, 1.2, bx, 0, bzz, WM, MB.WOOD, 5)
		b.sway = 0.4
		Models._h_card(b, 0.17, 0.52, bx - 0.1, 0.64, bzz, LINEN, MB.LEAF, 1.0, 0.05)
		Models._w_poly(b, PackedVector3Array([Vector3(bx - 0.1, 0.8, bzz + 0.006), Vector3(bx - 0.05, 0.9, bzz + 0.006), Vector3(bx - 0.1, 1.02, bzz + 0.006), Vector3(bx - 0.15, 0.9, bzz + 0.006)]), Color(0.2, 0.55, 0.32), MB.LEAF, Vector3(0, 0, 1))
		b.sway = 0.0
		b.box(0.2, 0.016, 0.016, bx - 0.09, 1.16, bzz, WM, MB.WOOD)
	# cook-shed where the rice porridge simmers
	var kx := 0.52
	var kz := 2.45 if lvl == 1 else 2.62
	_pad(b, kx - 0.34, kz - 0.27, kx + 0.34, kz + 0.3, 0.025, EARTH.lightened(0.15))
	for q: Vector2 in [Vector2(-0.29, -0.2), Vector2(0.29, -0.2), Vector2(-0.29, 0.22), Vector2(0.29, 0.22)]:
		b.cyl(0.02, 0.024, 0.66 if q.y > 0 else 0.76, kx + q.x, 0, kz + q.y, post, MB.WOOD, 5)
	Models._h_lean(b, kx, kz - 0.3, 0.8, 0.42 if lvl < 3 else 0.46, 0.86, 0.13, Models._th(0), trim)
	_cook(b, kx - 0.1, 0.025, kz + 0.14, 1.15)
	_bench(b, kx + 0.2, 0.025, kz + 0.06, 0.24, 0.17, 0.2, PI * 0.5)
	for k in 3:   # bowls of porridge
		b.cyl(0.035, 0.02, 0.025, kx + 0.2, 0.225, kz - 0.02 + k * 0.08, LINEN, MB.GLAZE, 7)
	Props.firewood(b, kx - 0.24, 0.025, kz - 0.1, 0.0)
	# bathing place: stone floor, water jars, bamboo screens on the far sides
	var wx := 2.5
	var wz := 2.4 if lvl == 1 else 2.52
	b.box(0.66, 0.045, 0.6, wx, 0, wz, STONEC, MB.STONE)
	b.box(0.66, 0.42, 0.022, wx, 0.04, wz - 0.29, BAMBOO, MB.WEAVE)
	b.box(0.022, 0.42, 0.6, wx - 0.32, 0.04, wz, BAMBOO.darkened(0.06), MB.WEAVE)
	for q: Vector2 in [Vector2(-0.32, -0.29), Vector2(0.32, -0.29), Vector2(-0.32, 0.29)]:
		b.box(0.04, 0.5, 0.04, wx + q.x, 0, wz + q.y, post, MB.WOOD)
	Props.tempayan(b, wx + 0.18, 0.045, wz - 0.14, Color(0.3, 0.42, 0.44))
	Props.tempayan(b, wx - 0.08, 0.045, wz - 0.14, Color(0.5, 0.29, 0.18))
	b.cyl(0.05, 0.04, 0.07, wx + 0.02, 0.045, wz + 0.1, WL, MB.WOOD, 7)
	_bench(b, wx - 0.2, 0.045, wz + 0.1, 0.3, 0.12, 0.12, PI * 0.5)
	for k in 2:   # towels over the screen
		b.box(0.13, 0.16, 0.034, wx - 0.12 + k * 0.24, 0.31, wz - 0.29, LINEN if k == 0 else cloths[0], MB.CLOTH)
	if lvl == 1:
		_tree(b, 0.24, 0, 1.92, 1.0, 0.36, 5, 0.27, 20)
		_bench(b, 1.95, 0, 2.02, 0.5, 0.16, 0.14)
		for k in 4:
			b.cyl(0.13, 0.14, 0.02, 1.51 + 0.05 * (k % 2), 0, 1.86 + k * 0.29, STONEC, MB.DRESSED, 7)
		_herbs(b, Vector3(1.3, st + h - 0.03, zf + 0.05), Vector3(1.75, st + h - 0.03, zf + 0.05), 4, 0.9)
		return
	# --- level 2: a second wing along the court, dispensary counter, shade tree
	var wx1 := 1.06
	_skirt(b, wx1, 2.18, wx1 - 0.14, 2.18 - zf, st - 0.07)
	var r2 := _hall(b, 0.14, zf + 0.08, wx1, 2.18, st, h - 0.02, post, trim, 0.5)
	b.box(0.03, h, 2.18 - zf, 0.16, st, (zf + 2.18) * 0.5, Color(0.9, 0.82, 0.62), MB.WEAVE)
	Models._h_roof(b, 1.42, 0.5, wx1 - 0.14 + 0.3, 0.6, r2, 1.64, roof.darkened(0.05), true, 0.1, ro)
	for k in 3:
		_bed(b, wx1 - 0.28, st, zf + 0.23 + k * 0.3, PI * 0.5, cloths[(k + 3) % 5])
	# dispensary: the last bay of the long ward, with counter, scales and a wall of jars
	b.box(0.03, h * 0.9, zf - zb - 0.05, 2.38, st, (zb + zf) * 0.5, Color(0.92, 0.86, 0.7), MB.PLASTER)
	b.box(0.42, 0.22, 0.13, 2.61, st, zf - 0.1, Color(0.5, 0.3, 0.18), MB.WOOD)
	b.box(0.46, 0.024, 0.17, 2.61, st + 0.22, zf - 0.1, WL, MB.WOOD)
	Models._h_card(b, 0.38, 0.15, 2.61, st + 0.03, zf - 0.03, trim, MB.CARVE)
	_jars(b, 2.66, 2.83, st + 0.244, zf - 0.09, 2, 0.95, 1)
	b.box(0.012, 0.15, 0.012, 2.5, st + 0.244, zf - 0.1, BRASS, MB.GOLD)   # balance scales
	b.box(0.15, 0.01, 0.01, 2.5, st + 0.384, zf - 0.1, BRASS, MB.GOLD)
	for s: float in [-1.0, 1.0]:
		b.box(0.004, 0.06, 0.004, 2.5 + s * 0.07, st + 0.325, zf - 0.1, BRASS)
		b.cyl(0.032, 0.018, 0.014, 2.5 + s * 0.07, st + 0.312, zf - 0.1, BRASS, MB.GOLD, 6)
	var old := Models._h_in(b, 2.8, st, 0.72, PI * 0.5)
	_shelf(b, 0.5, 3, 5, post, 0.17)
	b.base = old
	_tree(b, 1.3, 0.0, 1.5, 1.45, 0.4, 5, 0.27, 24)
	_bench(b, 2.3, 0.02, 1.62, 0.44, 0.15, 0.14)
	if lvl == 2:
		_bench(b, 1.3, 0.02, 2.3, 0.42, 0.15, 0.14, PI * 0.5)
	_oil(b, wx1 + 0.1, r2 - 0.05, 1.74, 0.95)
	_herbs(b, Vector3(2.42, st + h - 0.03, zf + 0.05), Vector3(2.82, st + h - 0.03, zf + 0.05), 4, 0.9)
	for q: Array in ([[1.24, 2.86, 0.0], [2.02, 2.86, 0.0]] if lvl == 2 else [[2.8, 1.52, 0.0]]):
		_lamp(b, q[0], q[1], 0.5, 0.02)
	if lvl == 2:
		Props.fence(b, 1.0, 2.94, 1.24, 2.94, 0.2, WL)
		Props.fence(b, 2.02, 2.94, 2.94, 2.94, 0.2, WL)
		return
	# --- level 3: raised clerestory, carved screens, gilded finial, covered walkway, garden wall
	b.box(1.28, 0.26, 0.4, 1.5, ry + 0.28, (zb + zf) * 0.5, LIME, MB.PLASTER)
	Models._h_clere(b, 1.5, ry + 0.33, (zb + zf) * 0.5, 1.28, 0.4, 0.17, 5, trim, post)
	Models._h_roof(b, 1.62, 0.34, 0.74, 1.5, ry + 0.52, (zb + zf) * 0.5, roof, false, 0.12, ro)
	Models._w_bud(b, 1.5, ry + 0.89, (zb + zf) * 0.5, 1.3)
	b.box(x1 - x0 - 0.1, 0.07, 0.02, (x0 + x1) * 0.5, st + h - 0.08, zf + 0.005, trim, MB.CARVE)
	b.box(0.02, 0.07, 0.86, wx1 + 0.005, st + h - 0.1, 1.72, trim, MB.CARVE)
	_wall(b, 1.02, 2.93, 1.3, 2.93, 0.18, LIME.lightened(0.2))
	_wall(b, 1.96, 2.93, 2.95, 2.93, 0.18, LIME.lightened(0.2))
	# covered walkway (serambi) from the street to the ward steps, lamps along it
	for x: float in [1.36, 1.88]:
		for z: float in [1.84, 2.36, 2.88]:
			Models._h_col(b, x, 0.02, z, 0.67, post, 0.022, trim)
		b.box(0.04, 0.04, 1.12, x, 0.69, 2.36, post, MB.WOOD)
		b.box(0.02, 0.07, 1.04, x, 0.62, 2.36, trim, MB.CARVE)
		_oil(b, x + 0.06, 0.71, 2.1, 0.95)
		_oil(b, x + 0.06, 0.71, 2.62, 0.95)
	Models._h_roof(b, 1.34, 0.2, 0.74, 1.62, 0.73, 2.34, roof, true, 0.06, ro.merged({"fin": false}, true))
	Models._finial(b, 1.62, 1.01, 3.0, true, ROYAL)
	for k in 3:   # paved walk with a lotus basin
		b.box(0.36, 0.012, 0.36, 1.62, 0.02, 1.98 + k * 0.39, Color(0.86, 0.6, 0.44) if k % 2 == 0 else Color(0.92, 0.86, 0.74), MB.BRICK)
	_plant(b, "bush", 2.02, 0.02, 1.98, 0.42, 7)
	Props.plant_pot(b, 2.78, 0.02, 1.96, JARC[0])

# ---------- sekolah: the hall of learning ----------

static func sekolah(b: MB, lvl: int) -> void:
	# people: teacher on the dais (0.4, 0.33, 1.44) facing +x; six pupils on the mats x 0.84 / 1.18 / 1.52, z 1.32 / 1.70, y 0.29, facing -x;
	# tops or silat in the ring (1.36, 0.02, 2.56), radius 0.3; congkak players (1.56, 0, 2.18), at level 3 (1.56, 0, 2.68);
	# drummer (0.36, 0, 2.45), at level 3 (1.55, 0, 2.3). Entrance: front edge at x 1.0, steps z 1.98..2.31, deck gap x 0.8..1.2.
	var post: Color = [WD, Color(0.2, 0.42, 0.5), Color(0.5, 0.17, 0.13)][lvl - 1]
	var trim: Color = [Color(0.72, 0.56, 0.34), Color(0.97, 0.84, 0.5), Color(0.95, 0.74, 0.34)][lvl - 1]
	var st := 0.28
	var roof := Models._th(1)
	var h := 0.66
	# swept yard
	_pad(b, 0.06, 2.0, 1.94, 2.95, 0.015, Color(0.7, 0.56, 0.38) if lvl < 3 else Color(0.74, 0.61, 0.42))
	# hall: open on the two sides toward the yard, sun deck in front
	var ry := _hall(b, 0.18, 0.28, 1.82, 1.26, st, h, post, trim, 0.55)
	Models._h_blinds(b, 1.0, st, 0.31, 1.58, h, 3, post, Color(0.88, 0.76, 0.52))
	Models._h_blinds(b, 0.21, st, 0.77, 0.92, h, 2, post, Color(0.88, 0.76, 0.52), true)
	var rh := 0.56
	var ro := _ro(trim, lvl, {"gable": Color(0.6, 0.42, 0.26), "vent": lvl >= 2})
	Models._h_roof(b, 1.94, rh, 1.24, 1.0, ry, 0.77, roof, false, 0.14, ro)
	Models._h_deck(b, 1.0, 1.62, 1.7, 0.7, st - 0.05, post)
	b.box(1.72, 0.012, 0.02, 1.0, st - 0.005, 1.97, trim, MB.WOOD)
	Models._h_rail(b, 0.17, 1.95, 0.8, 1.95, st, 0.13, post, trim if lvl >= 2 else Models.NOC, 0.32)
	Models._h_rail(b, 1.2, 1.95, 1.83, 1.95, st, 0.13, post, trim if lvl >= 2 else Models.NOC, 0.32)
	Models._stairs(b, 1.0, 1.98, 0.3, st, 3, lvl >= 2)
	# teacher's seat: cushion on a dais, book-rest, writing board behind
	b.box(0.34, 0.035, 0.36, 0.43, st, 1.44, WM, MB.WOOD)
	_mat(b, 0.43, st + 0.035, 1.44, 0.3, 0.32, RED)
	b.box(0.15, 0.03, 0.17, 0.4, st + 0.045, 1.44, ROYAL, MB.SONGKET)
	_rehal(b, 0.55, st + 0.05, 1.44)
	var old := Models._h_in(b, 0.24, st, 1.44, PI * 0.5)
	for s: float in [-1.0, 1.0]:
		b.box(0.022, 0.46, 0.022, s * 0.22, 0, 0, post, MB.WOOD)
	b.box(0.46, 0.27, 0.02, 0, 0.17, 0, WM.darkened(0.15), MB.WOOD)
	b.box(0.41, 0.225, 0.008, 0, 0.192, 0.01, Color(0.17, 0.22, 0.2), MB.WOOD)
	for k in 5:   # chalk marks: a drawing of a kite, and strokes
		Models._h_card(b, 0.12 - 0.02 * (k % 3), 0.012, 0.08 - 0.01 * (k % 2), 0.225 + k * 0.036, 0.02, Color(0.95, 0.95, 0.9))
	Models._w_poly(b, PackedVector3Array([Vector3(-0.1, 0.23, 0.02), Vector3(-0.05, 0.3, 0.02), Vector3(-0.1, 0.38, 0.02), Vector3(-0.15, 0.3, 0.02)]), Color(0.98, 0.82, 0.4), MB.COL, Vector3(0, 0, 1))
	b.base = old
	# pupils' mats, each with a book-rest or a slate
	var mats := [RED, TEAL, TURMERIC, INDIGO, LEAFG, Color(0.75, 0.35, 0.5)]
	for r in 2:
		for k in 3:
			var x := 0.84 + k * 0.34
			var z := 1.32 + r * 0.38
			_mat(b, x, st, z, 0.24, 0.27, mats[(k + r * 3) % 6])
			if (k + r) % 3 != 2:
				_rehal(b, x - 0.08, st + 0.01, z)
			else:
				b.box(0.1, 0.012, 0.13, x - 0.08, st + 0.012, z, WM, MB.WOOD)
				b.box(0.08, 0.004, 0.11, x - 0.08, st + 0.024, z, Color(0.2, 0.24, 0.24), MB.WOOD)
	# rack of scrolls and palm-leaf books at the open right end
	old = Models._h_in(b, 1.74, st, 0.74, PI * 0.5)
	for s: float in [-1.0, 1.0]:
		b.box(0.022, 0.46, 0.12, s * 0.3, 0, 0, post, MB.WOOD)
	for r in 3:
		b.box(0.6, 0.016, 0.12, 0, 0.03 + r * 0.15, 0, WL, MB.WOOD)
		for k in 6:
			var c: Color = mats[(k * 2 + r) % 6]
			if (k + r) % 2 == 0:
				b.box(0.065, 0.05 + 0.03 * Models._w_h(k + r * 6, 2), 0.09, -0.24 + k * 0.095, 0.046 + r * 0.15, 0.01, c, MB.LEATHER)
			else:
				b.cyl(0.026, 0.026, 0.11, -0.24 + k * 0.095, 0.072 + r * 0.15, -0.045, Color(0.94, 0.86, 0.64), MB.COTTON, 6, Vector3(PI * 0.5, 0, 0))
	b.base = old
	# drum that calls the pupils, hung in a frame
	old = Models._h_in(b, 0.36, 0, 2.22, 0.35) if lvl < 3 else Models._h_in(b, 1.72, 0, 2.2, 0.1)
	for s: float in [-1.0, 1.0]:
		b.box(0.035, 0.5, 0.035, s * 0.2, 0, 0, post, MB.WOOD)
		b.box(0.05, 0.035, 0.2, s * 0.2, 0, 0, post.darkened(0.2), MB.WOOD)
	b.box(0.5, 0.04, 0.05, 0, 0.5, 0, trim, MB.WOOD)
	Models._w_drum(b, 0, 0.27, -0.16, 0.115, 0.32, RED, Vector3(PI * 0.5, 0, 0))
	b.base = old
	# yard: spinning-top ring with two tops, congkak board on a bench, sandals by the steps
	var rx := 1.36
	var rz := 2.56
	Models._w_disc(b, Vector3(rx, 0.02, rz), Vector3.UP, 0.3, Color(0.8, 0.67, 0.47), MB.EARTH, 18)
	b.torus(0.3, 0.012, rx, 0.018, rz, RED if lvl > 1 else LIME, MB.ROPE, 18, 4)
	for q: Array in [[-0.07, 0.03, RED], [0.09, -0.08, INDIGO]]:   # gasing
		b.lathe(PackedVector2Array([Vector2(0.004, 0), Vector2(0.05, 0.035), Vector2(0.052, 0.05), Vector2(0.012, 0.062), Vector2(0.01, 0.085)]), rx + q[0], 0.022, rz + q[1], q[2], MB.WOOD, 8)
	var cz := 2.18 if lvl < 3 else 2.68
	_bench(b, 1.76, 0.015, cz, 0.4, 0.14, 0.13, PI * 0.5)
	b.box(0.09, 0.035, 0.34, 1.76, 0.147, cz, Color(0.5, 0.28, 0.15), MB.WOOD)
	for k in 5:
		for s: float in [-1.0, 1.0]:
			Models._w_disc(b, Vector3(1.76 + s * 0.022, 0.184, cz - 0.12 + k * 0.06), Vector3.UP, 0.015, Color(0.95, 0.9, 0.75) if (k + int(s)) % 2 == 0 else Color(0.2, 0.12, 0.08), MB.COL, 5)
	for k in 4 + lvl:
		_sandals(b, 0.7 + (k % 2) * 0.1 + (0.5 if k > 3 else 0.0), 2.1 + (k >> 1) * 0.11 - (0.22 if k > 3 else 0.0), [RED, TEAL, WM, INDIGO, TURMERIC, WD, LEAFG][k], 0.3 * (k - 2))
	# moon kite on the gable end
	old = Models._h_in(b, 2.0, ry + 0.17, 0.77, PI * 0.5)
	_wau(b, 1.1, RED if lvl != 2 else INDIGO, ROYAL)
	b.base = old
	Props.jar(b, 0.62, 0.015, 2.12)
	if lvl == 1:
		_oil(b, 0.5, st + h + 0.01, 1.34)
		_oil(b, 1.5, st + h + 0.01, 1.34)
	if lvl == 1:
		_stool(b, 0.3, 2.62)
		_stool(b, 0.52, 2.75)
		Props.fence(b, 0.06, 2.95, 0.7, 2.95, 0.18)
		return
	# --- level 2: library loft with lamplit windows, abacus, lanterns, fence and gate posts
	b.box(0.84, 0.3, 0.44, 0.92, ry + rh * 0.45, 0.77, Color(0.72, 0.5, 0.3), MB.WOOD)
	Models._h_clere(b, 0.92, ry + rh * 0.45 + 0.07, 0.77, 0.84, 0.44, 0.18, 4, trim, post)
	Models._h_roof(b, 1.2, 0.36, 0.8, 0.92, ry + rh * 0.45 + 0.29, 0.77, roof, false, 0.12, _ro(trim, lvl, {"vent": false, "lit": false}))
	for k in 4:
		Models._h_lantern(b, 0.3 + k * 0.47, st + h - 0.01, 1.3, 0.85, [Color(1.0, 0.27, 0.15), Color(1.0, 0.55, 0.15)][k % 2])
	old = Models._h_in(b, 0.62, st + 0.0, 1.76, 0.5)   # abacus
	b.box(0.2, 0.012, 0.12, 0, 0.004, 0, Color(0.42, 0.22, 0.12), MB.WOOD)
	for r in 3:
		b.box(0.05 + 0.03 * r, 0.016, 0.022, -0.06 + 0.02 * r, 0.014, -0.035 + r * 0.035, [RED, ROYAL, TEAL][r], MB.WOOD)
		b.box(0.04, 0.016, 0.022, 0.07, 0.014, -0.035 + r * 0.035, [RED, ROYAL, TEAL][r], MB.WOOD)
	b.base = old
	Props.fence(b, 1.94, 2.02, 1.94, 2.95, 0.18, WL)
	Props.fence(b, 0.06, 2.95, 0.72, 2.95, 0.18, WL)
	Props.fence(b, 1.28, 2.95, 1.94, 2.95, 0.18, WL)
	for x: float in [0.76, 1.24]:
		_lamp(b, x, 2.93, 0.46)
	if lvl == 2:
		_stool(b, 0.3, 2.62)
		_stool(b, 0.52, 2.75)
		_plant(b, "bush", 0.16, 0, 2.74, 0.4, 8)
		return
	# --- level 3: a second, smaller classroom, gilded crest, pennants, carved frieze
	Models._w_bud(b, 0.92, ry + rh * 0.45 + 0.68, 0.77, 1.3)
	b.box(1.6, 0.07, 0.02, 1.0, st + h - 0.08, 1.25, trim, MB.CARVE)
	b.box(0.02, 0.07, 0.9, 1.815, st + h - 0.08, 0.77, trim, MB.CARVE)
	var r2 := _hall(b, 0.12, 2.42, 0.66, 2.88, 0.14, 0.4, post, trim, 0.5)
	Models._w_pyr(b, 0.76, 0.3, 0.68, 0.39, r2, 2.65, roof, Models._h_rm(), 0.0, 0.35, 0.05)
	Models._w_bud(b, 0.39, r2 + 0.29, 2.65)
	_mat(b, 0.39, 0.14, 2.7, 0.4, 0.3, INDIGO)
	_rehal(b, 0.5, 0.15, 2.76)
	Models._w_bunting(b, Vector3(0.08, ry - 0.02, 1.4), Vector3(1.92, ry - 0.02, 1.4), 13, [RED, ROYAL, TEAL, LINEN], 0.09, 0.04)
	Props.plant_pot(b, 1.32, st, 1.86)

# ---------- warung: the mamak food stall ----------

static func warung(b: MB, lvl: int) -> void:
	# people: the cook stands in the open at (1.36, 0.06, 1.28) facing +z, by the roti stand at (0.98, 1.58). Guests sit
	# round the low tables on the mats: levels 1-2 tables (0.5, 1.6) and (1.46, 1.64), seats 0.28 to either side in x and
	# 0.22 in front / behind (eight; skip the seat at x 0.78 and 1.18, next to the roti stand);
	# level 3 tables (0.42, 1.6), (1.66, 1.58), seats 0.22 in front / behind (four). Counter stools from level 2:
	# x 0.34 / 0.76 / 1.04, z 1.32, y 0.13, facing -z. Entrance: the whole front edge.
	var post: Color = [WD, Color(0.42, 0.25, 0.15), Color(0.2, 0.38, 0.42)][lvl - 1]
	var trim: Color = [WL, Color(0.95, 0.82, 0.5), Color(0.95, 0.72, 0.3)][lvl - 1]
	var ca: Color = [Color(0.8, 0.56, 0.26), Color(0.86, 0.36, 0.16), Color(0.72, 0.16, 0.16)][lvl - 1]
	var cb: Color = [Color(0.95, 0.88, 0.7), Color(0.98, 0.9, 0.7), Color(0.98, 0.84, 0.46)][lvl - 1]
	var roof := Models._th(1)
	# trodden earth, a stall floor on a low kerb
	_pad(b, 0.05, 0.12, 1.95, 1.95, 0.012, Color(0.64, 0.49, 0.33))
	b.box(1.46, 0.05, 0.86, 0.82, 0.01, 0.58, Color(0.8, 0.5, 0.36) if lvl >= 2 else EARTH, MB.BRICK if lvl >= 2 else MB.EARTH)
	var hb := 0.98
	for x: float in [0.14, 0.82, 1.5]:
		b.cyl(0.024, 0.028, hb, x, 0.05, 0.2, post, MB.WOOD, 5)
		Models._h_col(b, x, 0.05, 0.96, hb, post, 0.022, trim)
	for z: float in [0.2, 0.96]:
		b.box(1.46, 0.045, 0.045, 0.82, 0.05 + hb, z, post, MB.WOOD)
	Models._h_blinds(b, 0.82, 0.05, 0.2, 1.36, hb, 2, post, BAMBOO)
	b.box(0.04, 0.045, 0.76, 0.14, 0.05 + hb, 0.58, post, MB.WOOD)
	Models._h_blinds(b, 0.14, 0.05, 0.58, 0.76, hb, 1, post, BAMBOO, true)
	Models._h_roof(b, 1.66, 0.42 + 0.03 * lvl, 1.06, 0.82, 0.07 + hb, 0.58, roof, false, 0.1, _ro(trim, lvl))
	# cloth awning over the counter
	var reach := 1.24 + 0.05 * lvl
	b.box(1.5, 0.02, 0.022, 0.82, 0.874, reach - 0.018, WL, MB.BAMBOO)
	for x: float in [0.14, 1.5]:
		Models._w_bar(b, Vector3(x, 0.76, 0.96), Vector3(x, 0.886, reach - 0.018), 0.012, post)
	_sail(b, 0.06, 1.58, 1.02, reach, 0.05 + hb - 0.03, 0.9, 8, ca, cb, 0.02, lvl >= 2)
	# The cook's shelf under the back window. Earthenware bowls of ground spices, jars and stacked plates.
	_bench(b, 0.82, 0.05, 0.36, 1.18, 0.22, 0.15, 0.0, post)
	for k in 3:
		var sx := 0.34 + k * 0.164
		b.cyl(0.074, 0.048, 0.05, sx, 0.2, 0.36, CLAY, MB.CLAY, 8)
		b.cyl(0.016, 0.064, 0.03, sx, 0.25, 0.36, [TURMERIC, RED, EARTH][k], MB.EARTH, 8)
		_pot(b, 0.86 + k * 0.134, 0.2, 0.36, 1.45 - 0.16 * k, JARC[k])
	for k in 2 + lvl:
		b.cyl(0.084, 0.066, 0.017, 1.296, 0.2 + 0.017 * k, 0.36, LINEN if k % 2 else TEAL, MB.GLAZE, 9)
	# clay stove: big flat griddle and a row of curry pots over glowing coals
	b.box(1.2, 0.27, 0.24, 0.82, 0.05, 1.02, Color(0.72, 0.42, 0.28), MB.BRICK if lvl >= 2 else MB.CLAY)
	b.box(1.26, 0.03, 0.36, 0.82, 0.32, 1.02, STONEC if lvl < 3 else Color(0.3, 0.5, 0.52), MB.DRESSED if lvl < 3 else MB.GLAZE)
	for k in 4:
		_firebox(b, 0.4 + k * 0.28, 0.095, 1.142)
	b.cyl(0.155, 0.14, 0.022, 0.44, 0.35, 1.02, Color(0.2, 0.19, 0.2), MB.IRON, 12)
	for q: Vector2 in [Vector2(-0.06, 0.02), Vector2(0.06, -0.05), Vector2(0.05, 0.07)]:   # flatbreads on the griddle
		b.cyl(0.045, 0.048, 0.01, 0.44 + q.x, 0.372, 1.02 + q.y, Color(0.96, 0.8, 0.48), MB.COL, 7)
	var curry := [Color(0.9, 0.48, 0.1), Color(0.72, 0.2, 0.08), Color(0.94, 0.74, 0.24), Color(0.45, 0.28, 0.12)]
	for k in 3 + int(lvl >= 2):
		var x := 0.73 + k * (0.23 if lvl == 1 else 0.19)
		b.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.092, 0.05), Vector2(0.076, 0.1), Vector2(0.09, 0.115)]), x, 0.35, 1.02, CLAY.darkened(0.1 * (k % 2)), MB.GLAZE, 8)
		b.cyl(0.072, 0.072, 0.004, x, 0.462, 1.02, curry[k], MB.COL, 7)
	# serving table at the open end: tall brass kettle, cups, stacked breads on banana leaf
	_bench(b, 1.68, 0.012, 0.86, 0.5, 0.26, 0.3, PI * 0.5)
	b.lathe(PackedVector2Array([Vector2(0.06, 0), Vector2(0.075, 0.05), Vector2(0.06, 0.15), Vector2(0.025, 0.2), Vector2(0.03, 0.23), Vector2(0.0, 0.27)]), 1.7, 0.312, 0.72, BRASS, MB.GOLD, 9)
	b.tube(PackedVector3Array([Vector3(1.7, 0.4, 0.78), Vector3(1.71, 0.44, 0.86), Vector3(1.71, 0.53, 0.89)]), 0.013, BRASS, MB.GOLD, 4, 0.008)
	for k in 5:
		b.cyl(0.024, 0.017, 0.04, 1.62 + (k % 2) * 0.07, 0.312, 0.86 + (k >> 1) * 0.06, Color(0.86, 0.62, 0.42) if k % 2 == 0 else BRASS, MB.GOLD if k % 2 else MB.CLAY, 6)
	b.box(0.17, 0.006, 0.15, 1.7, 0.312, 1.03, Color(0.3, 0.58, 0.26), MB.LEAF)
	for k in 4:
		b.cyl(0.058, 0.058, 0.012, 1.7 + 0.006 * (k % 2), 0.319 + k * 0.014, 1.03, Color(0.95, 0.8, 0.5).darkened(0.08 * (k % 2)), MB.COL, 8)
	# lamps, bananas and herbs under the eave
	for k in 2 + lvl:
		_oil(b, lerpf(0.2, 1.44, k / (1.0 + lvl)), 0.05 + hb, 1.0, 1.15)
	for k in 3:
		b.lathe(PackedVector2Array([Vector2(0.012, 0), Vector2(0.045, 0.03), Vector2(0.03, 0.08), Vector2(0.01, 0.1)]), 1.53, 0.76 - k * 0.055, 0.98, Color(0.95, 0.8, 0.25), MB.PEEL, 5)
	Props.tempayan(b, 1.76, 0.012, 0.42, Color(0.24, 0.4, 0.5) if lvl == 3 else Color(0.5, 0.29, 0.18))
	Props.firewood(b, 1.72, 0.012, 0.18, PI * 0.5)
	# seats out front: mats, low tables with banana-leaf plates, cups and a lamp
	var seats := [[0.5, 1.6 if lvl < 2 else 1.7], [1.46, 1.64]] if lvl < 3 else [[0.42, 1.7], [1.66, 1.58]]   # stand: clear of the counter stools
	# the roti stand out in the open, where everyone can watch: a clay brazier with a flat griddle. The cook stands at
	# (1.36, 0.06, 1.28) facing +z and flicks the bread onto it.
	var gx := 0.98
	var gz := 1.58
	b.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.075, 0.04), Vector2(0.06, 0.17), Vector2(0.085, 0.25), Vector2(0.07, 0.262)]), gx, 0.012, gz, CLAY.darkened(0.05), MB.CLAY, 9)
	b.cyl(0.058, 0.058, 0.01, gx, 0.262, gz, Color(1.0, 0.46, 0.12), MB.FIRE, 8)
	b.cyl(0.1, 0.092, 0.018, gx, 0.274, gz, Color(0.2, 0.19, 0.2), MB.IRON, 12)
	b.cyl(0.05, 0.052, 0.008, gx - 0.02, 0.292, gz + 0.01, Color(0.96, 0.8, 0.48), MB.COL, 7)
	b.smoke(gx, 0.3, gz - 0.02, Smoke.HEARTH, 0.7, 1.2)   # the bread browns in the open...
	b.smoke(0.46, 0.38, 1.02, Smoke.HEARTH, 0.95, 1.25, 0.8)   # ...and the griddle smokes, out from under the awning, and the curry pots steam
	b.smoke(0.92, 0.46, 1.02, Smoke.STEAM, 1.3, 1.2, 0.6)
	for k in seats.size():
		var x: float = seats[k][0]
		var z: float = seats[k][1]
		var ww := 0.8 if lvl < 3 else 0.56
		_mat(b, x, 0.012, z, ww, 0.6, [RED, INDIGO, LEAFG][k])
		_bench(b, x, 0.02, z, 0.36 if lvl < 3 else 0.28, 0.24, 0.13, 0.0, WL)
		for s: float in [-1.0, 1.0]:
			b.box(0.12, 0.006, 0.09, x + s * 0.085, 0.151, z + s * 0.045, Color(0.32, 0.6, 0.28), MB.LEAF, Vector3(0, 0.3 * s, 0))
			b.cyl(0.036, 0.026, 0.018, x + s * 0.085, 0.157, z + s * 0.045, [Color(1.0, 0.97, 0.88), Color(0.93, 0.6, 0.16)][k % 2], MB.COL, 6)
			b.cyl(0.018, 0.014, 0.032, x + s * 0.05, 0.151, z - s * 0.075, Color(0.88, 0.66, 0.46), MB.COL, 5)
		_pelita(b, x, 0.15, z, 1.1)
	if lvl == 1:
		_stool(b, 0.16, 1.24)
		_stool(b, 1.7, 1.26)
		return
	# --- level 2: a second stove under its own awning, stools at the counter, lanterns on poles
	for x: float in [1.6, 1.92]:
		b.cyl(0.018, 0.022, 0.8, x, 0.012, 0.66, post, MB.WOOD, 5)
		b.cyl(0.018, 0.022, 0.92, x, 0.012, 0.12, post, MB.WOOD, 5)
	_sail(b, 1.55, 1.97, 0.1, 0.56, 0.95, 0.8, 3, cb, ca, 0.03, true)
	_cook(b, 1.72, 0.012, 1.24, 0.95, CLAY.darkened(0.2), Color(0.96, 0.82, 0.62))
	for k in 3:   # (a hat's width apart)
		_stool(b, [0.34, 0.76, 1.04][k], 1.32, 0.13, [TEAL, WM, RED][k])
	for x: float in [0.08, 1.92]:
		b.cyl(0.016, 0.022, 1.02, x, 0, 1.93, post, MB.WOOD, 5)
		b.box(0.05, 0.03, 0.05, x, 1.02, 1.93, ROYAL, MB.GOLD)
		var post_top := Vector3(x, 1.0, 1.93)
		var eave := Vector3(0.14 if x < 1 else 1.5, 1.05, 0.98)
		Models._w_rope(b, post_top, eave, 0.07)
		var knot := Models._w_knot(post_top, eave, 0.07, 0.45)
		Models._h_lantern(b, knot.x, knot.y, knot.z, 0.95, Color(1.0, 0.42, 0.14))
	Models._w_rope(b, Vector3(0.08, 1.0, 1.93), Vector3(1.92, 1.0, 1.93), 0.09)
	for k in 5:
		var knot := Models._w_knot(Vector3(0.08, 1.0, 1.93), Vector3(1.92, 1.0, 1.93), 0.09, (k + 1) / 6.0)
		Models._h_lantern(b, knot.x, knot.y, knot.z, 0.85, [Color(1.0, 0.27, 0.15), Color(1.0, 0.6, 0.16)][k % 2])
	if lvl == 2:
		return
	# --- level 3: second roof tier, gilding, pennants, big brass urn, painted screen
	Models._h_vent(b, 0.82, 0.07 + hb + 0.34, 0.58, 0.7, 0.36, 0.14, 0.28, Color(0.6, 0.26, 0.16), roof, _ro(trim, lvl, {"vent": false, "lit": false}), trim)
	Models._w_bud(b, 0.82, 0.07 + hb + 0.8, 0.58, 1.2)
	Models._w_bunting(b, Vector3(0.14, 1.12, 0.98), Vector3(0.08, 1.0, 1.93), 5, [RED, ROYAL, TEAL], 0.1, 0.05)
	Models._w_bunting(b, Vector3(1.5, 1.12, 0.98), Vector3(1.92, 1.0, 1.93), 5, [ROYAL, TEAL, RED], 0.1, 0.05)
	Models._w_pennant(b, 0.08, 1.26, 1.93, Vector3(0, 0, -1), 0.3, 0.14, RED)
	Models._w_pennant(b, 1.92, 1.26, 1.93, Vector3(0, 0, -1), 0.3, 0.14, TEAL)
	for x: float in [0.08, 1.92]:
		b.cyl(0.01, 0.014, 0.24, x, 1.04, 1.93, BRASS, MB.GOLD, 5)
	Props.plant_pot(b, 0.12, 0.012, 1.12, TEAL)

# ---------- pasar: the night bazaar ----------

## What a stall sells, laid out on a table top 0.66 x 0.26 centred at (0, y, 0) in the current frame.
static func _goods(b: MB, kind: String, y: float) -> void:
	match kind:
		"satay":   # charcoal trough with skewers, a stack of rice cakes, peanut sauce
			b.box(0.42, 0.06, 0.13, -0.09, y, 0.03, Color(0.22, 0.2, 0.2), MB.IRON)
			b.box(0.39, 0.008, 0.1, -0.09, y + 0.056, 0.03, Color(1.0, 0.4, 0.08), MB.FIRE)
			b.smoke(-0.14, y + 0.08, 0.03, Smoke.HEARTH, 0.42, 0.8)
			for k in 7:
				b.box(0.014, 0.014, 0.2, -0.26 + k * 0.057, y + 0.074, 0.05, WL, MB.WOOD)
				b.box(0.028, 0.022, 0.09, -0.26 + k * 0.057, y + 0.07, 0.02, Color(0.62, 0.3, 0.1))
			b.box(0.13, 0.007, 0.16, 0.24, y, 0, Color(0.3, 0.58, 0.26), MB.LEAF)
			for k in 4:
				b.box(0.045, 0.04, 0.045, 0.21 + (k % 2) * 0.055, y + 0.007, -0.03 + (k >> 1) * 0.055, Color(0.66, 0.74, 0.42), MB.WEAVE)
		"kuih":   # trays of sweets in every colour
			for r in 2:
				for k in 3:
					var c: Color = [Color(0.4, 0.72, 0.36), Color(0.98, 0.6, 0.68), Color(0.98, 0.93, 0.8), Color(0.6, 0.34, 0.16), Color(0.97, 0.76, 0.24), Color(0.62, 0.42, 0.72)][k + r * 3]
					var x := -0.21 + k * 0.21
					var z := -0.06 + r * 0.125
					b.box(0.18, 0.016, 0.11, x, y + (0.03 if r == 0 else 0.0), z, Color(0.36, 0.6, 0.3))
					for q in 3:
						b.box(0.042, 0.026, 0.08, x - 0.055 + q * 0.055, y + 0.016 + (0.03 if r == 0 else 0.0), z, c.lightened(0.1 * (q % 2)))
		"fruit":   # durian, rambutan, mangosteen and bananas in baskets
			for k in 3:
				var x := -0.22 + k * 0.22
				b.cyl(0.1, 0.075, 0.06, x, y, 0.02, Color(0.8, 0.64, 0.4), MB.WEAVE, 8)
				if k == 0:
					for q in 3:
						b.sph(0.055, x + [-0.035, 0.04, 0.0][q], y + 0.085 + 0.03 * int(q == 2), 0.02 + [0.02, 0.0, -0.03][q], Color(0.62, 0.66, 0.24), MB.THATCH, Vector3(0.9, 0.95, 1.1), 6, 4, 0.35, q)
				else:
					for q in 7:
						var a := TAU * q / 6.0
						b.sph(0.034, x + (cos(a) * 0.055 if q < 6 else 0.0), y + 0.07 + 0.03 * int(q == 6), 0.02 + (sin(a) * 0.055 if q < 6 else 0.0), Color(0.85, 0.16, 0.16) if k == 1 else Color(0.36, 0.13, 0.26), MB.PEEL, Vector3.ONE, 5, 3)
			for k in 3:
				b.lathe(PackedVector2Array([Vector2(0.015, 0), Vector2(0.05, 0.03), Vector2(0.034, 0.08), Vector2(0.01, 0.1)]), 0.33, y + 0.34 - k * 0.06, -0.06, Color(0.95, 0.8, 0.24), MB.PEEL, 5)
		"cloth":   # bolts of batik and a length hanging down the front
			var pal := [Color(0.76, 0.18, 0.28), Color(0.17, 0.38, 0.66), Color(0.92, 0.66, 0.18), Color(0.18, 0.56, 0.45), Color(0.54, 0.24, 0.58)]
			for k in 5:
				b.cyl(0.042, 0.042, 0.23, -0.24 + k * 0.088, y + 0.042, -0.115, pal[k], MB.CLOTH, 7, Vector3(PI * 0.5, 0, 0), 0.1)
			for k in 4:
				b.cyl(0.042, 0.042, 0.23, -0.196 + k * 0.088, y + 0.114, -0.115, pal[(k + 2) % 5], MB.CLOTH, 7, Vector3(PI * 0.5, 0, 0), 0.1)
			for k in 2:
				b.box(0.12, 0.2, 0.012, -0.2 + k * 0.4, y - 0.2, 0.155, pal[k * 3], MB.SONGKET)
			b.box(0.1, 0.05, 0.16, 0.26, y, 0, pal[1], MB.CLOTH)
		"spice":   # sacks of ground spice
			for k in 4:
				Props.spice(b, -0.25 + k * 0.165, y - 0.04, 0.02, [Color(0.88, 0.62, 0.12), Color(0.7, 0.18, 0.1), Color(0.24, 0.17, 0.13), Color(0.55, 0.34, 0.18)][k])
		"drink":   # big drink jar, ladle, rows of coconut-shell cups
			b.lathe(PackedVector2Array([Vector2(0.07, 0), Vector2(0.125, 0.08), Vector2(0.115, 0.17), Vector2(0.075, 0.215), Vector2(0.09, 0.24)]), -0.19, y, 0, Color(0.93, 0.95, 0.96), MB.GLAZE, 10)
			b.cyl(0.076, 0.076, 0.003, -0.19, y + 0.241, 0, Color(0.93, 0.55, 0.6), MB.COL, 8)
			for k in 6:
				b.cyl(0.032, 0.022, 0.045, 0.02 + (k % 3) * 0.09, y, -0.04 + float(k > 2) * 0.09, [Color(0.93, 0.5, 0.55), Color(0.5, 0.33, 0.2)][k % 2], MB.COL, 6)
		"toys":   # tops, little drums, kites on a string
			for k in 4:
				b.lathe(PackedVector2Array([Vector2(0.004, 0), Vector2(0.045, 0.03), Vector2(0.045, 0.045), Vector2(0.01, 0.055), Vector2(0.009, 0.08)]), -0.24 + k * 0.1, y, 0.05, [RED, INDIGO, LEAFG, TURMERIC][k], MB.WOOD, 7)
			for k in 2:
				b.cyl(0.05, 0.045, 0.06, 0.18 + k * 0.1, y, 0.05 - k * 0.1, [TEAL, RED][k], MB.WOOD, 8)
				Models._w_disc(b, Vector3(0.18 + k * 0.1, y + 0.063, 0.05 - k * 0.1), Vector3.UP, 0.043, LINEN, MB.COTTON, 8)

const AWN := {"satay": [Color(0.8, 0.22, 0.14), Color(0.98, 0.88, 0.66)], "kuih": [Color(0.9, 0.42, 0.54), Color(0.99, 0.92, 0.82)], "fruit": [Color(0.3, 0.58, 0.28), Color(0.97, 0.9, 0.62)], "cloth": [Color(0.5, 0.24, 0.56), Color(0.96, 0.74, 0.3)],
	"spice": [Color(0.92, 0.56, 0.12), Color(0.76, 0.2, 0.12)], "drink": [Color(0.96, 0.76, 0.26), Color(0.98, 0.94, 0.82)]}

## A bazaar stall facing +z: trestle with a skirt, four poles, a striped awning, its own lamps, and goods.
static func _stall(b: MB, x: float, z: float, kind: String, hi: float, lvl: int, w := 0.78) -> void:
	var old := Models._h_in(b, x, 0, z)
	var c: Array = AWN[kind]
	var ty := 0.3
	b.box(w - 0.06, 0.025, 0.3, 0, ty - 0.025, 0.02, WL, MB.WOOD)
	b.box(w - 0.1, ty - 0.05, 0.02, 0, 0.02, 0.145, c[0], MB.CLOTH, Vector3.ZERO, 0.3)
	b.box(0.02, ty - 0.05, 0.24, w * 0.5 - 0.06, 0.02, 0.012, (c[0] as Color).darkened(0.1), MB.CLOTH, Vector3.ZERO, 0.3)
	for s: float in [-1.0, 1.0]:
		b.cyl(0.014, 0.018, hi - 0.024, s * w * 0.48, 0, -0.27, WD.lightened(0.1), MB.WOOD, 4)
		b.cyl(0.014, 0.018, hi - 0.2, s * w * 0.48, 0, 0.17, WD.lightened(0.1), MB.WOOD, 4)
	_sail(b, -w * 0.54, w * 0.54, -0.3, 0.2, hi + 0.01, hi - 0.2, 6, c[0], c[1], 0.035, true)
	b.box(w * 1.07, 0.022, 0.025, 0, hi - 0.035, -0.28, WL, MB.WOOD)
	b.box(w * 1.1, 0.02, 0.02, 0, hi - 0.223, 0.18, WL, MB.WOOD)
	_goods(b, kind, ty)
	_oil(b, -w * 0.3, hi - 0.2, 0.2, 1.1)
	_oil(b, w * 0.12, hi - 0.2, 0.2, 1.1)
	if lvl >= 2:
		Models._h_lantern(b, w * 0.46, hi - 0.2, 0.2, 0.85, [Color(1.0, 0.27, 0.13), Color(1.0, 0.62, 0.16)][int(kind.length()) % 2])
	if kind == "spice":   # salted fish hung from the awning bar
		for k in 5:
			Models._w_fish(b, -0.06 + k * 0.075, hi - 0.215, 0.19, 0.13, Color(0.8, 0.74, 0.62) if k % 2 == 0 else Color(0.86, 0.66, 0.46), false, 0.75)
	_pelita(b, w * 0.36, ty, 0.12, 1.1)
	b.base = old

## Lantern string between two poles.
static func _string(b: MB, p0: Vector3, p1: Vector3, n: int, sag := 0.12, k0 := 0) -> void:
	Models._w_rope(b, p0, p1, sag, 0.005, WD)
	for k in n:
		var t := (k + 0.5) / n
		var p := Models._w_knot(p0, p1, sag, t)
		var c: Color = [Color(1.0, 0.27, 0.13), Color(1.0, 0.62, 0.16), Color(0.95, 0.4, 0.3), Color(0.55, 0.78, 0.3)][(k + k0) % 4]
		Models._h_lantern(b, p.x, p.y, p.z, 0.75, c, true)

static func pasar(b: MB, lvl: int) -> void:
	# people: aisle one runs along z 1.1 and aisle two along z 2.18 (both x 0.2..2.8, about 0.5 wide); cross aisles join them at x 1.1 and x 1.95.
	# Entrance: front left (0.51, 0, 2.95), straight north into aisle two. Shoppers face -z at a table from z 0.95 (back row) or z 2.1 (middle row).
	# Keepers stand behind their tables facing +z: (0.52 / 1.5 / 2.48, 0, 0.2), (0.52 / 2.48, 0, 1.36), drinks (1.46, 0, 2.42); x 1.5 and drinks from level 2.
	# Level 1 has no centre stalls. Musicians on the platform at level 3: (2.12 / 2.45 / 2.8, 0.11, 2.7).
	var ground := Color(0.63, 0.49, 0.33)
	_pad(b, 0.04, 0.04, 2.96, 2.96, 0.012, ground)
	if lvl >= 2:   # trodden aisles laid with brick or stone
		var pc := Color(0.74, 0.59, 0.41) if lvl == 2 else Color(0.74, 0.47, 0.34)
		var pm := MB.EARTH if lvl == 2 else MB.BRICK
		b.box(2.84, 0.006, 0.4, 1.5, 0.012, 1.0, pc, pm)
		b.box(2.84, 0.006, 0.4, 1.5, 0.012, 2.16, pc, pm)
		b.box(0.46, 0.006, 0.76, 1.5, 0.012, 1.58, pc, pm)
		b.box(0.62, 0.006, 0.58, 0.5, 0.012, 2.66, pc, pm)
	_stall(b, 0.52, 0.5, "satay", 1.12, lvl)
	_stall(b, 2.48, 0.5, "cloth", 1.12, lvl)
	_stall(b, 0.52, 1.66, "fruit", 0.98, lvl)
	_stall(b, 2.48, 1.66, "kuih", 0.98, lvl)
	# great lamp tree in the middle of the market
	b.box(0.16, 0.06, 0.16, 1.5, 0, 1.6, STONEC, MB.STONE)
	b.cyl(0.024, 0.034, 1.36, 1.5, 0, 1.6, RED.darkened(0.1) if lvl > 1 else WD, MB.WOOD, 6)
	b.box(0.5, 0.022, 0.022, 1.5, 1.22, 1.6, WM, MB.WOOD)
	b.box(0.022, 0.022, 0.5, 1.5, 1.22, 1.6, WM, MB.WOOD)
	for q: Vector2 in [Vector2(-0.23, 0), Vector2(0.23, 0), Vector2(0, -0.23), Vector2(0, 0.23)]:
		Models._h_lantern(b, 1.5 + q.x, 1.22, 1.6 + q.y, 1.0, Color(1.0, 0.36, 0.14) if q.x != 0 else Color(1.0, 0.62, 0.16))
	Models._w_bud(b, 1.5, 1.35, 1.6)
	# little oil lamps along the aisles
	var xs := [0.98, 2.02] if lvl == 1 else [0.98, 1.24, 1.76, 2.02]
	for x: float in xs:
		_pelita(b, x, 0.015, 0.74, 1.25)
		_pelita(b, x, 0.015, 1.9 if absf(x - 1.5) > 0.3 else 1.24, 1.25)
	# baskets and sacks of stock at the ends of the rows
	Props.basket(b, 0.98, 0.012, 1.48, Color(0.9, 0.5, 0.14))
	Props.sack(b, 1.0, 0.012, 0.4)
	Props.basket(b, 2.02, 0.012, 0.36, Color(0.5, 0.66, 0.26))
	if lvl == 1:
		_mat(b, 2.3, 0.012, 2.66, 0.8, 0.44, TEAL)   # a hawker's mat with pottery
		_goods_mat(b, 2.24, 2.66)
		_lamp(b, 0.14, 2.86, 0.56)
		_lamp(b, 0.9, 2.86, 0.56)
		return
	# --- level 2: three or four more stalls, lantern strings from pole to pole
	_stall(b, 1.5, 0.5, "spice", 1.16, lvl)
	_stall(b, 1.46, 2.7, "drink", 0.88, lvl)
	# kite and top seller under the lamp tree
	_mat(b, 1.5, 0.02, 1.81, 0.6, 0.24, RED)
	var o3 := Models._h_in(b, 1.5, 0.0, 1.78)
	_goods(b, "toys", 0.03)
	b.base = o3
	for q: Array in [[1.36, 0.36, 1.69, RED, ROYAL], [1.66, 0.34, 1.69, INDIGO, Color(0.98, 0.9, 0.7)]]:
		o3 = Models._h_in(b, q[0], q[1], q[2])
		_wau(b, 0.6, q[3], q[4])
		b.base = o3
	if lvl == 2:
		_mat(b, 2.44, 0.012, 2.68, 0.84, 0.44, TEAL)
		_goods_mat(b, 2.3, 2.68)
		b.cyl(0.02, 0.026, 0.9, 0.12, 0, 2.9, WD, MB.WOOD, 5)
		b.cyl(0.02, 0.026, 0.9, 0.92, 0, 2.9, WD, MB.WOOD, 5)
	for x: float in [0.06, 2.94]:
		b.cyl(0.018, 0.026, 1.24, x, 0, 1.1, RED.darkened(0.1), MB.WOOD, 5)
		_string(b, Vector3(x, 1.22, 1.1), Vector3(1.5, 1.32, 1.6), 5, 0.12, int(x))
		b.cyl(0.018, 0.026, 1.16, x, 0, 2.2, RED.darkened(0.1), MB.WOOD, 5)
		_string(b, Vector3(x, 1.14, 2.2), Vector3(1.5, 1.32, 1.6), 5, 0.12, int(x) + 1)
	if lvl == 2:
		_string(b, Vector3(0.12, 0.88, 2.9), Vector3(0.92, 0.88, 2.9), 4, 0.05)
		return
	# --- level 3: entrance arch, musicians' platform, banners, more goods
	for x: float in [0.14, 0.88]:
		b.box(0.07, 0.94, 0.07, x, 0, 2.88, RED, MB.WOOD)
		b.box(0.13, 0.08, 0.13, x, 0, 2.88, STONEC, MB.STONE)
		b.box(0.09, 0.03, 0.09, x, 0.8, 2.88, ROYAL, MB.GOLD)
		Models._h_lantern(b, x, 0.78, 2.95, 0.95)
	b.box(0.9, 0.05, 0.07, 0.51, 0.92, 2.88, RED, MB.WOOD)
	b.box(0.68, 0.13, 0.03, 0.51, 0.78, 2.88, ROYAL, MB.CARVE)
	b.roof(1.12, 0.2, 0.36, 0.51, 0.97, 2.88, Models._th(1), false, 0.3, 0.12, 0.03, 0.04, Models._h_rm(), true, WM, 0.06)
	for s: float in [-1.0, 1.0]:
		Models._finial(b, 0.51 + s * 0.54, 1.27, 2.88, false, ROYAL)
	_string(b, Vector3(0.16, 0.78, 2.92), Vector3(0.86, 0.78, 2.92), 4, 0.04)
	# musicians: gongs, rebana drums and a xylophone on a carpeted platform
	b.box(0.92, 0.09, 0.54, 2.44, 0.01, 2.66, WM, MB.WOOD)
	b.box(0.92, 0.05, 0.012, 2.44, 0.035, 2.935, ROYAL, MB.CARVE)
	b.quad(0.86, 0.48, 2.44, 0.105, 2.66, Color(0.6, 0.12, 0.2), MB.SONGKET)
	Models._w_gong(b, 2.26, 2.5, 0.105, 0.0, 0.1)
	Models._w_drum(b, 2.6, 0.1, 2.52, 0.075, 0.15, TEAL)
	Models._w_drum(b, 2.78, 0.1, 2.58, 0.065, 0.12, RED)
	for k in 5:   # row of small kettle gongs
		b.cyl(0.02, 0.036, 0.028, 2.2 + k * 0.08, 0.115, 2.82, BRASS, MB.GOLD, 6)
	b.box(0.42, 0.02, 0.08, 2.36, 0.105, 2.82, WD, MB.WOOD)
	_string(b, Vector3(2.94, 1.14, 2.2), Vector3(2.94, 1.1, 2.9), 4, 0.05, 1)
	b.cyl(0.018, 0.024, 1.12, 2.94, 0, 2.93, RED.darkened(0.1), MB.WOOD, 5)
	Props.banner(b, 2.94, 0.9, 1.4, Color(0.5, 0.2, 0.5))
	Props.banner(b, 0.08, 0.98, 1.4, TEAL)
	for x: float in [0.26, 0.76]:   # lamps leading in from the arch
		_pelita(b, x, 0.018, 2.42, 1.3)
		_pelita(b, x, 0.018, 2.66, 1.3)

## Goods spread on a mat on the ground: pots, a basket of rattan balls, a lamp.
static func _goods_mat(b: MB, x: float, z: float) -> void:
	for k in 5:
		_pot(b, x - 0.26 + k * 0.12, 0.02, z - 0.1 + 0.05 * (k % 2), 1.5 + 0.4 * (k % 2), JARC[(k * 2) % 5])
	for k in 4:
		b.cyl(0.05, 0.028, 0.04, x - 0.24 + k * 0.13, 0.02, z + 0.1, JARC[(k * 3 + 1) % 5], MB.GLAZE, 7)
	_pelita(b, x + 0.32, 0.02, z + 0.04, 1.4)

# ---------- kubur: the burial grounds ----------

static func kubur(b: MB, lvl: int, variant: int) -> void:
	if variant % 2 == 0:
		_kubur_melayu(b, lvl)
	else:
		_kubur_cina(b, lvl)

## Carved grave marker (batu nisan) facing +z: shouldered slab (kind 0), rounded slab (1) or slender turned pillar (2).
static func _nisan(b: MB, x: float, y: float, z: float, s: float, kind: int, col: Color, wrap := Color(-1, 0, 0)) -> void:
	if kind == 2:
		b.lathe(PackedVector2Array([Vector2(0.034, 0) * s, Vector2(0.03, 0.04) * s, Vector2(0.044, 0.16) * s, Vector2(0.03, 0.19) * s, Vector2(0.036, 0.215) * s, Vector2(0.0, 0.27) * s]), x, y, z, col, MB.DRESSED, 8, Vector3.ZERO, 0.12)
	else:
		b.box(0.092 * s, 0.035 * s, 0.052 * s, x, y, z, col.darkened(0.08), MB.DRESSED)
		b.extrude(PackedVector2Array([Vector2(-0.034, 0.03) * s, Vector2(0.034, 0.03) * s, Vector2(0.046, 0.16) * s, Vector2(-0.046, 0.16) * s]), 0.034 * s, x, y, z, col, MB.DRESSED, Vector3.ZERO, 0.1)
		if kind == 0:   # wing-like shoulders under a pointed crown
			b.box(0.122 * s, 0.026 * s, 0.04 * s, x, y + 0.155 * s, z, col, MB.DRESSED)
			b.extrude(PackedVector2Array([Vector2(-0.038, 0.18) * s, Vector2(0.038, 0.18) * s, Vector2(0.032, 0.215) * s, Vector2(0, 0.265) * s, Vector2(-0.032, 0.215) * s]), 0.034 * s, x, y, z, col, MB.DRESSED)
		else:
			b.extrude(PackedVector2Array([Vector2(-0.046, 0.16) * s, Vector2(0.046, 0.16) * s, Vector2(0.04, 0.205) * s, Vector2(0.018, 0.232) * s, Vector2(-0.018, 0.232) * s, Vector2(-0.04, 0.205) * s]), 0.034 * s, x, y, z, col, MB.DRESSED)
		Models._h_card(b, 0.055 * s, 0.09 * s, x, y + 0.055 * s, z + 0.0185 * s, col.darkened(0.16))
		Models._h_card(b, 0.03 * s, 0.05 * s, x, y + 0.075 * s, z + 0.0225 * s, col.lightened(0.1))
	if wrap.r >= 0.0:
		b.box(0.1 * s, 0.075 * s, 0.062 * s, x, y + 0.075 * s, z, wrap, MB.CLOTH, Vector3.ZERO, 0.12)

## Low earth grave lying along z, kerbed, with a pair of markers; petals and a pandan sprinkle on top.
static func _makam(b: MB, x: float, y: float, z: float, k: int, wrap := Color(-1, 0, 0), kerb := false) -> void:
	var col: Color = [Color(0.93, 0.92, 0.87), Color(0.74, 0.75, 0.74), Color(0.86, 0.84, 0.78)][k % 3]
	if kerb:
		b.box(0.27, 0.05, 0.6, x, y, z, Color(0.93, 0.91, 0.85), MB.DRESSED, Vector3.ZERO, 0.1)
		b.box(0.2, 0.03, 0.52, x, y + 0.03, z, Color(0.44, 0.33, 0.23), MB.EARTH)
	else:
		b.box(0.24, 0.022, 0.56, x, y, z, Color(0.6, 0.48, 0.34), MB.EARTH)
	b.sph(0.1, x, y + 0.035, z, Color(0.52, 0.39, 0.27) if not kerb else Color(0.42, 0.56, 0.28), MB.EARTH, Vector3(0.85, 0.45, 2.1), 8, 4)
	_nisan(b, x, y + 0.02, z - 0.225, 1.12, k % 3, col, wrap)
	_nisan(b, x, y + 0.02, z + 0.225, 0.82, k % 3, col, wrap)
	_petals(b, x - 0.05, z - 0.11, x + 0.05, z + 0.12, y + 0.085, 3, [Color(1.0, 0.98, 0.92), Color(0.98, 0.62, 0.7), Color(1.0, 0.85, 0.4)][k % 3], k * 5)

static func _kubur_melayu(b: MB, lvl: int) -> void:
	# people: the procession path runs from the gate (1.5, 0, 2.95) to (1.5, 0, 1.0), 0.5 wide; from level 2 a cross path along z 1.52.
	# The graves lie in two rows, all the same way (Pusara): the row at z 1.0 and the row at z 2.05; the two outer ones of the back row
	# have always been there, the other six are the kampung's own and are empty grass until somebody is laid to rest. Families stand
	# on the grass at the head and the foot of a row (z 0.5, 1.52, 2.56) and on the path. Rest in the wakaf (1.5, 0.23, 0.56), from level 2.
	var white := Color(0.9, 0.88, 0.82)
	var turn := Models.TURN
	# mown grass, sandy path
	b.quad(2.9, 2.9, 1.5, 0.008, 1.5, Color(0.46, 0.62, 0.32), MB.TURF)
	var pc := Color(0.74, 0.63, 0.44) if lvl < 3 else Color(0.7, 0.67, 0.6)
	var pm := MB.EARTH if lvl < 3 else MB.STONE
	b.box(0.5, 0.014, 2.0, 1.5, 0.006, 1.96, pc, pm)
	if lvl >= 2:
		b.box(2.5, 0.013, 0.26, 1.5, 0.006, 1.52, pc, pm)
	# the old graves
	var old: Array = Pusara.OLD["kubur"]
	for k in old.size():
		_makam(b, old[k][0], 0.008, old[k][1], k, (Color(0.96, 0.8, 0.25) if k == 0 else white) if lvl >= 2 else Color(-1, 0, 0), lvl >= 2)
	# frangipani: in the corners the camera looks toward, so that no tree stands before a grave
	var cs := Pusara.corners(turn)
	for k in mini(lvl, 3):
		var p := Pusara.corner(cs[k], 0.3)
		_kemboja(b, p.x, 0, p.y, [1.15, 1.0, 0.85][k], 11 + k, Color(1.0, 0.97, 0.9) if k != 1 else Color(1.0, 0.78, 0.8))
	_petals(b, 0.3, 0.7, 2.7, 2.7, 0.016, 10 + lvl * 6, Color(1.0, 0.97, 0.9))
	var wild := Pusara.tufts()
	for k in wild.size():
		_plant(b, "wildflower" if k % 2 == 0 else "grass_tuft", wild[k].x, 0, wild[k].y, 0.7, k)
	# water jar with a dipper, for washing and for sprinkling the graves
	Props.tempayan(b, 2.36, 0, 0.44, Color(0.36, 0.46, 0.44))
	_plant(b, "pandan", 0.64, 0, 0.44, 0.36, 14)
	var g0: float = Pusara.POSTS[0]
	var g1: float = Pusara.POSTS[1]
	if lvl == 1:
		for q: Array in [[0.08, 0.08, 0.08, 2.92], [0.08, 0.08, 2.92, 0.08], [2.92, 0.08, 2.92, 2.92], [0.08, 2.92, g0 - 0.02, 2.92], [g1 + 0.02, 2.92, 2.92, 2.92]]:
			_low_fence(b, q[0], q[1], q[2], q[3])
		for x: float in [g0, g1]:
			b.box(0.06, 0.5, 0.06, x, 0, 2.92, WD.lightened(0.1), MB.WOOD)
			b.cyl(0.0, 0.045, 0.06, x, 0.5, 2.92, WL, MB.WOOD, 4)
		_bench(b, 1.5, 0, 0.6, 0.5, 0.17, 0.14)
		return
	# --- level 2: lime-coped wall, gateway, the wakaf where visitors rest
	for q: Array in [[0.07, 0.07, 0.07, 2.93], [0.07, 0.07, 2.93, 0.07], [2.93, 0.07, 2.93, 2.93], [0.07, 2.93, g0 - 0.02, 2.93], [g1 + 0.02, 2.93, 2.93, 2.93]]:
		_wall(b, q[0], q[1], q[2], q[3], 0.17, white)
	var gh := 0.56 if lvl == 2 else 0.62
	for x: float in [g0, g1]:
		b.box(0.13, gh, 0.13, x, 0, 2.93, white, MB.PLASTER, Vector3.ZERO, 0.08)
		b.box(0.17, 0.035, 0.17, x, gh, 2.93, white, MB.PLASTER)
		if lvl == 2:
			b.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.06, 0.03), Vector2(0.0, 0.11)]), x, gh + 0.035, 2.93, white, MB.LIMEWASH, 8)
	var r := _hall(b, 1.2, 0.28, 1.8, 0.82, 0.22, 0.44, _post(lvl), white if lvl == 2 else Color(0.9, 0.72, 0.4), 0.6)
	if lvl == 2:
		Models._w_pyr(b, 0.9, 0.38, 0.84, 1.5, r, 0.55, Models._th(1), MB.THATCH, 0.12, 0.35, 0.05)
	else:
		Models._w_pyr(b, 0.94, 0.22, 0.88, 1.5, r, 0.55, Models._th(1), MB.SHINGLE, 0.36, 0.2, 0.05)
		b.box(0.4, 0.14, 0.34, 1.5, r + 0.13, 0.55, Color(0.9, 0.82, 0.62), MB.CARVE)
		Models._w_pyr(b, 0.62, 0.3, 0.56, 1.5, r + 0.26, 0.55, Models._th(1), MB.SHINGLE, 0.0, 0.35, 0.05)
		Models._w_bud(b, 1.5, r + 0.55, 0.55, 1.2)
	_mat(b, 1.5, 0.22, 0.56, 0.46, 0.4, LEAFG)
	b.box(0.26, 0.11, 0.1, 1.5, 0, 0.9, STONEC, MB.STONE)
	if lvl == 2:
		return
	# --- level 3: an arched gateway (slender: a roof there would stand between the camera and the front row), lamps by the wakaf
	b.box(0.6, 0.09, 0.03, 1.5, gh - 0.06, 2.93, Color(0.9, 0.82, 0.62), MB.CARVE)
	b.tube(PackedVector3Array([Vector3(g0, gh + 0.04, 2.93), Vector3(1.28, gh + 0.2, 2.93), Vector3(1.5, gh + 0.27, 2.93), Vector3(1.72, gh + 0.2, 2.93), Vector3(g1, gh + 0.04, 2.93)]), 0.024, white, MB.LIMEWASH, 5)
	Models._w_bud(b, 1.5, gh + 0.28, 2.93, 0.9)
	for x: float in [g0, g1]:
		b.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.06, 0.03), Vector2(0.0, 0.11)]), x, gh + 0.035, 2.93, white, MB.LIMEWASH, 8)
	for q: Array in Pusara.LANTERNS["kubur"]:
		Props.stone_lantern(b, q[0], 0, q[1])
	var nc := Pusara.corner(Pusara.near(turn), 0.34)   # low, in the corner the camera looks from
	_plant(b, "bush", nc.x, 0, nc.y, 0.4, 15)

## Two-rail bamboo fence, very low.
static func _low_fence(b: MB, x0: float, z0: float, x1: float, z1: float) -> void:
	var v := Vector2(x1 - x0, z1 - z0)
	var ln := v.length()
	var n := maxi(2, int(round(ln / 0.4)))
	for i in n + 1:
		b.cyl(0.017, 0.02, 0.2, lerpf(x0, x1, float(i) / n), 0, lerpf(z0, z1, float(i) / n), BAMBOO.darkened(0.25), MB.BAMBOO, 4)
	var old := Models._h_in(b, (x0 + x1) * 0.5, 0, (z0 + z1) * 0.5, -atan2(v.y, v.x))
	for h: float in [0.08, 0.15]:
		b.box(ln, 0.02, 0.016, 0, h, 0, BAMBOO, MB.BAMBOO)
	b.base = old

## Height of the hillside at (x, z).
static func _hy(x: float, z: float) -> float:
	# two terraces, each deep enough for a row of graves and a strip of turf at their feet (Pusara)
	var t := 0.17 * (1.0 - smoothstep(2.3, 2.5, z)) + 0.2 * (1.0 - smoothstep(1.08, 1.34, z))
	var edge := smoothstep(0.0, 0.24, x) * smoothstep(0.0, 0.24, 3.0 - x) * smoothstep(0.0, 0.12, z)
	return 0.004 + t * edge

static func _hill(b: MB) -> void:
	var s := b.solid
	var nx := 25
	var nz := 30
	var i0 := s.v.size()
	for iz in nz + 1:
		for ix in nx + 1:
			var x := 3.0 * ix / nx
			var z := 3.0 * iz / nz
			if ix == 0 or ix == nx or iz == 0 or iz == nz:   # the foot of the hill wears away into the land (MB.soil)
				var h := 0.04 + 0.022 * sin((ix + iz) * 0.9) + 0.022 * sin((ix + iz) * 2.3 + 1.0)   # (less than a step of the grid)
				x += h * (float(ix == 0) - float(ix == nx))
				z += h * (float(iz == 0) - float(iz == nz))
			s.v.append(b.base * Vector3(x, _hy(x, z), z))
			s.n.append(Vector3(_hy(x - 0.06, z) - _hy(x + 0.06, z), 0.12, _hy(x, z - 0.06) - _hy(x, z + 0.06)).normalized())
			var c := Color(0.42, 0.58, 0.29).lerp(Color(0.54, 0.68, 0.36), Models._w_h(ix * 31 + iz, 9))
			s.c.append(Color(c.r, c.g, c.b, 1.0)); s.uv.append(Vector2(x, z))
			s.uv2.append(Vector2(MB.TURF, 1.0 - 0.45 * smoothstep(0.0, 0.3, minf(minf(x, 3.0 - x), minf(z, 3.0 - z)))))
	for iz in nz:
		for ix in nx:
			var a := i0 + iz * (nx + 1) + ix
			b._face(s, a, a + 1, a + nx + 2)
			b._face(s, a, a + nx + 2, a + nx + 1)

## Horseshoe tomb facing +z: a curved wall embracing the forecourt, grassy mound behind the tablet, offering ledge.
static func _omega(b: MB, x: float, y: float, z: float, s: float, k: int, rich: bool) -> void:
	var old := b.base
	b.base = old * Transform3D(Basis.from_scale(Vector3(s, s, s)), Vector3(x, y, z))
	var wall: Color = [Color(0.82, 0.78, 0.7), Color(0.74, 0.74, 0.7), Color(0.83, 0.74, 0.63)][k % 3]
	b.sph(0.2, 0, 0.0, -0.21, Color(0.42, 0.6, 0.3), MB.TURF, Vector3(1.25, 1.1, 0.62), 10, 6)
	Models._w_disc(b, Vector3(0, 0.022, 0.16), Vector3.UP, 0.33, Color(0.84, 0.78, 0.68) if not rich else Color(0.82, 0.56, 0.42), MB.STONE if not rich else MB.BRICK, 14)
	# wall: rises to the back, sweeps down and curls outward at the ends
	var rows := []
	for i in 15:
		var u := i / 14.0 * 2.0 - 1.0
		var a := u * 2.25 - PI * 0.5
		var r := 0.36
		var c := Vector3(cos(a) * r, 0, sin(a) * r + 0.04)
		var o := Vector3(cos(a), 0, sin(a))
		if absf(u) > 0.86:   # the curl
			c += Vector3(signf(u) * 0.075, 0, 0.03) * (absf(u) - 0.86) / 0.14
		var h := lerpf(0.29, 0.1, pow(absf(u), 1.5))
		rows.append(PackedVector3Array([c - o * 0.03, c - o * 0.03 + Vector3(0, h, 0), c - o * 0.044 + Vector3(0, h, 0), c - o * 0.044 + Vector3(0, h + 0.025, 0), c + o * 0.044 + Vector3(0, h + 0.025, 0), c + o * 0.044 + Vector3(0, h, 0), c + o * 0.03 + Vector3(0, 0, 0)]))
	_ribbon(b, rows, wall)
	for e: float in [-1.0, 1.0]:   # drum stones that end the wall
		b.cyl(0.05, 0.055, 0.13, e * 0.36, 0, 0.3, wall, MB.LIMEWASH, 8)
		b.sph(0.04, e * 0.36, 0.15, 0.3, wall if not rich else ROYAL, MB.LIMEWASH if not rich else MB.GOLD, Vector3.ONE, 6, 4)
	# tablet with red and gold strokes, flanked by scrolls
	b.box(0.3, 0.05, 0.1, 0, 0, -0.07, wall.darkened(0.12), MB.DRESSED)
	b.extrude(PackedVector2Array([Vector2(-0.08, 0), Vector2(0.08, 0), Vector2(0.08, 0.2), Vector2(0.045, 0.245), Vector2(-0.045, 0.245), Vector2(-0.08, 0.2)]), 0.045, 0, 0.05, -0.07, Color(0.62, 0.63, 0.62), MB.DRESSED)
	Models._h_card(b, 0.115, 0.185, 0, 0.065, -0.045, Color(0.72, 0.14, 0.12))
	for q in 2:
		Models._h_glyph(b, 0, 0.075 + q * 0.085, -0.041, k + q, ROYAL, MB.GOLD, 0.72)
	for e: float in [-1.0, 1.0]:
		b.box(0.05, 0.17, 0.035, e * 0.115, 0.05, -0.065, wall, MB.LIMEWASH)
		if rich:
			Models._h_card(b, 0.03, 0.12, e * 0.115, 0.07, -0.045, ROYAL, MB.GOLD)
	# offering ledge: three cups, oranges, joss sticks in an urn
	b.box(0.34, 0.07, 0.11, 0, 0.02, 0.08, wall.darkened(0.05), MB.LIMEWASH)
	for q in 3:
		b.cyl(0.014, 0.01, 0.018, -0.035 + q * 0.035, 0.09, 0.115, Color(0.95, 0.96, 0.97), MB.COL, 5)
	for e: float in [-1.0, 1.0]:
		for q in 3:
			b.sph(0.019, e * 0.115 + [-0.018, 0.018, 0.0][q], 0.106 + 0.026 * int(q == 2), 0.08 + 0.012 * (q % 2), Color(0.98, 0.55, 0.1), MB.COL, Vector3.ONE, 5, 3)
	b.cyl(0.03, 0.02, 0.035, 0, 0.09, 0.065, BRASS, MB.GOLD, 6)
	for q in 3:
		b.box(0.005, 0.075, 0.005, -0.012 + q * 0.012, 0.12, 0.065, Color(0.75, 0.2, 0.16))
		b.box(0.008, 0.01, 0.008, -0.012 + q * 0.012, 0.195, 0.065, Color(1.0, 0.45, 0.12), MB.FIRE)
	b.smoke(0, 0.2, 0.065, Smoke.INCENSE, 0.55, 0.8)
	b.base = old

## Closed band of wall through rows of section points, flat-shaded per face.
static func _ribbon(b: MB, rows: Array, col: Color) -> void:
	for i in rows.size() - 1:
		var r0: PackedVector3Array = rows[i]
		var r1: PackedVector3Array = rows[i + 1]
		var mid := (r0[0] + r0[4] + r1[0] + r1[4]) * 0.25
		for j in r0.size() - 1:
			var p := [r0[j], r1[j], r1[j + 1], r0[j + 1]]
			var n := ((p[2] as Vector3) - (p[0] as Vector3)).cross((p[3] as Vector3) - (p[1] as Vector3)).normalized()
			if n.dot((p[0] + p[2]) * 0.5 - mid) < 0.0:
				n = -n
			Models._w_poly(b, PackedVector3Array([p[0], p[1], p[2], p[3]]), col.darkened(0.0 if j in [2, 3, 4] else 0.06), MB.LIMEWASH, n)
	for e in 2:
		var r: PackedVector3Array = rows[0 if e == 0 else rows.size() - 1]
		Models._w_poly(b, PackedVector3Array([r[0], r[1], r[5], r[6]]), col, MB.LIMEWASH, Vector3(-1 if e == 0 else 1, 0, 1).normalized())

## Pine with flat cloud-like pads of needles.
static func _pine(b: MB, x: float, y: float, z: float, h: float, seed_: int, lean := 0.08) -> void:
	var old := Models._h_in(b, x, y, z)
	var rng := _rng(seed_)
	var bark := Color(0.46, 0.32, 0.24)
	b.tube(PackedVector3Array([Vector3(0, -0.03, 0), Vector3(lean, h * 0.35, 0.02), Vector3(-lean * 0.4, h * 0.7, 0), Vector3(lean * 0.4, h * 0.92, 0)]), 0.055, bark, MB.WOOD, 6, 0.022, 0.3, false)
	var pal := [Color(0.08, 0.22, 0.14), Color(0.17, 0.38, 0.22), Color(0.36, 0.56, 0.28)]
	b.sway = 0.2
	for q: Array in [[0.2, 0.5, 0.1, 0.2], [-0.17, 0.62, 0.06, 0.2], [0.12, 0.76, -0.1, 0.19], [0.0, 0.95, 0.0, 0.17]]:
		Props._mass(b, Vector3(q[0] * h * 0.85, q[1] * h, q[2] * h), Vector3(q[3], q[3] * 0.38, q[3]) * h, 16, h * 0.1, pal, h * 0.4, h * 1.02, rng, 6)
	b.sway = 0.0
	b.base = old

static func _cypress(b: MB, x: float, y: float, z: float, h: float, seed_: int) -> void:
	var old := Models._h_in(b, x, y, z)
	b.cyl(0.025, 0.03, h * 0.14, 0, -0.02, 0, Color(0.46, 0.32, 0.24), MB.WOOD, 5)
	b.sway = 0.2
	Props._mass(b, Vector3(0, h * 0.2, 0), Vector3(h * 0.2, h * 0.8, h * 0.2), 36, h * 0.13, [Color(0.08, 0.24, 0.13), Color(0.18, 0.42, 0.22), Color(0.4, 0.6, 0.3)], h * 0.1, h, _rng(seed_), 7)
	b.sway = 0.0
	b.base = old

static func _kubur_cina(b: MB, lvl: int) -> void:
	# people: the stepped path climbs from the gate (1.5, 0, 2.95) by z 2.3 (y 0.2) to z 1.1 (y 0.4) and on to the back, 0.44 wide. The old
	# horseshoe tomb is on the upper terrace to the right (2.36, 0.39, 0.6): families stand or kneel in its forecourt, facing -z. The
	# kampung's own graves (Pusara) are small mounds facing down the slope: four on the lower terrace (z 1.72, y 0.17), two on the upper
	# one to the left (z 0.5, y 0.37), each row with a strip of turf at its feet; empty turf until somebody is laid to rest.
	# Paper-burning urn (2.42, 0, 2.62), earth god's house (0.98, 0, 2.62). Rest pavilion (level 3) (1.5, 0.56, 0.42).
	var turn := Models.TURN
	_hill(b)
	# stepped path
	var pc: Color = [Color(0.72, 0.61, 0.43), Color(0.66, 0.64, 0.59), Color(0.72, 0.68, 0.61)][lvl - 1]
	var pm := MB.EARTH if lvl == 1 else MB.STONE
	b.box(0.44, 0.02, 0.62, 1.5, 0.004, 2.64, pc, pm)
	for q: Array in Pusara.STEPS:
		b.box(0.44, 0.13, q[1], 1.5, q[2] - 0.125 + 0.01, q[0], pc, pm)
	# the old tomb, set into the upper terrace
	_omega(b, 2.36, 0.366, 0.6, 1.0, 1, lvl >= 3)
	# earth-god shrine by the path: a little red-roofed house with a lamp and a joss urn (no figure)
	var sx := 0.98
	var sz := 2.62
	b.box(0.3, 0.07, 0.28, sx, 0, sz, STONEC, MB.STONE)
	b.box(0.22, 0.2, 0.17, sx, 0.07, sz - 0.03, Color(0.74, 0.2, 0.15), MB.BRICK if lvl > 1 else MB.LIMEWASH)
	Models._h_card(b, 0.12, 0.13, sx, 0.08, sz + 0.058, LAMPC, MB.GLOW)
	b.roof(0.34, 0.1, 0.32, sx, 0.27, sz - 0.02, TILEC if lvl < 3 else Color(0.2, 0.46, 0.36), false, 0.3, 0.06, 0.02, 0.025, MB.TILE, true, LIME, 0.05)
	b.cyl(0.026, 0.018, 0.035, sx, 0.07, sz + 0.1, BRASS, MB.GOLD, 6)
	# paper-burning urn
	b.lathe(PackedVector2Array([Vector2(0.09, 0), Vector2(0.06, 0.05), Vector2(0.115, 0.13), Vector2(0.1, 0.2), Vector2(0.12, 0.22)]), 2.42, 0, 2.62, Color(0.5, 0.42, 0.34), MB.GOLD if lvl > 1 else MB.CLAY, 10)
	Models._w_flame(b, 2.42, 0.2, 2.62, 0.62)
	b.smoke(2.42, 0.3, 2.62, Smoke.HEARTH, 0.4, 0.7)
	# a pine and cypresses: in the corners the camera looks toward, so that no tree stands before a grave
	var cs := Pusara.corners(turn, "kubur_cina")
	for k in mini(2 if lvl == 1 else 3, cs.size()):
		var p := Pusara.corner(cs[k], 0.27)
		var y := _hy(p.x, p.y) - 0.02
		if k == 0:
			_pine(b, p.x, y, p.y, 1.15, 21, 0.08 * -cs[k].x)
		else:
			_cypress(b, p.x, y, p.y, 1.0 - 0.1 * k, 21 + k)
	var wild := Pusara.tufts("kubur_cina")
	for k in wild.size():   # tufts and wild flowers on the slope
		_plant(b, "grass_tuft" if k % 3 else "wildflower", wild[k].x, _hy(wild[k].x, wild[k].y) - 0.01, wild[k].y, 0.8, k)
	_petals(b, 2.16, 0.8, 2.56, 0.92, _hy(2.36, 0.9) + 0.03, 3, Color(0.98, 0.7, 0.2), 23)   # joss paper laid before the tomb
	_petals(b, 0.3, 2.66, 2.0, 2.9, 0.012, 7, Color(0.98, 0.7, 0.2), 9)
	var g0: float = Pusara.POSTS[0]
	var g1: float = Pusara.POSTS[1]
	if lvl == 1:
		_low_fence(b, 0.08, 2.92, g0 - 0.02, 2.92)
		_low_fence(b, g1 + 0.02, 2.92, 2.92, 2.92)
		return
	# --- level 2: retaining wall with a gateway
	var white := Color(0.95, 0.92, 0.85)
	_wall(b, 0.07, 2.93, g0 - 0.02, 2.93, 0.17, TILEC)
	_wall(b, g1 + 0.02, 2.93, 2.93, 2.93, 0.17, TILEC)
	_wall(b, 2.93, 2.3, 2.93, 2.93, 0.17, TILEC)
	_wall(b, 0.07, 2.3, 0.07, 2.93, 0.17, TILEC)
	for x: float in [g0, g1]:
		b.box(0.12, 0.5 if lvl == 2 else 0.68, 0.12, x, 0, 2.93, white if lvl == 2 else RED, MB.PLASTER if lvl == 2 else MB.LIMEWASH, Vector3.ZERO, 0.1)
		if lvl == 2:
			b.cyl(0.02, 0.13, 0.09, x, 0.5, 2.93, TILEC, MB.TILE, 4, Vector3(0, PI * 0.25, 0))
	if lvl == 2:
		return
	# --- level 3: memorial arch (low: its roof must not stand between the camera and the lower row), rest pavilion at the
	# top of the path, stone lamps
	b.box(1.04, 0.06, 0.09, 1.5, 0.68, 2.93, RED, MB.WOOD)
	b.box(0.5, 0.11, 0.03, 1.5, 0.56, 2.93, Color(0.2, 0.34, 0.5), MB.WOOD)
	for k in 3:
		Models._h_glyph(b, 1.36 + k * 0.14, 0.575, 2.949, k, ROYAL, MB.GOLD, 0.8)
	b.roof(1.2, 0.14, 0.3, 1.5, 0.74, 2.93, Color(0.22, 0.46, 0.36), false, 0.35, 0.08, 0.04, 0.035, MB.TILE, true, white, 0.06)
	b.tube(PackedVector3Array([Vector3(0.88, 0.98, 2.93), Vector3(1.16, 0.9, 2.93), Vector3(1.84, 0.9, 2.93), Vector3(2.12, 0.98, 2.93)]), 0.022, white, MB.LIMEWASH, 5)
	var py := 0.5
	b.box(0.56, 0.2, 0.54, 1.5, py - 0.14, 0.42, STONEC, MB.STONE)
	for q: Vector2 in [Vector2(-0.21, -0.2), Vector2(0.21, -0.2), Vector2(-0.21, 0.2), Vector2(0.21, 0.2)]:
		Models._h_col(b, 1.5 + q.x, py + 0.06, 0.42 + q.y, 0.42, RED, 0.022, ROYAL, MB.GOLD)
	b.box(0.5, 0.05, 0.48, 1.5, py + 0.48, 0.42, Color(0.2, 0.4, 0.5), MB.WOOD)
	Models._w_pyr(b, 0.78, 0.32, 0.76, 1.5, py + 0.52, 0.42, Color(0.24, 0.5, 0.38), MB.TILE, 0.0, 0.5, 0.11, 0.035)
	Models._w_bud(b, 1.5, py + 0.83, 0.42, 1.2)
	for q: Array in Pusara.LANTERNS["kubur_cina"]:
		Props.stone_lantern(b, q[0], _hy(q[0], q[1]) - 0.01, q[1])
	Props.plant_pot(b, 2.1, 0, 2.8, Color(0.93, 0.95, 0.96))
