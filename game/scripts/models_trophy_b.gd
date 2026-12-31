class_name ModelsTrophyB
extends RefCounted
## Trophies of the short runs (Cabaran): decorative buildings that are won, not bought. Each has three looks:
## 0 for a bronze medal, 1 for silver, 2 for gold. Footprint 2 x 2 tiles, origin at the corner (as in ModelsDecor).
## The camera looks from (+x, +z): the corner (2, 2) is nearest, (2, 0) is on the right and (0, 2) on the left.

const SILVER := Color(0.8, 0.82, 0.86)
const MOSS := Color(0.27, 0.42, 0.13)
const FLESH := Color(0.8, 0.15, 0.06)     # rafflesia
const WART := Color(0.98, 0.68, 0.44)
const FUR := Color(0.94, 0.44, 0.1)       # tiger
const PALE := Color(1.0, 0.92, 0.8)
const BELIAN := Color(0.33, 0.23, 0.17)   # ironwood

static func _trim(v: int) -> Color:
	return SILVER if v == 1 else ModelsDecor.GOLD

## Frame at p, turned by ry and then leaning toward the camera by tilt.
static func _lean(b: MB, p: Vector3, ry: float, tilt: float, s := 1.0) -> Transform3D:
	var old := b.base
	var ax := Vector3(1, 0, -1).normalized()
	b.base = old * Transform3D((Basis(ax, tilt) * Basis(Vector3.UP, ry)).scaled(Vector3.ONE * s), p)
	return old

const LITE := 0.55

## Builds a model of many small round parts with the sides and bevels MB would give it at k of its size,
## which is what one sees of it in the village, and sets it into b full size.
static func _lite(b: MB, f: Callable, k := LITE) -> void:
	var m := MB.new()
	m.split_fire = b.split_fire
	m.base = Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3.ZERO)
	f.call(m)
	_merge(b, m, Transform3D(Basis.from_scale(Vector3.ONE / k), Vector3.ZERO))

## Copies everything built in m into b, moved by t.
static func _merge(b: MB, m: MB, t: Transform3D) -> void:
	var x := b.base * t
	var had := [b.solid.idx.size(), b.leaf.idx.size()]
	for pair: Array in [[b.solid, m.solid], [b.leaf, m.leaf], [b.fire, m.fire]]:
		var d: MB.Buf = pair[0]
		var s: MB.Buf = pair[1]
		var i0 := d.v.size()
		for k in s.v.size():
			d.v.append(x * s.v[k])
			d.n.append((x.basis * s.n[k]).normalized())
		d.c.append_array(s.c)
		d.uv.append_array(s.uv)
		d.uv2.append_array(s.uv2)
		for i in s.idx:
			d.idx.append(i0 + i)
	for e: Array in m._flames:   # (and what burns on it)
		var k := x.basis.y.length()
		b._flames.append([x * (e[0] as Vector3), float(e[1]) * k, float(e[2]) * k, e[3], e[4], float(e[5]) * k, e[6], x * (e[7] as Vector3), e[8]])
	Bodies.merge(b, m, x, had[0], had[1])

## Curved patch p = f(u, v), u and v in 0..1, lit as seen from the side away from mid; c(u, v) gives its colour.
static func _surf(b: MB, nu: int, nv: int, f: Callable, c: Callable, mid: Vector3, mat := MB.LEATHER) -> void:
	var s := b._buf(mat)
	var i0 := s.v.size()
	for iu in nu + 1:
		for iv in nv + 1:
			var u := float(iu) / nu
			var w := float(iv) / nv
			var p: Vector3 = f.call(u, w)
			var du: Vector3 = f.call(minf(u + 0.03, 1.0), w) - f.call(maxf(u - 0.03, 0.0), w)
			var dv: Vector3 = f.call(u, minf(w + 0.03, 1.0)) - f.call(u, maxf(w - 0.03, 0.0))
			var n := du.cross(dv)
			n = n.normalized() if n.length() > 1e-9 else (p - mid).normalized()
			if n.dot(p - mid) < 0.0:
				n = -n
			s.v.append(b.base * p); s.n.append((b.base.basis * n).normalized())
			s.c.append(b._shaded(c.call(u, w), 1.0)); s.uv.append(Vector2(u * 0.36, w * 0.42)); s.uv2.append(Vector2(mat, 0))
	for iu in nu:
		for iv in nv:
			var a := i0 + iu * (nv + 1) + iv
			b._face(s, a, a + nv + 2, a + 1)
			b._face(s, a, a + nv + 1, a + nv + 2)

## Round bar through points with a radius and colour at each; ref must never lie along it.
static func _rope(b: MB, pts: Array, rad: Array, cols: Array, ref: Vector3, mat: float, seg: int) -> void:
	var i0 := b.solid.v.size()
	var m := pts.size()
	for k in m:
		var tg := ((pts[mini(k + 1, m - 1)] as Vector3) - (pts[maxi(k - 1, 0)] as Vector3)).normalized()
		var x := tg.cross(ref).normalized()
		var y := tg.cross(x)
		for s in seg + 1:
			var a := TAU * s / seg
			var o := x * cos(a) + y * sin(a)
			Chars.Loft._vert(b, (pts[k] as Vector3) + o * float(rad[k]), o, cols[k], Vector2(a * 0.03, 0.03 * k), mat, 0.3)
	for k in m - 1:
		for s in seg:
			var j := i0 + k * (seg + 1) + s
			Chars.Loft._tri(b, j, j + seg + 2, j + 1)
			Chars.Loft._tri(b, j, j + seg + 1, j + seg + 2)

static func _fern(b: MB, x: float, y: float, z: float, s: float, k: int) -> void:
	var old := ModelsDecor._in(b, x, y, z, k * 0.7, s)
	Props.fern(b, ModelsDecor._rng(k))
	b.base = old

## Low kerb of granite round a bed 2 x 2, h high, with metal let into its top and corner blocks at the finer looks.
static func _kerb(b: MB, v: int, h: float) -> void:
	var g: Color = [ModelsDecor.GRANITE.darkened(0.14), ModelsDecor.GRANITE.lightened(0.06), ModelsDecor.GRANITE.lightened(0.16)][v]
	for q: Array in [[1.94, 0.15, 1.0, 0.105], [1.94, 0.15, 1.0, 1.895], [0.15, 1.64, 0.105, 1.0], [0.15, 1.64, 1.895, 1.0]]:
		b.box(q[0], h, q[1], q[2], 0, q[3], g, MB.STONE)
		if v > 0:
			b.box(maxf(q[0] - 0.24, 0.05), 0.014, maxf(q[1] - 0.24, 0.05), q[2], h - 0.002, q[3], _trim(v), MB.GOLD, Vector3.ZERO, 0.0)
	if v > 0:
		for q: Vector2 in [Vector2(0.11, 0.11), Vector2(1.89, 0.11), Vector2(0.11, 1.89), Vector2(1.89, 1.89)]:
			b.box(0.2, h + 0.05, 0.2, q.x, 0, q.y, g.lightened(0.08), MB.PLASTER)
			if v == 2:
				b.box(0.13, 0.016, 0.13, q.x, h + 0.048, q.y, _trim(v), MB.GOLD, Vector3.ZERO, 0.0)

