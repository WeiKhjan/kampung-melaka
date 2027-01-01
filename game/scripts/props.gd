class_name Props
extends RefCounted
## Vegetation and small scenery pieces. Each function adds primitives to an MB at the builder's current base transform.

static func _r(rng: RandomNumberGenerator, a: float, b: float) -> float:
	return rng.randf_range(a, b)

## The cut face of a log, facing n: rings of growth round its heart (CLAY draws its rings round the middle of a disc),
## k times as fine as on a log a hand's breadth thick.
static func end_grain(b: MB, p: Vector3, n: Vector3, r: float, col: Color, k := 1.0, sides := 9) -> void:
	var f := b.solid
	var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := n.cross(u)
	var nn := (b.base.basis * n).normalized()
	var code := Vector2(MB.CLAY, MB.edge_code(3, r * k, 0.0))
	var i0 := f.v.size()
	for s in sides + 1:
		var q := Vector2.ZERO if s == 0 else Vector2(cos(TAU * s / sides), sin(TAU * s / sides)) * r
		f.v.append(b.base * (p + u * q.x + v * q.y))
		f.n.append(nn); f.c.append(col.darkened(0.2) if s == 0 else col); f.uv.append(q * k); f.uv2.append(code)
	for s in sides:
		b._face(f, i0, i0 + 1 + s, i0 + 1 + (s + 1) % sides)

# ---------- plants: shared building blocks ----------

## 1 = the full plant. n > 1 grows the same plant from every n-th leaf, each so much larger that the crown stays as
## full: for forests seen from far away (Terrain swaps the meshes with the zoom).
static var lean := 1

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
	# Roll the blade away from its midrib without subdividing the two triangles.
	var roll := (b.base.basis * side).normalized() * 0.36
	f.n.append(nn); f.n.append((nn - roll).normalized())
	f.n.append(nn); f.n.append((nn + roll).normalized())
	for k in 4:
		f.uv2.append(Vector2(MB.LEAF, 1))
	b._face(f, i0, i0 + 1, i0 + 2)
	b._face(f, i0, i0 + 2, i0 + 3)

## Leaf mass: a lumpy dark core under billows of small leaves (Green.body). y_lo..y_hi is the whole crown's height range,
## so that several masses shade together from a dark underside to a sunlit top. Returns the seats for flowers on it.
static func _mass(b: MB, c: Vector3, rad: Vector3, leaves: int, size: float, pal: Array, y_lo: float, y_hi: float, rng: RandomNumberGenerator, seg := 7) -> Array:
	if Bodies.on:
		Bodies.mass(b, c, rad, leaves, size, rng, seg)
		return []
	var top := Bodies.enter(b)
	if top:
		var dice := Bodies.twin(rng)
		Bodies.mass(b.bodies, c, rad, leaves, size, rng, seg)
		rng = dice
	if Green._lod() < 1:
		seg = mini(seg, 5 + Green._lod())
	var own := Green._own(rng)   # (a plant takes the same luck at every level of detail, so that it keeps its shape)
	var dark: Color = pal[0]
	var mid: Color = pal[1]
	var lite: Color = pal[2]
	var tone := func(y: float, up: float) -> Color:
		var t := clampf((y - y_lo) / maxf(y_hi - y_lo, 0.01), 0.0, 1.0) * 0.55 + (up * 0.5 + 0.5) * 0.45
		t = 0.16 + 0.84 * t
		return dark.lerp(mid, smoothstep(0.1, 0.55, t)).lerp(lite, smoothstep(0.55, 1.0, t))
	# core: pole and two rings; the underside is never seen
	var f := b.solid
	var i0 := f.v.size()
	var from := b.mark()
	var lat := [1.0, 0.66, -0.12]
	for ri in 3:
		for s in seg:
			var a := TAU * (s + 0.5 * (ri % 2)) / seg
			var y: float = lat[ri]
			var hr := sqrt(maxf(0.0, 1.0 - y * y)) if ri > 0 else 0.0
			var d := Vector3(cos(a) * hr, y, sin(a) * hr)
			var p := c + d * rad * (0.74 if ri == 0 else _r(own, 0.62, 0.74))
			var cc: Color = tone.call(p.y, d.y)
			f.v.append(b.base * p); f.n.append((b.base.basis * (d / rad)).normalized())
			var kk := _r(own, 0.56, 0.76)
			f.c.append(Color(cc.r * kk, cc.g * kk, cc.b * kk, 1.0 - b.sway * 0.7))
			f.uv.append(Vector2.ZERO); f.uv2.append(Vector2(MB.LEAFAGE, 0))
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
	Coat.flat(b, from, 1.1 / maxf(size * 2.4, 0.2), 0.07)   # behind the leaves more leaves, lapped, and nearly as large as they are
	var seats := Green.body(b, c, rad, leaves, size, tone, own)
	if top:
		Bodies.leave(b)
	return seats

## Feathered palm frond: an arched midrib with drooping leaflets on both sides.
static func _feather(b: MB, o: Vector3, ry: float, length: float, rise: float, droop: float, wid: float, pairs: int, c0: Color, c1: Color, hang := 0.45, rib := true) -> void:
	if Bodies.on:
		Bodies.feather(b, o, ry, length, rise, droop, wid, pairs, hang, rib)
		return
	if Bodies.enter(b):
		Bodies.feather(b.bodies, o, ry, length, rise, droop, wid, pairs, hang, rib)
		_feather(b, o, ry, length, rise, droop, wid, pairs, c0, c1, hang, rib)
		Bodies.leave(b)
		return
	var fwd := Vector3(sin(ry), 0, cos(ry))
	var side := Vector3(cos(ry), 0, -sin(ry))
	var at := func(t: float) -> Vector3:
		return o + fwd * length * (t - 0.18 * t * t * droop) + Vector3.UP * length * (rise * t - droop * t * t)
	var n0 := Vector3.UP
	var n := maxi(3, int(pairs * [0.75, 1.35, 1.7, 2.3][Green._lod() + 1]))   # many narrow leaflets instead of a few broad ones
	for k in n:
		var t := 0.12 + 0.88 * float(k) / n
		var p: Vector3 = at.call(t)
		var q: Vector3 = at.call(minf(t + 0.1, 1.0))
		var ax := (q - p).normalized()
		n0 = side.cross(ax)
		if n0.y < 0.0:
			n0 = -n0
		var w := wid * (0.45 + 0.55 * sin(minf(1.0, t * 1.1 + 0.18) * PI)) * (1.06 if k % 2 else 0.92)
		var cc := c0.lerp(c1, t)
		for s: float in [-1.0, 1.0]:
			var out := (side * s + ax * 0.75 - n0 * hang).normalized()
			Green.leaf(b, p, p + out * w, ax * minf(length * 0.46 / n, w * 0.3), (n0 + side * s * 0.4 + fwd * 0.15).normalized(), Color(cc.r * 0.72, cc.g * 0.76, cc.b * 0.8), cc.lightened(0.07))
	if not rib:
		return
	# midrib with a pointed end leaflet
	var a0: Vector3 = o
	for k in 3:
		var a1: Vector3 = at.call((k + 1) / 3.0)
		_leaf(b, a0 + Vector3(0, 0.006, 0), a1 + Vector3(0, 0.006, 0), side * length * 0.016, n0, c1, c1, 0.5)
		a0 = a1

## A weathered rock: an uneven lump, rounded off all over, with the grain, the seams and the moss of the stuff CRAG on it.
## The corners are shared between the faces, so that the light rolls over it (and a rock is a third fewer corners to work out
## than when every face had its own); a big one is given twice the sides, as one stands before it.
## Gives back its rings of points from the foot up, the last one the top alone, for whatever lies on the rock.
static func _boulder(b: MB, x: float, y: float, z: float, rad: Vector3, col: Color, rng: RandomNumberGenerator, moss := 0.5, seg := 7) -> Array[PackedVector3Array]:
	var f := b.solid
	var spin := _r(rng, 0, TAU)
	var knots: Array[PackedVector3Array] = []
	for ring: Vector2 in [Vector2(0.92, 0.0), Vector2(1.04, 0.38), Vector2(0.74, 0.82)]:
		var l := PackedVector3Array()
		for s in seg:
			var a := spin + TAU * (s + _r(rng, -0.28, 0.28)) / seg
			var k := ring.x * _r(rng, 0.84, 1.12)
			l.append(Vector3(cos(a) * rad.x * k, rad.y * ring.y * _r(rng, 0.88, 1.1), sin(a) * rad.z * k))
		knots.append(l)
	var top := Vector3(_r(rng, -0.15, 0.15) * rad.x, rad.y, _r(rng, -0.15, 0.15) * rad.z)
	var tints := PackedFloat32Array()
	for k in 5 * seg:   # (as many as ever, so that whatever is made after a rock with the same dice stays where it was)
		tints.append(rng.randf())
	var big := maxf(rad.x, rad.z) > 0.2 and seg < 12
	if big:   # a further point between every two, out on the curve
		var swell := 1.0 + 0.7 * (1.0 / cos(PI / seg) - 1.0)
		for r in knots.size():
			var l := PackedVector3Array()
			for s in seg:
				var p := knots[r][s]
				var q := knots[r][(s + 1) % seg]
				l.append(p)
				l.append(Vector3((p.x + q.x) * 0.5 * swell, (p.y + q.y) * 0.5, (p.z + q.z) * 0.5 * swell))
			knots[r] = l
	var n := knots[0].size()
	var crown := PackedVector3Array()
	var belly := PackedVector3Array()
	for s in n:
		var p := knots[2][s]
		crown.append(Vector3(lerpf(top.x, p.x, 0.52), lerpf(top.y, p.y, 0.34), lerpf(top.z, p.z, 0.52)))
		var m := knots[1][s].lerp(p, 0.52)
		belly.append(Vector3(m.x * 1.07, m.y, m.z * 1.07))
	if big:
		knots.insert(2, belly)
	knots.append(crown)
	knots.append(PackedVector3Array([top]))
	# the faces, and at each corner the mean of those that meet there
	var flat := PackedVector3Array()
	for l in knots:
		flat.append_array(l)
	var tris := PackedInt32Array()
	for r in knots.size() - 2:
		for s in n:
			var t := (s + 1) % n
			tris.append_array([r * n + s, (r + 1) * n + s, r * n + t, r * n + t, (r + 1) * n + s, (r + 1) * n + t])
	var tip := flat.size() - 1
	for s in n:
		tris.append_array([tip - n + s, tip, tip - n + (s + 1) % n])
	var nor := PackedVector3Array()
	nor.resize(flat.size())
	var mid := Vector3(0, rad.y * 0.35, 0)
	for k in range(0, tris.size(), 3):
		var p := flat[tris[k]]
		var c := (flat[tris[k + 1]] - p).cross(flat[tris[k + 2]] - p)
		if c.dot(p - mid) < 0.0:
			c = -c
		for e in 3:
			nor[tris[k + e]] += c
	var mossc := _g("6f8f3f")
	var i0 := f.v.size()
	var at := Vector3(x, y, z)
	for k in flat.size():
		var p := flat[k]
		var up := nor[k].normalized()
		var c := col.lightened(0.05).lerp(col.darkened(0.2), 0.15 + 0.7 * tints[(k * 3) % tints.size()])
		c = c.lerp(mossc, smoothstep(0.5, 0.92, up.y + (tints[(k * 7 + 2) % tints.size()] - 0.5) * 0.3) * moss * 0.4)   # (a breath of it: the moss itself is the shader's, with an edge)
		var g := 0.62 + 0.38 * smoothstep(0.0, 0.6, p.y / rad.y)
		f.v.append(b.base * (p + at)); f.n.append((b.base.basis * up).normalized())
		f.c.append(Color(c.r * g, c.g * g, c.b * g, 1.0))
		f.uv.append(Vector2(p.x + x + p.z + z, p.y + y)); f.uv2.append(Vector2(MB.CRAG, moss))
	for k in range(0, tris.size(), 3):
		b._face(f, i0 + tris[k], i0 + tris[k + 1], i0 + tris[k + 2])
	for r in knots.size():
		for s in knots[r].size():
			knots[r][s] += at
	return knots

## Thin, double-sided plant surfaces. UVs in tile units keep the leaf shader's
## brushwork small on a tree but subtle on something as small as a petal.
static func _plant_vertex(b: MB, p: Vector3, n: Vector3, c: Color, flex: float, uv: Vector2, kind := Vector2(MB.LEAF, 0)) -> void:
	var f := b.leaf
	f.v.append(b.base * p)
	f.n.append((b.base.basis * n).normalized())
	f.c.append(Color(c.r, c.g, c.b, 1.0 - flex))
	f.uv.append(uv)
	f.uv2.append(kind)

## Arch out of a fixed root, with a slight twist and the most wind response at the tip.
static func blade(b: MB, root: Vector3, tip: Vector3, side: Vector3, low: Color, high: Color, flex: float) -> void:
	var delta := tip - root
	var dir := Vector3(delta.x, 0, delta.z)
	var bend := dir.length()
	var out := dir.normalized()
	var across := side.normalized()
	var h := delta.y
	var sway := flex * clampf(h * 2.8, 0.18, 1.0)
	var count := 1 if lean > 1 else 4
	var f := b.leaf
	for i in count:
		var t := float(i) / count
		var p := root + dir * (t * (0.22 + 0.78 * t)) + Vector3.UP * (h * t + bend * t * (1.0 - t))
		var w := side.rotated(Vector3.UP, t * 0.44) * (0.76 + 0.22 * sin(t * PI) - 0.76 * t * t)
		var col := low.lerp(high, t)
		var j := f.v.size()
		for s: float in [-1.0, 1.0]:
			var normal := Vector3.UP - out * (0.76 - t) + across * s * 0.32
			_plant_vertex(b, p + w * s, normal, col, sway * t * t, Vector2(s * w.length(), h * t))
		if i > 0:
			b._face(f, j - 2, j, j + 1)
			b._face(f, j - 2, j + 1, j - 1)
	var end := f.v.size()
	_plant_vertex(b, tip, Vector3.UP + out * 0.34, high, sway, Vector2(0, h))
	b._face(f, end - 2, end, end - 1)

## An oval rim around a sunken centre. The slight curl and overlap catch
## the light along the edge even when the flower is seen almost side-on.
static func petal(b: MB, p: Vector3, delta: Vector3, side: Vector3, normal: Vector3, inner: Color, outer: Color) -> void:
	var n := normal.normalized()
	if lean > 1:
		_leaf(b, p, p + delta, side, n, inner, outer, 0.63)
		return
	var f := b.leaf
	var j := f.v.size()
	var samples := 12 if delta.length() >= 0.055 else 8
	var w := side.length()
	var axis := side.normalized()
	var length := delta.length()
	_plant_vertex(b, p + delta * 0.56 - n * w * 0.25, n, inner.lerp(outer, 0.58), b.sway, Vector2(0, 0.56), Green.SOFT)
	for k in samples:
		var a := TAU * k / samples
		var t := 0.5 - 0.5 * cos(a)
		var u := sin(a) * (0.62 + 0.68 * t)
		var edge := p + delta * t + side * u + n * w * (0.23 * u * u + 0.15 * u)
		var nn := n - axis * (0.55 * u + 0.1) - delta.normalized() * (t - 0.5) * 0.55
		var col := inner.lerp(outer, smoothstep(0.0, 0.84, t)).lightened(0.045 * t)
		_plant_vertex(b, edge, nn, col, b.sway, Vector2(u, t), Green.SOFT)
	for k in samples:
		b._face(f, j, j + 1 + k, j + 1 + (k + 1) % samples)

