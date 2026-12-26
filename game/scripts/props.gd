class_name Props
extends RefCounted
## Vegetation and small scenery pieces. Each function adds primitives to an MB at the builder's current base transform.

static func _r(rng: RandomNumberGenerator, a: float, b: float) -> float:
	return rng.randf_range(a, b)

# ---------- plants: shared building blocks ----------

## Vertex colours reach the shader as linear values; this gamma makes a colour picked by eye look right when lit.
static func _tone(c: Color) -> Color:
	return Color(pow(c.r, 1.45), pow(c.g, 1.45), pow(c.b, 1.45))

static func _g(hex: String) -> Color:
	return _tone(Color.html(hex))

static func _vary(c: Color, rng: RandomNumberGenerator, amt := 0.1) -> Color:
	var k := 1.0 + _r(rng, -amt, amt)
	return Color(c.r * k * (1.0 + _r(rng, -amt, amt) * 0.6), c.g * k, c.b * k)

## One leaf: a kite from `p` to `tip`, `side` = half width vector, lit as if facing `n`.
static func _leaf(b: MB, p: Vector3, tip: Vector3, side: Vector3, n: Vector3, c0: Color, c1: Color, widest := 0.42) -> void:
	var f := b.leaf
	var i0 := f.v.size()
	var m := p.lerp(tip, widest)
	var nn := (b.base.basis * n).normalized()
	var a0 := 1.0 - b.sway * 0.6
	var a1 := 1.0 - b.sway
	var cm := c0.lerp(c1, 0.55)
	f.v.append(b.base * p); f.v.append(b.base * (m - side)); f.v.append(b.base * tip); f.v.append(b.base * (m + side))
	f.c.append(Color(c0.r, c0.g, c0.b, a0)); f.c.append(Color(cm.r, cm.g, cm.b, a1)); f.c.append(Color(c1.r, c1.g, c1.b, a1)); f.c.append(Color(cm.r * 0.76, cm.g * 0.78, cm.b * 0.78, a1))
	f.uv.append(Vector2(0, 0)); f.uv.append(Vector2(-0.3, 0.4)); f.uv.append(Vector2(0, 1)); f.uv.append(Vector2(0.3, 0.4))
	for k in 4:
		f.n.append(nn); f.uv2.append(Vector2(MB.LEAF, 0))
	b._face(f, i0, i0 + 1, i0 + 2)
	b._face(f, i0, i0 + 2, i0 + 3)

## Leaf mass: a lumpy dark core wrapped in overlapping leaf cards. y_lo..y_hi is the whole crown's height range,
## so that several masses shade together from a dark underside to a sunlit top.
static func _mass(b: MB, c: Vector3, rad: Vector3, leaves: int, size: float, pal: Array, y_lo: float, y_hi: float, rng: RandomNumberGenerator, seg := 7) -> void:
	var dark: Color = pal[0]
	var mid: Color = pal[1]
	var lite: Color = pal[2]
	var tone := func(y: float, up: float) -> Color:
		var t := clampf((y - y_lo) / maxf(y_hi - y_lo, 0.01), 0.0, 1.0) * 0.55 + (up * 0.5 + 0.5) * 0.45
		return dark.lerp(mid, smoothstep(0.1, 0.55, t)).lerp(lite, smoothstep(0.55, 1.0, t))
	# core: pole and two rings; the underside is never seen
	var f := b.solid
	var i0 := f.v.size()
	var lat := [1.0, 0.66, -0.12]
	for ri in 3:
		for s in seg:
			var a := TAU * (s + 0.5 * (ri % 2)) / seg
			var y: float = lat[ri]
			var hr := sqrt(maxf(0.0, 1.0 - y * y)) if ri > 0 else 0.0
			var d := Vector3(cos(a) * hr, y, sin(a) * hr)
			var p := c + d * rad * (0.9 if ri == 0 else _r(rng, 0.8, 0.98))
			var cc: Color = tone.call(p.y, d.y)
			f.v.append(b.base * p); f.n.append((b.base.basis * (d / rad)).normalized())
			var kk := _r(rng, 0.42, 0.68)
			f.c.append(Color(cc.r * kk, cc.g * kk, cc.b * kk, 1.0 - b.sway * 0.7))
			f.uv.append(Vector2(a, y)); f.uv2.append(Vector2.ZERO)
	for ri in 2:
		for s in seg:
			var a0 := i0 + ri * seg + s
			var a1 := i0 + ri * seg + (s + 1) % seg
			var b0 := a0 + seg
			var b1 := a1 + seg
			if ri % 2 == 0:
				if ri > 0: b._face(f, a0, b0, a1)
				b._face(f, a1, b0, b1)
			else:
				b._face(f, a0, b0, b1)
				b._face(f, a0, b1, a1)
	# leaf cards spiralling down from the top
	var ph := _r(rng, 0, TAU)
	for k in leaves:
		var y := 1.0 - pow((k + 0.5) / leaves, 1.15) * 1.3
		var a := ph + k * 2.39996 + _r(rng, -0.25, 0.25)
		var hr := sqrt(1.0 - y * y)
		var d := Vector3(cos(a) * hr, y, sin(a) * hr)
		var n := (d / rad).normalized()
		var down := Vector3(cos(a), 0, sin(a)).lerp(Vector3.DOWN, 0.55 - y * 0.35)
		down = (down - n * n.dot(down)).normalized().rotated(n, _r(rng, -0.8, 0.8))
		var sz := size * _r(rng, 0.8, 1.25)
		var p := c + d * rad * 0.96
		var cc: Color = _vary(tone.call(p.y, d.y), rng, 0.17)
		_leaf(b, p - down * sz * 0.45, p + down * sz * 0.6 + n * sz * _r(rng, 0.1, 0.42), n.cross(down) * sz * 0.31, n.lerp(Vector3.UP, 0.2), Color(cc.r * 0.66, cc.g * 0.68, cc.b * 0.7), cc.lightened(0.05))

