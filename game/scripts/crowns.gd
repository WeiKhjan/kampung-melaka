class_name Crowns
extends RefCounted
## The trees of the woods as they are seen: a trunk on its roots, boughs that fork and can be followed into the crown, and on
## each bough a puff of leaves with air between it and the next. Eight kinds of crown, so that no two neighbours need be alike.
## The leaves are small cards, each a bunch of leaves with its edges cut (assets/leaves.png, shaders/crown_inc.gdshaderinc), that turn
## to whoever looks: a tree is round from every side, and a few hundred faces are enough for it. Behind the leaves of a
## puff lies one dark, fuller bunch instead of a solid lump.
##
## Only for the eye. What the game takes a tree for, how tall and how thick, is the plain tree in Props that stood here before
## (Bodies): each kind here keeps its height, its reach and the place of its trunk and buttresses, and so must whoever changes one.
## A tree has the same boughs and puffs at every level of detail (Green.level, Props.lean), only more and smaller bunches close by.

## The bunches on the sheet of leaves (tools/make_leaves.py).
enum {BROAD, GREAT, SMALL, LONG, HEART, BEARD, SPRAY, MOSS}
const CELL := Vector2(0.25, 0.5)

enum Form {UMBRELLA, DOME, TIERS, SPIRE, OPEN, WEEPING, GIANT, GNARLED, FERN}

static var _sheet: Texture2D

static func sheet() -> Texture2D:
	if _sheet == null:
		_sheet = load("res://assets/leaves.png")
	return _sheet

## One card about `mid`, `half` as wide and as high from its middle, that grows on a body facing `n` there; turned by `roll`.
## Without `shade` it is left out of the sun's shadow.
static func card(b: MB, mid: Vector3, n: Vector3, half: Vector2, roll: float, cell: int, col: Color, flip := false, shade := true) -> void:
	var f := b.crown
	var i := f.v.size()
	var nn := (b.base.basis * n).normalized()
	if absf(absf(nn.y) - 0.7) < 0.004:   # (the shader tells from n how the card lies: it must not be in doubt)
		nn.y *= 1.02
		nn = nn.normalized()
	var u := (Vector3.UP if absf(nn.y) < 0.7 else Vector3.RIGHT).cross(nn).normalized()
	var v := nn.cross(u)
	var s := b.base.basis.y.length()
	var o := b.base * mid
	var c := Color(col.r, col.g, col.b, 1.0 - b.sway)
	var x := Vector2(cos(roll), sin(roll))
	var y := Vector2(-x.y, x.x)
	var at := Vector2(cell % 4, cell >> 2) * CELL
	for k in 4:
		var q := Vector2(-1.0 if k in [0, 3] else 1.0, 1.0 if k < 2 else -1.0)
		var w := (x * (q.x * half.x) + y * (q.y * half.y)) * s
		f.v.append(o + u * w.x + v * w.y)
		f.n.append(nn)
		f.c.append(c)
		f.uv.append(w)
		f.uv2.append(at + Vector2(0.5 + 0.49 * (-q.x if flip else q.x), 0.5 - 0.49 * q.y) * CELL - Vector2(2 if shade else 3, 0))
	f.idx.append_array([i, i + 1, i + 2, i, i + 2, i + 3])

class Leaves:   # the leaves of one tree
	var dark: Color
	var mid: Color
	var light: Color
	var low := 0.0           # the height of the whole crown: its puffs shade together from a dark underside to a sunlit top
	var high := 1.0
	var kinds := [BROAD]
	var size := 0.2          # of a bunch, from its middle
	var many := 14           # bunches to a puff, from the usual height
	var spin := PI           # how far they are turned at random
	var flat := 1.0          # how high a bunch is for its width: where all leaves lie level one sees them slantwise

	func tone(y: float, up: float) -> Color:
		var t := clampf((y - low) / maxf(high - low, 0.01), 0.0, 1.0) * 0.55 + (up * 0.5 + 0.5) * 0.45
		t = 0.12 + 0.88 * t
		return dark.lerp(mid, smoothstep(0.08, 0.55, t)).lerp(light, smoothstep(0.55, 1.0, t))