## A shallow, round notched pad with a rippled rim.
static func lily_pad(b: MB, p: Vector3, n: Vector3, radius: float, rise: float, spin: float, c: Color) -> void:
	var u := n.cross(Vector3.FORWARD).normalized()
	var j := b.leaf.v.size()
	_plant_vertex(b, p, n, c.darkened(0.32), b.sway, Vector2.ZERO)
	for k in 17:
		var a := spin + 5.98 * k / 16.0
		var d := u.rotated(n, a)
		var h := rise * (1.0 + 0.22 * sin(a * 4.0))
		_plant_vertex(b, p + d * radius + n * h, n - d * 0.24, c.lightened(0.045), b.sway, Vector2(cos(a), sin(a)) * radius)
		if k > 0:
			b._face(b.leaf, j, j + k, j + k + 1)

static func bloom(b: MB, p: Vector3, n: Vector3, r: float, inner: Color, outer: Color, petals := 5, wide := 0.45, cup := 0.25) -> void:
	n = n.normalized()
	var u := n.cross(Vector3.RIGHT if absf(n.x) < 0.9 else Vector3.FORWARD).normalized()
	for k in petals:
		var d := u.rotated(n, TAU * k / petals)
		var reach := r * (1.0 + 0.07 * sin(k * 2.4 + p.x * 18.0))
		petal(b, p, d * reach + n * r * (cup + 0.075 * cos(k * 2.4)), n.cross(d) * r * wide, n, inner, outer)

static func _flower(b: MB, p: Vector3, n: Vector3, r: float, col: Color, heart := Color(0.95, 0.62, 0.08), petals := 5) -> void:
	if Bodies.enter(b):
		Bodies.flower(b.bodies, p, n, r, petals)
		_flower(b, p, n, r, col, heart, petals)
		Bodies.leave(b)
		return
	Green.blossom(b, p, n, r, col, heart, petals)
	if r >= 0.06 and lean == 1:   # the long stamen of a hibiscus
		n = n.normalized()
		b.tube(PackedVector3Array([p, p + (n * 0.75 + n.cross(Vector3.RIGHT) * 0.2) * r]), r * 0.07, heart, MB.LEAF, 4, r * 0.05)

## Two fine strips keep a stem visible from any camera direction.
static func stem(b: MB, root: Vector3, p: Vector3, width: float) -> void:
	var col := _g("769638")
	for axis: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		var j := b.leaf.v.size()
		for t: float in [0.0, 1.0]:
			for s: float in [-1.0, 1.0]:
				_plant_vertex(b, root.lerp(p, t) + axis * width * s, Vector3.UP, col, t * b.sway, Vector2(width * s, p.y * t))
		b._face(b.leaf, j, j + 2, j + 3)
		b._face(b.leaf, j, j + 3, j + 1)

# ---------- plants ----------

## Coconut palm: curved ringed trunk, a crown of arched feather fronds, a cluster of nuts.
static func coconut_palm(b: MB, rng: RandomNumberGenerator, h := 3.0) -> void:
	var dir := _r(rng, 0, TAU)
	var lean := _r(rng, 0.12, 0.3) * h
	var fw := Vector3(cos(dir), 0, sin(dir))
	var bark := _g("bda584")
	# A continuous trunk, flared at the foot. Keep one random variation per section
	# so the fronds and all the plants grown after this one keep their seeds.
	var profile := PackedVector2Array([Vector2(0.14, 0.0), Vector2(0.112, h * 0.045)])
	for i in 9:
		var t := float(i + 1) / 9.0
		profile.append(Vector2(lerpf(0.098, 0.059, t) + _r(rng, -0.004, 0.004), h * t))
	var from := b.mark()
	b.lathe(profile, 0, 0, 0, bark, MB.PALM, 6 if Props.lean > 1 else 12, Vector3.ZERO, 0.36, false)
	# Bend the stem and its normals together. Its leaf scars now run unbroken up the curve.
	var reach := b.base.basis * (fw * lean)
	var up := b.base.basis.inverse().transposed().y / h
	for k in range(from, b.solid.v.size()):
		var t := up.dot(b.solid.v[k] - b.base.origin)
		var normal := b.solid.n[k]
		b.solid.v[k] += reach * t * (2.0 - t)
		b.solid.n[k] = (normal - up * (2.0 * (1.0 - t) * normal.dot(reach))).normalized()
	var top := fw * lean + Vector3.UP * h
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
		b.sph(0.085, top.x + cos(a) * 0.12, top.y - 0.09 - 0.05 * (i % 2), top.z + sin(a) * 0.12, _g("93a23c") if i % 2 == 0 else _g("a9793c"), MB.PEEL if i % 2 == 0 else MB.HAIR, Vector3(1, 1.15, 1), 5, 4, 0.0, 0, 0.45)
	b.sway = 0.0

## Banana clump: two or three stems with big arching paddles, a hanging bunch and its purple flower.
static func banana(b: MB, rng: RandomNumberGenerator) -> void:
	var stems := 2 + rng.randi() % 2
	for s in stems:
		var a := TAU * s / stems + _r(rng, -0.4, 0.4)
		var o := Vector3(cos(a), 0, sin(a)) * (0.05 if s == 0 else 0.24)
		var h := _r(rng, 0.75, 0.95) * (1.0 if s == 0 else 0.68)
		b.lathe(PackedVector2Array([Vector2(0.085, 0), Vector2(0.06, h * 0.5), Vector2(0.035, h)]), o.x, 0, o.z, _g("a5b562"), MB.BARK, 5, Vector3.ZERO, 0.45)
		b.sway = 0.7
		var n := 6 if s == 0 else 4
		for i in n:
			var fa := TAU * i / n + _r(rng, -0.25, 0.25) + s
			b.frond(_r(rng, 0.72, 0.98) * (1.0 if s == 0 else 0.75), 0.34, _r(rng, 0.45, 0.8), o.x, h - 0.03, o.z, fa, _r(rng, 0.55, 1.05), _vary(_g("569638"), rng), _vary(_g("a8cc52"), rng), true, 0.35)
		b.sway = 0.0
		if s == 0:
			# hanging bunch: tiers of fingers on a curved stalk, flower bud at the end
			var p := o + Vector3(0.165, h - 0.14, 0.165)
			var bud := p - Vector3.UP * 0.265
			b.tube(PackedVector3Array([o + Vector3(0, h, 0), o + Vector3(0.16, h + 0.05, 0.16), p, bud]), 0.014, _g("8fa04a"), MB.COL, 3, 0.01, 0.2, false)
			for k in 3:
				var hand := p - Vector3.UP * (0.068 * k)
				var peel := _g("eac338").lerp(_g("9eb844"), k * 0.5)
				if lean > 1:
					b.cyl(0.08 - 0.009 * k, 0.04, 0.072, hand.x, hand.y, hand.z, peel, MB.PEEL, 5)
					continue
				for j in 6:
					var angle := TAU * (j + k * 0.5) / 6.0
					var out := Vector3(cos(angle), 0, sin(angle)) * (0.081 - 0.009 * k)
					b.tube(PackedVector3Array([hand, hand + out * 0.76 + Vector3.UP * 0.018, hand + out + Vector3.UP * 0.076]), 0.029, peel, MB.PEEL, 3, 0.014, 0.36)
			b.lathe(PackedVector2Array([Vector2(0.002, -0.1), Vector2(0.04, -0.035), Vector2(0.029, 0.0), Vector2(0.008, 0.017)]), bud.x, bud.y, bud.z, _g("b44567"), MB.PEEL, 4, Vector3.ZERO, 0.52)

## Rain tree: buttressed trunk forking into limbs under a broad umbrella crown, hung with lianas.
static func rain_tree(b: MB, rng: RandomNumberGenerator, h := 3.2, hue := 0.0) -> void:
	var bark := _g("957b5e")
	var fork := h * 0.42
	b.lathe(PackedVector2Array([Vector2(0.24, 0), Vector2(0.14, h * 0.08), Vector2(0.11, fork)]), 0, -0.04, 0, bark, MB.BARK, 6, Vector3.ZERO, 0.45)
	var turn := _r(rng, 0, TAU)
	for i in 3:
		var a := turn + TAU * i / 3.0
		b.extrude(PackedVector2Array([Vector2(0.05, 0), Vector2(0.36, 0), Vector2(0.08, 0.42)]), 0.05, 0, -0.03, 0, bark, MB.BARK, Vector3(0, -a, 0), 0.4)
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
			b.tube(PackedVector3Array([Vector3(0, fork - 0.06, 0), Vector3(c.x * 0.45, fork + 0.16, c.z * 0.45), c]), 0.06, bark, MB.BARK, 4, 0.03, 0.4, false)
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
	b.lathe(PackedVector2Array([Vector2(0.2, 0), Vector2(0.13, 0.4), Vector2(0.075, h * 0.86)]), 0, -0.04, 0, bark, MB.BARK, 6, Vector3.ZERO, 0.3)
	var turn := _r(rng, 0, TAU)
	for i in 4:
		b.extrude(PackedVector2Array([Vector2(0.05, 0), Vector2(0.44, 0), Vector2(0.07, 0.85)]), 0.045, 0, -0.03, 0, bark.darkened(0.12), MB.BARK, Vector3(0, -(turn + TAU * i / 4.0), 0), 0.4)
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
			b.tube(PackedVector3Array([Vector3(0, c.y - 0.35, 0), c]), 0.035, bark, MB.BARK, 3, 0.02, 0.4, false)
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
			b.cyl(lerpf(0.026, 0.012, k / 4.0), lerpf(0.032, 0.017, k / 4.0), d.length(), prev.x, prev.y, prev.z, culm, MB.BAMBOO, 3, Quaternion(Vector3.UP, d.normalized()).get_euler(), 0.4)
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

## Low leafy shrub; with a flower colour it stands in bloom.
static func bush(b: MB, rng: RandomNumberGenerator, flower := Color(-1, 0, 0)) -> void:
	if Bodies.enter(b):
		var dice := Bodies.twin(rng)
		Bodies.bush(b.bodies, rng, flower.r >= 0.0)
		bush(b, dice, flower)
		Bodies.leave(b)
		return
	b.sway = 0.3
	var hh := _r(rng, 0.24, 0.31)
	var pal := [_tone(Color.from_hsv(hh + 0.04, 0.66, 0.3)), _tone(Color.from_hsv(hh, 0.6, 0.56)), _tone(Color.from_hsv(hh - 0.04, 0.54, 0.8))]
	var turn := _r(rng, 0, TAU)
	var seats: Array = []
	for i in 2:
		var a := turn + PI * i
		var cr := 0.24 if i == 0 else 0.18
		var on := _mass(b, Vector3(cos(a) * 0.1, cr * 0.62, sin(a) * 0.1), Vector3(cr, cr * 0.86, cr), 30 if i == 0 else 20, 0.15, pal, 0.0, 0.42, rng, 6)
		seats.append_array(on.slice(0, 5 if i == 0 else 4))
	if flower.r >= 0.0:
		var own := Green._own(rng)
		for k in seats.size():
			Green.posy(b, seats[k][0], seats[k][1], 0.045, 0.034, 3 + own.randi() % 4, flower, own)
	b.sway = 0.0

## Bird's-nest / tree fern rosette of feathered fronds.
static func fern(b: MB, rng: RandomNumberGenerator) -> void:
	if Bodies.enter(b):
		var dice := Bodies.twin(rng)
		Bodies.fern(b.bodies, rng)
		fern(b, dice)
		Bodies.leave(b)
		return
	b.sway = 0.6
	for i in 7:
		_feather(b, Vector3(0, 0.02, 0), TAU * i / 7.0 + _r(rng, -0.2, 0.2), _r(rng, 0.38, 0.58), _r(rng, 0.8, 1.2), _r(rng, 0.9, 1.15), 0.15, 5, _vary(_g("3f7c2c"), rng), _vary(_g("92bd48"), rng), 0.15, false)
	var own := Green._own(rng)
	for i in 5:   # the young ones in the heart, still rolled upright
		_feather(b, Vector3(0, 0.03, 0), TAU * i / 5.0 + own.randf_range(-0.3, 0.3), own.randf_range(0.24, 0.32), 1.5, 0.8, 0.09, 5, _g("6f9c3c"), _g("b4d264"), 0.1, false)
	b.sway = 0.0

## Faceted boulder with a mossy crown.
static func rock(b: MB, rng: RandomNumberGenerator, s := 0.3) -> void:
	var g := _tone(Color.from_hsv(_r(rng, 0.07, 0.11), 0.16, _r(rng, 0.58, 0.68)))
	_boulder(b, 0, -s * 0.2, 0, Vector3(s * _r(rng, 0.9, 1.3), s * _r(rng, 0.95, 1.2), s * _r(rng, 0.9, 1.2)), g, rng, 0.55)

## A soft cushion of grass, with a few smaller ones leaning against it.
static func grass_tuft(b: MB, rng: RandomNumberGenerator) -> void:
	if Bodies.enter(b):
		var dice := Bodies.twin(rng)
		Bodies.tuft(b.bodies, rng)
		grass_tuft(b, dice)
		Bodies.leave(b)
		return
	b.sway = 0.8
	var own := Green._own(rng)
	Green.cushion(b, Vector3.ZERO, 0.1, _r(rng, 0.16, 0.21), 58, 0.0078, _g("4c7430"), _g("a6ca5e"), own, 0.95)
	var turn := _r(rng, 0, TAU)
	for i in 3:
		var a := turn + TAU * i / 3.0 + _r(rng, -0.4, 0.4)
		Green.cushion(b, Vector3(cos(a), 0, sin(a)) * _r(rng, 0.12, 0.17), 0.075, _r(rng, 0.08, 0.13), 27, 0.0072, _g("4c7430"), _g("98c056"), own, 1.15)
	b.sway = 0.0