## Feathered palm frond: an arched midrib with drooping leaflets on both sides.
static func _feather(b: MB, o: Vector3, ry: float, length: float, rise: float, droop: float, wid: float, pairs: int, c0: Color, c1: Color, hang := 0.45, rib := true) -> void:
	var fwd := Vector3(sin(ry), 0, cos(ry))
	var side := Vector3(cos(ry), 0, -sin(ry))
	var at := func(t: float) -> Vector3:
		return o + fwd * length * (t - 0.18 * t * t * droop) + Vector3.UP * length * (rise * t - droop * t * t)
	var n0 := Vector3.UP
	for k in pairs:
		var t := 0.14 + 0.86 * float(k) / pairs
		var p: Vector3 = at.call(t)
		var q: Vector3 = at.call(minf(t + 0.1, 1.0))
		var ax := (q - p).normalized()
		n0 = side.cross(ax)
		if n0.y < 0.0:
			n0 = -n0
		var w := wid * (0.45 + 0.55 * sin(minf(1.0, t * 1.1 + 0.18) * PI))
		var cc := c0.lerp(c1, t)
		for s: float in [-1.0, 1.0]:
			var out := (side * s + ax * 0.75 - n0 * hang).normalized()
			_leaf(b, p, p + out * w, ax * length * 0.62 / pairs, (n0 + side * s * 0.35 + fwd * 0.2).normalized(), cc.darkened(0.12), cc.lightened(0.04), 0.35)
	if not rib:
		return
	# midrib with a pointed end leaflet
	var a0: Vector3 = o
	for k in 3:
		var a1: Vector3 = at.call((k + 1) / 3.0)
		_leaf(b, a0 + Vector3(0, 0.006, 0), a1 + Vector3(0, 0.006, 0), side * length * 0.016, n0, c1, c1, 0.5)
		a0 = a1

## Faceted boulder: rings of jittered points, flat shaded, moss on faces that look up.
static func _boulder(b: MB, x: float, y: float, z: float, rad: Vector3, col: Color, rng: RandomNumberGenerator, moss := 0.5, seg := 7) -> void:
	var f := b.solid
	var prof := [Vector2(0.92, 0.0), Vector2(1.04, 0.38), Vector2(0.74, 0.82)]
	var pts: Array[Vector3] = []
	var spin := _r(rng, 0, TAU)
	for ring: Vector2 in prof:
		for s in seg:
			var a := spin + TAU * (s + _r(rng, -0.28, 0.28)) / seg
			var k := ring.x * _r(rng, 0.84, 1.12)
			pts.append(Vector3(x + cos(a) * rad.x * k, y + rad.y * ring.y * _r(rng, 0.88, 1.1), z + sin(a) * rad.z * k))
	var top := Vector3(x + _r(rng, -0.15, 0.15) * rad.x, y + rad.y, z + _r(rng, -0.15, 0.15) * rad.z)
	var mid := Vector3(x, y + rad.y * 0.35, z)
	var mossc := _g("6f8f3f")
	var tri := func(p0: Vector3, p1: Vector3, p2: Vector3) -> void:
		var n := (p1 - p0).cross(p2 - p0).normalized()
		if n.dot((p0 + p1 + p2) / 3.0 - mid) < 0.0:
			n = -n
		var face := col.lightened(0.05).lerp(col.darkened(0.2), rng.randf())
		face = face.lerp(mossc, smoothstep(0.55, 0.9, n.y) * moss)
		var i0 := f.v.size()
		for p: Vector3 in [p0, p1, p2]:
			var g := 0.62 + 0.38 * smoothstep(0.0, 0.6, (p.y - y) / rad.y)
			f.v.append(b.base * p); f.n.append((b.base.basis * n).normalized())
			f.c.append(Color(face.r * g, face.g * g, face.b * g, 1.0)); f.uv.append(Vector2(p.x + p.z, p.y)); f.uv2.append(Vector2.ZERO)
		b._face(f, i0, i0 + 1, i0 + 2)
	for ri in 2:
		for s in seg:
			var a0 := pts[ri * seg + s]
			var a1 := pts[ri * seg + (s + 1) % seg]
			var b0 := pts[(ri + 1) * seg + s]
			var b1 := pts[(ri + 1) * seg + (s + 1) % seg]
			tri.call(a0, b0, a1)
			tri.call(a1, b0, b1)
	for s in seg:
		tri.call(pts[2 * seg + s], top, pts[2 * seg + (s + 1) % seg])