static func _leaves(hue: float, low: float, high: float, kinds: Array, size: float, many: int, sat := 1.0, val := 1.0) -> Leaves:
	var l := Leaves.new()
	l.dark = Props._tone(Color.from_hsv(hue + 0.045, 0.72 * sat, 0.25 * val))
	l.mid = Props._tone(Color.from_hsv(hue, 0.68 * sat, 0.45 * val))
	l.light = Props._tone(Color.from_hsv(hue - 0.035, 0.64 * sat, 0.58 * val))
	l.low = low
	l.high = high
	l.kinds = kinds
	l.size = size
	l.many = many
	return l

## A puff of leaves on the end of a bough: its heart, and bunches strewn evenly over it, fewest below.
static func puff(b: MB, c: Vector3, rad: Vector3, l: Leaves, rng: RandomNumberGenerator, share := 1.0) -> void:
	var lod := Green._lod()
	var n := maxi(3, int(l.many * share * [0.5, 1.0, 1.3, 1.8][lod + 1]))
	var size: float = l.size * [1.27, 1.0, 0.88, 0.76][lod + 1]
	var own := Green._own(rng)
	var turn := own.randf() * TAU
	var hc := l.tone(c.y, 0.35)
	card(b, c - Vector3(0, rad.y * 0.12, 0), Vector3.UP, Vector2(rad.x * 0.84, lerpf(rad.y, rad.x, 0.35) * 0.84), own.randf_range(-0.4, 0.4), HEART, Color(hc.r * 0.84, hc.g * 0.87, hc.b * 0.9), own.randf() < 0.5)
	for k in n:
		var y := 1.0 - (k + 0.5) / n * 1.5   # from the top down to a little below the middle
		var a := turn + k * 2.39996 + own.randf_range(-0.3, 0.3)
		var hr := sqrt(maxf(0.0, 1.0 - y * y))
		var d := Vector3(cos(a) * hr, y, sin(a) * hr)
		var out := (d / rad).normalized()
		var sz := size * own.randf_range(0.82, 1.2)
		var p := c + d * rad * own.randf_range(0.74, 0.98)
		var g := own.randf_range(0.93, 1.06)
		var warm := own.randf_range(-0.035, 0.045)
		var cc := l.tone(p.y, out.y)
		cc = Color(cc.r * g * (1.0 + warm), cc.g * g, cc.b * g * (1.0 - warm))
		card(b, p, out, Vector2(sz, sz * l.flat), own.randf_range(-l.spin, l.spin), l.kinds[(k + int(turn * 3.0)) % l.kinds.size()], cc, own.randf() < 0.5, k % 2 == 0)

## A bough from `p` to `q`: it leaves the trunk steeply and bends over to its puff. Gives back a place along it.
static func bough(b: MB, p: Vector3, q: Vector3, r: float, bark: Color, rise := 0.35) -> Vector3:
	var lod := Green._lod()
	var knee := p.lerp(q, 0.5) + Vector3.UP * ((q.y - p.y) * 0.1 + p.distance_to(q) * rise * 0.3)
	knee += (p - q) * Vector3(0.12, 0, 0.12)
	if lod < 0:
		b.tube(PackedVector3Array([p, q]), r, bark, MB.BARK, 3, r * 0.5, 0.4, false)
	else:
		var pts := PackedVector3Array([p, knee, q])
		pts[2] = knee.lerp(q, 0.85)   # (it runs out among the leaves)
		_branch(b, pts, r, r * 0.16, bark, 4 if lod < 1 else 6)
	return knee

# (Not MB.tube and MB.lathe: those round whatever is thick, as they must for a beam one stands before. Here are whole woods.)
static func _branch(b: MB, pts: PackedVector3Array, r0: float, r1: float, bark: Color, seg: int) -> void:
	var f := b.solid
	var i0 := f.v.size()
	var run := 0.0
	var n := pts.size()
	for k in n:
		var tg := (pts[mini(k + 1, n - 1)] - pts[maxi(k - 1, 0)]).normalized()
		var u := tg.cross(Vector3.UP if absf(tg.y) < 0.95 else Vector3.RIGHT).normalized()
		var v := tg.cross(u)
		var r := lerpf(r0, r1, float(k) / (n - 1))
		if k > 0:
			run += pts[k].distance_to(pts[k - 1])
		for s in seg + 1:
			var a := TAU * (s % seg) / seg
			var o := u * cos(a) + v * sin(a)
			f.v.append(b.base * (pts[k] + o * r))
			f.n.append((b.base.basis * o).normalized())
			var g := 1.0 - 0.4 * (0.5 - o.y * 0.5)
			f.c.append(Color(bark.r * g, bark.g * g, bark.b * g, 1.0 - b.sway))
			f.uv.append(Vector2(TAU * r0 * s / seg, run))
			f.uv2.append(Vector2(MB.BARK, 0))
	for k in n - 1:
		for s in seg:
			var a0 := i0 + k * (seg + 1) + s
			b._face(f, a0, a0 + seg + 2, a0 + 1)
			b._face(f, a0, a0 + seg + 1, a0 + seg + 2)