## Small lamp-lit box under a pointed cap, standing on y.
static func _lamp(b: MB, x: float, y: float, z: float, w: float, h: float, cap: Color) -> void:
	b.box(w + 0.03, 0.016, w + 0.03, x, y, z, BELIAN, MB.WOOD)
	b.box(w, h, w, x, y + 0.016, z, ModelsDecor.LAMP, MB.GLOW, Vector3.ZERO, 0.0)
	for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
		b.box(0.016, h, 0.016, x + c.x * w * 0.5, y + 0.016, z + c.y * w * 0.5, BELIAN, MB.WOOD)
	Models._h_loft(b, w + 0.12, w + 0.12, 0.07, 0.07, h * 0.3, x, y + h + 0.01, z, cap, MB.GOLD, 0.0, 0.0, 0.014)
	Models._h_loft(b, 0.07, 0.07, 0.0, 0.0, h * 0.5, x, y + h * 1.3 + 0.01, z, cap, MB.GOLD)

# ---------- Taman Rafflesia ----------

## Rafflesia in full bloom, about 1 across, lying in the current frame: five fleshy warted lobes round a deep bowl.
static func _rafflesia(b: MB, warts: int, fine := true) -> void:
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		var d := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-d.z, 0, d.x)
		var up := 0.014 * (k % 2) + 0.008 * float(k == 4)
		var red := FLESH.lightened(0.05 * (k % 2)).darkened(0.05 * float(k == 2))
		var f := func(u: float, w: float) -> Vector3:
			var x := sin((w - 0.5) * PI)
			var half := lerpf(0.13, 0.285, sin(minf(u / 0.62, 1.0) * PI * 0.5))
			if u > 0.62:
				half *= sqrt(maxf(0.0, 1.0 - pow((u - 0.62) / 0.38, 2.0) * 0.93))
			var thick := (1.0 - pow(absf(x), 4.0)) * (1.0 - pow(u, 7.0))
			var y := (0.082 + up + 0.02 * sin(u * PI) + 0.012 * sin(u * 9.0 + k) * x) * thick
			return d * lerpf(0.17, 0.51, u) + s * x * half + Vector3(0, y, 0)
		var col := func(u: float, w: float) -> Color:
			var e := maxf(absf(w * 2.0 - 1.0), u)
			return red.darkened(0.42 * (1.0 - smoothstep(0.0, 0.3, u))).lerp(red.darkened(0.3), smoothstep(0.86, 1.0, e))
		var n := 6 if fine else 3
		_surf(b, n, n + 1, f, col, d * 0.3 - Vector3(0, 0.6, 0))
		for q in warts:   # pale warts, larger down the middle of the lobe
			var t := (q + 0.5) / warts
			var u := 0.2 + 0.68 * sqrt(t)
			var w := 0.5 + 0.33 * sin(q * 2.4 + k * 1.3) * (1.0 - 0.25 * t)
			var p: Vector3 = f.call(u, w)
			var nn: Vector3 = ((f.call(u, w + 0.04) as Vector3) - (f.call(u, w - 0.04) as Vector3)).cross((f.call(u + 0.04, w) as Vector3) - (f.call(u - 0.04, w) as Vector3)).normalized()
			if nn.y < 0.0:
				nn = -nn
			var r := (0.019 + 0.013 * absf(sin(q * 1.9 + k))) * (1.0 if fine else 1.3)
			var tu := nn.cross(d).normalized()
			var tv := tu.cross(nn)
			var pts := PackedVector3Array()
			for e in 5:
				var g := TAU * e / 5.0
				pts.append(p + nn * 0.006 + tu * cos(g) * r + tv * sin(g) * r * 1.25)
			Models._w_poly(b, pts, WART, MB.LEATHER, nn)
	# the bowl: swollen wall, dark diaphragm with a pale inner edge, black depth with the spiked disc in it
	var seg := 18 if fine else 10
	var wall := FLESH.darkened(0.12)
	_ringface(b, 0.2, 0.03, 0.238, 0.095, seg, wall.darkened(0.55), wall.darkened(0.1), true)
	_ringface(b, 0.238, 0.095, 0.2, 0.168, seg, wall.darkened(0.1), wall, true)
	_ringface(b, 0.2, 0.168, 0.125, 0.182, seg, FLESH.darkened(0.5), FLESH.darkened(0.66))
	_ringface(b, 0.127, 0.183, 0.104, 0.166, seg, WART.darkened(0.1), FLESH.darkened(0.3))
	_ringface(b, 0.104, 0.166, 0.15, 0.05, seg, Color(0.24, 0.03, 0.02), Color(0.07, 0.01, 0.01))
	b.cyl(0.03, 0.15, 0.035, 0, 0.045, 0, Color(0.3, 0.05, 0.02), MB.LEATHER, 8)
	for k in 7 if fine else 0:
		var a := TAU * k / 6.0
		var r := 0.062 if k < 6 else 0.0
		b.cyl(0.004, 0.013, 0.06, cos(a) * r, 0.075, sin(a) * r, Color(0.92, 0.46, 0.16), MB.COL, 4)
	if fine:
		for k in 11:   # pale blots on the diaphragm
			var a := TAU * k / 11.0
			var d := Vector3(cos(a), 0, sin(a))
			Models._w_disc(b, d * 0.163 + Vector3(0, 0.1795, 0), Vector3(0, 1, 0) + d * 0.18, 0.012, WART.darkened(0.12), MB.LEATHER, 5)

## Ring between two circles of the given radius and height, facing up and inward, or outward for a wall.
static func _ringface(b: MB, r0: float, y0: float, r1: float, y1: float, seg: int, c0: Color, c1: Color, wall := false) -> void:
	var s := b.solid
	var i0 := s.v.size()
	var t := Vector2(r1 - r0, y1 - y0).normalized()
	var n := Vector2(-t.y, t.x)
	if (n.x < 0.0) if wall else ((n.y < 0.0 and absf(n.y) > 0.4) or (absf(n.y) <= 0.4 and n.x > 0.0)):
		n = -n
	for k in seg + 1:
		var a := TAU * k / seg
		for e in 2:
			var r := r0 if e == 0 else r1
			s.v.append(b.base * Vector3(cos(a) * r, y0 if e == 0 else y1, sin(a) * r))
			s.n.append((b.base.basis * Vector3(cos(a) * n.x, n.y, sin(a) * n.x)).normalized())
			s.c.append(b._shaded(c0 if e == 0 else c1, 1.0)); s.uv.append(Vector2(a * 0.18, e * 0.07)); s.uv2.append(Vector2(MB.LEATHER, 0))
	for k in seg:
		var a := i0 + k * 2
		b._face(s, a, a + 1, a + 3)
		b._face(s, a, a + 3, a + 2)