## Open five-petalled flower facing direction n.
static func _flower(b: MB, p: Vector3, n: Vector3, r: float, col: Color, heart := Color(0.95, 0.62, 0.08), petals := 5) -> void:
	var u := n.cross(Vector3(0.3, 0.2, 1.0)).normalized()
	for k in petals:
		var d := u.rotated(n, TAU * k / petals)
		_leaf(b, p, p + d * r + n * r * 0.25, n.cross(d) * r * 0.42, n, col.darkened(0.35), col, 0.65)
	_leaf(b, p + n * 0.01, p + n * r * 0.75 + u * r * 0.12, u * r * 0.12, n, heart, heart, 0.7)

# ---------- plants ----------

## Coconut palm: curved ringed trunk, a crown of arched feather fronds, a cluster of nuts.
static func coconut_palm(b: MB, rng: RandomNumberGenerator, h := 3.0) -> void:
	var dir := _r(rng, 0, TAU)
	var lean := _r(rng, 0.12, 0.3) * h
	var fw := Vector3(cos(dir), 0, sin(dir))
	var bark := _g("bda584")
	var segs := 9
	var prev := Vector3.ZERO
	var top := Vector3.ZERO
	for i in segs:
		var t := float(i + 1) / segs
		top = fw * lean * (1.0 - pow(1.0 - t, 2.0)) + Vector3.UP * h * t
		var d := top - prev
		var r0 := lerpf(0.1, 0.062, t) + (0.06 if i == 0 else 0.0)
		# each ring flares a little over the one below
		b.cyl(lerpf(0.105, 0.066, t), r0 * 0.88, d.length() * 1.02, prev.x, prev.y, prev.z, bark.darkened(_r(rng, 0.0, 0.18)), MB.COL, 6, Quaternion(Vector3.UP, d.normalized()).get_euler(), 0.42)
		prev = top
	b.sway = 0.9
	var c0 := _g("3f7d2e")
	var c1 := _g("8cb544")
	for i in 10:
		var low := i % 2 == 1
		var a := TAU * i / 10.0 + _r(rng, -0.14, 0.14)
		_feather(b, top, a, _r(rng, 1.15, 1.45), (0.35 if low else 0.8) + _r(rng, -0.1, 0.1), _r(rng, 0.85, 1.1), 0.42, 9, _vary(c0, rng), _vary(c1 if not low else c1.lerp(c0, 0.4), rng), 0.6)
	# young upright fronds
	for i in 3:
		_feather(b, top, TAU * i / 3.0 + 0.5, 0.85, 1.35, 0.55, 0.26, 6, _g("6fa53c"), _g("b5d060"), 0.3)
	b.sway = 0.35
	for i in 5:
		var a := TAU * i / 5.0 + _r(rng, -0.2, 0.2)
		b.sph(0.085, top.x + cos(a) * 0.12, top.y - 0.09 - 0.05 * (i % 2), top.z + sin(a) * 0.12, _g("93a23c") if i % 2 == 0 else _g("a9793c"), MB.COL, Vector3(1, 1.15, 1), 5, 4, 0.0, 0, 0.45)
	b.sway = 0.0

## Banana clump: two or three stems with big arching paddles, a hanging bunch and its purple flower.
static func banana(b: MB, rng: RandomNumberGenerator) -> void:
	var stems := 2 + rng.randi() % 2
	for s in stems:
		var a := TAU * s / stems + _r(rng, -0.4, 0.4)
		var o := Vector3(cos(a), 0, sin(a)) * (0.05 if s == 0 else 0.24)
		var h := _r(rng, 0.75, 0.95) * (1.0 if s == 0 else 0.68)
		b.lathe(PackedVector2Array([Vector2(0.085, 0), Vector2(0.06, h * 0.5), Vector2(0.035, h)]), o.x, 0, o.z, _g("a5b562"), MB.COL, 5, Vector3.ZERO, 0.45)
		b.sway = 0.7
		var n := 6 if s == 0 else 4
		for i in n:
			var fa := TAU * i / n + _r(rng, -0.25, 0.25) + s
			b.frond(_r(rng, 0.72, 0.98) * (1.0 if s == 0 else 0.75), 0.34, _r(rng, 0.45, 0.8), o.x, h - 0.03, o.z, fa, _r(rng, 0.55, 1.05), _vary(_g("569638"), rng), _vary(_g("a8cc52"), rng), true, 0.35)
		b.sway = 0.0
		if s == 0:
			# hanging bunch: tiers of fingers on a curved stalk, flower bud at the end
			var p := o + Vector3(0.1, h - 0.08, 0.1)
			b.tube(PackedVector3Array([o + Vector3(0, h, 0), o + Vector3(0.1, h + 0.05, 0.1), p + Vector3(0.05, -0.36, 0.05)]), 0.014, _g("8fa04a"), MB.COL, 3, 0.01, 0.2, false)
			for k in 3:
				b.lathe(PackedVector2Array([Vector2(0.03, 0), Vector2(0.075 - 0.01 * k, 0.05), Vector2(0.05, 0.1)]), p.x + 0.03, p.y - 0.09 * k - 0.05, p.z + 0.03, _g("e3cb45") if k == 0 else _g("b9c04a"), MB.COL, 5, Vector3.ZERO, 0.4)
			b.cyl(0.0, 0.045, 0.12, p.x + 0.055, p.y - 0.34, p.z + 0.055, _g("8c2f52"), MB.COL, 5, Vector3(PI, 0, 0))