## A trunk through these points ([height, radius, aside x, aside z]).
static func trunk(b: MB, rows: Array, bark: Color, sides: int) -> void:
	var lod := Green._lod()
	var seg := sides if lod < 1 else sides + 4
	var f := b.solid
	var i0 := f.v.size()
	var n := rows.size()
	for k in n:
		var e: Array = rows[k]
		var was: Array = rows[maxi(k - 1, 0)]
		var then: Array = rows[mini(k + 1, n - 1)]
		var slope := (float(was[1]) - float(then[1])) / maxf(0.01, float(then[0]) - float(was[0]))
		for s in seg + 1:
			var a := -TAU * (s % seg) / seg
			var o := Vector3(cos(a), 0, sin(a))
			f.v.append(b.base * (Vector3(e[2], e[0], e[3]) + o * float(e[1])))
			f.n.append((b.base.basis * (o + Vector3.UP * clampf(slope, -0.2, 1.0))).normalized())
			var g := lerpf(0.62, 1.0, smoothstep(0.0, 0.9, float(e[0])))
			f.c.append(Color(bark.r * g, bark.g * g, bark.b * g, 1.0))
			f.uv.append(Vector2(0.1 * TAU * s / seg, e[0]))
			f.uv2.append(Vector2(MB.BARK, 0))
	for k in n - 1:
		for s in seg:
			var a0 := i0 + k * (seg + 1) + s
			b._face(f, a0, a0 + seg + 2, a0 + 1)
			b._face(f, a0, a0 + seg + 1, a0 + seg + 2)

## Buttresses, as the trees of the lowland forest have them: thin boards that sweep down from the trunk and run out as roots.
static func roots(b: MB, n: int, turn: float, reach: float, high: float, thick: float, bark: Color, rng: RandomNumberGenerator) -> void:
	var lod := Green._lod()
	for i in n:
		var a := turn + TAU * i / n
		var k := rng.randf_range(0.85, 1.12)
		var way := rng.randf_range(-0.5, 0.5)
		if lod < 0:
			b.extrude(PackedVector2Array([Vector2(0.04, 0), Vector2(reach * k, 0), Vector2(0.06, high)]), thick, 0, -0.03, 0, bark, MB.BARK, Vector3(0, -a, 0), 0.4)
			continue
		b.extrude(PackedVector2Array([Vector2(0.02, 0), Vector2(reach * k, 0), Vector2(reach * k * 0.72, high * 0.2), Vector2(reach * k * 0.42, high * 0.58), Vector2(0.06, high * k * 1.15)]), thick, 0, -0.03, 0, bark, MB.BARK, Vector3(0, -a, 0), 0.45)
		if lod > 0:   # the root goes on through the litter
			var d := Vector3(cos(a), 0, sin(a))
			var e := d.rotated(Vector3.UP, way)
			_branch(b, PackedVector3Array([d * reach * k * 0.72 + Vector3.UP * 0.02, d * reach * k * 1.05 + Vector3.UP * 0.012, d * reach * k * 1.1 + e * 0.16 - Vector3.UP * 0.03]), thick * 0.55, thick * 0.2, bark.darkened(0.2), 5)

## Lianas and aerial roots that hang from the crown; on a mossy tree beards of lichen.
static func hang(b: MB, p: Vector3, wide: float, ln: float, col: Color) -> void:
	var was := b.sway
	b.sway = 0.6
	card(b, p - Vector3(0, ln * 0.5, 0), Vector3.UP, Vector2(wide, ln * 0.58), 0.0, BEARD, col, p.x > 0.0)
	b.sway = was