## Unopened rafflesia: a cabbage of dark overlapping scales.
static func _bud(b: MB, x: float, y: float, z: float, r: float, k := 0) -> void:
	var old := _lean(b, Vector3(x, y, z), k * 1.1, 0.2, r)
	var dark := Color(0.34, 0.07, 0.04)
	b.cyl(0.95, 1.1, 0.4, 0, -0.15, 0, Color(0.2, 0.12, 0.08), MB.LEATHER, 7)
	b.sph(0.95, 0, 0.72, 0, dark.darkened(0.2), MB.LEATHER, Vector3(1, 0.9, 1), 8, 4, 0.02)
	for ring in 2:
		for q in 5:
			var a := TAU * (q + 0.5 * ring) / 5.0
			var rr := 1.09 - 0.06 * ring
			var f := func(u: float, w: float) -> Vector3:
				var ph := lerpf(1.95 - 0.35 * ring, 0.42 - 0.3 * ring, u)
				var hw := 0.72 * sqrt(maxf(0.0, 1.0 - pow(u, 3.0))) * (0.75 + 0.25 * sin(u * PI))
				var g := a + (w * 2.0 - 1.0) * hw / maxf(sin(ph), 0.45)
				var lift := rr + 0.07 * u - 0.09 * pow(w * 2.0 - 1.0, 2.0)
				return Vector3(cos(g) * sin(ph) * lift, 0.72 + cos(ph) * lift * 0.92, sin(g) * sin(ph) * lift)
			var col := func(u: float, w: float) -> Color:
				return dark.lerp(Color(0.72, 0.2, 0.1), 0.25 + 0.6 * pow(absf(w * 2.0 - 1.0), 2.0) * u + 0.3 * u)
			_surf(b, 3, 2, f, col, Vector3(0, 0.6, 0))
	b.base = old

static func taman_rafflesia(b: MB, v := 0) -> void:
	_lite(b, _garden.bind(v), 0.45)

static func _garden(b: MB, v: int) -> void:
	var rng := ModelsDecor._rng(811 + v)
	_kerb(b, v, 0.13)
	# dark soil heaped in the middle, moss, fallen leaves
	Models._h_loft(b, 1.72, 1.72, 1.0, 1.0, 0.1, 1.0, 0.09, 1.0, ModelsDecor.SOIL, MB.EARTH, 0.0, 0.0, 0.0, 0.12)
	b.quad(1.0, 1.0, 1.0, 0.19, 1.0, ModelsDecor.SOIL, MB.EARTH)
	for q: Array in [[0.66, 0.68, 0.26, 0.193, 1], [1.34, 0.62, 0.2, 0.192, 2], [0.62, 1.36, 0.19, 0.192, 3], [1.4, 1.42, 0.16, 0.191, 5]]:
		ModelsDecor._patch(b, q[0], q[3], q[1], q[2], MOSS, MB.TURF, 12, 0.35, q[4])
	for q: Array in [[0.4, 0.105, 1.62, 0.1], [1.72, 0.09, 1.5, 0.09], [1.6, 0.1, 0.36, 0.12], [1.2, 0.1, 1.74, 0.1]]:
		b.sph(q[3], q[0], q[1], q[2], MOSS.lightened(0.06), MB.TURF, Vector3(1.4, 0.42, 1.1), 7, 4, 0.1, 3)
	for k in 9:
		var a := k * 2.4 + 0.5
		var p := Vector3(1.0 + cos(a) * 0.76, 0.14, 1.0 + sin(a) * 0.76)
		var d := Vector3(cos(a * 3.0), 0.1, sin(a * 3.0)) * 0.07
		Props._leaf(b, p - d, p + d, Vector3(-d.z, 0, d.x) * 0.45, Vector3.UP, Color(0.5, 0.26, 0.1), Color(0.74, 0.42, 0.16), 0.5)
	# the vine it feeds on, a mossy boulder, ferns, pitcher plants
	var bark := Color(0.36, 0.25, 0.16)
	b.tube(PackedVector3Array([Vector3(0.24, 0.08, 1.62), Vector3(0.44, 0.24, 1.42), Vector3(0.6, 0.2, 1.08), Vector3(0.68, 0.34, 0.72), Vector3(0.98, 0.24, 0.52), Vector3(1.3, 0.33, 0.46), Vector3(1.55, 0.2, 0.6), Vector3(1.72, 0.08, 0.72)]), 0.052, bark, MB.WOOD, 7, 0.036)
	if v < 2:
		b.tube(PackedVector3Array([Vector3(0.62, 0.26, 0.96), Vector3(0.78, 0.33, 0.7), Vector3(0.96, 0.36, 0.56), Vector3(1.14, 0.22, 0.52), Vector3(1.2, 0.12, 0.3)]), 0.028, bark.lightened(0.1), MB.WOOD, 6, 0.02)
	Props._boulder(b, 0.4, 0.06, 0.98, Vector3(0.2, 0.34, 0.24), ModelsDecor.GRANITE, rng, 0.85, 7)
	_fern(b, 0.3, 0.12, 1.36, 0.5, 3)
	if v < 2:
		_fern(b, 1.06, 0.13, 0.32, 0.55, 4)
	if v == 0:
		_fern(b, 0.44, 0.12, 0.44, 0.75, 5)
	_pitchers(b, 1.6, 0.13, 0.42)
	var old := b.base
	# the flower
	b.sph(0.4, 1.1, 0.19, 1.12, ModelsDecor.SOIL.lightened(0.04), MB.EARTH, Vector3(1.1, 0.3, 1.1), 12, 4, 0.03)
	old = _lean(b, Vector3(1.12, 0.285, 1.12), 0.35, 0.2, 1.06)
	_rafflesia(b, 9)
	b.base = old
	_bud(b, 1.72, 0.13, 0.98, 0.1, 0)
	match v:
		0:
			_bud(b, 0.66, 0.13, 1.7, 0.085, 1)
		1:   # a second flower opening, a carved post with a lantern
			old = _lean(b, Vector3(0.52, 0.215, 1.6), 0.0, 0.22, 0.5)
			_rafflesia(b, 4, false)
			b.base = old
			_bud(b, 0.98, 0.12, 1.77, 0.075, 1)
			_marker(b, 0.46, 0.46, 1.0, SILVER)
		_:   # three flowers, a little roof with lanterns
			old = _lean(b, Vector3(0.52, 0.215, 1.6), 0.0, 0.22, 0.54)
			_rafflesia(b, 4, false)
			b.base = old
			old = _lean(b, Vector3(1.6, 0.185, 1.6), 0.5, 0.2, 0.4)
			_rafflesia(b, 4, false)
			b.base = old
			_bud(b, 1.0, 0.12, 1.79, 0.075, 1)
			_bower(b, 0.55, 0.55)
			for q: Vector2 in [Vector2(0.11, 1.89), Vector2(1.89, 0.11)]:
				_lamp(b, q.x, 0.195, q.y, 0.11, 0.14, ModelsDecor.GOLD)