## Rain tree: buttressed trunk forking into limbs under a broad umbrella crown, hung with lianas.
static func rain_tree(b: MB, rng: RandomNumberGenerator, h := 3.2, hue := 0.0) -> void:
	var bark := _g("957b5e")
	var fork := h * 0.42
	b.lathe(PackedVector2Array([Vector2(0.24, 0), Vector2(0.14, h * 0.08), Vector2(0.11, fork)]), 0, -0.04, 0, bark, MB.COL, 6, Vector3.ZERO, 0.45)
	var turn := _r(rng, 0, TAU)
	for i in 3:
		var a := turn + TAU * i / 3.0
		b.extrude(PackedVector2Array([Vector2(0.05, 0), Vector2(0.36, 0), Vector2(0.08, 0.42)]), 0.05, 0, -0.03, 0, bark, MB.COL, Vector3(0, -a, 0), 0.4)
	var base_h := 0.27 + hue
	var pal := [_tone(Color.from_hsv(base_h + 0.045, 0.72, 0.2)), _tone(Color.from_hsv(base_h, 0.66, 0.48)), _tone(Color.from_hsv(base_h - 0.04, 0.6, 0.68))]
	var small := h < 2.5
	var n := 5 if small else 6
	var spread := h * 0.3
	var lo := h * 0.56
	for i in n + 1:
		var a := turn + TAU * i / n + _r(rng, -0.2, 0.2)
		var rr := (spread * _r(rng, 0.78, 1.05)) if i < n else 0.0
		var cr := h * (_r(rng, 0.18, 0.225) if i < n else 0.25)
		var c := Vector3(cos(a) * rr, h * (_r(rng, 0.68, 0.76) if i < n else 0.84), sin(a) * rr)
		if i < n and i % 2 == 0:
			b.tube(PackedVector3Array([Vector3(0, fork - 0.06, 0), Vector3(c.x * 0.45, fork + 0.16, c.z * 0.45), c]), 0.06, bark, MB.COL, 4, 0.03, 0.4, false)
		b.sway = 0.45
		_mass(b, c, Vector3(cr * 1.12, cr * 0.72, cr * 1.12), (34 if small else 44) if i == n else (28 if small else 36), h * (0.142 if small else 0.118), pal, lo, h, rng, 6)
		b.sway = 0.0
	# lianas
	b.sway = 0.6
	for i in 4:
		var a := turn + 0.5 + TAU * i / 4.0
		var p := Vector3(cos(a), 0, sin(a)) * spread * _r(rng, 0.9, 1.25) + Vector3(0, h * 0.6, 0)
		_leaf(b, p, p - Vector3(_r(rng, -0.06, 0.06), h * _r(rng, 0.2, 0.42), 0), Vector3(sin(a), 0, -cos(a)) * 0.022, Vector3(cos(a), 0.3, sin(a)), _g("4d6a2c"), _g("7f9a44"), 0.6)
	b.sway = 0.0

## Dipterocarp (meranti): pale straight bole with plank buttresses, small layered crown high above the canopy.
static func tall_tree(b: MB, rng: RandomNumberGenerator, h := 5.0) -> void:
	var bark := _g("bfa582")
	b.lathe(PackedVector2Array([Vector2(0.2, 0), Vector2(0.13, 0.4), Vector2(0.075, h * 0.86)]), 0, -0.04, 0, bark, MB.COL, 6, Vector3.ZERO, 0.3)
	var turn := _r(rng, 0, TAU)
	for i in 4:
		b.extrude(PackedVector2Array([Vector2(0.05, 0), Vector2(0.44, 0), Vector2(0.07, 0.85)]), 0.045, 0, -0.03, 0, bark.darkened(0.12), MB.COL, Vector3(0, -(turn + TAU * i / 4.0), 0), 0.4)
	var hh := _r(rng, 0.24, 0.29)
	var pal := [_tone(Color.from_hsv(hh + 0.06, 0.7, 0.23)), _tone(Color.from_hsv(hh + 0.01, 0.6, 0.5)), _tone(Color.from_hsv(hh - 0.035, 0.52, 0.7))]
	var lo := h * 0.68
	for i in 6:
		var a := turn + i * 2.4
		var top := i == 5
		var rr := 0.0 if top else _r(rng, 0.34, 0.62)
		var c := Vector3(cos(a) * rr, h * (0.95 if top else lerpf(0.74, 0.9, i / 4.0)), sin(a) * rr)
		var cr := _r(rng, 0.4, 0.52) * (1.1 if top else 1.0)
		if not top:
			b.tube(PackedVector3Array([Vector3(0, c.y - 0.35, 0), c]), 0.035, bark, MB.COL, 3, 0.02, 0.4, false)
		b.sway = 0.5
		_mass(b, c, Vector3(cr * 1.15, cr * 0.6, cr * 1.15), 36, 0.3, pal, lo, h, rng, 6)
		b.sway = 0.0