## Moss on the trunk and along a bough.
static func moss(b: MB, p: Vector3, q: Vector3, r: float, n: int, rng: RandomNumberGenerator) -> void:
	var own := Green._own(rng)
	if Green._lod() < 0:
		n = (n + 1) >> 1
	else:
		n *= 2
	for k in n:
		var at := p.lerp(q, (k + own.randf()) / n)
		var s := r * own.randf_range(1.35, 2.0)
		var col := Props._g("5f8038").lerp(Props._g("9db85c"), own.randf())
		var out := _at(k * 2.39996 + own.randf_range(-0.4, 0.4), 1.0, 0.45).normalized()
		card(b, at + out * r * 1.1, out, Vector2(s, s * 1.15), own.randf_range(-0.6, 0.6), MOSS, col, k % 2 == 0)

## A crown or a part of one as Props._mass has it, for the trees that are still put together there: the same place, reach,
## colours and luck (one throw).
static func mass(b: MB, c: Vector3, rad: Vector3, many: int, size: float, pal: Array, low: float, high: float, rng: RandomNumberGenerator, kinds := [SMALL, BROAD]) -> void:
	var l := Leaves.new()
	l.dark = pal[0]
	l.mid = pal[1]
	l.light = pal[2]
	l.low = low
	l.high = high
	l.kinds = kinds
	l.size = size
	l.many = many
	puff(b, c, rad, l, rng)

# ---------- the kinds ----------

## What each of the trees that are strewn over the land (Terrain.KINDS) looks like: [form, height, hue] for each variant.
## The heights are those of the plain trees (Terrain._grow).
const WOODS := {
	"rain": [[Form.UMBRELLA, 2.7, 0.0], [Form.DOME, 3.05, -0.02], [Form.UMBRELLA, 3.4, 0.025]],
	"rain2": [[Form.OPEN, 2.0, -0.045], [Form.WEEPING, 2.3, 0.02]],
	"tall": [[Form.GIANT, 4.5, 0.265], [Form.GIANT, 5.2, 0.245]],
	"canopy": [[Form.SPIRE, 2.5, 0.0], [Form.TIERS, 3.05, 0.03], [Form.DOME, 3.6, -0.03]],
}
## ...and on the cold heights: Kinabalu, Cameron, Bengoh.
const HEIGHTS := {
	"rain2": [[Form.FERN, 2.0, 0.0], [Form.GNARLED, 2.3, 0.02]],
	"canopy": [[Form.GNARLED, 2.5, -0.02], [Form.TIERS, 3.05, 0.03], [Form.GNARLED, 3.6, 0.0]],
}

static func has(kname: String) -> bool:
	return WOODS.has(kname)

## The tree of a kind and variant. Its first throw turns the buttresses, as in the plain tree, so that they lie where
## people walk round them and the axe meets them.
static func tree(b: MB, kname: String, variant: int, rng: RandomNumberGenerator, cold := false) -> void:
	var turn := rng.randf_range(0, TAU)
	var e: Array = (HEIGHTS[kname] if cold and HEIGHTS.has(kname) else WOODS[kname])[variant]
	grow(b, e[0], e[1], turn, e[2], Green._own(rng))

## A place on the crown: `a` round it, `out` from its middle, `y` its height.
static func _at(a: float, out: float, y: float) -> Vector3:
	return Vector3(cos(a) * out, y, sin(a) * out)

## The whole tree of a kind, `h` tall, its buttresses turned by `turn`. `rng` is its own.
static func grow(b: MB, form: Form, h: float, turn: float, hue: float, rng: RandomNumberGenerator) -> void:
	match form:
		Form.UMBRELLA: _umbrella(b, h, turn, hue, rng)
		Form.DOME: _dome(b, h, turn, hue, rng)
		Form.TIERS: _tiers(b, h, turn, hue, rng)
		Form.SPIRE: _spire(b, h, turn, hue, rng)
		Form.OPEN: _open(b, h, turn, hue, rng)
		Form.WEEPING: _weeping(b, h, turn, hue, rng)
		Form.GIANT: _giant(b, h, turn, hue, rng)
		Form.GNARLED: _gnarled(b, h, turn, hue, rng)
		Form.FERN: _fern(b, h, turn, rng)
	b.sway = 0.0