## Pitcher plant of Kinabalu: a rosette of straps, three red pitchers with lids.
static func _pitchers(b: MB, x: float, y: float, z: float) -> void:
	var old := ModelsDecor._in(b, x, y, z, 0.0, 0.74)
	b.sway = 0.3
	for i in 8:
		var a := TAU * i / 8.0 + 0.2 * sin(i * 3.0)
		var d := Vector3(cos(a), 0, sin(a))
		var m := d * 0.17 + Vector3.UP * (0.17 + 0.04 * (i % 3))
		var w := Vector3(-d.z, 0, d.x) * 0.045
		Props._leaf(b, Vector3(0, 0.02, 0), m, w, Vector3.UP, Color(0.17, 0.34, 0.1), Color(0.42, 0.62, 0.2), 0.6)
		Props._leaf(b, m - d * 0.03, m + d * 0.16 - Vector3.UP * 0.05, w * 1.1, (Vector3.UP + d * 0.4).normalized(), Color(0.42, 0.62, 0.2), Color(0.68, 0.74, 0.28), 0.3)
	b.sway = 0.0
	for q: Array in [[0.24, 0.04, 1.15], [-0.02, 0.25, 1.0], [-0.24, 0.1, 0.9]]:
		var s: float = q[2]
		var red := Color(0.66, 0.12, 0.08)
		b.lathe(ModelsDecor._pts([0.03 * s, 0, 0.085 * s, 0.075 * s, 0.072 * s, 0.16 * s, 0.098 * s, 0.215 * s]), q[0], 0, q[1], red, MB.GLAZE, 7, Vector3.ZERO, 0.45)
		Models._w_disc(b, Vector3(q[0], 0.217 * s, q[1]), Vector3.UP, 0.072 * s, Color(0.12, 0.02, 0.02), MB.COL, 7)
		var o := Vector3(q[0], 0.21 * s, q[1])
		Props._leaf(b, o + Vector3(-0.06, 0, -0.06) * s, o + Vector3(0.03, 0.12, 0.03) * s, Vector3(0.05, 0, -0.05) * s, Vector3(0.4, 1, 0.4).normalized(), red, Color(0.9, 0.5, 0.26), 0.6)
	b.base = old

## Turned timber post with metal rings; a bracket holds a lantern out toward the camera.
static func _marker(b: MB, x: float, z: float, h: float, t: Color) -> void:
	var wood := Color(0.46, 0.28, 0.17)
	var old := ModelsDecor._in(b, x, 0.1, z, PI * 0.25)
	b.box(0.15, 0.12, 0.15, 0, 0, 0, ModelsDecor.GRANITE, MB.STONE)
	b.box(0.095, h - 0.12, 0.095, 0, 0.12, 0, wood, MB.WOOD)
	for y: float in [0.16, 0.56, h - 0.08]:
		b.box(0.115, 0.03, 0.115, 0, y, 0, t, MB.GOLD)
	Models._h_card(b, 0.075, 0.3, 0, 0.22, 0.0485, t, MB.CARVE, 1.4)
	Models._h_loft(b, 0.24, 0.24, 0.02, 0.02, 0.14, 0, h, 0, BELIAN, MB.SHINGLE, 0.3, 0.02, 0.02)
	b.lathe(ModelsDecor._pts([0.022, 0, 0.032, 0.03, 0.012, 0.05, 0.0, 0.11]), 0, h + 0.13, 0, t, MB.GOLD, 7)
	b.tube(PackedVector3Array([Vector3(0.04, h - 0.2, 0), Vector3(0.13, h - 0.13, 0), Vector3(0.26, h - 0.1, 0)]), 0.016, wood, MB.WOOD, 5, 0.012)
	Models._h_lantern(b, 0.24, h - 0.09, 0, 1.35, Color(1.0, 0.55, 0.16))
	b.base = old

## Two gilded posts under a little shingled roof, facing the camera, with three lanterns.
static func _bower(b: MB, x: float, z: float) -> void:
	var gold := ModelsDecor.GOLD
	var wood := Color(0.46, 0.2, 0.13)
	var old := ModelsDecor._in(b, x, 0.1, z, PI * 0.25)
	for s: float in [-1.0, 1.0]:
		b.box(0.15, 0.1, 0.15, s * 0.36, 0, 0, ModelsDecor.GRANITE, MB.STONE)
		b.box(0.075, 1.0, 0.075, s * 0.36, 0.1, 0, wood, MB.WOOD)
		for y: float in [0.13, 0.6, 1.0]:
			b.box(0.094, 0.03, 0.094, s * 0.36, y, 0, gold, MB.GOLD)
		b.tube(PackedVector3Array([Vector3(s * 0.34, 0.82, 0), Vector3(s * 0.28, 0.95, 0), Vector3(s * 0.16, 1.03, 0)]), 0.016, gold, MB.GOLD, 5)
	b.box(0.98, 0.06, 0.06, 0, 1.06, 0, wood, MB.WOOD)
	Models._h_card(b, 0.64, 0.13, 0, 0.935, 0.02, gold, MB.CARVE, 1.1)
	_hiproof(b, 1.16, 0.56, 0.68, 0.28, 1.12, BELIAN.lightened(0.14), MB.SHINGLE)
	b.tube(PackedVector3Array([Vector3(-0.46, 1.49, 0), Vector3(-0.32, 1.42, 0), Vector3(0, 1.415, 0), Vector3(0.32, 1.42, 0), Vector3(0.46, 1.49, 0)]), 0.022, gold, MB.GOLD, 5)
	Models._h_lantern(b, -0.2, 0.95, 0.03, 1.3, Color(1.0, 0.55, 0.16))
	Models._h_lantern(b, 0.2, 0.95, 0.03, 1.3, Color(1.0, 0.55, 0.16))
	b.base = old

# ---------- Tugu Harimau ----------