## Bamboo grove: arching jointed culms with sprays of narrow leaves.
static func bamboo(b: MB, rng: RandomNumberGenerator) -> void:
	for i in 9:
		var a := TAU * i / 9.0 + _r(rng, -0.3, 0.3)
		var out := Vector3(cos(a), 0, sin(a))
		var o := out * _r(rng, 0.04, 0.26)
		var h := _r(rng, 1.7, 2.9)
		var bend := _r(rng, 0.25, 0.7)
		var culm := _vary(_g("9cab4e") if i % 3 else _g("c4b45a"), rng, 0.08)
		var at := func(t: float) -> Vector3:
			return o + out * bend * t * t + Vector3.UP * h * (t - 0.12 * bend * t * t)
		var prev: Vector3 = o
		b.sway = 0.3
		for k in 4:
			var q: Vector3 = at.call((k + 1) / 4.0)
			var d := q - prev
			b.cyl(lerpf(0.026, 0.012, k / 4.0), lerpf(0.032, 0.017, k / 4.0), d.length(), prev.x, prev.y, prev.z, culm, MB.COL, 3, Quaternion(Vector3.UP, d.normalized()).get_euler(), 0.4)
			prev = q
		b.sway = 0.9
		for k in 5:
			var p: Vector3 = at.call(lerpf(0.42, 1.0, k / 4.0))
			var fa := a + _r(rng, -1.3, 1.3)
			for s in 4:
				var la := fa + (s - 1.5) * 0.6
				var d := Vector3(cos(la), _r(rng, -0.55, 0.1), sin(la)).normalized()
				var cc := _vary(_g("7fae3e").lerp(_g("c0d868"), k / 5.0), rng, 0.14)
				_leaf(b, p, p + d * _r(rng, 0.3, 0.46), Vector3(-sin(la), 0, cos(la)) * 0.04, Vector3(d.x * 0.3, 1.0, d.z * 0.3), cc.darkened(0.25), cc, 0.35)
	b.sway = 0.0

## Low leafy shrub; with a flower colour it becomes a hibiscus in bloom.
static func bush(b: MB, rng: RandomNumberGenerator, flower := Color(-1, 0, 0)) -> void:
	b.sway = 0.3
	var hh := _r(rng, 0.24, 0.31)
	var pal := [_tone(Color.from_hsv(hh + 0.04, 0.7, 0.24)), _tone(Color.from_hsv(hh, 0.62, 0.5)), _tone(Color.from_hsv(hh - 0.04, 0.56, 0.74))]
	var turn := _r(rng, 0, TAU)
	for i in 2:
		var a := turn + PI * i
		var cr := 0.23 if i == 0 else 0.17
		_mass(b, Vector3(cos(a) * 0.1, cr * 0.62, sin(a) * 0.1), Vector3(cr, cr * 0.86, cr), 22 if i == 0 else 15, 0.17, pal, 0.0, 0.42, rng, 5)
	if flower.r >= 0.0:
		for i in 5:
			var a := turn + TAU * i / 5.0 + _r(rng, -0.3, 0.3)
			var n := Vector3(cos(a), _r(rng, 0.5, 1.1), sin(a)).normalized()
			_flower(b, Vector3(0, 0.15, 0) + n * Vector3(0.27, 0.24, 0.27), n, 0.075, flower)
	b.sway = 0.0

## Bird's-nest / tree fern rosette of feathered fronds.
static func fern(b: MB, rng: RandomNumberGenerator) -> void:
	b.sway = 0.6
	for i in 7:
		_feather(b, Vector3(0, 0.02, 0), TAU * i / 7.0 + _r(rng, -0.2, 0.2), _r(rng, 0.38, 0.58), _r(rng, 0.8, 1.2), _r(rng, 0.9, 1.15), 0.15, 5, _vary(_g("3f7c2c"), rng), _vary(_g("92bd48"), rng), 0.15, false)
	b.sway = 0.0

## Faceted boulder with a mossy crown.
static func rock(b: MB, rng: RandomNumberGenerator, s := 0.3) -> void:
	var g := _tone(Color.from_hsv(_r(rng, 0.07, 0.11), 0.16, _r(rng, 0.58, 0.68)))
	_boulder(b, 0, -s * 0.2, 0, Vector3(s * _r(rng, 0.9, 1.3), s * _r(rng, 0.95, 1.2), s * _r(rng, 0.9, 1.2)), g, rng, 0.55)

## A few curved blades of grass.
static func grass_tuft(b: MB, rng: RandomNumberGenerator) -> void:
	b.sway = 0.8
	for i in 7:
		var a := TAU * i / 7.0 + _r(rng, -0.4, 0.4)
		var d := Vector3(cos(a), 0, sin(a))
		var o := d * _r(rng, 0.0, 0.05)
		_leaf(b, o, o + d * _r(rng, 0.05, 0.13) + Vector3.UP * _r(rng, 0.11, 0.2), Vector3(-d.z, 0, d.x) * 0.016, Vector3(d.x * 0.25, 1, d.z * 0.25), _g("6d9a3c"), _vary(_g("b9d468"), rng, 0.12), 0.3)
	b.sway = 0.0