## The rain tree: a short trunk, boughs that fork low and reach far, and on them a wide, shallow roof of small leaves.
static func _umbrella(b: MB, h: float, turn: float, hue: float, rng: RandomNumberGenerator) -> void:
	var bark := Props._g("957b5e")
	var fork := h * 0.4
	trunk(b, [[-0.04, 0.24, 0, 0], [h * 0.08, 0.14, 0, 0], [fork, 0.105, 0, 0], [fork + 0.16, 0.02, 0, 0]], bark, 7)
	roots(b, 3, turn, 0.38, 0.44, 0.05, bark, rng)
	var l := _leaves(0.27 + hue, h * 0.56, h * 0.96, [SMALL, SMALL, BROAD, SPRAY], h * 0.063, 8)
	l.flat = 0.72
	l.spin = 0.7
	for i in 5:
		var a := turn + 0.4 + TAU * i / 5.0 + rng.randf_range(-0.18, 0.18)
		var mid := _at(a, h * 0.17, h * rng.randf_range(0.58, 0.63))
		b.sway = 0.0
		_branch(b, PackedVector3Array([Vector3(0, fork - 0.05, 0), _at(a, h * 0.07, fork + h * 0.1), mid]), 0.062, 0.042, bark, 4 if Green._lod() < 1 else 6)
		for s: float in [-1.0, 1.0]:
			var q := _at(a + s * 0.3, h * rng.randf_range(0.34, 0.41), h * rng.randf_range(0.7, 0.77))
			b.sway = 0.15
			bough(b, mid, q, 0.036, bark)
			b.sway = 0.45
			puff(b, q + Vector3.UP * h * 0.02, Vector3(0.14, 0.055, 0.14) * h * rng.randf_range(0.88, 1.1), l, rng)
	for i in 3:
		var a := turn + TAU * i / 3.0
		var q := _at(a, h * 0.13, h * rng.randf_range(0.82, 0.9))
		b.sway = 0.1
		bough(b, Vector3(0, fork, 0), q, 0.045, bark, 0.0)
		b.sway = 0.45
		puff(b, q, Vector3(0.15, 0.06, 0.15) * h, l, rng)
	for i in 3:
		hang(b, _at(turn + 1.0 + i * 2.1, h * 0.3, h * 0.66), 0.07, h * rng.randf_range(0.18, 0.34), Props._g("6f8a3c"))

## A broad round crown in many billows, close above and open below.
static func _dome(b: MB, h: float, turn: float, hue: float, rng: RandomNumberGenerator) -> void:
	var bark := Props._g("8d7459")
	var fork := h * 0.42
	trunk(b, [[-0.04, 0.24, 0, 0], [h * 0.08, 0.14, 0, 0], [fork, 0.1, 0.02, 0], [h * 0.88, 0.012, 0, 0.02]], bark, 7)
	roots(b, 3, turn, 0.38, 0.5, 0.05, bark, rng)
	var l := _leaves(0.285 + hue, h * 0.48, h * 0.98, [BROAD, GREAT, BROAD], h * 0.068, 8)
	for ring: Array in [[6, 0.33, 0.58, 0.125], [4, 0.2, 0.77, 0.135], [1, 0.0, 0.92, 0.14]]:
		for i in int(ring[0]):
			var a := turn + float(ring[2]) * 9.0 + TAU * i / float(ring[0]) + rng.randf_range(-0.16, 0.16)
			var q := _at(a, h * float(ring[1]) * rng.randf_range(0.92, 1.1), h * (float(ring[2]) + rng.randf_range(-0.035, 0.035)))
			b.sway = 0.12
			if float(ring[1]) > 0.0 and (ring[0] == 6 or i % 2 == 0):
				bough(b, Vector3(0, q.y - h * 0.2, 0), q, 0.045, bark)
			b.sway = 0.45
			var r: float = h * float(ring[3]) * rng.randf_range(0.9, 1.1)
			puff(b, q, Vector3(r, r * 0.72, r), l, rng)
	# a bird's nest fern in the fork
	var nest := _at(turn + 0.7, 0.1, fork + 0.06)
	for k in 2:
		card(b, nest + Vector3(0, 0.03 * k, 0), _at(turn + 0.7, 0.4, 1.0), Vector2(0.15, 0.13), k * 0.5 - 0.2, LONG, Props._g("8fb84a") if k == 0 else Props._g("6f9c3c"), k == 1)