## Meadow flowers: a full little clump of them over a cushion of leaves.
static func wildflower(b: MB, rng: RandomNumberGenerator, col := Color(-1, 0, 0)) -> void:
	if Bodies.enter(b):
		var dice := Bodies.twin(rng)
		Bodies.wildflower(b.bodies, rng)
		wildflower(b, dice, col)
		Bodies.leave(b)
		return
	var c := col if col.r >= 0.0 else _g("f6e9d2")
	b.sway = 0.45
	var own := Green._own(rng)
	Green.cushion(b, Vector3.ZERO, 0.13, 0.13, 48, 0.0085, _g("4c7430"), _g("98c056"), own, 1.05)
	var n: int = [6, 11, 12, 17][Green._lod() + 1]
	var turn := _r(rng, 0, TAU)
	for i in n:
		var s := sqrt((i + 0.4) / n)
		var a := turn + i * 2.39996 + own.randf_range(-0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		var p := d * 0.15 * s + Vector3.UP * (0.175 - 0.085 * s * s + own.randf_range(-0.02, 0.025))
		if lean == 1:
			stem(b, d * 0.05 * s, p, 0.0022)
		Green.blossom(b, p, (Vector3.UP + d * s * 0.6).normalized(), own.randf_range(0.023, 0.033) * [1.4, 1.2, 1.15, 1.0][Green._lod() + 1], Green.tinted(c, own), _g("f2b838"))
	b.sway = 0.0

## Reeds and cattails for the river bank.
static func reeds(b: MB, rng: RandomNumberGenerator) -> void:
	b.sway = 0.75
	var top := Bodies.enter(b)
	var own := Green._own(Bodies.twin(rng) if top else rng)
	if top:
		Bodies.reeds(b.bodies, rng)
	Green.cushion(b, Vector3.ZERO, 0.15, 0.68, 40, 0.0095, _g("4f7a30"), _g("b4cc62"), own, 0.32)
	Green.cushion(b, Vector3.ZERO, 0.17, 0.22, 26, 0.009, _g("4f7a30"), _g("a3c258"), own, 0.7)
	if top:
		Bodies.leave(b)
	b.sway = 0.4
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		var x := cos(a) * 0.08
		var z := sin(a) * 0.08
		var h := _r(rng, 0.45, 0.62)
		b.cyl(0.006, 0.008, h, x, 0, z, _g("9aa850"), MB.COL, 3)
		b.cyl(0.02, 0.022, 0.12, x, h - 0.03, z, _g("7a4f2c"), MB.FUR, 5)
	b.sway = 0.0

## Floating lily pads with a pink lotus; origin at the water surface.
static func lotus(b: MB, rng: RandomNumberGenerator) -> void:
	for i in 5:
		var a := TAU * i / 5.0 + _r(rng, -0.4, 0.4)
		var c := Vector3(cos(a) * _r(rng, 0.16, 0.34), 0.012 + i * 0.002, sin(a) * _r(rng, 0.16, 0.34))
		var r := _r(rng, 0.09, 0.15)
		var cc := _vary(_g("6da344"), rng, 0.14)
		var notch := _r(rng, 0, TAU)
		lily_pad(b, c, Vector3.UP, r, 0.008, notch, cc)
	for f in 2:
		var o := Vector3(0.02, 0.02, 0.0) if f == 0 else Vector3(-0.2, 0.01, 0.16)
		var s := 0.11 if f == 0 else 0.07
		for ring in 2:
			for k in 6:
				var a := TAU * (k + 0.5 * ring) / 6.0
				var d := Vector3(cos(a), 0.75 + ring * 1.2, sin(a)).normalized()
				petal(b, o, d * s, Vector3(-sin(a), 0, cos(a)) * s * 0.3, Vector3(-cos(a) * d.y, Vector2(d.x, d.z).length(), -sin(a) * d.y), _g("fbe3e6"), _g("ee86ac"))
		b.sph(s * 0.22, o.x, o.y + s * 0.35, o.z, _g("f2c84a"), MB.PEEL, Vector3.ONE, 5, 3)

## Nipah palm: great fronds rising straight out of the river mud, with a brown fruit head.
static func nipah(b: MB, rng: RandomNumberGenerator) -> void:
	b.sway = 0.7
	for i in 8:
		var a := TAU * i / 8.0 + _r(rng, -0.25, 0.25)
		_feather(b, Vector3(cos(a), 0, sin(a)) * 0.06, PI * 0.5 - a, _r(rng, 0.95, 1.35), _r(rng, 1.3, 1.9), _r(rng, 0.9, 1.2), 0.3, 9, _vary(_g("4a7d30"), rng), _vary(_g("a3bf4e"), rng), 0.25)
	b.sway = 0.0
	var from := b.mark()
	b.sph(0.1, 0.12, 0.22, 0.1, _g("7c4a28"), MB.SCALE, Vector3.ONE, 6, 4, 0.3, 3, 0.45)
	Coat.flat(b, from, 1.3)   # the knobbed head of nuts

## Mangrove: a bushy crown propped on arching stilt roots.
static func mangrove(b: MB, rng: RandomNumberGenerator) -> void:
	var bark := _g("8a6a50")
	b.tube(PackedVector3Array([Vector3(0, 0.38, 0), Vector3(0.05, 0.75, 0.02), Vector3(0, 1.15, 0)]), 0.06, bark, MB.BARK, 5, 0.035, 0.4, false)
	for i in 7:
		var a := TAU * i / 7.0 + _r(rng, -0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a)) * _r(rng, 0.32, 0.5)
		b.tube(PackedVector3Array([Vector3(0, _r(rng, 0.42, 0.62), 0), d * 0.62 + Vector3(0, 0.36, 0), d + Vector3(0, -0.25, 0)]), 0.026, bark, MB.BARK, 4, 0.018, 0.4, false)
	var pal := [_g("264a26"), _g("4f7f35"), _g("93b04c")]
	b.sway = 0.35
	for i in 5:
		var a := TAU * i / 4.0 + _r(rng, -0.3, 0.3)
		var rr := 0.36 if i < 4 else 0.0
		var c := Vector3(cos(a) * rr, 1.12 if i < 4 else 1.42, sin(a) * rr)
		if Bodies.on:
			_mass(b, c, Vector3(0.36, 0.28, 0.36), 22, 0.24, pal, 0.85, 1.7, rng, 6)
		else:
			Crowns.mass(b, c, Vector3(0.33, 0.24, 0.33), 15, 0.19, pal, 0.85, 1.7, rng, [Crowns.BROAD, Crowns.SMALL])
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
	var from := b.mark()
	b.sph(0.075, 0.13, 0.2, 0.13, _g("e08a34"), MB.SCALE, Vector3(1, 1.2, 1), 6, 4, 0.25, 4, 0.4)
	Coat.flat(b, from, 1.6)

## Rafflesia, the giant forest flower: five speckled red lobes round a deep bowl.
static func rafflesia(b: MB, rng: RandomNumberGenerator) -> void:
	var red := _g("9c5248")
	for k in 5:
		var a := TAU * k / 5.0
		var d := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-d.z, 0, d.x)
		b.sph(0.125, d.x * 0.17, 0.045, d.z * 0.17, _vary(red, rng, 0.06), MB.LEATHER, Vector3(1.1, 0.4, 1.1), 6, 3, 0.12, k, 0.4)
		for q in 3:   # pale warts
			var p := d * (0.13 + 0.05 * q) + s * (0.05 * ((q % 2) * 2 - 1)) + Vector3(0, 0.099 - 0.006 * q, 0)
			_leaf(b, p - d * 0.018, p + d * 0.018, s * 0.016, Vector3.UP, _g("f3cdb0"), _g("f3cdb0"), 0.5)
	b.lathe(PackedVector2Array([Vector2(0.12, 0.03), Vector2(0.13, 0.12), Vector2(0.075, 0.135), Vector2(0.05, 0.07)]), 0, 0, 0, _g("a5341f"), MB.LEATHER, 9)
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
	b.tube(PackedVector3Array([Vector3(-0.5, 0.09, 0), Vector3(0, 0.11, 0.03), Vector3(0.5, 0.08, -0.02)]), 0.115, _g("77583c"), MB.BARK, 7, 0.09, 0.5)
	b.tube(PackedVector3Array([Vector3(0.15, 0.15, 0.03), Vector3(0.24, 0.34, 0.1)]), 0.035, _g("77583c"), MB.BARK, 5, 0.022, 0.4)
	for i in 14:   # moss
		var x := _r(rng, -0.46, 0.4)
		var z := _r(rng, -0.06, 0.06)
		_leaf(b, Vector3(x - 0.06, 0.213, z), Vector3(x + 0.08, 0.205, z + _r(rng, -0.04, 0.04)), Vector3(0, 0, 0.05), Vector3.UP, _g("6f9440"), _g("9ab850"), 0.5)
	for i in 6:
		var x := -0.42 + i * 0.13
		var h := _r(rng, 0.05, 0.1)
		var z := _r(rng, 0.06, 0.12)
		b.cyl(0.011, 0.014, h + 0.05, x, 0.13, z, _g("f0e3c8"), MB.COL, 4)
		b.lathe(PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.038, 0.028), Vector2(0.004, 0.042)]), x, 0.17 + h, z, _g("d8713a") if i % 2 == 0 else _g("ecc07a"), MB.PEEL, 6)

## Bleached driftwood branch.
static func driftwood(b: MB, rng: RandomNumberGenerator) -> void:
	var c := _g("d3c3a8")
	b.tube(PackedVector3Array([Vector3(-0.45, 0.03, 0.05), Vector3(-0.1, 0.07, 0), Vector3(0.2, 0.06, 0.06), Vector3(0.5, 0.16, -0.02)]), 0.055, c, MB.WOOD, 5, 0.018, 0.45)
	b.tube(PackedVector3Array([Vector3(-0.05, 0.07, 0), Vector3(0.12, 0.2, -0.14), Vector3(0.2, 0.32, -0.16)]), 0.028, c, MB.WOOD, 4, 0.01, 0.4)
	b.tube(PackedVector3Array([Vector3(0.2, 0.06, 0.06), Vector3(0.34, 0.1, 0.22)]), 0.022, c, MB.WOOD, 4, 0.008, 0.4)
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
		var from := b.mark()
		b.cyl(0.0, 0.028, 0.07, p.x, 0.02, p.z, [_g("fbeee0"), _g("f3c4b4"), _g("e6d0a0")][k], MB.CLAY, 5, Vector3(1.35, a, 0))
		b.pattern(from, 2.4)   # wound like a turned thing
	b.sph(0.065, 0.2, 0.04, -0.14, _g("8a6238"), MB.HAIR, Vector3(1, 0.95, 1.15), 6, 4)