## Malayan tiger striding along +z, about 1 long, its feet on y = 0; it turns its head by look toward +x.
static func _tiger(look: float) -> MB:
	var m := MB.new()
	m.base = Transform3D(Basis.from_scale(Vector3.ONE * LITE), Vector3.ZERO)
	var ink := Chars.INK
	var up := 0.055
	var bl := Chars.Loft.new([[0.285 + up, -0.375, 0.004, 0.004], [0.275 + up, -0.355, 0.06, 0.06], [0.262 + up, -0.28, 0.1, 0.103], [0.25 + up, -0.13, 0.092, 0.093], [0.25 + up, 0.03, 0.1, 0.102], [0.268 + up, 0.17, 0.118, 0.124], [0.3 + up, 0.265, 0.092, 0.1], [0.33 + up, 0.31, 0.05, 0.05], [0.335 + up, 0.32, 0.004, 0.004]])
	bl.skin(m, 12, 10, FUR, MB.FUR, PALE)
	for j in 9:
		for s: float in [-1.0, 1.0]:
			bl.band(m, 0.15 + j * 0.078, PI * 0.5 + s * 0.04, PI * 0.5 + s * (1.6 + 0.25 * (j % 2)), 0.032 if j % 2 == 0 else 0.022, ink, 0.0045, 0.12, MB.FUR, 4, 0.035)
	for s: float in [-1.0, 1.0]:   # haunch and shoulder
		Chars._ball(m, 0.08, s * 0.058, 0.285, -0.255, FUR, MB.FUR, Vector3(0.72, 1.2, 1.0), 8, 5)
		Chars._ball(m, 0.076, s * 0.066, 0.29, 0.19, FUR, MB.FUR, Vector3(0.72, 1.2, 0.95), 8, 5)
	# legs in stride: [x, points (y, z) from hip to ankle, radii]
	for q: Array in [
		[0.074, [0.28, 0.19, 0.2, 0.215, 0.12, 0.27, 0.03, 0.3], [0.05, 0.05, 0.039, 0.033]],
		[-0.074, [0.28, 0.19, 0.2, 0.185, 0.12, 0.15, 0.03, 0.115], [0.05, 0.05, 0.039, 0.033]],
		[0.068, [0.28, -0.255, 0.19, -0.24, 0.115, -0.32, 0.03, -0.335], [0.05, 0.055, 0.034, 0.033]],
		[-0.068, [0.28, -0.255, 0.19, -0.19, 0.115, -0.225, 0.03, -0.18], [0.05, 0.055, 0.034, 0.033]]]:
		var y: Array = q[1]
		var pts: Array = []
		for k in 4:
			pts.append(Vector3(q[0], y[k * 2], y[k * 2 + 1]))
		Chars._limb(m, pts, q[2], FUR, MB.FUR, 7)
		for j in 3:   # rings
			var k := 1 if j < 2 else 2
			var a: Vector3 = (pts[k] as Vector3).lerp(pts[k + 1], [0.1, 0.65, 0.35][j])
			var c: Vector3 = (pts[k] as Vector3).lerp(pts[k + 1], [0.3, 0.83, 0.52][j])
			var r := lerpf(q[2][k], q[2][k + 1], [0.2, 0.74, 0.43][j]) + 0.0035
			Chars._limb(m, [a, c], [r, r - 0.001], ink, MB.FUR, 7)
		var foot: Vector3 = pts[3]
		Chars._ball(m, 0.042, foot.x, 0.022, foot.z + 0.014, PALE, MB.FUR, Vector3(0.98, 0.58, 1.22), 8, 4)
	# tail: out, down and up in a hook
	var tp := []
	var tr := []
	var tc := []
	var path := Curve3D.new()
	for q: Array in [[0.0, 0.335, -0.35, 0.07], [0.0, 0.3, -0.47, 0.07], [0.01, 0.4, -0.58, 0.09], [0.03, 0.56, -0.57, 0.07], [0.035, 0.61, -0.48, 0.02]]:
		path.add_point(Vector3(q[0], q[1], q[2]))
	for k in range(1, 4):
		var h := (path.get_point_position(k + 1) - path.get_point_position(k - 1)) * 0.2
		path.set_point_in(k, -h)
		path.set_point_out(k, h)
	for k in 17:
		var w := k / 16.0
		tp.append(path.sample_baked(path.get_baked_length() * w))
		tr.append(0.027 - 0.006 * w if k < 16 else 0.004)
		tc.append(ink if k % 4 >= 2 or k > 13 else FUR)
	_rope(m, tp, tr, tc, Vector3.RIGHT, MB.FUR, 8)
	# head, as on the living tiger
	var h := MB.new()
	h.base = m.base
	var hl := Chars.Loft.new([[-0.02, -0.03, 0.07, 0.07], [0.02, 0.01, 0.112, 0.102], [0.036, 0.07, 0.13, 0.115], [0.034, 0.13, 0.12, 0.104], [0.014, 0.18, 0.082, 0.072], [0.0, 0.215, 0.06, 0.05], [-0.004, 0.238, 0.034, 0.028], [-0.004, 0.244, 0.002, 0.002]])
	hl.skin(h, 13, 9, FUR, MB.FUR, PALE)
	for s: float in [-1.0, 1.0]:
		Chars._ball(h, 0.042, s * 0.09, 0.136, 0.05, FUR, MB.FUR, Vector3(1, 1.1, 0.5), 8, 5)
		Chars._ball(h, 0.026, s * 0.091, 0.137, 0.065, Color(0.3, 0.12, 0.08), MB.COL, Vector3(1, 1.1, 0.4), 6, 4)
		Chars._ball(h, 0.034, s * 0.03, -0.012, 0.212, PALE, MB.FUR, Vector3(1, 0.8, 1), 8, 5)
		hl.dot(h, 0.52, PI * 0.5 + s * 0.52, 0.026, 0.017, PALE, 0.0035, 7)
		hl.dot(h, 0.45, PI * 0.5 + s * 1.62, 0.04, 0.036, PALE, 0.0035, 8)
		for j in 3:
			hl.band(h, 0.27 + j * 0.095, PI * 0.5 + s * (1.02 + j * 0.03), PI * 0.5 + s * (1.75 - j * 0.12), 0.0165, ink, 0.006, 0.1, MB.FUR, 4)
	for j in 3:
		hl.band(h, 0.44 + j * 0.055, PI * 0.5 - 0.42 + j * 0.09, PI * 0.5 + 0.42 - j * 0.09, 0.0135, ink, 0.005, 0.2, MB.FUR, 4)
	for j in 2:
		hl.band(h, 0.2 + j * 0.1, PI * 0.5 - 0.6, PI * 0.5 + 0.6, 0.019, ink, 0.006, 0.1, MB.FUR, 4)
	Chars._eyes(h, hl, 0.585, 0.62, 0.0175, ink, Color(1.0, 0.8, 0.26))
	Chars._ball(h, 0.021, 0, 0.012, 0.239, Color(0.72, 0.22, 0.2), MB.GLAZE, Vector3(1.2, 0.75, 0.6), 7, 4)
	Chars._ball(h, 0.026, 0, -0.042, 0.194, PALE, MB.FUR, Vector3(1.1, 0.6, 1), 7, 4)
	var out := MB.new()
	var big := Transform3D(Basis.from_scale(Vector3.ONE / LITE), Vector3.ZERO)
	_merge(out, m, big)
	_merge(out, h, Transform3D(Basis.from_euler(Vector3(-0.02, look, 0)), Vector3(0, 0.4, 0.285)) * big)
	return out

## Flat-topped crag of faceted stone: rings of jittered points narrowing upward, moss on the ledges.
static func _crag(b: MB, x: float, y: float, z: float, rx: float, rz: float, h: float, col: Color, k: int, moss := 0.6, seg := 9) -> void:
	var rng := ModelsDecor._rng(k)
	var rings := []
	for q: Vector2 in [Vector2(1.14, 0.0), Vector2(1.08, 0.42), Vector2(0.96, 0.5), Vector2(0.9, 1.0)]:
		var row := PackedVector3Array()
		for s in seg:
			var a := TAU * (s + rng.randf_range(-0.2, 0.2)) / seg
			var r := q.x * rng.randf_range(0.93, 1.07)
			var yy := q.y + (rng.randf_range(-0.09, 0.09) if q.y > 0.0 and q.y < 1.0 else 0.0)
			row.append(Vector3(x + cos(a) * rx * r, y + h * yy, z + sin(a) * rz * r))
		rings.append(row)
	var mid := Vector3(x, y + h * 0.3, z)
	for ri in 3:
		for s in seg:
			var t := (s + 1) % seg
			var c := col.darkened(rng.randf() * 0.24 + (0.18 if ri == 0 else 0.0))
			if ri == 1:
				c = c.lerp(MOSS, moss)
			Props._facet(b, rings[ri][s], rings[ri + 1][s], rings[ri][t], c, mid)
			Props._facet(b, rings[ri][t], rings[ri + 1][s], rings[ri + 1][t], c.darkened(0.07), mid)
	var top := Vector3(x, y + h, z)
	for s in seg:
		Props._facet(b, rings[3][s], top, rings[3][(s + 1) % seg], col.lightened(0.05).lerp(MOSS.lightened(0.05), moss * (0.45 + 0.4 * rng.randf())), mid)

static func tugu_harimau(b: MB, v := 0) -> void:
	_lite(b, _harimau.bind(v))