## Boughs in storeys, each a flat plate of leaves with daylight above and below it (ketapang).
static func _tiers(b: MB, h: float, turn: float, hue: float, rng: RandomNumberGenerator) -> void:
	var bark := Props._g("93795c")
	trunk(b, [[-0.04, 0.17, 0, 0], [h * 0.2, 0.09, 0, 0], [h * 0.99, 0.012, 0, 0]], bark, 6)
	roots(b, 4, turn, 0.24, 0.2, 0.04, bark, rng)
	var l := _leaves(0.275 + hue, h * 0.46, h * 1.05, [GREAT, GREAT, BROAD], h * 0.072, 6)
	l.flat = 0.56
	l.spin = 0.3
	for t: Array in [[0.44, 0.37, 5], [0.65, 0.28, 4], [0.83, 0.17, 3], [0.99, 0.0, 1]]:
		for i in int(t[2]):
			var a := turn + float(t[0]) * 7.0 + TAU * i / float(t[2]) + rng.randf_range(-0.15, 0.15)
			var y := h * float(t[0])
			var q := _at(a, h * float(t[1]) * rng.randf_range(0.9, 1.08), y + h * rng.randf_range(0.0, 0.03))
			b.sway = 0.15
			if float(t[1]) > 0.0:
				bough(b, Vector3(0, y - h * 0.05, 0), q, 0.03, bark, 0.15)
			b.sway = 0.45
			var r := h * (0.135 if float(t[1]) > 0.2 else 0.125) * rng.randf_range(0.92, 1.1)
			puff(b, q, Vector3(r * 1.15, r * 0.24, r * 1.15), l, rng)

## Young and slender: a tall egg of leaves on a thin straight stem.
static func _spire(b: MB, h: float, turn: float, hue: float, rng: RandomNumberGenerator) -> void:
	var bark := Props._g("a08a6a")
	trunk(b, [[-0.04, 0.17, 0, 0], [h * 0.2, 0.085, 0, 0], [h * 0.97, 0.01, 0.02, 0]], bark, 6)
	var l := _leaves(0.255 + hue, h * 0.4, h * 1.08, [BROAD, SMALL, SPRAY], h * 0.069, 7)
	for i in 11:
		var t := i / 10.0
		var a := turn + i * 2.39996
		var wide := sin(PI * (0.2 + 0.68 * t)) * 0.24
		var q := _at(a, h * wide * rng.randf_range(0.85, 1.1), h * lerpf(0.45, 1.0, t))
		b.sway = 0.15
		if i < 9:
			bough(b, Vector3(0, q.y - h * 0.09, 0), q, 0.026, bark)
		b.sway = 0.45
		var r := h * lerpf(0.135, 0.095, t) * rng.randf_range(0.92, 1.1)
		puff(b, q, Vector3(r, r * 0.78, r), l, rng)

## Grown crooked toward the light: few boughs, each with its own cloud, and much sky between them.
static func _open(b: MB, h: float, turn: float, hue: float, rng: RandomNumberGenerator) -> void:
	var bark := Props._g("8a7663")
	var way := _at(turn + 1.0, 1.0, 0.0)
	var k0 := way * h * 0.05
	var k1 := way * h * 0.01
	trunk(b, [[-0.04, 0.2, 0, 0], [h * 0.09, 0.12, 0, 0], [h * 0.3, 0.09, k0.x, k0.z], [h * 0.5, 0.075, k1.x, k1.z], [h * 0.58, 0.02, k1.x, k1.z]], bark, 6)
	roots(b, 3, turn, 0.34, 0.34, 0.045, bark, rng)
	var l := _leaves(0.3 + hue, h * 0.52, h * 1.02, [SPRAY, SMALL, BROAD], h * 0.070, 8)
	var top := Vector3(k1.x, h * 0.5, k1.z)
	for i in 6:
		var a := turn + 1.0 + i * TAU / 6.0 + rng.randf_range(-0.25, 0.25)
		var near := i % 2 == 1
		var q := top + _at(a, h * (0.17 if near else rng.randf_range(0.31, 0.38)), h * (0.4 if near else rng.randf_range(0.16, 0.27)))
		b.sway = 0.12
		var knee := bough(b, top if not near else top - Vector3(0, 0.04, 0), q, 0.055 if not near else 0.045, bark, 0.5)
		b.sway = 0.45
		var r := h * rng.randf_range(0.13, 0.15)
		puff(b, q, Vector3(r * 1.1, r * 0.7, r * 1.1), l, rng)
		if not near:
			var q2 := knee + _at(a + 1.0, h * 0.13, h * 0.1)
			b.sway = 0.2
			if Green._lod() >= 0:
				bough(b, knee, q2, 0.026, bark)
			b.sway = 0.45
			puff(b, q2, Vector3(r * 0.7, r * 0.5, r * 0.7), l, rng, 0.6)
			if i != 2:
				hang(b, knee.lerp(q, 0.6), 0.06, h * rng.randf_range(0.2, 0.32), Props._g("7a9040"))