## Branching coral with a fan, for the clear shallows.
static func coral(b: MB, rng: RandomNumberGenerator) -> void:
	var c: Color = [_g("f07a6a"), _g("f2a24a"), _g("d878b8")][rng.randi() % 3]
	for i in 6:
		var a := TAU * i / 6.0 + _r(rng, -0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		var from := b.mark()
		b.tube(PackedVector3Array([Vector3.ZERO, d * 0.09 + Vector3(0, 0.12, 0), d * 0.13 + Vector3(0, _r(rng, 0.2, 0.3), 0)]), 0.03, _vary(c, rng), MB.PEEL, 4, 0.018, 0.4)
		b.pattern(from, 1.6)   # (the pores of the coral)
	_boulder(b, 0.2, -0.05, 0.08, Vector3(0.12, 0.13, 0.12), _g("c9b48c"), rng, 0.0, 5)

## Old boundary stone wrapped in yellow cloth, with offerings: a jungle keramat.
static func shrine_stone(b: MB, rng: RandomNumberGenerator) -> void:
	var st := _g("a39d8e")
	b.box(0.62, 0.07, 0.56, 0, -0.01, 0, st.darkened(0.2), MB.STONE)
	b.box(0.46, 0.06, 0.4, 0, 0.06, 0, st, MB.STONE)
	b.extrude(PackedVector2Array([Vector2(-0.13, 0), Vector2(0.13, 0), Vector2(0.15, 0.36), Vector2(0.08, 0.5), Vector2(0, 0.56), Vector2(-0.08, 0.5), Vector2(-0.15, 0.36)]), 0.12, 0, 0.12, -0.04, st.lightened(0.05), MB.PLASTER)
	b.box(0.295, 0.09, 0.14, 0, 0.27, -0.04, _g("f0c030"), MB.COTTON)
	b.box(0.07, 0.17, 0.012, 0.08, 0.14, 0.045, _g("f0c030"), MB.COTTON)
	for s: float in [-0.16, 0.16]:
		b.lathe(PackedVector2Array([Vector2(0.03, 0), Vector2(0.045, 0.025), Vector2(0.04, 0.035)]), s, 0.12, 0.13, _g("b0643c"), MB.CLAY, 6)
		b.flame(s, 0.148, 0.13, 0.024, 0.08)
	b.sway = 0.1
	for k in 3:
		_flower(b, Vector3(-0.06 + 0.06 * k, 0.135, 0.12), Vector3(0.2, 1, 0.3).normalized(), 0.035, _g("fff4e8"))
	b.sway = 0.0
	_boulder(b, -0.36, -0.04, 0.2, Vector3(0.12, 0.13, 0.1), st, rng, 0.8, 5)

# ---------- landmarks and plants of the other settling places ----------

## One flat-shaded triangle facing away from `inside`.
static func _facet(b: MB, p0: Vector3, p1: Vector3, p2: Vector3, col: Color, inside: Vector3) -> void:
	var f := b.solid
	var n := (p1 - p0).cross(p2 - p0).normalized()
	if n.dot((p0 + p1 + p2) / 3.0 - inside) < 0.0:
		n = -n
	var i0 := f.v.size()
	for p: Vector3 in [p0, p1, p2]:
		f.v.append(b.base * p); f.n.append((b.base.basis * n).normalized())
		f.c.append(Color(col.r, col.g, col.b, 1.0))
		f.uv.append(Vector2(p.x + p.z, p.y)); f.uv2.append(Vector2(MB.CRAG, 0.7))
	b._face(f, i0, i0 + 1, i0 + 2)

## Light forest tree for thick jungle: a trunk under four leaf masses (about 340 triangles).
static func canopy(b: MB, rng: RandomNumberGenerator, h := 2.8, hue := 0.0) -> void:
	var bark := _g("93795c")
	b.lathe(PackedVector2Array([Vector2(0.17, 0), Vector2(0.09, h * 0.2), Vector2(0.07, h * 0.7)]), 0, -0.04, 0, bark, MB.BARK, 5, Vector3.ZERO, 0.45)
	var hh := 0.28 + hue
	var pal := [_tone(Color.from_hsv(hh + 0.04, 0.72, 0.2)), _tone(Color.from_hsv(hh, 0.64, 0.47)), _tone(Color.from_hsv(hh - 0.04, 0.58, 0.68))]
	var turn := _r(rng, 0, TAU)
	b.sway = 0.45
	for i in 4:
		var a := turn + TAU * i / 3.0
		var rr := h * _r(rng, 0.2, 0.26) if i < 3 else 0.0
		var cr := h * (_r(rng, 0.2, 0.25) if i < 3 else 0.25)
		_mass(b, Vector3(cos(a) * rr, h * (_r(rng, 0.64, 0.76) if i < 3 else 0.86), sin(a) * rr), Vector3(cr * 1.1, cr * 0.8, cr * 1.1), 28 if i < 3 else 36, h * 0.125, pal, h * 0.5, h * 1.05, rng, 5)
	b.sway = 0.0

## Nepenthes rajah, the great pitcher plant of Kinabalu: a rosette of straps round squat red pitchers with lids.
static func pitcher(b: MB, rng: RandomNumberGenerator) -> void:
	b.sway = 0.35
	for i in 9:
		var a := TAU * i / 9.0 + _r(rng, -0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		var m := d * 0.2 + Vector3.UP * _r(rng, 0.14, 0.24)
		_leaf(b, Vector3(0, 0.03, 0), m, Vector3(-d.z, 0, d.x) * 0.05, Vector3.UP, _g("568a34"), _g("93bb48"), 0.6)
		_leaf(b, m - d * 0.03, m + d * 0.2 - Vector3.UP * 0.05, Vector3(-d.z, 0, d.x) * 0.055, (Vector3.UP + d * 0.4).normalized(), _g("93bb48"), _g("c4cf5a"), 0.3)
	b.sway = 0.0
	for i in 3:
		var a := TAU * i / 3.0 + _r(rng, -0.3, 0.3)
		var x := cos(a) * 0.27
		var z := sin(a) * 0.27
		var s := _r(rng, 0.85, 1.25)
		var c := _vary(_g("b23a2c"), rng, 0.12)
		b.lathe(PackedVector2Array([Vector2(0.035, 0), Vector2(0.085, 0.07), Vector2(0.075, 0.15), Vector2(0.095, 0.2), Vector2(0.05, 0.19), Vector2(0.04, 0.12)]), x, 0.0, z, c, MB.GLAZE, 7, Vector3(0.12, 0, 0), 0.45)
		_leaf(b, Vector3(x - 0.03, 0.2, z - 0.09), Vector3(x + 0.02, 0.33 * s, z + 0.05), Vector3(0.075, 0, 0), Vector3(0.2, 1, 0.4).normalized(), _g("8c2f24"), _g("e08a4a"), 0.55)

## Young rice standing on a terrace.
static func paddy_tuft(b: MB, rng: RandomNumberGenerator) -> void:
	b.sway = 0.7
	for i in 6:
		var a := TAU * i / 6.0 + _r(rng, -0.4, 0.4)
		var d := Vector3(cos(a), 0, sin(a))
		blade(b, d * 0.02, d * _r(rng, 0.06, 0.12) + Vector3.UP * _r(rng, 0.17, 0.25), Vector3(-d.z, 0, d.x) * 0.02, _g("5f9a34"), _vary(_g("cfd65a"), rng, 0.1), b.sway)
	b.sway = 0.0

## The summits of Kinabalu, west to east: x, z, height, half width, half depth, sharpness (below 1 = horn, above 1 = dome).
const PEAKS := [
	[4.6, 1.8, 8.6, 1.5, 1.3, 1.2],     # western shoulder
	[6.4, 2.1, 10.9, 1.5, 1.4, 0.85],   # South Peak, the leaning horn
	[8.2, 1.5, 11.3, 1.25, 1.2, 1.9],   # St John's Peak
	[10.2, 1.3, 12.6, 1.7, 1.4, 1.25],  # Low's Peak
	[11.9, 1.5, 11.3, 0.72, 0.9, 1.5],  # Ugly Sister
	[12.95, 1.5, 12.2, 0.42, 0.7, 1.7], # the two Donkey Ears
	[13.7, 1.6, 11.7, 0.36, 0.62, 1.7],
	[15.8, 1.6, 10.9, 1.1, 1.1, 1.1],   # eastern plateau across the gully
	[16.9, 1.6, 10.0, 0.62, 0.9, 1.5],
	[17.9, 1.7, 9.1, 0.95, 1.0, 1.0],
]
static func granite_h(x: float, z: float) -> float:
	var wob := 0.32 * sin(x * 2.1) + 0.2 * sin(x * 5.3)
	# a tilted slab, buttressed below
	var h := 8.9 * smoothstep(4.95 + wob * 0.6, 1.2 + wob * 0.3, z) * smoothstep(1.6, 5.2, x) * smoothstep(21.6, 16.4, x)
	h += 0.45 * absf(sin(x * 1.7 + z * 0.4)) * smoothstep(4.6, 3.0, z) * smoothstep(1.4, 2.6, z)
	h -= 2.2 * smoothstep(0.55, 0.1, absf(x - 14.6 - (z - 1.5) * 0.3)) * smoothstep(5.0, 3.0, z)   # Low's Gully
	for p: Array in PEAKS:
		var d := Vector2((x - p[0]) / p[3], (z - p[1]) / p[4]).length()
		if d < 1.35:
			h = maxf(h, p[2] - (p[2] - 7.4) * pow(d, p[5]))
	return h - 1.1 * smoothstep(0.55, 0.12, absf(x - 6.35 - z * 0.31)) * smoothstep(1.2, 1.9, z)   # gully of the cascade

## Gunung Kinabalu above the tree line: bare grey granite, streaked by rain, under its saw-tooth skyline.
## back: its steep faces once more, seen from the other side (Terrain.backs).
static func granite(b: MB, rng: RandomNumberGenerator, back: MB = null) -> void:
	var st := 0.21
	var nx := int(20.4 / st)
	var nz := 24
	var pts: Array[Vector3] = []
	var streak := PackedFloat32Array()
	for a in nx + 1:
		streak.append(rng.randf())
	for c in nz + 1:
		for a in nx + 1:
			var x := 1.4 + a * st + (_r(rng, -0.07, 0.07) if a > 0 and a < nx else 0.0)
			var z := 0.12 + c * st + (_r(rng, -0.07, 0.07) if c > 0 else 0.0)
			pts.append(Vector3(x, granite_h(x, z) * (0.0 if c == 0 else 1.0) + _r(rng, -0.05, 0.05), z))
	var lite := _g("d8d0c2")
	var mid := _g("aca59b")
	var dark := _g("6f6b68")
	var rust := _g("a98f74")
	var moss := _g("5b7440")
	for c in nz:
		for a in nx:
			var q := [pts[c * (nx + 1) + a], pts[c * (nx + 1) + a + 1], pts[(c + 1) * (nx + 1) + a + 1], pts[(c + 1) * (nx + 1) + a]]
			if maxf(maxf(q[0].y, q[1].y), maxf(q[2].y, q[3].y)) < 0.8:
				continue
			for t: Array in ([[0, 1, 2], [0, 2, 3]] if (a + c) % 2 == 0 else [[0, 1, 3], [1, 2, 3]]):
				var p0: Vector3 = q[t[0]]
				var p1: Vector3 = q[t[1]]
				var p2: Vector3 = q[t[2]]
				var n := (p1 - p0).cross(p2 - p0).normalized()
				var up := absf(n.y)
				var m := (p0 + p1 + p2) / 3.0
				var col := mid.lerp(lite, smoothstep(0.25, 0.75, up) * 0.8 + rng.randf() * 0.25)
				col = col.lerp(dark, smoothstep(0.55, 0.15, up) * (0.25 + 0.65 * smoothstep(0.45, 0.8, streak[a])))   # water stains run down the walls
				col = col.lerp(rust, smoothstep(0.7, 0.95, streak[(a * 7) % nx]) * 0.35)
				col = col.lerp(moss, smoothstep(6.0, 3.6, m.y + rng.randf() * 1.6) * smoothstep(0.1, 0.4, up) * 0.85)
				_facet(b, p0, p1, p2, col, m - Vector3(0, 5.0, 0.8))
				if back != null and up < 0.6:
					_facet(back, p0, p1, p2, col, m + Vector3(0, 5.0, 0.8))
	if back != null:   # and a ridge where the two halves meet
		for a in nx:
			var p := pts[nx + 1 + a]
			var q := pts[nx + 2 + a]
			if maxf(p.y, q.y) > 0.8:
				_facet(back, p, q, Vector3(q.x, q.y + 0.1, 0), mid, p - Vector3(0, 5.0, 0))
				_facet(back, p, Vector3(q.x, q.y + 0.1, 0), Vector3(p.x, p.y + 0.1, 0), mid, p - Vector3(0, 5.0, 0))

## Limestone stack of Langkawi: fluted grey walls, a wave-cut notch at the waterline, forest on its crown.
static func karst(b: MB, rng: RandomNumberGenerator, r := 0.8, h := 3.0, notch := true) -> void:
	var seg := 15
	var prof := [[0.0, 0.8], [0.05, 0.76], [0.1, 1.04], [0.22, 1.02], [0.38, 1.03], [0.54, 0.92], [0.7, 0.88], [0.83, 0.72], [0.93, 0.48]] if notch else [[0.0, 1.15], [0.1, 1.1], [0.24, 1.02], [0.4, 1.0], [0.56, 0.9], [0.71, 0.84], [0.84, 0.68], [0.94, 0.44]]
	var flute := PackedFloat32Array()
	var tone := PackedFloat32Array()
	var spin := _r(rng, 0, TAU)
	for s in seg:
		flute.append((1.15 if s % 3 == 0 else (0.82 if s % 3 == 1 else 0.98)) * _r(rng, 0.88, 1.12))
		tone.append(rng.randf())
	var lean := Vector3(_r(rng, -0.12, 0.12), 0, _r(rng, -0.12, 0.12)) * h
	var pts: Array[Vector3] = []
	for e: Array in prof:
		for s in seg:
			var a := spin + TAU * s / seg
			var k: float = r * float(e[1]) * lerpf(flute[s], 1.0, float(e[0]) * 0.35) * _r(rng, 0.9, 1.08)
			pts.append(Vector3(cos(a) * k, h * float(e[0]) * _r(rng, 0.96, 1.04), sin(a) * k) + lean * float(e[0]))
			if e[0] > 0.12:
				pts[-1].y += h * _r(rng, -0.05, 0.05)   # broken ledges
	var top := Vector3(0, h, 0) + lean
	var pale := _g("d9d2c2")
	var grey := _g("a39e94")
	var dark := _g("5f5d58")
	var rust := _g("c08a5a")
	var moss := _g("6d8746")
	for ri in prof.size():
		for s in seg:
			var s1 := (s + 1) % seg
			var y := float(prof[ri][0])
			var col := grey.lerp(pale, tone[s] * 0.7 + rng.randf() * 0.3)
			col = col.lerp(dark, 0.6 * smoothstep(0.6, 0.85, tone[(s * 3) % seg]) + (0.75 if notch and ri <= 1 else 0.0) * 0.7)
			col = col.lerp(rust, 0.4 * smoothstep(0.7, 0.9, tone[(s * 5 + 2) % seg]))
			if ri == prof.size() - 1:
				_facet(b, pts[ri * seg + s], pts[ri * seg + s1], top, _g("6f8a48"), top * 0.5)
				continue
			var mid := lean * y + Vector3(0, h * (y + 0.05), 0)
			var p0 := pts[ri * seg + s]
			var p1 := pts[ri * seg + s1]
			var p2 := pts[(ri + 1) * seg + s1]
			var p3 := pts[(ri + 1) * seg + s]
			if ri >= 4 and rng.randf() < 0.3:
				col = col.lerp(moss, 0.45)
			_facet(b, p0, p1, p2, col, mid)
			_facet(b, p0, p2, p3, col.darkened(_r(rng, 0.0, 0.16)), mid)
	# trees and scrub on the crown and in the clefts
	var pal := [_g("2c4c26"), _g("52803a"), _g("9db552")]
	b.sway = 0.25
	var cr := clampf(r * 0.42, 0.17, 0.46)
	var crowns := 4 if r < 0.6 else 9
	for i in crowns:
		var a := spin + i * 2.4
		var rr := r * (0.0 if i == 0 else (0.38 if i < 5 else 0.66))
		var k := _r(rng, 0.75, 1.15)
		_mass(b, top + Vector3(cos(a) * rr, -h * (0.0 if i == 0 else (0.05 if i < 5 else 0.14)) + cr * 0.3, sin(a) * rr), Vector3(cr, cr * 0.85, cr) * k, 17, 0.17 + cr * 0.16, pal, top.y - h * 0.16, top.y + cr * 1.2, rng, 5)
	for i in (4 if r < 0.6 else 8):   # bushes rooted in the ledges
		var s := (i * 4 + int(i > 3)) % seg
		var p := pts[(3 + i % (prof.size() - 5)) * seg + s]
		_mass(b, p * Vector3(0.96, 1, 0.96), Vector3(cr, cr * 0.8, cr) * _r(rng, 0.5, 0.8), 11, 0.17 + cr * 0.1, pal, p.y - 0.25, p.y + 0.35, rng, 5)
	for i in seg:   # creepers over the lip
		var p := pts[(prof.size() - 2) * seg + i]
		_leaf(b, p, p + Vector3(p.x * 0.1, -h * _r(rng, 0.12, 0.28), p.z * 0.1), Vector3(-p.z, 0, p.x).normalized() * 0.05, Vector3(p.x, 0.4, p.z).normalized(), _g("7da044"), _g("4f7a32"), 0.3)
	b.sway = 0.0

## Tualang, tallest tree of the Malayan rainforest: silver bole on plank buttresses, a high domed crown, wild honeycombs.
static func tualang(b: MB, rng: RandomNumberGenerator, h := 8.0) -> void:
	var bark := _g("d3c8b2")
	var tr := b.mark()
	b.lathe(PackedVector2Array([Vector2(0.5, 0), Vector2(0.34, h * 0.07), Vector2(0.27, h * 0.2), Vector2(0.2, h * 0.55), Vector2(0.13, h * 0.8)]), 0, -0.05, 0, bark, MB.BARK, 10, Vector3.ZERO, 0.32)
	var turn := _r(rng, 0, TAU)
	b.pattern(tr, 0.6)   # so great a tree has a broad, smooth bark
	for i in 7:
		var a := turn + TAU * i / 7.0
		var k := _r(rng, 0.85, 1.15)
		b.extrude(PackedVector2Array([Vector2(0.1, 0), Vector2(0.95 * k, 0), Vector2(0.5 * k, 0.42), Vector2(0.2, 1.55 * k)]), 0.075, 0, -0.04, 0, bark.darkened(_r(rng, 0.06, 0.2)), MB.BARK, Vector3(0, -a, 0), 0.45)
	var pal := [_g("2b5226"), _g("5c9138"), _g("b3c95a")]
	for i in 9:
		var a := turn + i * 2.39996
		var top := i == 8
		var rr := 0.0 if top else _r(rng, 0.11, 0.16) * h * (0.6 if i % 3 == 0 else 1.0)
		var c := Vector3(cos(a) * rr, h * (0.99 if top else lerpf(0.82, 0.95, float(i % 3) / 2.0)), sin(a) * rr)
		b.sway = 0.0
		if not top:
			var root := Vector3(0, h * (0.62 + 0.03 * (i % 4)), 0)
			b.tube(PackedVector3Array([root, root.lerp(c, 0.55) + Vector3(0, -0.12, 0), c]), 0.075, bark, MB.BARK, 5, 0.035, 0.35, false)
			if i % 2 == 0:   # half-moon combs of the giant honeybee under the limbs
				var q := root.lerp(c, 0.55) + Vector3(0, -0.18, 0)
				b.sph(0.13, q.x, q.y - 0.07, q.z, _g("6b4a22"), MB.LEATHER, Vector3(1.0, 1.0, 0.35), 7, 4, 0.0, 0, 0.35)
				b.sph(0.06, q.x, q.y - 0.12, q.z + 0.03, _g("e0a83c"), MB.LEATHER, Vector3(1.0, 1.0, 0.5), 5, 3)
		b.sway = 0.4
		var cr := _r(rng, 0.072, 0.09) * h * (1.15 if top else 1.0)
		Crowns.mass(b, c, Vector3(cr * 1.12, cr * 0.6, cr * 1.12), 26, 0.3, pal, h * 0.76, h * 1.06, rng)
	b.sway = 0.0

## Rope walkway through the canopy from p0 to p1: sagging plank deck, hand ropes and a net of hangers.
static func rope_walk(b: MB, p0: Vector3, p1: Vector3, sag := 0.6) -> void:
	var flat := Vector3(p1.x - p0.x, 0, p1.z - p0.z)
	var ln := flat.length()
	var side := Vector3(-flat.z, 0, flat.x).normalized() * 0.23
	var ry := atan2(-flat.z, flat.x)
	var rope := _g("cdb488")
	var at := func(t: float) -> Vector3:
		return p0.lerp(p1, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
	var n := int(ln / 0.2)
	for k in n:
		var t := (k + 0.5) / n
		var p: Vector3 = at.call(t)
		var q: Vector3 = at.call(t + 0.01)
		var from := b.mark()
		b.box(0.15, 0.03, 0.4, p.x, p.y, p.z, _g("a97f50").darkened(0.22 * absf(sin(k * 7.3))), MB.WOOD, Vector3(0, ry, atan2(q.y - p.y, ln * 0.01)), 0.35)
		b.pattern(from, 1.0, true)   # the grain runs along the plank, across the walk
	var m := int(ln / 0.62)
	for s: float in [-1.0, 1.0]:
		var low := PackedVector3Array()
		var hand := PackedVector3Array()
		for k in m + 1:
			var p: Vector3 = at.call(float(k) / m)
			low.append(p + side * s)
			hand.append(p + side * s * 1.25 + Vector3(0, 0.4, 0))
		b.tube(low, 0.02, rope, MB.ROPE, 4, -1.0, 0.3, false)
		b.tube(hand, 0.024, rope.lightened(0.1), MB.ROPE, 4, -1.0, 0.3, false)
		for k in m:
			b.tube(PackedVector3Array([low[k], hand[k + 1]]), 0.01, rope, MB.ROPE, 3, -1.0, 0.2, false)
			b.tube(PackedVector3Array([hand[k], low[k + 1]]), 0.01, rope, MB.ROPE, 3, -1.0, 0.2, false)

## Look-out platform round a great trunk, reached by a long ladder; with a roof it is a hunter's hide.
static func tree_platform(b: MB, y: float, roofed: bool) -> void:
	var wood := _g("a97f50")
	var dark := _g("6e4f34")
	for k in 9:
		b.box(1.5, 0.05, 0.15, 0, y - 0.05, -0.68 + k * 0.17, wood.darkened(0.2 * (k % 3) / 2.0), MB.WOOD, Vector3.ZERO, 0.3)
	for s: float in [-0.66, 0.66]:
		b.box(0.08, 0.08, 1.5, s, y - 0.13, 0, dark, MB.WOOD)
		b.tube(PackedVector3Array([Vector3(s, y - 0.1, s), Vector3(s * 0.2, y - 0.9, s * 0.2)]), 0.035, dark, MB.WOOD, 4, -1.0, 0.3, false)
		b.tube(PackedVector3Array([Vector3(s, y - 0.1, -s), Vector3(s * 0.2, y - 0.9, -s * 0.2)]), 0.035, dark, MB.WOOD, 4, -1.0, 0.3, false)
		for q: float in [-0.66, 0.66]:
			b.cyl(0.028, 0.034, 1.0 if roofed else 0.42, s, y, q, dark, MB.WOOD, 5)
	b.box(1.36, 0.035, 0.035, 0, y + 0.32, 0.66, wood, MB.WOOD)
	b.box(0.035, 0.035, 1.36, 0.66, y + 0.32, 0, wood, MB.WOOD)
	if roofed:
		b.roof(1.9, 0.55, 1.8, 0, y + 0.98, 0, MB.C("a08a5a"), false, 0.4, 0.12, 0.05, 0.05)
		b.box(0.12, 0.16, 0.12, 0.58, y + 0.72, 0.58, MB.C("ffbe5c"), MB.GLOW, Vector3.ZERO, 0.0)
	# ladder down the sunny side of the trunk
	for s: float in [-0.12, 0.12]:
		b.tube(PackedVector3Array([Vector3(0.62 + s, 0.0, 0.62 - s), Vector3(0.4 + s, y, 0.4 - s)]), 0.018, wood, MB.BAMBOO, 4, -1.0, 0.3, false)
	for k in int(y / 0.24):
		var t := (k + 0.5) * 0.24 / y
		b.box(0.32, 0.025, 0.03, lerpf(0.62, 0.4, t), y * t, lerpf(0.62, 0.4, t), wood.lightened(0.1), MB.WOOD, Vector3(0, PI * 0.25, 0))

## Tin ore breaking the surface: dark boulders cut by silvery veins, a few glinting crystals, scree (2x2 tiles, origin in the middle).
static func ore_outcrop(b: MB, rng: RandomNumberGenerator) -> void:
	var dark := _g("5d5a62")
	var silver := _g("a9b3bf")
	var quartz := _g("a8a59c")
	var rocks: Array = []
	for e: Array in [[-0.32, -0.3, 0.42, 0.52], [0.34, -0.22, 0.36, 0.4], [-0.02, 0.3, 0.33, 0.3], [-0.56, 0.28, 0.2, 0.2]]:
		rocks.append(_boulder(b, e[0], -0.06, e[1], Vector3(e[2], e[3], e[2] * 0.9), dark.darkened(rng.randf() * 0.12), rng, 0.0, 6))
	# veins: seams of pale quartz that run over the rocks from the foot to the crown, the tin sitting in them in small crystals
	for e: Array in [[0, 0.08, 1.0, 0.05], [0, 0.36, 0.8, 0.036], [1, 0.02, 1.0, 0.045], [1, 0.7, 0.7, 0.03], [2, 0.16, 1.0, 0.042]]:
		_vein(b, rocks[e[0]], e[1], e[2], e[3], quartz, silver)
	for k in 8:   # loose crystals about the foot
		var a := k * 2.4
		var rr := 0.42 + 0.05 * (k % 3)
		var h := _r(rng, 0.14, 0.25) * 0.5
		b.cyl(0.0, 0.03, h, cos(a) * rr, 0.0, sin(a) * rr + 0.05, silver.lerp(_g("8d98a6"), rng.randf()), MB.GOLD, 5, Vector3(sin(a) * 0.7, 0, -cos(a) * 0.7), 0.25)
	for k in 7:   # scree
		var a := k * 0.9 + 0.3
		var s := _r(rng, 0.05, 0.09)
		var from := b.mark()
		b.sph(s * 0.62, cos(a) * 0.78, s * 0.22, sin(a) * 0.74, dark.lightened(_r(rng, 0.0, 0.25)) if k % 3 else quartz, MB.CRAG, Vector3(1.2, 0.62, 0.9), 6, 4, 0.22, k + 3)
		if k % 3:
			Coat.of(b, from, MB.CRAG)

## A seam in a rock (the rings _boulder gave back): a thin uneven band that hugs it, from the foot up to the share `up` of
## its height, starting `side` of the way round; here and there a little crystal stands out of it.
static func _vein(b: MB, rings: Array, side: float, up: float, wide: float, col: Color, ore: Color) -> void:
	var n: int = rings[0].size()
	var last := rings.size() - 1
	var mid := Vector3.ZERO
	for p: Vector3 in rings[1]:
		mid += p / n
	var on := func(v: float, turn: float) -> Vector3:   # the place on the rock at ring v, `turn` of the way round
		var r := clampi(int(v), 0, last - 1)
		var u := fposmod(turn, 1.0) * n
		var s := int(u) % n
		var lo: Vector3 = rings[r][s].lerp(rings[r][(s + 1) % n], u - floorf(u))
		var hi: Vector3 = rings[last][0] if r == last - 1 else rings[r + 1][s].lerp(rings[r + 1][(s + 1) % n], u - floorf(u))
		return lo.lerp(hi, v - r)
	var f := b.solid
	var steps := 9
	var i0 := f.v.size()
	var spine := PackedVector3Array()
	for k in steps + 1:
		var v := last * up * 0.96 * k / steps
		var turn := side + 0.045 * sin(k * 1.7 + side * 9.0) + 0.02 * k / steps
		spine.append(on.call(v, turn))
	for k in steps + 1:
		var way := (spine[mini(k + 1, steps)] - spine[maxi(k - 1, 0)]).normalized()
		var out := (spine[k] - mid).normalized()
		out = (out - way * out.dot(way)).normalized()
		var across := way.cross(out)
		var w := wide * (0.55 + 0.45 * absf(sin(k * 2.3 + side * 20.0))) * (0.25 if k == steps else 1.0)
		for j in 3:   # edge, ridge, edge: the edges go into the rock
			var o := out * (0.012 if j == 1 else -0.014) + across * w * (j - 1)
			f.v.append(b.base * (spine[k] + o))
			f.n.append((b.base.basis * (out + across * (j - 1) * 0.6)).normalized())
			var c := col.darkened(0.12 * absf(sin(k * 3.1 + j)))
			f.c.append(Color(c.r, c.g, c.b, 1.0))
			f.uv.append(Vector2(w * j, spine[k].y)); f.uv2.append(Vector2(MB.CRAG, 0.0))
	for k in steps:
		for j in 2:
			var a := i0 + k * 3 + j
			b._face(f, a, a + 3, a + 4)
			b._face(f, a, a + 4, a + 1)
	for k in range(1, steps, 2):
		var p := spine[k] + (spine[k] - mid).normalized() * 0.01
		b.sph(0.014 + 0.007 * (k % 3), p.x, p.y, p.z, ore, MB.GOLD, Vector3(1.0, 1.25, 1.0), 5, 3, 0.2, k)

## What is left of a felled jungle tile: two stumps with pale cut faces, a log, chips.
static func stumps(b: MB, rng: RandomNumberGenerator) -> void:
	var bark := _g("7d6246")
	var cut := _g("e6c48c")
	for e: Array in [[-0.12, -0.14, 0.13, 0.2], [0.25, 0.17, 0.08, 0.13]]:
		b.lathe(PackedVector2Array([Vector2(e[2] * 1.45, 0), Vector2(e[2], e[3] * 0.5), Vector2(e[2] * 0.96, e[3])]), e[0], 0, e[1], bark, MB.BARK, 7, Vector3.ZERO, 0.35)
		b.lathe(PackedVector2Array([Vector2(e[2] * 0.84, 0), Vector2(e[2] * 0.8, 0.012)]), e[0], e[3], e[1], cut, MB.BARK, 7, Vector3.ZERO, 0.22, false)   # (the rings of its years on the cut)
	b.tube(PackedVector3Array([Vector3(-0.36, 0.05, 0.28), Vector3(0.1, 0.05, 0.36)]), 0.05, bark.lightened(0.05), MB.BARK, 5, 0.042, 0.35)
	for k in 6:
		b.box(0.05, 0.012, 0.03, _r(rng, -0.4, 0.4), 0.0, _r(rng, -0.4, 0.4), cut.darkened(_r(rng, 0.0, 0.2)), MB.WOOD, Vector3(0, k, 0))

## Razor-edged limestone pinnacles in the spirit of Gunung Mulu: a crowd of grey blades standing out of the forest.
## The tallest gather in the middle of `area`; ground(x, z) gives the height they stand on.
static func pinnacles(b: MB, rng: RandomNumberGenerator, area: Rect2, count: int, ground: Callable) -> void:
	var pale := _g("cdc7b9")
	var grey := _g("9c988f")
	var dark := _g("605f60")
	for k in count:
		var u := (k + rng.randf()) / count
		var x := area.position.x + area.size.x * u
		var z := area.position.y + area.size.y * fposmod(k * 0.618, 1.0)
		var mid := 1.0 - pow(absf(u - 0.46) * 2.0, 1.6)
		var h := lerpf(1.7, 6.4, mid * _r(rng, 0.55, 1.0)) * lerpf(1.0, 0.6, (z - area.position.y) / area.size.y)
		var y0: float = ground.call(x, z) - 0.3
		var seg := 5
		var r := _r(rng, 0.38, 0.62) * (0.75 + h * 0.08)
		var turn := _r(rng, 0, TAU)
		var flat := _r(rng, 0.5, 0.8)
		var tip := Vector3(x + _r(rng, -0.12, 0.12), y0 + h, z + _r(rng, -0.12, 0.12))
		var rings: Array = []
		for e: Vector2 in [Vector2(0.0, 1.25), Vector2(0.42, 0.98), Vector2(0.74, 0.58)]:
			var ring: Array[Vector3] = []
			var c := Vector3(x, y0, z).lerp(tip, e.x)
			for s in seg:
				var a := turn + TAU * s / seg
				var q := Vector2(cos(a), sin(a) * flat).rotated(turn) * r * e.y * _r(rng, 0.85, 1.15)
				ring.append(c + Vector3(q.x, h * _r(rng, -0.03, 0.03), q.y))
			rings.append(ring)
		var core := Vector3(x, y0 + h * 0.4, z)
		var tone := rng.randf()
		for s in seg:
			var s1 := (s + 1) % seg
			var col := grey.lerp(pale, clampf(tone * 0.6 + rng.randf() * 0.5, 0.0, 1.0)).lerp(dark, 0.55 if rng.randf() < 0.28 else 0.0)
			for ri in 2:
				_facet(b, rings[ri][s], rings[ri][s1], rings[ri + 1][s1], col.darkened(0.12 * (1 - ri)), core)
				_facet(b, rings[ri][s], rings[ri + 1][s1], rings[ri + 1][s], col, core)
			_facet(b, rings[2][s], rings[2][s1], tip, col.lightened(0.12), core)

## Kenyalang, the rhinoceros hornbill, perched: black body, white tail with a black band, great orange casque.
static func hornbill_perched(b: MB) -> void:
	var black := _g("302f39")
	var white := _g("f4efe2")
	var gold := _g("f5ad30")
	var from := b.mark()
	b.sph(0.11, 0, 0.15, 0, black, MB.FEATHER, Vector3(0.85, 1.29, 1.0), 8, 5)
	b.sph(0.08, 0, 0.085, 0.038, white, MB.FEATHER, Vector3(0.85, 0.95, 1.0), 6, 4)
	Coat.lay(b, from, 1.3, Vector3.UP)
	# The dark band follows the splay of the five cream tail feathers.
	for k in 5:
		var t := (k - 2) * 0.5
		var root := Vector3(t * 0.025, 0.12, -0.06)
		var tip := Vector3(t * 0.055, -0.25 + 0.025 * t * t, -0.19 + 0.015 * t * t)
		var a := root.lerp(tip, 0.53)
		var z := root.lerp(tip, 0.76)
		b.tube(PackedVector3Array([root, a]), 0.018, white, MB.FEATHER, 4, 0.022, 0.2, false)
		b.tube(PackedVector3Array([a, z]), 0.022, black, MB.FEATHER, 4, 0.022, 0.2, false)
		b.tube(PackedVector3Array([z, tip]), 0.022, white, MB.FEATHER, 4, 0.015)
	for side: float in [-1.0, 1.0]:
		from = b.mark()
		b.sph(0.074, side * 0.073, 0.17, -0.03, _g("41404c"), MB.FEATHER, Vector3(0.45, 1.24, 0.98), 7, 5)
		for k in 3:
			var start := Vector3(side * 0.085, 0.17, 0.008 - 0.036 * k)
			var end := Vector3(side * 0.062, 0.028 - 0.033 * k, -0.078 - 0.03 * k)
			b.tube(PackedVector3Array([start, end]), 0.023, black, MB.FEATHER, 4, 0.008)
		Coat.lay(b, from, 1.4, Vector3(0, 1, 0.6).normalized())
	from = b.mark()
	b.sph(0.08, 0, 0.31, 0.05, black, MB.FEATHER, Vector3(0.94, 1.12, 1.04), 8, 5)
	Coat.lay(b, from, 1.8)
	from = b.mark()
	b.tube(PackedVector3Array([Vector3(0, 0.33, 0.1), Vector3(0, 0.33, 0.21), Vector3(0, 0.31, 0.27), Vector3(0, 0.26, 0.32)]), 0.045, gold, MB.CLAY, 7, 0.006)
	b.tube(PackedVector3Array([Vector3(0, 0.38, 0.08), Vector3(0, 0.39, 0.17), Vector3(0, 0.42, 0.21), Vector3(0, 0.46, 0.23)]), 0.036, _g("ee6a22"), MB.CLAY, 7, 0.013)
	b.pattern(from, 0.7)
	for side: float in [-1.0, 1.0]:
		b.sph(0.018, side * 0.063, 0.34, 0.088, gold, MB.COL, Vector3.ONE, 6, 4)
		b.sph(0.012, side * 0.071, 0.34, 0.092, _g("18141a"), MB.COL, Vector3.ONE, 6, 4)
		b.sph(0.004, side * 0.08, 0.345, 0.096, white, MB.COL, Vector3.ONE, 4, 3)

## A standing oil lamp (pelita) on a post.
static func pelita(b: MB, x: float, z: float, h := 0.7) -> void:
	b.cyl(0.018, 0.026, h, x, 0, z, MB.C("5a4632"), MB.WOOD, 5)
	b.box(0.07, 0.045, 0.07, x, 0, z, MB.C("a89f90"), MB.STONE)
	b.box(0.15, 0.018, 0.15, x, h, z, MB.C("6b4a30"), MB.WOOD)
	b.box(0.095, 0.11, 0.095, x, h + 0.018, z, MB.C("ffc060"), MB.GLOW, Vector3.ZERO, 0.0)
	for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
		b.box(0.014, 0.11, 0.014, x + c.x * 0.049, h + 0.018, z + c.y * 0.049, MB.C("4a3222"), MB.WOOD)
	b.hip(0.21, 0.09, 0.21, x, h + 0.125, z, MB.C("7a5234"), 0.0, false, MB.WOOD)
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
	# Use the same built-up hull as the jetty boats. Keep the load low and off the thwarts.
	Models._w_boat(b, col, MB.C("dfab63"), 1.06)
	Models._w_oar(b, Vector3(-0.09, 0.121, 0.41), Vector3(0.085, 0.121, -0.31))
	for k in 3:
		b.torus(0.058 - k * 0.011, 0.006, -0.055, 0.069 + k * 0.004, -0.135, MB.C("dab580"), MB.PANDAN, 12, 4)
	basket(b, 0.023, 0.061, 0.153)

## Slatted crate with corner battens.
static func crate(b: MB, x: float, y: float, z: float, s := 0.2, col := Color(0.62, 0.47, 0.3)) -> void:
	b.box(s * 0.94, s * 0.96, s * 0.94, x, y, z, col, MB.WOOD)
	for k in 2:
		b.box(s, s * 0.12, s, x, y + s * 0.86 * k, z, col.darkened(0.25), MB.WOOD)
	for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
		b.box(s * 0.12, s * 0.8, s * 0.12, x + c.x * s * 0.45, y + s * 0.1, z + c.y * s * 0.45, col.darkened(0.25), MB.WOOD)

## Plump tied sack.
static func sack(b: MB, x: float, y: float, z: float, col := Color(0.78, 0.7, 0.52)) -> void:
	# A flat foot, slumped shoulders and the gathered fabric above the cord.
	var i := b.solid.v.size()
	var fine := b.mark()
	b.lathe(PackedVector2Array([Vector2(0.068, 0), Vector2(0.092, 0.017), Vector2(0.101, 0.06), Vector2(0.091, 0.102), Vector2(0.047, 0.133), Vector2(0.019, 0.144), Vector2(0.036, 0.174)]), x, y, z, col, MB.SACK, 14, Vector3.ZERO, 0.25, false)
	var origin := b.base * Vector3(x, y, z)
	var inv := b.base.basis.inverse()
	for k in range(i, b.solid.v.size()):
		var v := inv * (b.solid.v[k] - origin)
		var fold := cos(atan2(v.x, v.z) * 5.0) * smoothstep(0.07, 0.17, v.y)
		v.x = v.x * (1.0 + 0.16 * fold) + v.y * 0.085
		v.z *= 0.82 + 0.14 * fold
		v.y += 0.006 * fold
		b.solid.v[k] = origin + b.base.basis * v
		b.solid.c[k] = b.solid.c[k].darkened(0.22 * maxf(0.0, -fold))
	b.torus(0.021, 0.005, x + 0.012, y + 0.145, z, MB.C("784426"), MB.ROPE, 10, 4)
	b.pattern(fine, 3.0)

## Bellied cask with hoops.
static func barrel(b: MB, x: float, y: float, z: float) -> void:
	b.lathe(PackedVector2Array([Vector2(0.067, 0), Vector2(0.08, 0.046), Vector2(0.085, 0.1), Vector2(0.08, 0.154), Vector2(0.067, 0.2), Vector2(0.059, 0.2), Vector2(0.059, 0.191)]), x, y, z, MB.C("996b42"), MB.WOOD, 12, Vector3.ZERO, 0.25, false)
	for k in 2:
		b.cyl(0.084 if k == 0 else 0.081, 0.081 if k == 0 else 0.084, 0.014, x, y + 0.036 + 0.114 * k, z, MB.C("493e36"), MB.ROPE, 12)
	b.cyl(0.011, 0.011, 0.004, x + 0.028, y + 0.191, z, MB.C("5a3824"), MB.WOOD, 7)

## Woven basket with a rolled rim, optionally heaped with something.
static func basket(b: MB, x: float, y: float, z: float, fill := Color(-1, 0, 0)) -> void:
	# Turn back down inside the mouth so an empty basket has a visible hollow.
	var fine := b.mark()
	b.lathe(PackedVector2Array([Vector2(0.055, 0), Vector2(0.07, 0.025), Vector2(0.085, 0.098), Vector2(0.076, 0.098), Vector2(0.06, 0.028)]), x, y, z, MB.C("c8a468"), MB.WEAVE, 12, Vector3.ZERO, 0.25, false)
	b.pattern(fine, 4.2)
	var binding := b.mark()
	b.torus(0.082, 0.009, x, y + 0.099, z, MB.C("9c6938"), MB.ROPE, 12, 4)
	b.pattern(binding, 2.6)
	if fill.r < 0.0:
		return
	# A lower layer in shadow and a loose crown, all in one surface.
	b.cyl(0.076, 0.072, 0.014, x, y + 0.075, z, fill.darkened(0.33), MB.EARTH, 10)
	var fine2 := b.mark()
	for k in 7:
		var a := k * TAU / 6.0
		var r := 0.049 if k < 6 else 0.0
		var c := fill.lerp(Color(1, 0.77, 0.32), 0.09 * (k % 3))
		b.sph(0.026, x + cos(a) * r, y + (0.107 if k < 6 else 0.123), z + sin(a) * r, c, MB.PEEL, Vector3(1, 0.94, 1), 6, 4, 0.045, k)
	b.pattern(fine2, 2.0)

## Small earthen water jar.
static func jar(b: MB, x: float, y: float, z: float, col := Color(0.45, 0.3, 0.22)) -> void:
	# Inset mouth, rolled lip and a darker glaze at the foot.
	var sides := 12
	b.lathe(PackedVector2Array([Vector2(0.044, 0), Vector2(0.05, 0.012), Vector2(0.074, 0.04), Vector2(0.086, 0.08), Vector2(0.084, 0.112), Vector2(0.071, 0.139), Vector2(0.041, 0.161), Vector2(0.037, 0.179), Vector2(0.047, 0.189), Vector2(0.046, 0.197), Vector2(0.034, 0.197), Vector2(0.032, 0.17)]), x, y, z, col, MB.GLAZE, sides, Vector3.ZERO, 0.38, false)
	# The final ring and cap are down inside the lip.
	for k in range(b.solid.c.size() - (2 * sides + 3), b.solid.c.size()):
		b.solid.c[k] = col.darkened(0.82)

## Swallow-tailed banner on a gilt-tipped pole.
static func banner(b: MB, x: float, z: float, h: float, col: Color) -> void:
	b.cyl(0.012, 0.018, h, x, 0, z, MB.C("6b4a30"), MB.WOOD, 5)
	b.box(0.016, 0.016, 0.27, x, h * 0.965, z + 0.12, MB.C("6b4a30"), MB.WOOD)
	# One two-sided folded cloth. The wind shader reads the weight from
	# vertex alpha, so the top stays sewn to the crossbar as the tips flutter.
	var fabric := b.solid
	for side: float in [1.0, -1.0]:
		for row in 5:
			var v := row / 4.0
			for j in 7:
				var u := j / 6.0
				var phase := u * TAU * 1.5 + v * 1.3
				var drop := 0.45 - 0.107 * (1.0 - absf(u * 2.0 - 1.0))
				var p := Vector3(x + 0.016 * sin(phase) * v, h * (0.96 - v * drop), z + 0.02 + 0.22 * u)
				var normal := Vector3(1, 0, -0.68 * cos(phase) * v).normalized() * side
				var tint := col.lightened(0.2) if row == 4 or j == 0 or j == 6 else col
				var i := fabric.v.size()
				fabric.v.append(b.base * p)
				fabric.n.append((b.base.basis * normal).normalized())
				fabric.c.append(Color(tint, 1.0 - 0.62 * v * v))
				fabric.uv.append(Vector2(u * 0.22, v * h * 0.45))
				fabric.uv2.append(Vector2(MB.SONGKET, 0))
				if j > 0 and row > 0:
					b._face(fabric, i - 8, i - 7, i)
					b._face(fabric, i - 8, i, i - 1)
	b.sph(0.027, x, h + 0.025, z, MB.C("e8c050"), MB.GOLD, Vector3(1, 1.5, 1), 5, 3)

# ---------- yard and shop pieces ----------

## Big glazed water jar (tempayan) with a coconut-shell dipper on its lid.
static func tempayan(b: MB, x: float, y: float, z: float, col := Color(0.5, 0.29, 0.18), mat := MB.GLAZE) -> void:
	b.lathe(PackedVector2Array([Vector2(0.062, 0), Vector2(0.069, 0.012), Vector2(0.1, 0.046), Vector2(0.118, 0.1), Vector2(0.119, 0.143), Vector2(0.108, 0.177), Vector2(0.074, 0.209), Vector2(0.07, 0.226), Vector2(0.085, 0.236), Vector2(0.084, 0.245)]), x, y, z, col, mat, 14, Vector3.ZERO, 0.4, false)
	b.torus(0.109, 0.004, x, y + 0.172, z, col.lightened(0.24), mat, 16, 4)
	b.cyl(0.079, 0.083, 0.012, x, y + 0.245, z, MB.C("b8874f"), MB.WOOD, 14)
	b.lathe(PackedVector2Array([Vector2(0.013, 0), Vector2(0.033, 0.013), Vector2(0.036, 0.029), Vector2(0.03, 0.029), Vector2(0.019, 0.01)]), x - 0.017, y + 0.257, z, MB.C("603b25"), MB.WOOD, 9, Vector3.ZERO, 0.25, false)
	b.tube(PackedVector3Array([Vector3(x + 0.013, y + 0.277, z), Vector3(x + 0.115, y + 0.262, z + 0.035)]), 0.006, MB.C("c09055"), MB.WOOD, 6, 0.009)

## Washing line between two forked poles, hung with sarongs and batik.
static func clothesline(b: MB, x0: float, z0: float, x1: float, z1: float, pick := 0) -> void:
	var v := Vector2(x1 - x0, z1 - z0)
	var ln := v.length()
	var ry := -atan2(v.y, v.x)
	var pal := [MB.C("c23a34"), MB.C("2f7fa0"), MB.C("eab13c"), MB.C("7a3f86"), MB.C("3c8f5e")]
	b.cyl(0.012, 0.016, 0.44, x0, 0, z0, MB.C("7a5c3c"), MB.WOOD, 4)
	b.cyl(0.012, 0.016, 0.44, x1, 0, z1, MB.C("7a5c3c"), MB.WOOD, 4)
	b.box(ln, 0.01, 0.01, (x0 + x1) * 0.5, 0.415, (z0 + z1) * 0.5, MB.C("d8c49a"), MB.ROPE, Vector3(0, ry, 0))
	b.sway = 0.5
	for k in 3:
		var t := 0.172 + 0.328 * k   # (from the one pole to the other)
		var hh: float = [0.24, 0.19, 0.26][k]
		b.box(ln * 0.305, hh, 0.012, x0 + v.x * t, 0.424 - hh, z0 + v.y * t, pal[(k + pick) % pal.size()], [MB.CHECK, MB.STRIPE, MB.COTTON][k], Vector3(0, ry, 0), 0.1)
	b.sway = 0.0

## Split firewood with staggered, freshly cut ends visible from either side.
static func firewood(b: MB, x: float, y: float, z: float, ry := 0.0) -> void:
	var along := Vector3(sin(ry), 0, cos(ry))
	var across := Vector3(along.z, 0, -along.x)
	for r in 3:
		for k in 4 - r:
			var tint := (k + r) % 3
			var center := Vector3(x, y + 0.04 + r * 0.068, z) + across * ((k - (3 - r) * 0.5) * 0.085)
			center += along * (0.012 * (tint - 1))
			var bark := MB.C("79523a").lightened(0.055 * tint)
			Models._w_log(b, center - along * 0.12, center + along * 0.12, 0.04, bark, MB.C("d9a566").darkened(0.08 * tint), true)

## Bell-shaped bamboo coop (serkap) with a chick beside it.
static func serkap(b: MB, x: float, y: float, z: float) -> void:
	var fine := b.mark()
	b.lathe(PackedVector2Array([Vector2(0.15, 0), Vector2(0.14, 0.09), Vector2(0.09, 0.16), Vector2(0.03, 0.19), Vector2(0.036, 0.22)]), x, y, z, MB.C("cda562"), MB.WEAVE, 9)
	b.pattern(fine, 1.8)
	var fine2 := b.mark()
	b.sph(0.032, x + 0.05, y + 0.032, z + 0.21, MB.C("ffd95a"), MB.FEATHER, Vector3(1.1, 1, 1), 5, 3)
	b.sph(0.02, x + 0.065, y + 0.07, z + 0.225, MB.C("ffd95a"), MB.FEATHER, Vector3.ONE, 4, 3)
	b.pattern(fine2, 2.2, false, true)

## Hollowed-log rice mortar (lesung) with its pestle.
static func lesung(b: MB, x: float, y: float, z: float) -> void:
	b.lathe(PackedVector2Array([Vector2(0.09, 0), Vector2(0.06, 0.06), Vector2(0.1, 0.17), Vector2(0.07, 0.17), Vector2(0.05, 0.13)]), x, y, z, MB.C("8a6040"), MB.WOOD, 8)
	b.cyl(0.066, 0.066, 0.004, x, y + 0.145, z, MB.C("f4ecd2"), MB.EARTH, 7)
	b.cyl(0.024, 0.02, 0.36, x + 0.02, y + 0.12, z, MB.C("c79a62"), MB.WOOD, 5, Vector3(0.2, 0, -0.22))

## Slanting bamboo rack with fish drying in the sun.
static func drying_rack(b: MB, x: float, z: float, ry := 0.0) -> void:
	var old := b.base
	b.base = old * Transform3D(Basis(Vector3.UP, ry), Vector3(x, 0, z))
	for s: float in [-1.0, 1.0]:
		b.box(0.02, 0.32, 0.02, s * 0.2, 0, -0.1, MB.C("9a7b4c"), MB.WOOD)
		b.box(0.02, 0.18, 0.02, s * 0.2, 0, 0.12, MB.C("9a7b4c"), MB.WOOD)
	var fine := b.mark()
	b.box(0.46, 0.012, 0.29, 0, 0.235, 0.01, MB.C("d9bd82"), MB.WEAVE, Vector3(0.56, 0, 0))
	b.pattern(fine, 1.6)
	b.base = b.base * Transform3D(Basis(Vector3.RIGHT, 0.56), Vector3(0, 0.25, 0.015))   # on the slope of the rack
	for k in 5:
		Models._w_fish(b, -0.17 + k * 0.085, 0.0, -0.085 + 0.012 * (k % 2), 0.16, MB.C("e4ddcf") if k % 2 == 0 else MB.C("d49a6a"), true, 0.8)
	b.base = old

## Standing sheaf of ripe rice tied at the waist.
static func sheaf(b: MB, x: float, y: float, z: float) -> void:
	b.lathe(PackedVector2Array([Vector2(0.075, 0), Vector2(0.034, 0.13), Vector2(0.085, 0.24), Vector2(0.05, 0.28)]), x, y, z, MB.C("e8bd55"), MB.THATCH, 7)
	b.cyl(0.042, 0.042, 0.024, x, y + 0.12, z, MB.C("a0522d"), MB.ROPE, 6)

## Two-wheeled handcart loaded with rice sacks.
static func cart(b: MB, x: float, z: float, ry := 0.0) -> void:
	var old := b.base
	b.base = old * Transform3D(Basis(Vector3.UP, ry), Vector3(x, 0, z))
	b.box(0.26, 0.03, 0.4, 0, 0.13, 0, MB.C("a87848"), MB.WOOD)
	for s: float in [-1.0, 1.0]:
		b.torus(0.1, 0.014, s * 0.155, 0.11, 0, MB.C("5a3c26"), MB.WOOD, 9, 3, Vector3(0, 0, PI * 0.5))
		b.box(0.016, 0.018, 0.19, s * 0.155, 0.1, 0, MB.C("7a5234"), MB.WOOD)
		b.box(0.016, 0.19, 0.018, s * 0.155, 0.015, 0, MB.C("7a5234"), MB.WOOD)
		b.box(0.02, 0.02, 0.3, s * 0.11, 0.14, 0.33, MB.C("7a5234"), MB.WOOD)
	var fine := b.mark()
	b.sph(0.1, 0, 0.21, -0.08, MB.C("dcc592"), MB.SACK, Vector3(1, 0.7, 0.75), 6, 4)
	b.sph(0.1, 0, 0.21, 0.08, MB.C("c9ae78"), MB.SACK, Vector3(1, 0.7, 0.75), 6, 4)
	b.pattern(fine, 3.0)
	b.base = old

## Open sack with a cone of ground spice.
static func spice(b: MB, x: float, y: float, z: float, col: Color) -> void:
	var sides := 14
	var fine := b.mark()
	b.lathe(PackedVector2Array([Vector2(0.061, 0), Vector2(0.079, 0.023), Vector2(0.084, 0.06), Vector2(0.074, 0.106), Vector2(0.086, 0.117), Vector2(0.084, 0.126), Vector2(0.076, 0.126)]), x, y, z, MB.C("d4ae72"), MB.SACK, sides, Vector3.ZERO, 0.25, false)
	b.pattern(fine, 3.0)
	# Dark folded hem around the open sack.
	for k in range(b.solid.c.size() - (3 * sides + 4), b.solid.c.size()):
		b.solid.c[k] = MB.C("9f693d")
	# A hand-scooped mound, sloping towards a slightly off-centre peak.
	var i := b.solid.v.size()
	b.lathe(PackedVector2Array([Vector2(0.078, 0), Vector2(0.057, 0.019), Vector2(0.029, 0.044), Vector2(0.011, 0.054), Vector2(0.001, 0.056)]), x, y + 0.125, z, col, MB.EARTH, 14, Vector3.ZERO, 0.25, false)
	for k in range(i, b.solid.v.size()):
		var uv := b.solid.uv[k]
		var n := sin(uv.x * 4.0 / 0.078 + uv.y * 32.0)
		b.solid.v[k] += b.base.basis * Vector3(uv.y * 0.15, 0.003 * n * sin(uv.y * 34.0), 0)
		b.solid.c[k] = b.solid.c[k].darkened(0.09 * (1.0 + n))
	b.pattern(i, 2.0)

## Trestle with rolled batik and a length of songket hanging over the front (faces +x).
static func cloth_bolts(b: MB, x: float, y: float, z: float) -> void:
	b.box(0.17, 0.14, 0.42, x, y, z, MB.C("8a5a36"), MB.WOOD)
	var pal := [MB.C("c42f4a"), MB.C("2b62a8"), MB.C("e9a72c"), MB.C("2f8f72"), MB.C("8a3f94")]
	for k in 5:
		var fine := b.mark()
		b.cyl(0.034, 0.034, 0.18, x - 0.09, y + 0.172, z - 0.16 + k * 0.08, pal[k], [MB.STRIPE, MB.COTTON, MB.SILK, MB.CHECK, MB.STRIPE][k], 6, Vector3(0, 0, -PI * 0.5), 0.1)
		b.pattern(fine, 1.6)
	b.box(0.01, 0.13, 0.13, x + 0.092, y + 0.02, z, MB.C("a01c30"), MB.SONGKET)

## Flowering plant in a pot.
static func plant_pot(b: MB, x: float, y: float, z: float, pot := Color(0.72, 0.4, 0.28)) -> void:
	var fine := b.mark()
	b.cyl(0.07, 0.048, 0.1, x, y, z, pot, MB.CLAY, 7)
	b.pattern(fine, 1.6)
	b.sway = 0.2
	var own := RandomNumberGenerator.new()
	own.seed = int(x * 517.0) * 31 + int(z * 517.0) + 5
	var top := Bodies.enter(b)
	if top:
		Bodies.potted(b.bodies, x, y, z)
	var seats := _mass(b, Vector3(x, y + 0.17, z), Vector3(0.1, 0.095, 0.1), 13, 0.085, [_g("2f6428"), _g("4f8f3e"), _g("86bb52")], y + 0.05, y + 0.28, own, 6)
	for k in 4:
		var s: Array = seats[k]
		Green.posy(b, s[0], s[1], 0.02, 0.017, 3, [MB.C("e8364a"), MB.C("ff8fb0")][k % 2], own)
	if top:
		Bodies.leave(b)
	b.sway = 0.0

## Domed rattan birdcage hanging from (x, y, z).
static func birdcage(b: MB, x: float, y: float, z: float) -> void:
	b.sway = 0.2
	b.box(0.008, 0.06, 0.008, x, y - 0.06, z, MB.C("5a4632"), MB.ROPE)
	var fine := b.mark()
	b.lathe(PackedVector2Array([Vector2(0.06, 0), Vector2(0.066, 0.09), Vector2(0.04, 0.13), Vector2(0.0, 0.145)]), x, y - 0.205, z, MB.C("e0b768"), MB.WEAVE, 7)
	b.cyl(0.07, 0.07, 0.014, x, y - 0.212, z, MB.C("8a5a36"), MB.WOOD, 7)
	b.pattern(fine, 2.6)
	b.sway = 0.0

## Carved garden lantern of pale stone.
static func stone_lantern(b: MB, x: float, y: float, z: float) -> void:
	var c := MB.C("c9c3b4")
	var fine := b.mark()
	b.lathe(PackedVector2Array([Vector2(0.085, 0), Vector2(0.07, 0.04), Vector2(0.034, 0.06), Vector2(0.034, 0.22), Vector2(0.075, 0.26)]), x, y, z, c, MB.DRESSED, 7)
	b.box(0.085, 0.09, 0.085, x, y + 0.26, z, MB.C("ffc060"), MB.GLOW, Vector3.ZERO, 0.0)
	b.cyl(0.02, 0.125, 0.07, x, y + 0.35, z, c, MB.DRESSED, 6)
	b.sph(0.024, x, y + 0.435, z, c, MB.DRESSED, Vector3.ONE, 4, 3)
	b.pattern(fine, 1.8)

# ---------- Gua Niah ----------

## The limestone wall of Niah: a pale fluted cliff along the north of the land, forest on its back, and holes in its
## face where the caves go in (Terrain.MOUTHS). In map coordinates.
static func limestone_wall(b: MB, rng: RandomNumberGenerator) -> void:
	var K: float = Later.of("terrain").K   # (the wall is as much larger as the land is)
	var st := 0.4
	var x0 := 2.2 * K
	var nx := int((46.0 * K - x0) / st)
	var wall := [0.0, 0.1, 0.24, 0.4, 0.56, 0.72, 0.87, 1.0]   # up the face, as shares of its height
	var back := [0.1, 0.3, 0.52, 0.74, 0.9, 1.0]               # over the top, as shares of the way from the lip to the north edge
	var rows := wall.size() + back.size()
	var pts: Array[Vector3] = []
	var streak := PackedFloat32Array()
	for a in nx + 1:
		streak.append(rng.randf())
	for a in nx + 1:
		var x := x0 + a * st
		var f: float = Later.of("terrain").cliff_z(x)
		var top: float = Later.of("terrain").cliff_top(x)
		var foot := 0.0   # over a cave the face begins at the arch
		for m: Array in Later.of("terrain").MOUTHS:
			var u: float = (x - m[0]) / m[1]
			if absf(u) < 1.0:
				foot = maxf(foot, float(m[2]) * sqrt(1.0 - u * u))
		var flute := 0.16 * sin(x * 3.1) + 0.1 * sin(x * 7.3 + 1.0)
		for k in wall.size():
			var t: float = wall[k]
			var y := lerpf(foot, top, t)
			if foot == 0.0 and k == 0:
				y = -0.12
			# the face leans back a little, bulges where a bed of harder stone stands out, and is fluted by the rain
			var z := f + (0.22 - 0.5 * pow(t, 1.4)) * K + flute * (0.4 + 0.6 * sin(t * PI)) + 0.14 * sin(t * 9.0 + x * 0.8)
			var jit := 0.0 if foot > 0.0 and k == 0 else 0.07
			pts.append(Vector3(x + _r(rng, -jit, jit), y + (_r(rng, -0.08, 0.08) if k > 0 else 0.0), z + _r(rng, -jit, jit)))
		var lip := f - 0.3 * K
		for k in back.size():
			var t: float = back[k]
			var z := lerpf(lip, 0.12, t)
			# (as Terrain.cliff_roof has it, where the trees stand)
			var y := top * (1.0 + 0.05 * sin((x * 1.1 + z * 1.7) / K)) + K * (0.3 * smoothstep(0.0, 0.3, t) + 0.35 * absf(sin((x * 1.9 + z * 0.8) / K)))
			y *= smoothstep(0.12, 1.6 * K, z) if t > 0.7 else 1.0   # down to the cut edge of the land
			pts.append(Vector3(x + _r(rng, -0.07, 0.07), y + _r(rng, -0.1, 0.1) * (0.0 if k == back.size() - 1 else 1.0), z + (_r(rng, -0.07, 0.07) if k < back.size() - 1 else 0.0)))
	var pale := _g("ddd6c4")
	var grey := _g("aaa598")
	var dark := _g("63605a")
	var rust := _g("c2936a")
	var moss := _g("6c8748")
	var turf := _g("587a3a")
	for a in nx:
		for k in rows - 1:
			var q := [pts[a * rows + k], pts[(a + 1) * rows + k], pts[(a + 1) * rows + k + 1], pts[a * rows + k + 1]]
			if maxf(maxf(q[0].y, q[1].y), maxf(q[2].y, q[3].y)) < 0.25:
				continue
			for t: Array in ([[0, 1, 2], [0, 2, 3]] if (a + k) % 2 == 0 else [[0, 1, 3], [1, 2, 3]]):
				var p0: Vector3 = q[t[0]]
				var p1: Vector3 = q[t[1]]
				var p2: Vector3 = q[t[2]]
				var m := (p0 + p1 + p2) / 3.0
				var n := (p1 - p0).cross(p2 - p0).normalized()
				var up := absf(n.y)
				var col := grey.lerp(pale, clampf(streak[a] * 0.7 + rng.randf() * 0.35, 0.0, 1.0))
				col = col.lerp(dark, smoothstep(0.62, 0.9, streak[(a * 3 + 1) % nx]) * 0.6)      # black streaks where water runs down
				col = col.lerp(rust, smoothstep(0.72, 0.95, streak[(a * 5 + 2) % nx]) * 0.4)
				col = col.lerp(moss, smoothstep(0.35, 0.75, up) * 0.5 * rng.randf())             # ledges grow over
				if k >= wall.size() - 1:   # the back of the hill: grey karst showing through scrub
					col = turf.lerp(moss, rng.randf() * 0.6).darkened(rng.randf() * 0.2).lerp(grey.lerp(pale, rng.randf()), 0.75 if rng.randf() < 0.3 + 0.5 * smoothstep(0.75, 0.3, up) else 0.0)
				col = col.darkened(0.2 * smoothstep(1.2, 0.0, m.y))                              # damp at the foot
				_facet(b, p0, p1, p2, col, Vector3(m.x, m.y - 4.0, m.z - 3.0))
	# the ends of the wall are closed by its own slope (cliff_top runs out to nothing)

## The inside of a cave of that wall: a dark vault from the arch of its mouth back to where the roof meets the floor.
## m is an entry of Terrain.MOUTHS.
static func cave_vault(b: MB, rng: RandomNumberGenerator, m: Array) -> void:
	var cx: float = m[0]
	var seg := 16
	var deep := [0.0, 0.14, 0.3, 0.48, 0.66, 0.82, 0.94]
	var mid := Vector3(cx, float(m[2]) * 0.3, float(m[4]) - float(m[3]) * 0.4)
	var rings: Array = []
	for v: float in deep:
		var r := sqrt(1.0 - v * v) * (1.03 if v == 0.0 else 1.0)
		var ring: Array[Vector3] = []
		for s in seg + 1:
			var a := PI * s / seg
			var jit := 0.0 if v == 0.0 else 0.09
			ring.append(Vector3(cx + cos(a) * float(m[1]) * r + _r(rng, -jit, jit), maxf(sin(a) * float(m[2]) * r + _r(rng, -jit, jit), -0.1) - (0.12 if s == 0 or s == seg else 0.0), float(m[4]) - 0.04 - float(m[3]) * v + _r(rng, -jit, jit)))
		rings.append(ring)
	var end := Vector3(cx, -0.1, float(m[4]) - float(m[3]) * 1.02)
	var near := _g("8c8474")
	var far := _g("2c2824")
	var flow := _g("b9ad92")   # flowstone
	for j in deep.size():
		for s in seg:
			var col := near.lerp(far, smoothstep(0.0, 0.75, float(deep[j]) + 0.1)).lerp(flow, 0.5 if rng.randf() < 0.12 else 0.0).darkened(rng.randf() * 0.15)
			var p0: Vector3 = rings[j][s]
			var p1: Vector3 = rings[j][s + 1]
			if j == deep.size() - 1:
				_facet(b, p0, p1, end, col, (p0 + p1 + end) / 3.0 * 2.0 - mid)
				continue
			var p2: Vector3 = rings[j + 1][s + 1]
			var p3: Vector3 = rings[j + 1][s]
			_facet(b, p0, p1, p2, col, (p0 + p1 + p2) / 3.0 * 2.0 - mid)
			_facet(b, p0, p2, p3, col.darkened(0.06), (p0 + p2 + p3) / 3.0 * 2.0 - mid)
	# stone that has dripped from the roof for ever: a fringe along the lip, more inside
	var big: bool = m[1] > 3.0
	for k in (26 if big else 9):
		var a := PI * (k + rng.randf()) / (26.0 if big else 9.0)
		if sin(a) < 0.34:
			continue
		var v := 0.0 if k % 3 > 0 else _r(rng, 0.15, 0.6)
		var r := sqrt(1.0 - v * v)
		var p := Vector3(cx + cos(a) * float(m[1]) * r, sin(a) * float(m[2]) * r + 0.06, float(m[4]) - 0.02 - float(m[3]) * v)
		var ln := _r(rng, 0.25, 0.75) * (1.0 if big else 0.5) * (0.6 + 0.6 * sin(a))
		var from := b.mark()
		b.cyl(_r(rng, 0.07, 0.13) * (1.0 if big else 0.7), 0.0, ln, p.x, p.y - ln, p.z, _g("cfc6b0").lerp(_g("7d766a"), v * 1.3 + rng.randf() * 0.3), MB.COL, 5)
		Coat.of(b, from, MB.CRAG)

## What stands in the Great Cave: stalagmites, the bamboo poles and rattan ladders of the men who climb for birds' nests, their
## sleeping platform and lamps, and a plank walk in from the mouth. m is its entry of Terrain.MOUTHS; `roof` gives the height
## of the vault over a point.
static func cave_camp(b: MB, rng: RandomNumberGenerator, m: Array) -> void:
	var cx: float = m[0]
	var fz: float = m[4]
	var roof := func(x: float, z: float) -> float:
		var u: float = (x - cx) / float(m[1])
		var v: float = maxf(0.0, (fz - z) / float(m[3]))
		return float(m[2]) * sqrt(maxf(0.0, 1.0 - u * u - v * v))
	var K: float = Later.of("terrain").K   # (what people made keeps its size, and stands as far apart as the cave is larger)
	var stone := _g("b5ac98")
	for e: Array in [[-3.3, 0.5, 0.75], [-2.7, 1.5, 0.5], [-3.6, 1.2, 0.4], [3.2, 0.7, 0.7], [3.5, 1.7, 0.45], [2.6, 2.3, 0.55], [-1.6, 3.0, 0.5], [0.9, 3.2, 0.4], [-0.4, 3.4, 0.3]]:
		var x: float = cx + float(e[0]) * K
		var z: float = fz - float(e[1]) * K
		var from := b.mark()
		b.cyl(0.03, _r(rng, 0.13, 0.2), e[2], x, -0.03, z, stone.lerp(_g("6f695e"), smoothstep(0.5, 3.2, e[1]) * 0.7), MB.COL, 6)
		b.cyl(0.0, 0.05, float(e[2]) * 0.35, x, float(e[2]) - 0.04, z, stone.lightened(0.08), MB.COL, 5)
		Coat.of(b, from, MB.CRAG)
	# the climbing poles: bamboos lashed end to end, from the floor up into the dark, each with a rattan ladder beside it
	var cane := _g("c9b06a")
	for e: Array in [[-1.5, 1.3, 0.05], [0.4, 1.9, -0.04], [1.9, 1.1, 0.03]]:
		var x: float = cx + float(e[0]) * K
		var z: float = fz - float(e[1]) * K
		var h: float = roof.call(x, z) - 0.05
		var lean: float = e[2]
		b.tube(PackedVector3Array([Vector3(x, 0, z), Vector3(x + lean * h * 0.5, h * 0.5, z), Vector3(x + lean * h, h, z - 0.05)]), 0.028, cane, MB.BAMBOO, 5, 0.02, 0.3)
		for k in int(h / 0.42):   # the joints
			b.cyl(0.036, 0.036, 0.02, x + lean * (0.3 + k * 0.42), 0.3 + k * 0.42, z, cane.darkened(0.3), MB.ROPE, 5)
		var lx := x + 0.16
		for s: float in [-0.05, 0.05]:
			b.tube(PackedVector3Array([Vector3(lx + s, 0.02, z + 0.02), Vector3(lx + s + lean * h * 0.8, h * 0.8, z)]), 0.008, _g("8a6a44"), MB.ROPE, 3, -1.0, 0.3, false)
		for k in int(h * 0.8 / 0.16):
			b.box(0.12, 0.012, 0.014, lx + lean * (0.1 + k * 0.16), 0.1 + k * 0.16, z + 0.01, _g("a08458"), MB.WOOD)
	# a platform to sleep on above the damp, a mat roof, baskets for the nests
	b.at(cx - 2.2 * K, 0, fz - 0.9 * K, 0.35)
	for sx: float in [-0.42, 0.42]:
		for sz: float in [-0.3, 0.3]:
			b.cyl(0.022, 0.026, 0.72, sx, 0, sz, _g("6e4f34"), MB.WOOD, 5)
	b.box(0.98, 0.035, 0.74, 0, 0.24, 0, _g("a98256"), MB.WOOD)
	b.roof(1.15, 0.26, 0.9, 0, 0.7, 0, MB.C("a08a5a"), false, 0.3, 0.06, 0.03, 0.035)
	basket(b, 0.2, 0.26, 0.1, _g("f1ead8"))
	basket(b, -0.18, 0.26, -0.08)
	jar(b, 0.62, 0.0, 0.42)
	b.reset()
	# the plank walk over the wet floor
	var wood := _g("a98256")
	for k in int(15 * K):
		var z := fz + 1.3 * K - k * 0.22
		b.box(0.62 + _r(rng, 0.0, 0.05), 0.03, 0.19, cx + 0.5 + 0.12 * sin(k * 0.5), 0.05, z, wood.darkened(_r(rng, 0.0, 0.25)), MB.WOOD, Vector3(0, _r(rng, -0.05, 0.05), 0), 0.3)
	for k in int(4 * K):
		for s: float in [-0.3, 0.3]:
			b.cyl(0.02, 0.024, 0.14, cx + 0.5 + 0.12 * sin(k * 2.0) + s, -0.06, fz + 1.2 * K - k * 0.9, _g("6e4f34"), MB.WOOD, 5)
	for e: Array in [[-0.9, 0.5], [2.6, 0.4], [0.0, 2.6]]:   # lamps for the night's work
		pelita(b, cx + float(e[0]) * K, fz - float(e[1]) * K, 0.5)

## A length of clipped tea hedge, lying along x: dark below, the pale flush of new leaf on top.
static func tea(b: MB, rng: RandomNumberGenerator) -> void:
	b.sway = 0.12
	var pal := [_tone(_g("2c5a2a")), _tone(_g("3f7a34")), _tone(_g("7fae48"))]
	for i in 2:
		var cx := -0.15 + 0.3 * i + _r(rng, -0.03, 0.03)
		_mass(b, Vector3(cx, 0.1, _r(rng, -0.02, 0.02)), Vector3(0.2, 0.105, 0.15), 18, 0.12, pal, 0.0, 0.3, rng, 5)
	b.sway = 0.0

## A green turtle hauled out on the sand.
static func turtle(b: MB, rng: RandomNumberGenerator) -> void:
	var shell := _g("5d6a44")
	var skin := _g("7c8460")
	var from := b.mark()
	_boulder(b, 0.0, 0.0, 0.0, Vector3(0.15, 0.085, 0.19), shell, rng, 0.0, 9)
	Coat.of(b, from, MB.SCALE)
	Coat.flat(b, from, 0.6)   # the great plates of its shell
	from = b.mark()
	_boulder(b, 0.0, 0.012, 0.22, Vector3(0.045, 0.05, 0.06), skin, rng, 0.0, 6)
	Coat.of(b, from, MB.LEATHER)
	Coat.flat(b, from, 0.9)
	for s: float in [-1.0, 1.0]:
		b.box(0.15, 0.014, 0.06, s * 0.17, 0.004, 0.1, skin, MB.LEATHER, Vector3(0, -s * 0.6, 0))
		b.box(0.08, 0.012, 0.045, s * 0.13, 0.004, -0.15, skin, MB.LEATHER, Vector3(0, s * 0.7, 0))
	for k in 5:   # the drag marks it left coming up
		b.box(0.22, 0.004, 0.02, _r(rng, -0.02, 0.02), 0.002, -0.3 - 0.11 * k, _g("d9caa4"), MB.EARTH)

## What is left of a temple of old Kedah: a brick plinth, the stump of the sanctuary, the stone feet of the pillars
## that carried a hall before it. w, d: the ground it covers; great: the chief temple, with a sanctuary to walk round.
static func candi(b: MB, rng: RandomNumberGenerator, w: float, d: float, great := false) -> void:
	var brick := _g("a4603c")
	var old := _g("8c6a4e")
	var stone := _g("8f897a")
	var moss := _g("6f8f3f")
	var course := func(bw: float, bd: float, y: float, h: float, cx: float, cz: float) -> void:
		# one course of the platform, laid of blocks so that the edge is not a ruled line
		var n := maxi(2, int(round(bw / 0.42)))
		var m := maxi(2, int(round(bd / 0.42)))
		for i in n:
			for j in m:
				if i > 0 and i < n - 1 and j > 0 and j < m - 1:
					continue
				var c: Color = brick.lerp(old, rng.randf()).darkened(rng.randf() * 0.12).lerp(moss, 0.35 if rng.randf() < 0.14 else 0.0)
				b.box(bw / n * 0.98, h * _r(rng, 0.86, 1.04), bd / m * 0.98, cx - bw * 0.5 + (i + 0.5) * bw / n, y, cz - bd * 0.5 + (j + 0.5) * bd / m, c, MB.STONE)
		b.box(bw - bw / n * 1.6, h * 0.9, bd - bd / m * 1.6, cx, y, cz, old.darkened(0.08), MB.STONE)
	course.call(w, d, 0.0, 0.16, 0.0, 0.0)
	course.call(w - 0.36, d - 0.36, 0.16, 0.14, 0.0, 0.0)
	# the sanctuary at the back: walls broken off at different heights, a doorway to the front
	var sw := minf(w - 0.9, 1.5)
	var sz := -d * 0.5 + 0.5 + sw * 0.5
	course.call(sw + 0.3, sw + 0.3, 0.3, 0.12, 0.0, sz)
	var t := 0.2
	for e: Array in [[-1, 0, 0.62], [1, 0, 0.44], [0, -1, 0.8]]:
		var along: bool = int(e[0]) == 0
		var hgt: float = float(e[2]) * (1.25 if great else 1.0)
		for k in 3:
			var o := (k - 1) * (sw - t) / 3.0
			var c: Color = brick.lerp(old, rng.randf()).darkened(rng.randf() * 0.1)
			b.box(((sw - t) / 3.0 if along else t) * 0.98, hgt * _r(rng, 0.6, 1.0), (t if along else (sw - t) / 3.0) * 0.98,
				(o if along else float(e[0]) * (sw - t) * 0.5), 0.42, sz + (float(e[1]) * (sw - t) * 0.5 if along else o), c, MB.STONE)
	for s: float in [-1.0, 1.0]:   # the door jambs
		b.box(sw * 0.26, 0.5 * _r(rng, 0.7, 1.0), t, s * sw * 0.36, 0.42, sz + (sw - t) * 0.5, brick.lerp(old, 0.5), MB.STONE)
	b.box(0.3, 0.1, 0.3, 0.0, 0.42, sz, stone, MB.STONE)                       # the pedestal that held the image
	b.cyl(0.07, 0.09, 0.1, 0.0, 0.52, sz, stone.darkened(0.1), MB.STONE, 8)
	# the hall in front: stone feet in two rows, a few of them fallen; steps down to the ground
	var hz := sz + sw * 0.5 + 0.45
	var rows := int((d * 0.5 - 0.3 - hz) / 0.5) + 1
	for k in maxi(rows, 0):
		for s: float in [-1.0, 1.0]:
			var c: Color = stone.darkened(rng.randf() * 0.12).lerp(moss, 0.3 if rng.randf() < 0.3 else 0.0)
			if rng.randf() < 0.2:
				b.box(0.16, 0.14, 0.3, s * (sw * 0.42 + _r(rng, 0.1, 0.3)), 0.3, hz + k * 0.5 + 0.1, c, MB.STONE, Vector3(0, _r(rng, 0, PI), 0))
			else:
				b.box(0.2, 0.1, 0.2, s * sw * 0.42, 0.3, hz + k * 0.5, c, MB.STONE)
				b.cyl(0.06, 0.075, 0.12 + 0.2 * rng.randf(), s * sw * 0.42, 0.4, hz + k * 0.5, c.darkened(0.06), MB.STONE, 8)
	for k in 2:
		b.box(0.7, 0.1, 0.2, 0.0, 0.1 * (1 - k), d * 0.5 - 0.06 + 0.14 * k, old.lerp(stone, 0.4), MB.STONE)
	for k in (7 if great else 4):   # blocks that have rolled off into the grass
		var a := _r(rng, 0, TAU)
		b.box(_r(rng, 0.12, 0.22), _r(rng, 0.08, 0.13), _r(rng, 0.12, 0.2), cos(a) * (w * 0.5 + _r(rng, 0.0, 0.22)), -0.01, sin(a) * (d * 0.5 + _r(rng, 0.0, 0.22)), brick.lerp(old, rng.randf()).lerp(moss, 0.25), MB.STONE, Vector3(0, a, _r(rng, -0.2, 0.2)))