static func _harimau(b: MB, v: int) -> void:
	var rng := ModelsDecor._rng(821)
	var stone := Color(0.6, 0.57, 0.52)
	var y := 0.0
	# foot: rough slab, then dressed courses with a metal band
	match v:
		0:
			_crag(b, 1.0, 0, 1.0, 0.85, 0.85, 0.13, stone.darkened(0.1), 31, 0.5, 12)
			y = 0.13
		_:
			var t := _trim(v)
			b.box(1.96, 0.07, 1.96, 1.0, 0, 1.0, stone.darkened(0.1), MB.STONE)
			b.box(1.84, 0.1 + 0.06 * (v - 1), 1.84, 1.0, 0.07, 1.0, stone.lightened(0.1), MB.STONE)
			y = 0.17 + 0.06 * (v - 1)
			b.box(1.88, 0.035, 1.88, 1.0, y - 0.005, 1.0, t, MB.GOLD, Vector3.ZERO, 0.0)
			y += 0.03
			b.quad(1.8, 1.8, 1.0, y + 0.001, 1.0, MOSS.darkened(0.12), MB.TURF)
			if v == 2:
				for a: float in [0.0, PI * 0.5]:
					var o := ModelsDecor._in(b, 1.0, 0.075, 1.0, a)
					Models._h_card(b, 1.7, 0.12, 0, 0.018, 0.924, ModelsDecor.GOLD, MB.CARVE, 1.2)
					b.base = o
	# outcrop
	_crag(b, 1.0, y - 0.02, 0.98, 0.42, 0.72, 0.44, stone, 41, 0.55, 10)
	_crag(b, 1.5, y - 0.02, 0.6, 0.24, 0.27, 0.26, stone.darkened(0.08), 42, 0.7, 7)
	_crag(b, 0.5, y - 0.02, 0.72, 0.22, 0.26, 0.24, stone.darkened(0.05), 43, 0.7, 7)
	Props._boulder(b, 0.72, y - 0.03, 1.72, Vector3(0.14, 0.14, 0.12), stone, rng, 0.6, 6)
	# the tiger
	_merge(b, _tiger(0.62), Transform3D(Basis(Vector3.UP, -0.12).scaled(Vector3.ONE * 1.5), Vector3(1.02, y + 0.412, 1.02)))
	# fallen log and ferns
	var bark := Color(0.4, 0.27, 0.17)
	Models._w_log(b, Vector3(1.58, y + 0.09, 1.02), Vector3(1.38, y + 0.09, 1.78), 0.095, bark, ModelsDecor.WL)
	for k in 5:
		var p := Vector3(1.55 - 0.04 * k, y + 0.188, 1.14 + 0.12 * k)
		Props._leaf(b, p - Vector3(-0.02, 0, 0.08), p + Vector3(-0.02, 0, 0.08), Vector3(0.05, 0, 0), Vector3.UP, MOSS, MOSS.lightened(0.15), 0.5)
	_fern(b, 1.72, y, 0.92, 0.46, 7)
	_fern(b, 0.42, y, 1.34, 0.55, 8)
	_fern(b, 0.62, y, 0.36, 0.6, 9)
	if v == 0:
		_fern(b, 1.02, y, 1.76, 0.4, 10)
		return
	# flowers at the foot
	var cols: Array = [[Color(0.95, 0.9, 0.86), Color(0.98, 0.76, 0.3)], [Color(0.86, 0.1, 0.12), Color(0.98, 0.68, 0.14), Color(0.94, 0.4, 0.58)]][v - 1]
	for k in 8 + 6 * (v - 1):
		var side := k % 2 == 0
		var t := 0.3 + 1.42 * float(k >> 1) / (3.0 + 3.0 * (v - 1))
		var p := Vector3(t, y, 1.83 - 0.05 * (k % 3)) if side else Vector3(1.83 - 0.05 * (k % 3), y, t)
		var hh := 0.1 + 0.04 * ((k * 3) % 4)
		ModelsDecor._bar(b, p, p + Vector3(0, hh, 0), 0.007, Color(0.25, 0.42, 0.14), 3, MB.COL)
		for s: float in [-1.0, 1.0]:
			Props._leaf(b, p, p + Vector3(s * 0.09, hh * 0.7, -s * 0.05), Vector3(0.02, 0, 0.03), Vector3(0.3, 1, 0.3).normalized(), Color(0.16, 0.34, 0.1), Color(0.4, 0.6, 0.2))
		_posy(b, p + Vector3(0, hh, 0), 0.08, cols[k % cols.size()], k)
	# lights left and right
	for q: Vector2 in [Vector2(0.17, 1.83), Vector2(1.83, 0.17)]:
		if v == 1:
			_stonelamp(b, q.x, y, q.y, SILVER)
		else:
			_torch(b, q.x, y, q.y, 0.78)

## Flower of five petals facing the camera, simple enough to be planted by the dozen.
static func _posy(b: MB, p: Vector3, r: float, col: Color, k: int) -> void:
	var n := Vector3(0.45, 1, 0.45).normalized()
	var u := n.cross(Vector3.RIGHT).normalized().rotated(n, k * 0.7)
	for q in 5:
		var d := u.rotated(n, TAU * q / 5.0)
		Props._leaf(b, p, p + (d + n * 0.35) * r, n.cross(d) * r * 0.5, (n + d * 0.5).normalized(), col.darkened(0.5), col, 0.66)
	Models._w_disc(b, p + n * r * 0.24, n, r * 0.24, Color(1.0, 0.72, 0.16), MB.COL, 5)

static func _stonelamp(b: MB, x: float, y: float, z: float, t: Color) -> void:
	b.box(0.17, 0.05, 0.17, x, y, z, ModelsDecor.GRANITE, MB.PLASTER)
	b.cyl(0.04, 0.055, 0.2, x, y + 0.05, z, ModelsDecor.GRANITE.lightened(0.08), MB.PLASTER, 8)
	b.cyl(0.075, 0.05, 0.035, x, y + 0.25, z, t, MB.GOLD, 8)
	_lamp(b, x, y + 0.285, z, 0.11, 0.13, t)

static func _torch(b: MB, x: float, y: float, z: float, h: float) -> void:
	var gold := ModelsDecor.GOLD
	b.box(0.2, 0.07, 0.2, x, y, z, ModelsDecor.GRANITE.lightened(0.1), MB.PLASTER)
	b.cyl(0.034, 0.042, h - 0.08, x, y + 0.07, z, BELIAN, MB.WOOD, 8)
	for f: float in [0.12, 0.5, 0.82]:
		b.cyl(0.05, 0.05, 0.03, x, y + 0.07 + h * f, z, gold, MB.GOLD, 6)
	b.lathe(ModelsDecor._pts([0.04, 0, 0.09, 0.04, 0.115, 0.1]), x, y + h - 0.02, z, gold, MB.GOLD, 10)
	Models._w_flame(b, x, y + h + 0.05, z, 1.15, y + 0.012)

# ---------- Tempayan Naga ----------

const JAR := [0.165, 0.0, 0.18, 0.04, 0.225, 0.16, 0.285, 0.32, 0.328, 0.48, 0.335, 0.58, 0.3, 0.68, 0.225, 0.745, 0.165, 0.775, 0.155, 0.83, 0.175, 0.865, 0.2, 0.88, 0.196, 0.905, 0.16, 0.9]

static func _jar_r(y: float) -> float:
	for k in range(2, JAR.size() - 2, 2):
		if y <= JAR[k + 1]:
			return lerpf(JAR[k - 2], JAR[k], (y - JAR[k - 1]) / (JAR[k + 1] - JAR[k - 1]))
	return 0.16