## Long leaves that hang in tassels, on a low dark crown (the wild mango).
static func _weeping(b: MB, h: float, turn: float, hue: float, rng: RandomNumberGenerator) -> void:
	var bark := Props._g("7d6850")
	var fork := h * 0.38
	trunk(b, [[-0.04, 0.2, 0, 0], [h * 0.09, 0.13, 0, 0], [fork, 0.1, 0, 0], [h * 0.88, 0.012, 0, 0]], bark, 6)
	roots(b, 3, turn, 0.34, 0.36, 0.05, bark, rng)
	var l := _leaves(0.3 + hue, h * 0.4, h * 1.0, [LONG], h * 0.078, 8, 1.05, 0.94)
	l.spin = 0.55
	for ring: Array in [[5, 0.34, 0.56, 0.145], [5, 0.24, 0.76, 0.14], [1, 0.0, 0.9, 0.16]]:
		for i in int(ring[0]):
			var a := turn + float(ring[2]) * 5.0 + TAU * i / float(ring[0]) + rng.randf_range(-0.2, 0.2)
			var q := _at(a, h * float(ring[1]) * rng.randf_range(0.92, 1.08), h * (float(ring[2]) + rng.randf_range(-0.03, 0.03)))
			b.sway = 0.12
			if float(ring[1]) > 0.3:
				bough(b, Vector3(0, fork - 0.04, 0), q, 0.045, bark, 0.6)
			b.sway = 0.55
			var r: float = h * float(ring[3]) * rng.randf_range(0.9, 1.1)
			puff(b, q, Vector3(r, r * 0.8, r), l, rng)

## One of the great ones that stand out above the roof of the forest: a long clean pale bole on high buttresses, boughs
## like the ribs of a parasol, and a cauliflower of small leaves on each.
static func _giant(b: MB, h: float, turn: float, hue: float, rng: RandomNumberGenerator) -> void:
	var bark := Props._g("bfa582")
	trunk(b, [[-0.04, 0.2, 0, 0], [0.4, 0.13, 0, 0], [h * 0.45, 0.105, 0.02, 0], [h * 0.76, 0.08, 0, 0], [h * 0.97, 0.01, 0, 0]], bark, 7)
	roots(b, 4, turn, 0.46, 0.9, 0.045, bark.darkened(0.12), rng)
	var l := _leaves(hue, h * 0.7, h * 1.02, [SMALL, BROAD, SMALL], 0.195, 7, 0.94, 1.02)
	var n := 7
	for i in n + 2:
		var top := i >= n
		var a := turn + i * 2.39996
		var low := i % 2 == 0
		var q := _at(a, (0.0 if i == n else 0.3) if top else rng.randf_range(0.66, 0.86) * (1.0 if low else 0.72), h * ((0.99 if i == n else 0.95) if top else (rng.randf_range(0.76, 0.81) if low else rng.randf_range(0.86, 0.9))))
		b.sway = 0.1
		if not top:
			bough(b, Vector3(0, q.y - (0.62 if low else 0.5), 0), q, 0.045, bark, 0.5)
		b.sway = 0.5
		var r := rng.randf_range(0.34, 0.41)
		puff(b, q, Vector3(r, r * 0.6, r), l, rng)