## Meadow flowers standing in a little grass.
static func wildflower(b: MB, rng: RandomNumberGenerator, col := Color(-1, 0, 0)) -> void:
	var c := col if col.r >= 0.0 else _g("f6e9d2")
	b.sway = 0.8
	for i in 3:
		var a := TAU * i / 3.0 + _r(rng, -0.6, 0.6)
		var p := Vector3(cos(a) * _r(rng, 0.03, 0.1), _r(rng, 0.09, 0.16), sin(a) * _r(rng, 0.03, 0.1))
		_leaf(b, Vector3(p.x * 0.6, 0, p.z * 0.6), p, Vector3(0.008, 0, -0.008), Vector3.UP, _g("6d9a3c"), _g("94b84c"))
		for k in 4:
			var d := Vector3(cos(a + k * PI * 0.5), 0.15, sin(a + k * PI * 0.5))
			_leaf(b, p, p + d * 0.04, Vector3(-d.z, 0, d.x) * 0.018, Vector3.UP, _g("f2c13a"), c, 0.6)
	b.sway = 0.0

## Reeds and cattails for the river bank.
static func reeds(b: MB, rng: RandomNumberGenerator) -> void:
	b.sway = 0.75
	for i in 14:
		var a := TAU * i / 14.0 + _r(rng, -0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		var o := d * _r(rng, 0.02, 0.16)
		_leaf(b, o, o + d * _r(rng, 0.06, 0.24) + Vector3.UP * _r(rng, 0.36, 0.68), Vector3(-d.z, 0, d.x) * 0.02, Vector3(d.x * 0.4, 1, d.z * 0.4), _g("5f8c38"), _vary(_g("b4cc62"), rng), 0.3)
	b.sway = 0.4
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		var x := cos(a) * 0.08
		var z := sin(a) * 0.08
		var h := _r(rng, 0.45, 0.62)
		b.cyl(0.006, 0.008, h, x, 0, z, _g("9aa850"), MB.COL, 3)
		b.cyl(0.02, 0.022, 0.12, x, h - 0.03, z, _g("7a4f2c"), MB.COL, 5)
	b.sway = 0.0

## Floating lily pads with a pink lotus; origin at the water surface.
static func lotus(b: MB, rng: RandomNumberGenerator) -> void:
	for i in 5:
		var a := TAU * i / 5.0 + _r(rng, -0.4, 0.4)
		var c := Vector3(cos(a) * _r(rng, 0.16, 0.34), 0.012 + i * 0.002, sin(a) * _r(rng, 0.16, 0.34))
		var r := _r(rng, 0.09, 0.15)
		var cc := _vary(_g("6da344"), rng, 0.14)
		var notch := _r(rng, 0, TAU)
		for k in 6:   # notched round pad
			var d0 := Vector3(cos(notch + k * 0.95), 0.0, sin(notch + k * 0.95))
			var d1 := Vector3(cos(notch + k * 0.95 + 0.95), 0.0, sin(notch + k * 0.95 + 0.95))
			_leaf(b, c, c + d1 * r + Vector3(0, 0.008, 0), d0 * r * 0.5, Vector3.UP, cc.darkened(0.3), cc.lightened(0.06), 0.5)
	for f in 2:
		var o := Vector3(0.02, 0.02, 0.0) if f == 0 else Vector3(-0.2, 0.01, 0.16)
		var s := 0.11 if f == 0 else 0.07
		for ring in 2:
			for k in 6:
				var a := TAU * (k + 0.5 * ring) / 6.0
				var d := Vector3(cos(a), 0.75 + ring * 1.2, sin(a)).normalized()
				_leaf(b, o, o + d * s, Vector3(-sin(a), 0, cos(a)) * s * 0.3, Vector3(cos(a), 1.2, sin(a)), _g("fbe3e6"), _g("ee86ac"), 0.55)
		b.sph(s * 0.22, o.x, o.y + s * 0.35, o.z, _g("f2c84a"), MB.COL, Vector3.ONE, 5, 3)

## Nipah palm: great fronds rising straight out of the river mud, with a brown fruit head.
static func nipah(b: MB, rng: RandomNumberGenerator) -> void:
	b.sway = 0.7
	for i in 8:
		var a := TAU * i / 8.0 + _r(rng, -0.25, 0.25)
		_feather(b, Vector3(cos(a), 0, sin(a)) * 0.06, PI * 0.5 - a, _r(rng, 0.95, 1.35), _r(rng, 1.3, 1.9), _r(rng, 0.9, 1.2), 0.3, 9, _vary(_g("4a7d30"), rng), _vary(_g("a3bf4e"), rng), 0.25)
	b.sway = 0.0
	b.sph(0.1, 0.12, 0.22, 0.1, _g("7c4a28"), MB.COL, Vector3.ONE, 6, 4, 0.3, 3, 0.45)

## Mangrove: a bushy crown propped on arching stilt roots.
static func mangrove(b: MB, rng: RandomNumberGenerator) -> void:
	var bark := _g("8a6a50")
	b.tube(PackedVector3Array([Vector3(0, 0.38, 0), Vector3(0.05, 0.75, 0.02), Vector3(0, 1.15, 0)]), 0.06, bark, MB.COL, 5, 0.035, 0.4, false)
	for i in 7:
		var a := TAU * i / 7.0 + _r(rng, -0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a)) * _r(rng, 0.32, 0.5)
		b.tube(PackedVector3Array([Vector3(0, _r(rng, 0.42, 0.62), 0), d * 0.62 + Vector3(0, 0.36, 0), d + Vector3(0, -0.25, 0)]), 0.026, bark, MB.COL, 4, 0.018, 0.4, false)
	var pal := [_g("264a26"), _g("4f7f35"), _g("93b04c")]
	b.sway = 0.35
	for i in 5:
		var a := TAU * i / 4.0 + _r(rng, -0.3, 0.3)
		var rr := 0.36 if i < 4 else 0.0
		_mass(b, Vector3(cos(a) * rr, 1.12 if i < 4 else 1.42, sin(a) * rr), Vector3(0.36, 0.28, 0.36), 22, 0.24, pal, 0.85, 1.7, rng, 6)
	b.sway = 0.0