## The heirloom jar in the current frame, 0.9 high, a dragon in relief coiling up to its shoulder. Angle 0 is +x.
static func _dragon_jar(b: MB, glaze: Color, skin: Color, belly: Color, mat: float, v: int) -> void:
	b.lathe(ModelsDecor._pts(JAR), 0, 0, 0, glaze, MB.GLAZE, 18, Vector3.ZERO, 0.4)
	Models._w_disc(b, Vector3(0, 0.904, 0), Vector3.UP, 0.16, Color(0.06, 0.04, 0.03), MB.COL, 14)
	b.torus(0.232, 0.012, 0, 0.738, 0, belly, MB.GLAZE, 16, 3)
	b.torus(0.212, 0.012, 0, 0.115, 0, belly, MB.GLAZE, 16, 3)
	for k in 4:   # lugs
		var a := PI * 0.25 + PI * 0.5 * k + PI * 0.25
		b.torus(0.042, 0.015, cos(a) * 0.215, 0.755, sin(a) * 0.215, glaze.lightened(0.1), MB.GLAZE, 5, 4, Vector3(PI * 0.5, -a + PI * 0.5, 0), PI)
	# the dragon: tail low at the back, one and a half turns, head on the shoulder before the camera
	var n := 31
	var at := func(t: float) -> Vector3:
		var a := PI * 0.36 - (1.0 - t) * TAU * 1.42
		var y := 0.15 + 0.46 * t + 0.035 * sin(t * TAU * 3.2)
		var r := _jar_r(y) + 0.018 + 0.05 * smoothstep(0.93, 1.0, t)
		return Vector3(cos(a) * r, y, sin(a) * r)
	var pts := []
	var rad := []
	for k in n + 1:
		var t := float(k) / n
		pts.append(at.call(t))
		rad.append(lerpf(0.01, 0.05, sin(minf(t * 1.5, 1.0) * PI * 0.5)) * (1.0 - 0.2 * smoothstep(0.85, 1.0, t)))
	var cols := []
	cols.resize(n + 1)
	cols.fill(skin)
	_rope(b, pts, rad, cols, Vector3.UP, mat, 7)
	for k in range(3, n - 1):   # crest along the back
		var p: Vector3 = pts[k]
		var d := ((pts[k + 1] as Vector3) - p).normalized()
		var o := Vector3(p.x, 0, p.z).normalized()
		var up := (Vector3.UP + o * 0.55).normalized()
		var root := p + up * float(rad[k]) * 0.8
		Props._leaf(b, root - d * 0.02, root + up * (0.035 + float(rad[k]) * 0.5) - d * 0.016, d * 0.018, o, belly.darkened(0.25), belly, 0.3)
	for q: Array in [[0.42, 1.0], [0.56, -1.0], [0.86, 1.0], [0.72, -1.0]]:   # legs with spread claws
		var p: Vector3 = at.call(q[0])
		var d := ((at.call(float(q[0]) + 0.02) as Vector3) - p).normalized()
		var o := Vector3(p.x, 0, p.z).normalized()
		var kn := p + d * 0.05 - Vector3.UP * 0.055
		var ft := p + d * 0.115 - Vector3.UP * 0.075
		for r: int in 2:   # keep them on the glaze
			var z := kn if r == 0 else ft
			var rr := _jar_r(z.y) + 0.016
			z = Vector3(z.x, 0, z.z).normalized() * rr + Vector3.UP * z.y
			if r == 0: kn = z
			else: ft = z
		b.tube(PackedVector3Array([p, kn, ft]), 0.026, skin, mat, 5, 0.014)
		for e in 3:
			var c := ft + (d * 0.045 + Vector3.UP * (e - 1) * 0.034) + o * 0.004
			ModelsDecor._bar(b, ft, c, 0.009, belly, 4, mat, 0.002)
	# head: looks out along the last bit of the body
	var p1: Vector3 = pts[n]
	var fw := Vector3(-0.5, 0.12, 0.86).normalized()
	fw = (fw + Vector3(p1.x, 0, p1.z).normalized() * 0.55).normalized()
	var rt := Vector3.UP.cross(fw).normalized()
	var old := b.base
	b.base = old * Transform3D(Basis(rt, fw.cross(rt), fw), p1 + Vector3(0, 0.015, 0)).scaled_local(Vector3.ONE * 1.4)
	b.sph(0.058, 0, 0.012, 0.0, skin, mat, Vector3(1.0, 0.86, 1.1), 9, 6)
	b.box(0.066, 0.034, 0.095, 0, 0.0, 0.075, skin.lightened(0.06), mat)
	b.box(0.056, 0.018, 0.078, 0, -0.034, 0.062, skin.darkened(0.1), mat, Vector3(0.28, 0, 0))
	b.box(0.05, 0.02, 0.07, 0, -0.018, 0.064, Color(0.6, 0.08, 0.05), MB.COL)
	b.sph(0.02, 0, 0.034, 0.118, skin.lightened(0.12), mat, Vector3(1.5, 0.8, 0.8), 6, 4)
	for s: float in [-1.0, 1.0]:
		b.sph(0.0165, s * 0.034, 0.048, 0.035, Color(0.98, 0.95, 0.85), MB.COL, Vector3.ONE, 6, 4)
		b.sph(0.009, s * 0.038, 0.051, 0.048, Color(0.08, 0.05, 0.05), MB.COL, Vector3.ONE, 5, 3)
		b.tube(PackedVector3Array([Vector3(s * 0.025, 0.05, -0.01), Vector3(s * 0.045, 0.1, -0.05), Vector3(s * 0.04, 0.125, -0.11)]), 0.012, belly, mat, 5, 0.003)
		b.tube(PackedVector3Array([Vector3(s * 0.034, 0.0, 0.11), Vector3(s * 0.085, 0.01, 0.13), Vector3(s * 0.1, 0.05, 0.1)]), 0.006, belly, mat, 4, 0.002)
		for e in 3:   # mane
			var d := Vector3(s * (0.09 - 0.02 * e), 0.02 + 0.03 * e, -0.06)
			Props._leaf(b, Vector3(s * 0.045, 0.01 * e, -0.02), Vector3(s * 0.045, 0.01 * e, -0.02) + d, Vector3(0, 0.02, 0.012), Vector3(s * 0.4, 0.6, 0.6).normalized(), belly.darkened(0.2), belly, 0.4)
	b.base = old

static func _gong(b: MB, x: float, y: float, z: float, ry: float) -> void:
	var old := ModelsDecor._in(b, x, y, z, ry)
	var wood := Color(0.42, 0.14, 0.09)
	for s: float in [-1.0, 1.0]:
		b.box(0.04, 0.5, 0.04, s * 0.2, 0, 0, wood, MB.WOOD)
		b.box(0.06, 0.035, 0.2, s * 0.2, 0, 0, wood.darkened(0.2), MB.WOOD)
	b.box(0.5, 0.045, 0.045, 0, 0.49, 0, wood, MB.WOOD)
	b.lathe(ModelsDecor._pts([0.15, 0, 0.155, 0.045, 0.06, 0.05, 0.0, 0.09]), 0, 0.28, -0.03, Color(0.84, 0.56, 0.22), MB.GOLD, 14, Vector3(PI * 0.5, 0, 0), 0.0)
	b.torus(0.108, 0.005, 0, 0.28, 0.024, Color(0.55, 0.33, 0.14), MB.GOLD, 12, 3, Vector3(PI * 0.5, 0, 0))
	for s: float in [-1.0, 1.0]:
		ModelsDecor._bar(b, Vector3(s * 0.07, 0.49, 0), Vector3(s * 0.07, 0.41, 0), 0.008, ModelsDecor.RED, 4, MB.ROPE)
	b.base = old