## The mossy forest of the cold heights: a low, bent, many-armed tree, wrapped in moss, with beards of lichen.
static func _gnarled(b: MB, h: float, turn: float, hue: float, rng: RandomNumberGenerator) -> void:
	var bark := Props._g("6f6a4a")
	var k0 := _at(turn + 2.0, h * 0.05, 0.0)
	var k1 := _at(turn - 1.0, h * 0.05, 0.0)
	trunk(b, [[-0.04, 0.19, 0, 0], [h * 0.07, 0.12, 0, 0], [h * 0.22, 0.095, k0.x, k0.z], [h * 0.42, 0.085, k1.x, k1.z], [h * 0.49, 0.02, k1.x, k1.z]], bark, 6)
	roots(b, 4, turn, 0.3, 0.26, 0.05, bark, rng)
	var l := _leaves(0.295 + hue, h * 0.45, h * 0.98, [SMALL, MOSS, SMALL, BROAD], h * 0.063, 7, 0.86, 0.95)
	moss(b, Vector3(0, 0.12, 0), Vector3(k0.x, h * 0.22, k0.z), 0.1, 3, rng)
	moss(b, Vector3(k0.x, h * 0.2, k0.z), Vector3(k1.x, h * 0.42, k1.z), 0.085, 3, rng)
	var top := Vector3(k1.x, h * 0.4, k1.z)
	for i in 7:
		var a := turn + i * TAU / 7.0 + rng.randf_range(-0.2, 0.2)
		var near := i % 3 == 2
		var q := top + _at(a, h * (0.14 if near else rng.randf_range(0.27, 0.37)), h * (0.5 if near else rng.randf_range(0.2, 0.38)))
		b.sway = 0.1
		var knee := bough(b, top, q, 0.05, bark, 0.9)
		moss(b, top.lerp(knee, 0.35), knee.lerp(q, 0.55), 0.05, 2, rng)
		var r0 := h * 0.13
		if not near:
			for k in 2:   # one in the gap by the trunk, one from the tip of the bough
				hang(b, knee.lerp(q, 0.2) if k == 0 else q + _at(a, r0 * 0.75, -r0 * 0.25), 0.14, h * rng.randf_range(0.17, 0.27), Props._g("7f8c68").lerp(Props._g("65744f"), rng.randf()))
		b.sway = 0.4
		var r := h * rng.randf_range(0.115, 0.145)
		puff(b, q, Vector3(r * 1.1, r * 0.62, r * 1.1), l, rng)

## A tree fern (paku gajah): a dark, shaggy stem and a wheel of arching fronds, the youngest still rolled up in the middle.
static func _fern(b: MB, h: float, turn: float, rng: RandomNumberGenerator) -> void:
	var lod := Green._lod()
	var bark := Props._g("4f4030")
	var lean_ := _at(turn, 0.1, 0.0)
	var y := h * 0.74
	trunk(b, [[-0.04, 0.17, 0, 0], [0.18, 0.1, 0, 0], [y * 0.55, 0.075, lean_.x * 0.4, lean_.z * 0.4], [y, 0.085, lean_.x, lean_.z]], bark, 6)
	var top := Vector3(lean_.x, y, lean_.z)
	moss(b, Vector3(0, 0.1, 0), Vector3(lean_.x * 0.4, y * 0.5, lean_.z * 0.4), 0.075, 3, rng)
	var n := 13
	var c0 := Props._g("3a6b2c")
	var c1 := Props._g("86ad4a")
	b.sway = 0.7
	for i in n:
		var high := i % 3 == 0
		var k := rng.randf_range(0.9, 1.08)
		Props._feather(b, top, turn + TAU * i / n + rng.randf_range(-0.12, 0.12), h * 0.6 * k, (0.85 if high else 0.45) * k, 0.85 if high else 0.72, h * 0.17, 13, Props._vary(c0, rng), Props._vary(c1, rng), 0.12)
	for i in 4:   # old fronds hang brown against the stem
		Props._feather(b, top - Vector3(0, 0.03, 0), turn + 0.5 + TAU * i / 4.0, h * 0.3, -0.35, 0.9, h * 0.11, 8, Props._g("6b5433"), Props._g("96794a"), 0.12)
	if lod > 0:
		for i in 3:   # the crooks of the young ones
			var a := turn + i * 2.1
			var d := _at(a, 1.0, 0.0)
			b.tube(PackedVector3Array([top, top + d * 0.04 + Vector3.UP * 0.16, top + d * 0.1 + Vector3.UP * 0.22, top + d * 0.13 + Vector3.UP * 0.17, top + d * 0.09 + Vector3.UP * 0.15]), 0.016, Props._g("7c6a36"), MB.LEAF, 5, 0.01, 0.2, false)
	b.sway = 0.0