## Screw-pine (pandan) clump: stiff sword leaves in a spiral, one orange fruit.
static func pandan(b: MB, rng: RandomNumberGenerator) -> void:
	b.sway = 0.4
	for i in 26:
		var a := i * 2.39996
		var k := i / 26.0
		var d := Vector3(cos(a), 0, sin(a))
		var o := Vector3(0, 0.06 + k * 0.22, 0)
		var m := o + d * lerpf(0.3, 0.12, k) + Vector3.UP * lerpf(0.16, 0.42, k)
		var tip := m + d * lerpf(0.24, 0.16, k) + Vector3.UP * lerpf(-0.14, 0.08, k)
		var w := Vector3(-d.z, 0, d.x) * 0.034
		var cc := _vary(_g("4c8438").lerp(_g("9cc254"), k), rng)
		_leaf(b, o, m + (tip - m) * 0.25, w, Vector3(d.x * 0.3, 1, d.z * 0.3), cc.darkened(0.35), cc, 0.5)
		_leaf(b, m - (tip - m) * 0.1, tip, w * 0.8, Vector3(d.x * 0.7, 1, d.z * 0.7), cc, cc.lightened(0.12), 0.25)
	b.sway = 0.0
	b.sph(0.075, 0.13, 0.2, 0.13, _g("e08a34"), MB.COL, Vector3(1, 1.2, 1), 6, 4, 0.25, 4, 0.4)

## Rafflesia, the giant forest flower: five speckled red lobes round a deep bowl.
static func rafflesia(b: MB, rng: RandomNumberGenerator) -> void:
	var red := _g("9c5248")
	for k in 5:
		var a := TAU * k / 5.0
		var d := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-d.z, 0, d.x)
		b.sph(0.125, d.x * 0.17, 0.045, d.z * 0.17, _vary(red, rng, 0.06), MB.COL, Vector3(1.1, 0.4, 1.1), 6, 3, 0.12, k, 0.4)
		for q in 3:   # pale warts
			var p := d * (0.13 + 0.05 * q) + s * (0.05 * ((q % 2) * 2 - 1)) + Vector3(0, 0.099 - 0.006 * q, 0)
			_leaf(b, p - d * 0.018, p + d * 0.018, s * 0.016, Vector3.UP, _g("f3cdb0"), _g("f3cdb0"), 0.5)
	b.lathe(PackedVector2Array([Vector2(0.12, 0.03), Vector2(0.13, 0.12), Vector2(0.075, 0.135), Vector2(0.05, 0.07)]), 0, 0, 0, _g("a5341f"), MB.COL, 9)
	b.cyl(0.05, 0.05, 0.03, 0, 0.05, 0, _g("4a130c"), MB.COL, 7)

## Termite mound: a clay spire with side turrets.
static func termite_mound(b: MB, rng: RandomNumberGenerator) -> void:
	var clay := _g("b3764a")
	_boulder(b, 0, -0.06, 0, Vector3(0.3, 0.3, 0.27), clay.darkened(0.15), rng, 0.0)
	_boulder(b, 0.0, 0.1, 0.0, Vector3(0.17, 0.62, 0.16), clay, rng, 0.0, 6)
	_boulder(b, 0.15, 0.05, 0.08, Vector3(0.1, 0.4, 0.1), clay, rng, 0.0, 5)
	_boulder(b, -0.1, 0.05, 0.14, Vector3(0.09, 0.3, 0.09), clay.lightened(0.06), rng, 0.0, 5)

## Fallen mossy log with bracket mushrooms.
static func mushroom_log(b: MB, rng: RandomNumberGenerator) -> void:
	b.tube(PackedVector3Array([Vector3(-0.5, 0.09, 0), Vector3(0, 0.11, 0.03), Vector3(0.5, 0.08, -0.02)]), 0.115, _g("77583c"), MB.COL, 7, 0.09, 0.5)
	b.tube(PackedVector3Array([Vector3(0.15, 0.15, 0.03), Vector3(0.24, 0.34, 0.1)]), 0.035, _g("77583c"), MB.COL, 5, 0.022, 0.4)
	for i in 14:   # moss
		var x := _r(rng, -0.46, 0.4)
		var z := _r(rng, -0.06, 0.06)
		_leaf(b, Vector3(x - 0.06, 0.213, z), Vector3(x + 0.08, 0.205, z + _r(rng, -0.04, 0.04)), Vector3(0, 0, 0.05), Vector3.UP, _g("6f9440"), _g("9ab850"), 0.5)
	for i in 6:
		var x := -0.42 + i * 0.13
		var h := _r(rng, 0.05, 0.1)
		var z := _r(rng, 0.06, 0.12)
		b.cyl(0.011, 0.014, h + 0.05, x, 0.13, z, _g("f0e3c8"), MB.COL, 4)
		b.lathe(PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.038, 0.028), Vector2(0.004, 0.042)]), x, 0.17 + h, z, _g("d8713a") if i % 2 == 0 else _g("ecc07a"), MB.COL, 6)