## Hipped roof with sagging slopes and lifted corners, w x d at the eaves, its ridge ln long.
static func _hiproof(b: MB, w: float, d: float, ln: float, h: float, y: float, col: Color, mat: float) -> void:
	Models._h_loft(b, w, d, ln, 0.02, h, 0, y, 0, col, mat, 0.3, 0.06, 0.05)

## Small glazed jar with a cloth or wooden cover.
static func _urn(b: MB, x: float, y: float, z: float, s: float, col: Color, cap: Color) -> void:
	b.lathe(ModelsDecor._pts([0.06 * s, 0, 0.115 * s, 0.14 * s, 0.106 * s, 0.21 * s, 0.062 * s, 0.26 * s, 0.07 * s, 0.29 * s]), x, y, z, col, MB.GLAZE, 8)
	b.lathe(ModelsDecor._pts([0.095 * s, 0.24 * s, 0.074 * s, 0.3 * s, 0.0, 0.32 * s]), x, y, z, cap, MB.GLAZE, 7)

static func tempayan_naga(b: MB, v := 0) -> void:
	_lite(b, _naga.bind(v), 0.42)

static func _naga(b: MB, v: int) -> void:
	var wood: Color = [Color(0.45, 0.35, 0.25), Color(0.42, 0.26, 0.16), Color(0.4, 0.15, 0.1)][v]
	var t := _trim(v)
	var st := 0.2
	# platform
	for q: Vector2 in [Vector2(0.16, 0.16), Vector2(1.84, 0.16), Vector2(0.16, 1.84), Vector2(1.84, 1.84)]:
		b.box(0.16, 0.08, 0.16, q.x, 0, q.y, ModelsDecor.STONEC, MB.STONE)
	b.box(1.84, 0.09, 1.84, 1.0, 0.08, 1.0, wood.darkened(0.15), MB.WOOD)
	Models._w_planks(b, 0.04, 1.96, 0.04, 1.96, st + 0.005, 8, true, [Color(0.54, 0.44, 0.32), ModelsDecor.WM, Color(0.58, 0.36, 0.22)][v], 0.04, 0.02 if v == 0 else 0.0)
	for a: float in [0.0, PI * 0.5]:
		var o := ModelsDecor._in(b, 1.0, 0, 1.0, a)
		Models._h_card(b, 1.8, 0.09, 0, 0.075, 0.924, [wood.lightened(0.3), t, t][v], MB.CARVE, 1.2)
		b.base = o
	# shelter: four posts and a pitched roof, its long side toward the camera so that nothing stands before the jar
	var top := 1.6
	var old := ModelsDecor._in(b, 0.93, 0, 0.93, PI * 0.25)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var x := sx * 0.66
			var z := sz * 0.36
			b.cyl(0.034, 0.04, top - st, x, st, z, wood, MB.WOOD, 8)
			if v > 0:
				for y: float in [st, 0.8, top - 0.1]:
					b.box(0.094, 0.035 if y > st else 0.05, 0.094, x, y, z, t, MB.GOLD)
	for s: float in [-1.0, 1.0]:
		b.box(1.5, 0.05, 0.05, 0, top - 0.03, s * 0.36, wood, MB.WOOD)
		b.box(0.05, 0.05, 0.86, s * 0.66, top - 0.05, 0, wood, MB.WOOD)
	if v == 0:
		_hiproof(b, 1.62, 1.04, 0.82, 0.44, top, ModelsDecor.THATCHC, MB.THATCH)
		b.tube(PackedVector3Array([Vector3(-0.45, top + 0.43, 0), Vector3(0.45, top + 0.43, 0)]), 0.045, ModelsDecor.THATCHC.darkened(0.3), MB.THATCH, 6)
	else:
		_hiproof(b, 1.62, 1.04, 0.82, 0.44, top, BELIAN.lightened(0.14), MB.SHINGLE)
		b.tube(PackedVector3Array([Vector3(-0.54, top + 0.56, 0), Vector3(-0.38, top + 0.47, 0), Vector3(0, top + 0.462, 0), Vector3(0.38, top + 0.47, 0), Vector3(0.54, top + 0.56, 0)]), 0.03, t, MB.GOLD, 6)
		if v == 2:
			b.lathe(ModelsDecor._pts([0.03, 0, 0.05, 0.04, 0.02, 0.07, 0.03, 0.1, 0.0, 0.18]), 0, top + 0.46, 0, t, MB.GOLD, 7)
		for s: float in [-1.0, 1.0]:   # rolled brackets
			b.tube(PackedVector3Array([Vector3(s * 0.64, top - 0.3, 0.36), Vector3(s * 0.57, top - 0.12, 0.36), Vector3(s * 0.44, top - 0.02, 0.36)]), 0.016, t, MB.GOLD, 5)
		for x: float in ([0.74] if v == 1 else [-0.74, 0.74]):
			Models._h_lantern(b, x, top - 0.02, 0.42, 1.6, Color(1.0, 0.55, 0.16))
	b.base = old
	# the jar on its mat
	ModelsBorneo._mat(b, 1.04, st + 0.006, 1.04, 1.14, 1.14, Color(0.86, 0.72, 0.46), [Color(0.5, 0.36, 0.2), Color(0.2, 0.26, 0.36), Color(0.62, 0.08, 0.1)][v])
	var y0 := st + 0.022
	if v > 0:
		b.cyl(0.29, 0.32, 0.05, 1.04, y0, 1.04, wood, MB.WOOD, 16)
		b.torus(0.3, 0.014, 1.04, y0 + 0.05, 1.04, t, MB.GOLD, 16, 3)
		y0 += 0.05
	old = ModelsDecor._in(b, 1.04, y0, 1.04, 0.0, 1.1)
	_dragon_jar(b, [Color(0.52, 0.27, 0.13), Color(0.5, 0.26, 0.1), Color(0.46, 0.16, 0.07)][v], [Color(0.9, 0.68, 0.34), Color(0.5, 0.68, 0.5), ModelsDecor.GOLD][v], [Color(0.96, 0.8, 0.5), Color(0.85, 0.88, 0.8), Color(1.0, 0.86, 0.42)][v], MB.GLAZE if v < 2 else MB.GOLD, v)
	b.base = old
	_urn(b, 1.72, st, 0.96, 1.1, Color(0.42, 0.24, 0.14), ModelsDecor.WL)
	if v == 0:
		return
	_urn(b, 0.96, st, 1.76, 1.05, Color(0.2, 0.36, 0.34), ModelsDecor.RED)
	_urn(b, 1.79, st, 1.24, 0.8, Color(0.5, 0.36, 0.16), Color(0.2, 0.26, 0.4))
	if v == 2:
		_gong(b, 0.42, st, 1.62, PI * 0.25)