## Bleached driftwood branch.
static func driftwood(b: MB, rng: RandomNumberGenerator) -> void:
	var c := _g("d3c3a8")
	b.tube(PackedVector3Array([Vector3(-0.45, 0.03, 0.05), Vector3(-0.1, 0.07, 0), Vector3(0.2, 0.06, 0.06), Vector3(0.5, 0.16, -0.02)]), 0.055, c, MB.COL, 5, 0.018, 0.45)
	b.tube(PackedVector3Array([Vector3(-0.05, 0.07, 0), Vector3(0.12, 0.2, -0.14), Vector3(0.2, 0.32, -0.16)]), 0.028, c, MB.COL, 4, 0.01, 0.4)
	b.tube(PackedVector3Array([Vector3(0.2, 0.06, 0.06), Vector3(0.34, 0.1, 0.22)]), 0.022, c, MB.COL, 4, 0.008, 0.4)
	b.sph(0.03, -0.3, 0.02, 0.18, _g("f4e6d4").darkened(_r(rng, 0.0, 0.1)), MB.COL, Vector3(1, 0.6, 1), 5, 3)

## Shells, a starfish and a fallen coconut on the sand.
static func shells(b: MB, rng: RandomNumberGenerator) -> void:
	var o := Vector3(_r(rng, -0.05, 0.05), 0.012, 0)
	for k in 5:   # starfish
		var d := Vector3(cos(TAU * k / 5.0), 0, sin(TAU * k / 5.0))
		_leaf(b, o + Vector3(0, 0.02, 0), o + d * 0.09, Vector3(-d.z, 0, d.x) * 0.026, (Vector3.UP + d * 0.4).normalized(), _g("f0a050"), _g("dd6a3c"), 0.25)
	for k in 3:
		var a := _r(rng, 0, TAU)
		var p := Vector3(cos(a), 0, sin(a)) * _r(rng, 0.16, 0.26)
		b.cyl(0.0, 0.028, 0.07, p.x, 0.02, p.z, [_g("fbeee0"), _g("f3c4b4"), _g("e6d0a0")][k], MB.COL, 5, Vector3(1.35, a, 0))
	b.sph(0.065, 0.2, 0.04, -0.14, _g("8a6238"), MB.COL, Vector3(1, 0.95, 1.15), 6, 4)

## Branching coral with a fan, for the clear shallows.
static func coral(b: MB, rng: RandomNumberGenerator) -> void:
	var c: Color = [_g("f07a6a"), _g("f2a24a"), _g("d878b8")][rng.randi() % 3]
	for i in 6:
		var a := TAU * i / 6.0 + _r(rng, -0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		b.tube(PackedVector3Array([Vector3.ZERO, d * 0.09 + Vector3(0, 0.12, 0), d * 0.13 + Vector3(0, _r(rng, 0.2, 0.3), 0)]), 0.03, _vary(c, rng), MB.COL, 4, 0.018, 0.4)
	_boulder(b, 0.2, -0.05, 0.08, Vector3(0.12, 0.13, 0.12), _g("c9b48c"), rng, 0.0, 5)

## Old boundary stone wrapped in yellow cloth, with offerings: a jungle keramat.
static func shrine_stone(b: MB, rng: RandomNumberGenerator) -> void:
	var st := _g("a39d8e")
	b.box(0.62, 0.07, 0.56, 0, -0.01, 0, st.darkened(0.2), MB.STONE)
	b.box(0.46, 0.06, 0.4, 0, 0.06, 0, st, MB.STONE)
	b.extrude(PackedVector2Array([Vector2(-0.13, 0), Vector2(0.13, 0), Vector2(0.15, 0.36), Vector2(0.08, 0.5), Vector2(0, 0.56), Vector2(-0.08, 0.5), Vector2(-0.15, 0.36)]), 0.12, 0, 0.12, -0.04, st.lightened(0.05), MB.PLASTER)
	b.box(0.295, 0.09, 0.14, 0, 0.27, -0.04, _g("f0c030"), MB.CLOTH)
	b.box(0.07, 0.17, 0.012, 0.08, 0.14, 0.045, _g("f0c030"), MB.CLOTH)
	for s: float in [-0.16, 0.16]:
		b.lathe(PackedVector2Array([Vector2(0.03, 0), Vector2(0.045, 0.025), Vector2(0.04, 0.035)]), s, 0.12, 0.13, _g("b0643c"), MB.COL, 6)
		b.sph(0.02, s, 0.17, 0.13, _g("ffc860"), MB.FIRE, Vector3(1, 1.7, 1), 4, 3)
	b.sway = 0.1
	for k in 3:
		_flower(b, Vector3(-0.06 + 0.06 * k, 0.135, 0.12), Vector3(0.2, 1, 0.3).normalized(), 0.035, _g("fff4e8"))
	b.sway = 0.0
	_boulder(b, -0.36, -0.04, 0.2, Vector3(0.12, 0.13, 0.1), st, rng, 0.8, 5)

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
